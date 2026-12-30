class_name Https
extends Node
## One request to the room database, made to survive awkward phone networks.
##
## Godot's own HTTPRequest tries a single address and waits. If that address never answers
## (an IPv6 route that leads nowhere, for example) it times out although the internet works.
## Here every address gets its own try, a new one starts while a slow one is still waiting,
## and the system's own network code is asked too, on Android and Windows. The first good answer wins.
## Each stage is timed, so the log shows where a request stopped. Taken over from Mesh Hamama, where it was needed.

class Reply:
	var ok := false
	var status := 0
	var data = null
	var server_ms := 0.0         ## the server's clock, 0 if unknown
	var looked_up := false       ## the name lookup worked, so there is some internet
	var trace: Array[String] = []

var _reply := Reply.new()
var _tries: Array = []
var _done := false
var _host := ""
var _port := 443
var _secure := true
var _method := "GET"
var _path := "/"
var _body := ""
var _start := 0
var _limit := int(Config.HTTP_TIMEOUT_SECONDS * 1000)
var _worker := Thread.new()


static func ask(parent: Node, method: int, base: String, path: String, body: String) -> Reply:
	var call_ := Https.new()
	parent.add_child(call_)
	var reply: Reply
	# in a thread of its own: a slow picture must not slow the network down
	call_._worker.start(call_._run.bind(method, base, path, body))
	while call_._worker.is_alive():
		await parent.get_tree().process_frame
	reply = call_._worker.wait_to_finish()
	call_.queue_free()
	return reply


## The game is being closed, so nobody can wait: a short try to wipe something.
static func last(base: String, path: String) -> void:
	var call_ := Https.new()
	call_._limit = 1500
	call_._run(HTTPClient.METHOD_DELETE, base, path, "")
	call_.free()


func _exit_tree() -> void:
	_done = true
	if _worker.is_started():
		_worker.wait_to_finish()


func _ms() -> int:
	return Time.get_ticks_msec() - _start


func _read_reply(status: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	_reply.status = status
	_reply.ok = status == 200
	if _reply.ok:
		_reply.data = JSON.parse_string(body.get_string_from_utf8())
	for header in headers:
		if header.to_lower().begins_with("date:"):
			_reply.server_ms = date_ms(header.substr(5).strip_edges())


# --- phones and computers ----------------------------------------------------

func _run(method: int, base: String, path: String, body: String) -> Reply:
	_start = Time.get_ticks_msec()
	_method = {HTTPClient.METHOD_GET: "GET", HTTPClient.METHOD_PUT: "PUT", HTTPClient.METHOD_DELETE: "DELETE"}[method]
	_path = path
	_body = body
	_secure = base.begins_with("https://")
	var place := base.get_slice("://", 1).split(":")
	_host = place[0]
	_port = int(place[1]) if place.size() > 1 else (443 if _secure else 80)

	var limit := _limit
	var lookups := {"IPv4": -1, "IPv6": -1}
	if Platform.arg("dead_route") != "":      # test: the first address never answers
		_add_try("10.255.255.1", "dead")
	if Platform.arg("only_phone") != "":
		pass
	elif _host.is_valid_ip_address():
		_add_try(_host, "direct")
		lookups.clear()
	else:
		lookups["IPv4"] = IP.resolve_hostname_queue_item(_host, IP.TYPE_IPV4)
		lookups["IPv6"] = IP.resolve_hostname_queue_item(_host, IP.TYPE_IPV6)
	var asked_phone := not (_secure and (Platform.is_android or CurlTry.program() != ""))
	if Platform.arg("only_phone") != "":      # test: nothing but the system's own code
		lookups.clear()
	var next_at := 1500 if _phone_works and not asked_phone else 0      # the other ways wait, in case it is needed again
	while not _done and _ms() < limit:
		for kind in lookups.keys():
			var item: int = lookups[kind]
			var state := IP.get_resolve_item_status(item) if item >= 0 else IP.RESOLVER_STATUS_ERROR
			if state == IP.RESOLVER_STATUS_WAITING:
				continue
			var found := IP.get_resolve_item_addresses(item) if state == IP.RESOLVER_STATUS_DONE else []
			_reply.trace.append("%s lookup: %d address(es), %d ms" % [kind, found.size(), _ms()])
			for address in found.slice(0, 2):
				_reply.looked_up = true
				_add_try(address, kind)
			if item >= 0:
				IP.erase_resolve_item(item)
			lookups.erase(kind)
		var busy := false
		for t in _tries:
			if t.state == Try.WAITING:
				if _ms() >= next_at or not busy and not _any_running():
					t.begin()
					next_at = _ms() + int(Config.HTTP_NEXT_TRY_SECONDS * 1000)
			if t.running():
				busy = true
				t.poll()
				if t.state == Try.GOOD:
					_read_reply(t.status, t.headers, t.body)
					_phone_works = t is PhoneTry or t is CurlTry
					_done = true
					break
		# after a while, or when everything else gave up, let Android or Windows itself fetch it
		if not _done and not asked_phone and (_phone_works or _ms() > Config.HTTP_ASK_PHONE_SECONDS * 1000 or (lookups.is_empty() and not busy and not _any_waiting())):
			asked_phone = true
			_tries.append(PhoneTry.new(self) if Platform.is_android else CurlTry.new(self))
			_tries[-1].begin()
		elif not _done and asked_phone and lookups.is_empty() and not busy and not _any_running() and not _any_waiting():
			break
		if not _done:
			OS.delay_msec(4)
	for t in _tries:
		_reply.trace.append(t.describe())
		if t.state == Try.GOOD:
			_reply.looked_up = true
		t.stop()
	for kind in lookups:
		_reply.trace.append("%s lookup: no answer, %d ms" % [kind, _ms()])
		if lookups[kind] >= 0:
			IP.erase_resolve_item(lookups[kind])
	return _reply


func _any_running() -> bool:
	return _tries.any(func(t): return t.running())


func _any_waiting() -> bool:
	return _tries.any(func(t): return t.state == Try.WAITING)


func _add_try(address: String, kind: String) -> void:
	_tries.append(Try.new(self, address, kind))


## One address, one connection.
class Try:
	enum { WAITING, CONNECTING, SECURING, READING, GOOD, BAD }
	const NAMES := ["not started", "connecting", "securing", "reading", "done", "failed"]
	var state := WAITING
	var status := 0
	var headers := PackedStringArray()
	var body := PackedByteArray()
	var _o: Https
	var _address := ""
	var _kind := ""
	var _tcp := StreamPeerTCP.new()
	var _tls := StreamPeerTLS.new()
	var _raw := PackedByteArray()
	var _t0 := 0
	var _marks := {}
	var _why := ""

	func _init(owner: Https, address := "", kind := "") -> void:
		_o = owner
		_address = address
		_kind = kind

	func running() -> bool:
		return state in [CONNECTING, SECURING, READING]

	func begin() -> void:
		_t0 = _o._ms()
		state = CONNECTING
		if _tcp.connect_to_host(_address, _o._port) != OK:
			_fail("no route")

	func _mark(stage: String) -> void:
		_marks[stage] = _o._ms() - _t0

	func _fail(why: String) -> void:
		_why = why + ", %d ms" % (_o._ms() - _t0)
		state = BAD

	func poll() -> void:
		if state == CONNECTING:
			_tcp.poll()
			match _tcp.get_status():
				StreamPeerTCP.STATUS_CONNECTED:
					_mark("connect")
					_tcp.set_no_delay(true)
					if _o._secure:
						if _tls.connect_to_stream(_tcp, _o._host) != OK:
							return _fail("tls refused")
						state = SECURING
					else:
						_send(_tcp)
				StreamPeerTCP.STATUS_CONNECTING:
					pass
				_:
					_fail("connect refused")
		elif state == SECURING:
			_tls.poll()
			match _tls.get_status():
				StreamPeerTLS.STATUS_CONNECTED:
					_mark("tls")
					_send(_tls)
				StreamPeerTLS.STATUS_HANDSHAKING:
					pass
				_:
					_fail("tls error %d" % _tls.get_status())
		elif state == READING:
			_read(_tls if _o._secure else _tcp)

	func _send(stream: StreamPeer) -> void:
		var data := _o._body.to_utf8_buffer()
		var head := "%s %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: Estoghomaya\r\nAccept: application/json\r\nConnection: close\r\n" % [_o._method, _o._path, _o._host]
		if _o._body != "":
			head += "Content-Type: application/json\r\nContent-Length: %d\r\n" % data.size()
		var message := (head + "\r\n").to_utf8_buffer()
		message.append_array(data)
		if stream.put_data(message) != OK:
			return _fail("send failed")
		state = READING

	func _read(stream: StreamPeer) -> void:
		stream.poll()
		var n := stream.get_available_bytes()
		if n > 0:
			var got: Array = stream.get_partial_data(n)
			_raw.append_array(got[1])
		var open: bool = stream.get_status() == (StreamPeerTLS.STATUS_CONNECTED if _o._secure else StreamPeerTCP.STATUS_CONNECTED)
		if _parse(not open):
			_mark("reply")
			state = GOOD
		elif not open and n <= 0:
			_fail("closed early")

	## True once the whole answer is here.
	func _parse(closed: bool) -> bool:
		var split := -1
		for i in range(0, _raw.size() - 3):
			if _raw[i] == 13 and _raw[i + 1] == 10 and _raw[i + 2] == 13 and _raw[i + 3] == 10:
				split = i
				break
		if split < 0:
			return false
		var lines := _raw.slice(0, split).get_string_from_utf8().split("\r\n")
		status = int(lines[0].get_slice(" ", 1))
		headers = lines.slice(1)
		var rest := _raw.slice(split + 4)
		var length := -1
		var chunked := false
		for h in headers:
			var low := h.to_lower()
			if low.begins_with("content-length:"):
				length = int(h.get_slice(":", 1))
			elif low.begins_with("transfer-encoding:") and "chunked" in low:
				chunked = true
		if chunked:
			return _join_chunks(rest)
		if length >= 0:
			body = rest.slice(0, length)
			return rest.size() >= length
		body = rest
		return closed

	func _join_chunks(rest: PackedByteArray) -> bool:
		body = PackedByteArray()
		var at := 0
		while true:
			var end := at
			while end + 1 < rest.size() and not (rest[end] == 13 and rest[end + 1] == 10):
				end += 1
			if end + 1 >= rest.size():
				return false
			var size := rest.slice(at, end).get_string_from_ascii().get_slice(";", 0).strip_edges().hex_to_int()
			if size == 0:
				return true
			if end + 2 + size + 2 > rest.size():
				return false
			body.append_array(rest.slice(end + 2, end + 2 + size))
			at = end + 2 + size + 2
		return false

	func describe() -> String:
		var parts: Array[String] = []
		for m in _marks:
			parts.append("%s %d" % [m, _marks[m]])
		var tail := "answer %d" % status if state == GOOD else (_why if state == BAD else "stuck at %s, %d ms" % [NAMES[state], _o._ms() - _t0])
		if state == WAITING:
			tail = "not needed"
		return "%s %s: %s" % [_kind, _address, ", ".join(parts + [tail])]

	func stop() -> void:
		if _o._secure and state in [SECURING, READING, GOOD]:
			_tls.disconnect_from_stream()
		_tcp.disconnect_from_host()


## Android's own network code, the same that other apps use. Runs in a thread because it waits.
class PhoneTry extends Try:
	var _thread := Thread.new()
	var _result := []            ## filled by the thread: [status, date, body] or [error text]
	var _lock := Mutex.new()

	func begin() -> void:
		_kind = "Android"
		_t0 = _o._ms()
		state = READING
		var url := "https://%s%s" % [_o._host, _o._path]
		var method := _o._method
		var text := _o._body
		var wait := _o._limit - _t0
		_thread.start(_fetch.bind(url, method, text, maxi(wait, 3000)))

	func _fetch(url: String, method: String, text: String, wait: int) -> void:
		var out := []
		var c = JavaClassWrapper.wrap("java.net.URL").URL(url).openConnection()
		if c == null:
			out = [_problem()]
		else:
			c.setConnectTimeout(wait)
			c.setReadTimeout(wait)
			c.setRequestMethod(method)
			c.setUseCaches(false)
			c.setRequestProperty("Connection", "close")
			if text != "":
				c.setDoOutput(true)
				c.setRequestProperty("Content-Type", "application/json")
				var o = c.getOutputStream()
				if o:
					var bytes := text.to_utf8_buffer()
					o.write(bytes, 0, bytes.size())
					o.close()
			var code = c.getResponseCode()
			if code is int and code > 0:
				# the database always answers in one line
				var reader = JavaClassWrapper.wrap("java.io.InputStreamReader").InputStreamReader(c.getInputStream() if code < 400 else c.getErrorStream())
				var lines = JavaClassWrapper.wrap("java.io.BufferedReader").BufferedReader(reader)
				var line = lines.readLine()
				if line is String:
					out = [code, str(c.getHeaderField("Date")), line]
					lines.close()
				else:
					out = ["unreadable answer: %s" % str(line).left(60)]
			else:
				out = [_problem()]
			# Never c.disconnect() here: to Godot that is its own Object.disconnect(signal, callable), and
			# without those two the published build crashes. "Connection: close" does the same work.
		_lock.lock()
		_result = out
		_lock.unlock()

	func _problem() -> String:
		var e = JavaClassWrapper.get_exception()
		return str(e.toString()).left(90) if e else "no answer"

	func poll() -> void:
		_lock.lock()
		var r := _result
		_lock.unlock()
		if r.is_empty():
			return
		if r.size() == 3:
			status = r[0]
			headers = PackedStringArray(["Date: " + r[1]])
			body = str(r[2]).to_utf8_buffer()
			_mark("reply")
			state = GOOD
		else:
			_fail(r[0])

	func stop() -> void:
		# never freeze the game waiting for a slow network
		if not _thread.is_alive():
			_thread.wait_to_finish()
		else:
			Https._park(self)


## Windows' own network code: curl.exe, a part of Windows since 2018. It has no window. Its whole command line is made here,
## from fixed words, the room's digits and this device's own connection details, never from what a player typed.
class CurlTry extends Try:
	var _pid := 0
	var _out: FileAccess
	var _err: FileAccess

	static func program() -> String:
		if Platform.is_pc and OS.has_feature("windows"):
			var root := OS.get_environment("SystemRoot")
			var path := (root if root != "" else "C:\\Windows") + "\\System32\\curl.exe"
			return path if FileAccess.file_exists(path) else ""
		return Platform.arg("curl")            # test: the same way on another system

	func begin() -> void:
		_kind = "Windows"
		_t0 = _o._ms()
		state = READING
		var safe := RegEx.create_from_string("^[A-Za-z0-9/._-]+$")
		if not safe.search(_o._host) or not safe.search(_o._path):
			return _fail("odd address")
		var wait := maxi((_o._limit - _t0) / 1000, 2)
		var words := ["-q", "-s", "-S", "-i", "--http1.1", "--suppress-connect-headers", "--proto", "=https", "--max-time", str(wait),
			"-X", _o._method, "-H", "Accept: application/json", "-A", "Estoghomaya"]
		if _o._body != "":
			var text := plain(_o._body)
			if OS.has_feature("windows"):
				text = quoted(text)
			if text.length() > 24000:          # Windows takes 32,767 letters
				return _fail("too long")
			words += ["-H", "Content-Type: application/json", "-H", "Expect:", "--data-binary", text]
		words.append("https://%s%s" % [_o._host, _o._path])
		var p := OS.execute_with_pipe(program(), words, false)
		if p.is_empty():
			return _fail("curl did not start")
		_pid = p.pid
		_out = p.stdio
		_err = p.stderr

	## The same JSON, with everything unusual inside its texts written as \uXXXX.
	static func plain(json: String) -> String:
		var text := ""
		for c in json:
			var n := c.unicode_at(0)
			if n > 0xFFFF:
				text += "\\u%04x\\u%04x" % [0xD800 + ((n - 0x10000) >> 10), 0xDC00 + ((n - 0x10000) & 0x3FF)]
			else:
				text += c if n >= 32 and n < 127 and c != "%" else "\\u%04x" % n
		return text

	## Godot puts quote marks around a word for Windows, but leaves those inside it as they are. Windows reads \" as one of them,
	## and the backslashes before it in pairs.
	static func quoted(text: String) -> String:
		var out := ""
		var slashes := 0
		for c in text:
			if c == '"':
				out += "\\".repeat(slashes + 1)
			slashes = slashes + 1 if c == "\\" else 0
			out += c
		return out + "\\".repeat(slashes)

	func poll() -> void:
		var ended := not OS.is_process_running(_pid)      # asked first, so nothing it wrote last is missed
		while true:
			var got := _out.get_buffer(65536)
			if got.is_empty():
				break
			_raw.append_array(got)
		if not ended:
			return
		var split := _raw.get_string_from_ascii().find("\r\n\r\n")
		if OS.get_process_exit_code(_pid) != 0 or split < 0:
			var why := _err.get_buffer(200).get_string_from_utf8().strip_edges().get_slice("\n", 0)
			return _fail(why if why != "" else "curl ended with %d" % OS.get_process_exit_code(_pid))
		var lines := _raw.slice(0, split).get_string_from_utf8().split("\r\n")
		status = int(lines[0].get_slice(" ", 1))
		headers = lines.slice(1)
		body = _raw.slice(split + 4)               # curl has already put the pieces together
		_mark("reply")
		state = GOOD

	func describe() -> String:
		return super() + (", %d bytes so far, curl %s" % [_raw.size(), "runs" if OS.is_process_running(_pid) else "has ended"] if state == READING else "")

	func stop() -> void:
		if _pid and OS.is_process_running(_pid):
			OS.kill(_pid)
		_out = null
		_err = null


static var _phone_works := false      ## the system's own way was the one that answered last time: ask it at once

static var _parked: Array = []

## Keeps a slow thread alive until it ends by itself.
static func _park(t: PhoneTry) -> void:
	for old in _parked.duplicate():
		if not old._thread.is_alive():
			old._thread.wait_to_finish()
			_parked.erase(old)
	_parked.append(t)


## "Sat, 26 Dec 2026 12:00:00 GMT" to milliseconds.
static func date_ms(text: String) -> float:
	var p := text.replace(":", " ").split(" ", false)
	if p.size() < 7:
		return 0.0
	var month := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(p[2]) + 1
	if month == 0:
		return 0.0
	return Time.get_unix_time_from_datetime_dict({
		"year": int(p[3]), "month": month, "day": int(p[1]),
		"hour": int(p[4]), "minute": int(p[5]), "second": int(p[6])}) * 1000.0
