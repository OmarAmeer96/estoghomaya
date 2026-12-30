class_name Online
extends Node
## Rooms for friends on other networks. net.gd uses it when a room is an online one; everything else works as on Wi-Fi.
##
## Firebase only introduces the devices to each other, by plain requests:
##   rooms/{code}/created            when the room was opened or last refreshed
##   rooms/{code}/peers/{id}/joined  somebody asks to join
##   rooms/{code}/peers/{id}/offer   the host's connection details for them
##   rooms/{code}/peers/{id}/answer  theirs for the host
## The details are wiped as soon as the two are connected. Everything after that goes straight between the devices (WebRTC).
## There is no relay: some networks do not allow this, and then the player is told so.

signal opened(code: String)
signal failed(reason: String)              ## could not open or join; a text key
signal linked(id: int)                     ## a direct connection is up
signal lost(id: int, said: bool)           ## and gone; said: the other side left on purpose
signal step(n: int)                        ## joining: 1 looks for the room, 2 waits for the host, 3 connects directly
signal missed()                            ## host: a friend was here, but no direct connection was possible

const HOST := 1
const BYE := 0                             ## messages of this single byte: I leave,
const TOO_QUIET := 1                       ## or: you were silent for too long

var code := ""
var net := Stun.new()                      ## what kind of network this is
var their_kind := ""                       ## and the host's
var _links := {}                           ## id -> Link
var _old := []                             ## links that still say goodbye
var _session := 0                          ## changes when a room is left, so old waits stop
var _hosting := false
var _me := 0
var _seen := false                         ## the first good answer of the database is logged with its timings


class Link:
	var pc := WebRTCPeerConnection.new()
	var sure: WebRTCDataChannel            ## arrives, in order
	var quick: WebRTCDataChannel           ## places: late ones are worth nothing
	var type := ""
	var sdp := ""
	var candidates := []
	var seen_outside := 0                  ## ms: when a server told our address, 0 if not yet
	var answered := false
	var up := false
	var over := false
	var born := Time.get_ticks_msec()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(net)


# --- Hosting ---------------------------------------------------------------------

func host() -> void:
	close()
	_hosting = true
	var session := _session
	var why := ""
	var found := ""
	net.look()
	for attempt in 8:
		var c := new_code()
		if Platform.arg("room") != "":
			c = Platform.arg("room")
		var path := "rooms/" + c
		var was := await _http(HTTPClient.METHOD_GET, path + "/created")
		if session != _session:
			return
		if not was.ok:
			why = _why(was)
			break
		if was.data != null:
			if was.server_ms <= 0 or was.server_ms - float(was.data) < Config.ROOM_LIFETIME_SECONDS * 1000.0:
				continue                       # somebody's room
			await _http(HTTPClient.METHOD_DELETE, path)
		var put := await _http(HTTPClient.METHOD_PUT, path + "/created", {".sv": "timestamp"})
		if session != _session:
			if put.ok:
				_http(HTTPClient.METHOD_DELETE, path)
			return
		if put.ok:
			found = c
		else:
			why = _why(put)
		break
	if found == "":
		_fail(why if why else "NET_NO_SERVER")
		return
	code = found
	print("[online] room %s is open" % code)
	opened.emit(code)
	_keep_open()


## This device's number in the room it joined.
func my_id() -> int:
	return _me


## Never a code that a Wi-Fi room could have, so the game knows which of the two somebody typed.
static func new_code() -> String:
	while true:
		var c := "%06d" % randi_range(0, 999999)
		if Net.read_code(c).is_empty():
			return c
	return ""


## Looks who wants to join, for as long as the room is there.
func _keep_open() -> void:
	var session := _session
	var refreshed := Time.get_ticks_msec()
	while session == _session:
		var res := await _http(HTTPClient.METHOD_GET, "rooms/%s/peers" % code)
		if session != _session:
			return
		if res.ok and res.data is Dictionary:
			for key: String in res.data:
				_look_at(key, res.data[key])
		if Time.get_ticks_msec() - refreshed > Config.ROOM_REFRESH_SECONDS * 1000.0:
			refreshed = Time.get_ticks_msec()
			_http(HTTPClient.METHOD_PUT, "rooms/%s/created" % code, {".sv": "timestamp"})
		await _wait(Config.SIGNAL_SECONDS_IN_ROUND if Room.playing else Config.SIGNAL_SECONDS)


func _look_at(key: String, entry) -> void:
	if not entry is Dictionary or not key.is_valid_int() or int(key) <= HOST or str(int(key)) != key:
		return
	var id := int(key)
	if not _links.has(id):
		if entry.has("offer"):                 # an old try
			_wipe(id)
		elif entry.has("joined") and _links.size() < Config.MAX_PLAYERS + 4:
			_offer(id)
	elif entry.has("answer") and not _links[id].answered:
		var link: Link = _links[id]
		var d = JSON.parse_string(str(entry.answer))
		if _good(d) and d.type == "answer":
			link.answered = true
			link.born = Time.get_ticks_msec()
			print("[online] %d answered: %s" % [id, _describe(d)])
			_apply(link, d)


func _offer(id: int) -> void:
	var session := _session
	print("[online] %d wants to join" % id)
	var link := Link.new()
	_links[id] = link
	await net.look()
	if session != _session or _links.get(id) != link:
		return
	if not _prepare(link, id):
		_drop(id)
		return
	link.pc.create_offer()
	if await _gathered(link):
		link.born = Time.get_ticks_msec()
		_put_text(id, "offer", _details(link))


func _wipe(id: int) -> void:
	_http(HTTPClient.METHOD_DELETE, "rooms/%s/peers/%d" % [code, id])


# --- Joining ---------------------------------------------------------------------

func join(room_code: String) -> void:
	close()
	var session := _session
	code = room_code
	their_kind = ""
	step.emit(1)
	net.look()
	var room := await _http(HTTPClient.METHOD_GET, "rooms/%s/created" % code)
	if session != _session:
		return
	if not room.ok:
		_fail(_why(room))
		return
	if room.data == null or room.server_ms > 0 and room.server_ms - float(room.data) > Config.ROOM_LIFETIME_SECONDS * 1000.0:
		_fail("NET_NO_ROOM")
		return
	_me = randi_range(2, 0x7FFFFFFF)
	var path := "rooms/%s/peers/%d" % [code, _me]
	var put := await _http(HTTPClient.METHOD_PUT, path + "/joined", {".sv": "timestamp"})
	if session != _session:
		return
	if not put.ok:
		_fail(_why(put))
		return
	step.emit(2)
	var until := Time.get_ticks_msec() + Config.HOST_ANSWER_SECONDS * 1000.0
	var d = null
	while d == null:
		var res := await _http(HTTPClient.METHOD_GET, path + "/offer")
		if session != _session:
			return
		if res.ok and res.data is String:
			d = JSON.parse_string(res.data)
			break
		if Time.get_ticks_msec() > until:
			_fail("NET_HOST_SILENT" if res.ok else _why(res))
			return
		await _wait(Config.SIGNAL_SECONDS)
		if session != _session:
			return
	if not _good(d) or d.type != "offer":
		_fail("NET_HOST_SILENT")
		return
	their_kind = str(d.get("net", ""))
	print("[online] the host: " + _describe(d))
	await net.look()
	if session != _session:
		return
	var link := Link.new()
	_links[HOST] = link
	if not _prepare(link, HOST):
		_fail("NET_NO_DIRECT")
		return
	_apply(link, d)
	if not await _gathered(link):
		if session == _session:
			_fail("NET_NO_DIRECT")
		return
	step.emit(3)
	link.answered = true
	link.born = Time.get_ticks_msec()
	_put_text(_me, "answer", _details(link))


# --- Direct connections ----------------------------------------------------------

func _prepare(link: Link, id: int) -> bool:
	var servers := [] if net.server == "" else [{"urls": ["stun:" + net.server]}]
	if link.pc.initialize({"iceServers": servers}) != OK:
		push_warning("no WebRTC in this copy")
		return false
	link.pc.session_description_created.connect(func(type: String, sdp: String):
		link.type = type
		link.sdp = sdp
		link.pc.set_local_description(type, sdp))
	link.pc.ice_candidate_created.connect(func(media: String, index: int, candidate: String):
		link.candidates.append([media, index, candidate])
		if " srflx" in candidate and link.seen_outside == 0:
			link.seen_outside = Time.get_ticks_msec())
	link.sure = link.pc.create_data_channel("sure", {"negotiated": true, "id": 1})
	link.quick = link.pc.create_data_channel("quick", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
	if link.sure == null or link.quick == null:
		push_warning("no channels to %d" % id)
		return false
	return true


func _apply(link: Link, d: Dictionary) -> void:
	link.pc.set_remote_description(str(d.type), str(d.sdp))
	for c in d.candidates:
		if c is Array and c.size() == 3:
			link.pc.add_ice_candidate(str(c[0]), int(c[1]), str(c[2]))


## Waits until this device knows its own addresses, so that they fit in one message.
func _gathered(link: Link) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < Config.GATHER_SECONDS * 1000.0:
		await get_tree().process_frame
		if link.over:
			return false
		if link.sdp == "" or link.candidates.is_empty():
			continue
		# known from outside: a moment for the rest. Otherwise until there is nothing more to come.
		if link.seen_outside and Time.get_ticks_msec() - link.seen_outside > 200:
			return true
		if net.server == "" and link.pc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE:
			return true
	return link.sdp != ""


func _details(link: Link) -> Dictionary:
	return {"type": link.type, "sdp": link.sdp, "candidates": link.candidates, "net": net.kind, "game": Net.version()}


func _good(d) -> bool:
	return d is Dictionary and d.get("sdp") is String and d.get("type") is String and d.get("candidates") is Array and d.candidates.size() <= 60


## Enough to see what is wrong, without writing anybody's address down.
func _describe(d: Dictionary) -> String:
	return "%d addresses, %d seen from outside, network %s" % [d.candidates.size(), d.candidates.filter(func(c): return " srflx" in str(c)).size(), str(d.get("net", "?")).left(10)]


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	for o in _old.duplicate():
		o[0].pc.poll()
		if now > o[1]:
			o[0].pc.close()
			_old.erase(o)
	for id in _links.keys():
		var link: Link = _links.get(id)
		if link == null or link.up:
			continue
		var limit := Config.CONNECT_SECONDS if link.answered else Config.HOST_ANSWER_SECONDS + 10.0
		if now - link.born > limit * 1000.0:
			print("[online] no direct connection to %d (answered: %s, ice state %d)" % [id, link.answered, link.pc.get_connection_state()])
			if not _hosting:
				_fail("NET_NO_DIRECT")
				return
			var was_near := link.answered
			_drop(id)
			_wipe(id)
			if was_near:
				missed.emit()


## Moves everything along and tells who came and who is gone. net.gd calls it often.
func poll() -> void:
	for id in _links.keys():
		var link: Link = _links.get(id)
		if link == null or link.sure == null:
			continue
		link.pc.poll()
		if link.over:
			continue
		var open := link.sure.get_ready_state() == WebRTCDataChannel.STATE_OPEN
		if not link.up:
			if open and link.quick.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
				link.up = true
				print("[online] connected to %d" % id)
				if _hosting:
					_wipe(id)
				linked.emit(id)
		elif not open or link.pc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]:
			if link.sure.get_available_packet_count() == 0:     # what was said last is still read
				_drop(id)
				lost.emit(id, false)


## Everything that has arrived: [[from, quick, bytes], ...]
func take() -> Array:
	var got := []
	for id in _links.keys():
		var link: Link = _links.get(id)
		if link == null or not link.up:
			continue
		while link.quick.get_available_packet_count() > 0:
			got.append([id, true, link.quick.get_packet()])
		while link.sure.get_available_packet_count() > 0:
			var b := link.sure.get_packet()
			got.append([id, false, b])
	return got if Platform.arg("lag") == "" else _late(got)


## Tests: --lag=100 --loss=3 makes a slow, uneven line. What must arrive arrives in order, places may get lost.
var _held := []                            ## [when, what]
func _late(got: Array) -> Array:
	var now := Time.get_ticks_msec()
	var lag := float(Platform.arg("lag"))
	for g in got:
		if g[1] and randf() * 100.0 < float(Platform.arg("loss", "0")):
			continue
		var when := now + lag * randf_range(1.0, 1.4)
		if not g[1]:                       # a lost one is sent again, and holds up those behind it
			when += lag * 2.0 if randf() * 100.0 < float(Platform.arg("loss", "0")) else 0.0
			for h in _held:
				if h[1][0] == g[0] and not h[1][1]:
					when = maxf(when, h[0])
		_held.append([when, g])
	var due := _held.filter(func(h): return h[0] <= now)
	_held = _held.filter(func(h): return h[0] > now)
	return due.map(func(h): return h[1])


func put(id: int, bytes: PackedByteArray, quick: bool) -> void:
	var link: Link = _links.get(id)
	if link == null or not link.up:
		return
	var channel := link.quick if quick else link.sure
	if channel.get_ready_state() != WebRTCDataChannel.STATE_OPEN or quick and channel.get_buffered_amount() > Config.QUICK_WAITING:
		return                                 # a place that has to wait would only arrive too late
	channel.put_packet(bytes)


## Ends the connection to one device, politely.
func drop(id: int, why := BYE) -> void:
	_drop(id, why)


func _drop(id: int, why := BYE) -> void:
	var link: Link = _links.get(id)
	if link == null:
		return
	_links.erase(id)
	link.over = true
	if link.up and link.sure.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		link.sure.put_packet(PackedByteArray([why]))
		_old.append([link, Time.get_ticks_msec() + 1000])
	else:
		link.pc.close()


## Leaves the room, or closes it.
func close() -> void:
	_session += 1
	if code != "":
		if _hosting:
			_http(HTTPClient.METHOD_DELETE, "rooms/" + code)
		elif _me and not (_links.has(HOST) and _links[HOST].up):
			_wipe(_me)
	for id in _links.keys():
		_drop(id)
	_held.clear()
	_hosting = false
	_me = 0
	code = ""


func _fail(reason: String) -> void:
	print("[online] stopped: %s (here %s, there %s)" % [reason, net.kind, their_kind])
	close()
	failed.emit(reason)


## The game is being closed: the last thing that is said.
func _exit_tree() -> void:
	var was := code if _hosting else ""
	_hosting = false
	_session += 1
	code = ""
	for id in _links.keys():
		_drop(id)
	if was:
		Https.last(_base()[0], "/rooms/%s.json%s" % [was, _base()[1]])
	elif not _old.is_empty():
		OS.delay_msec(120)
	for o in _old:
		o[0].pc.close()


# --- Firebase --------------------------------------------------------------------

func _put_text(id: int, field: String, details: Dictionary) -> void:
	var session := _session
	for attempt in 3:
		var res := await _http(HTTPClient.METHOD_PUT, "rooms/%s/peers/%d/%s" % [code, id, field], JSON.stringify(details))
		if res.ok or session != _session:
			return
		await _wait(0.5)
		if session != _session:
			return


## The address, and what has to follow every path (only the emulator of the tests needs that).
func _base() -> Array:
	var b := Platform.arg("db", Config.FIREBASE_DB_URL)
	return [b.get_slice("?", 0), "?" + b.get_slice("?", 1) if "?" in b else ""]


func _http(method: int, path: String, body = null) -> Https.Reply:
	var b := _base()
	var reply := await Https.ask(self, method, b[0], "/%s.json%s" % [path, b[1]], "" if body == null else JSON.stringify(body))
	if not reply.ok or not _seen:
		print("[online] database: %s" % ("answer %d" % reply.status if reply.status else "no answer"))
		for line in reply.trace:
			print("[online]   " + line)
	_seen = reply.ok
	return reply


## No name lookup means no internet. A lookup but no answer means something on the way blocks it.
func _why(reply: Https.Reply) -> String:
	return "NET_NO_SERVER" if reply.looked_up else "NET_NO_INTERNET"


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
