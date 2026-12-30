extends Node
## All network setup: the host's address and its 6-digit code, finding rooms, connecting, sending and noticing silence.
## Two kinds of rooms: on the same Wi-Fi, where everything stays inside the local network, and online ones for friends on
## other networks (online.gd). Players talk only to the host in both.
## A message is an array: a kind (see room.gd) and what belongs to it. Places travel by themselves, unreliably but quickly.

signal joined()                            ## this device reached the host
signal closed(reason: String)              ## the room is gone or could not be reached; reason is a text key
signal player_left(id: int)                ## host only
signal message(from: int, m: Array)
signal places(from: int, bytes: PackedByteArray)
signal rooms_changed()
signal opened()                            ## an online room is ready
signal step(n: int)                        ## joining online: see online.gd
signal missed()                            ## host: a friend could not connect directly

enum State { OFF, HOSTING, JOINING, JOINED, OPENING }

const HOST := 1
const QUESTION := "ESTOGHOMAYA?"
const ANSWER := "ESTOGHOMAYA!"
const MIX := 40503
const PLUS := 12345
## Adapters that lead nowhere useful: VPNs, virtual machines, mobile data.
const NOT_REAL := ["vethernet", "virtual", "vmware", "vbox", "hyper-v", "wsl", "docker", "br-", "veth", "tun", "tap", "ppp", "vpn", "zerotier", "tailscale", "wireguard", "hamachi", "radmin", "npcap", "loopback", "bluetooth", "rmnet", "ccmni", "pdp", "dummy", "ipsec", "nordlynx"]
const HOTSPOT := ["swlan", "ap0", "ap1", "softap", "wlan1", "wlan2"]
const WIFI := ["wlan", "wi-fi", "wifi", "wireless", "wl"]
const CABLE := ["eth", "en", "lan"]

var state := State.OFF
var code := ""
var rooms := {}                            ## address -> {name, players, version, playing, seen}
var answer := {}                           ## what the host tells those who look for rooms; room.gd keeps it true
var online := Online.new()
var far := false                           ## this room is an online one
var patient := false                       ## somebody is loading: silence means nothing

var _peer: ENetMultiplayerPeer
var _heard := {}                           ## id -> ms
var _beat := 0.0
var _ear := PacketPeerUDP.new()            ## host: hears the question. Others: ask and hear the answers
var _finding := false
var _ask_in := 0.0
var _asked := 0
var _gone := false                         ## the host closed the room
var _try: Array = []                       ## addresses still to try
var _try_until := 0
var _delays := {}                          ## online: id -> ms there and back


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	online.name = "online"
	add_child(online)
	online.opened.connect(func(c: String):
		state = State.HOSTING
		code = c
		opened.emit())
	online.failed.connect(func(reason: String):
		leave()
		closed.emit(reason))
	online.linked.connect(_on_linked)
	online.lost.connect(_on_lost)
	online.step.connect(func(n: int): step.emit(n))
	online.missed.connect(func(): missed.emit())



func version() -> String:
	return Platform.arg("version", str(ProjectSettings.get_setting("application/config/version")))


func is_host() -> bool:
	return state == State.HOSTING


func my_id() -> int:
	if far:
		return HOST if state == State.HOSTING else online.my_id()
	return _peer.get_unique_id() if _peer and state != State.OFF else HOST


func now() -> int:
	return Time.get_ticks_msec()


# --- Addresses and codes ---------------------------------------------------------

static func is_private(ip: String) -> bool:
	var p := ip.split(".")
	if p.size() != 4:
		return false
	return p[0] == "10" or (p[0] == "192" and p[1] == "168") or (p[0] == "172" and int(p[1]) >= 16 and int(p[1]) <= 31)


## The useful addresses of a device, best first. adapters: as IP.get_local_interfaces() gives them.
static func rank(adapters: Array) -> Array:
	var found := []
	for a: Dictionary in adapters:
		var name := (str(a.get("friendly", "")) + " " + str(a.get("name", ""))).to_lower()
		var plain := str(a.get("name", "")).to_lower()
		if NOT_REAL.any(func(w): return name.contains(w)):
			continue
		var worth := 4
		if HOTSPOT.any(func(w): return plain.begins_with(w)):
			worth = 0                      # this phone shares its own Wi-Fi: friends are on that
		elif WIFI.any(func(w): return name.contains(w)):
			worth = 1
		elif CABLE.any(func(w): return name.contains(w)):
			worth = 2
		for ip in a.addresses:
			if is_private(str(ip)):
				# a computer sharing its Wi-Fi has this address; it is the second choice
				found.append([worth + (1 if str(ip).begins_with("192.168.137.") else 0), found.size(), str(ip)])
	found.sort()
	return found.map(func(f): return f[2])


func addresses() -> Array:
	if Platform.arg("address") != "":
		return Array(Platform.arg("address").split(","))
	return rank(IP.get_local_interfaces())


static func code_for(ip: String) -> String:
	var p := ip.split(".")
	var five := "%05d" % (((int(p[2]) * 256 + int(p[3])) * MIX + PLUS) % 65536)
	return five + str(_check(five))


static func _check(five: String) -> int:
	var sum := 0
	for c in five:
		sum += int(c)
	return sum % 10


## A typed code as six plain digits, or "" if it isn't one.
static func digits(text: String) -> String:
	var t := ""
	for c in text:                         # Arabic digits are fine too
		var i := "٠١٢٣٤٥٦٧٨٩".find(c)
		t += str(i) if i >= 0 else c
	t = t.strip_edges().replace(" ", "")
	return "" if t.length() != 6 or not t.is_valid_int() or t[0] in ["-", "+"] else t


## The last two numbers of the host's address, or nothing if the code cannot be right.
## Codes of online rooms never pass this test, so the two kinds can be told apart (online.gd, new_code).
static func read_code(text: String) -> Array:
	var t := digits(text)
	if t == "" or _check(t.left(5)) != int(t[5]) or int(t.left(5)) > 65535:
		return []
	var n := posmod((int(t.left(5)) - PLUS) * _undo(), 65536)
	return [n / 256, n % 256]


## The number that undoes the mixing.
static func _undo() -> int:
	var x := 1
	for i in 5:                            # each step doubles the number of right digits
		x = posmod(x * (2 - MIX * x), 65536)
	return x


static func to_try(third_fourth: Array, own: Array) -> Array:
	var out := []
	for ip: String in own:
		var p := ip.split(".")
		var a := "%s.%s.%d.%d" % [p[0], p[1], third_fourth[0], third_fourth[1]]
		if a not in out:
			out.append(a)
	return out


# --- Hosting and joining ---------------------------------------------------------

func host() -> String:
	leave()
	var mine := addresses()
	if mine.is_empty():
		return "NET_NO_WIFI"
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_server(int(Platform.arg("port", str(Config.PORT_GAME))), Config.MAX_PLAYERS + 4, 4) != OK:
		_peer = null
		return "NET_PORT_TAKEN"
	_connect_peer()
	state = State.HOSTING
	code = code_for(mine[0])
	stop_finding()
	if _ear.bind(Config.PORT_FIND, "0.0.0.0") != OK:
		push_warning("cannot answer who looks for rooms; the code still works")
	Platform.stay_awake(true)
	print("[net] hosting at %s, code %s" % [mine[0], code])
	return ""


## Tells whether the code can be right; joined or closed follows.
func join_code(text: String) -> bool:
	var n := read_code(text)
	if n.is_empty():
		return false
	var list := to_try(n, addresses())
	leave()
	if list.is_empty():
		closed.emit.call_deferred("NET_NO_WIFI")
		return true
	_begin(list)
	return true


## An online room; opened or closed follows.
func host_online() -> void:
	leave()
	stop_finding()
	far = true
	state = State.OPENING
	Platform.stay_awake(true)
	online.host()


## joined or closed follows.
func join_online(text: String) -> void:
	leave()
	stop_finding()
	far = true
	state = State.JOINING
	Platform.stay_awake(true)
	online.join(digits(text))


func join(address: String) -> void:
	leave()
	_begin([address])


func _begin(list: Array) -> void:
	state = State.JOINING
	_try = list
	Platform.stay_awake(true)
	_next_try()


func _next_try() -> void:
	if _peer:
		_peer.close()
		_peer = null
	if _try.is_empty():
		leave()
		closed.emit("NET_NOT_REACHED")
		return
	var a: String = _try.pop_front()
	print("[net] trying ", a)
	_peer = ENetMultiplayerPeer.new()
	_try_until = now() + int(maxf(Config.JOIN_TIMEOUT_SECONDS / (_try.size() + 1), 2.5) * 1000.0)
	if _peer.create_client(a, int(Platform.arg("port", str(Config.PORT_GAME))), 4) != OK:
		_next_try()
		return
	_connect_peer()


func _connect_peer() -> void:
	_peer.peer_connected.connect(_on_connected)
	_peer.peer_disconnected.connect(_on_disconnected)


func leave() -> void:
	if far:
		online.close()
		far = false
		_delays.clear()
	if _peer:
		_peer.peer_connected.disconnect(_on_connected)
		_peer.peer_disconnected.disconnect(_on_disconnected)
		if state == State.HOSTING:
			_peer.refuse_new_connections = true
			_peer.host.flush()
		_peer.close()
		_peer = null
	if state == State.HOSTING:
		_ear.close()
	if state != State.OFF:
		Platform.stay_awake(false)
	state = State.OFF
	code = ""
	patient = false
	_gone = false
	_heard.clear()
	_try.clear()


func drop(id: int) -> void:
	if far:
		if _heard.erase(id):
			online.drop(id)
		return
	if _peer and _heard.has(id):
		_peer.disconnect_peer(id)
		_heard.erase(id)


func _on_connected(id: int) -> void:
	_heard[id] = now()
	var link := _peer.get_peer(id)
	if link:
		link.set_timeout(64, 20000 * _calm(), 30000 * _calm())      # silence is judged here, not there: loading may take a while
	if state == State.JOINING:
		state = State.JOINED
		joined.emit()


func _on_disconnected(id: int) -> void:
	if state == State.HOSTING:
		if _heard.erase(id):
			player_left.emit(id)
	elif state == State.JOINED:
		_gone = true                       # the peer is still busy telling us: closed after this


func _on_linked(id: int) -> void:
	_heard[id] = now()
	if state == State.JOINING:
		state = State.JOINED
		joined.emit()


func _on_lost(id: int, said: bool) -> void:
	if state == State.HOSTING:
		if _heard.erase(id):
			player_left.emit(id)
	elif state in [State.JOINED, State.JOINING]:
		leave()
		closed.emit("NET_HOST_LEFT" if said else "NET_ONLINE_LOST")


# --- Messages --------------------------------------------------------------------

func send(to: int, m: Array) -> void:
	_put(to, var_to_bytes(m), MultiplayerPeer.TRANSFER_MODE_RELIABLE, 2)


## To everybody who got as far as the room. except: one who knows already.
func send_all(m: Array, except := 0) -> void:
	var b := var_to_bytes(m)
	for id in _heard:
		if id != except and Room.members.has(id):
			_put(id, b, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 2)


func send_places(to: int, bytes: PackedByteArray) -> void:
	_put(to, bytes, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE, 3)


func _put(to: int, bytes: PackedByteArray, mode: int, channel: int) -> void:
	if far:
		if _heard.has(to):
			online.put(to, bytes, mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE)
		return
	if _peer == null or not _heard.has(to):
		return
	var link := _peer.get_peer(to)
	if link == null or link.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return                         # just gone: the news is on its way
	_peer.set_target_peer(to)
	_peer.transfer_mode = mode
	_peer.transfer_channel = channel
	_peer.put_packet(bytes)


## Milliseconds there and back.
func delay_to(id: int) -> float:
	if far:
		return _delays.get(id, 0.0)
	var link := _peer.get_peer(id) if _peer and _heard.has(id) else null
	return link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) if link else 0.0


func _physics_process(_delta: float) -> void:
	_poll()


func _process(delta: float) -> void:
	_poll()
	_find(delta)
	if state == State.OFF:
		return
	if far and state in [State.JOINING, State.OPENING]:
		return
	if state == State.JOINING and now() > _try_until:
		_next_try()
		return
	_beat += delta
	if _beat < 1.0 or state == State.JOINING:
		return
	_beat = 0.0
	for id in _heard.keys():
		send(id, [0, now()] if far else [0])
		var limit := Config.SILENCE_TIMEOUT_SECONDS if not patient else Config.LOAD_WAIT_SECONDS + 5.0
		if far and not patient:
			limit = Config.SILENCE_ONLINE_SECONDS if Room.playing else Config.SILENCE_LOBBY_ONLINE_SECONDS
		limit *= _calm()
		if now() - _heard.get(id, now()) > limit * 1000.0:
			print("[net] %d is silent" % id)
			if state == State.HOSTING:
				_heard.erase(id)
				if far:
					online.drop(id, Online.TOO_QUIET)
				else:
					_peer.disconnect_peer(id, true)
				player_left.emit(id)
			else:
				var reason := "NET_ONLINE_LOST" if far else "NET_LOST"
				leave()
				closed.emit(reason)
				return


func _poll() -> void:
	if far:
		_poll_online()
		return
	if _peer == null:
		return
	_peer.poll()
	if _peer == null:
		return
	if _gone and _peer.get_available_packet_count() == 0:
		leave()
		closed.emit("NET_HOST_LEFT")
		return
	if state == State.JOINING and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_next_try()
		return
	while _peer and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var channel := _peer.get_packet_channel()
		var b := _peer.get_packet()
		if not _heard.has(from):
			continue
		_heard[from] = now()
		if channel == 3:
			places.emit(from, b)
			continue
		var m = bytes_to_var(b)
		if m is Array and not m.is_empty() and m[0] is int and m[0] != 0:
			message.emit(from, m)


func _poll_online() -> void:
	online.poll()
	if not far:
		return
	for got in online.take():
		var from: int = got[0]
		if not _heard.has(from):           # refused, or gone with an earlier message
			continue
		_heard[from] = now()
		var b: PackedByteArray = got[2]
		if got[1]:
			places.emit(from, b)
			continue
		if b.size() == 1:
			online.drop(from)
			_on_lost(from, b[0] == Online.BYE)
		else:
			var m = bytes_to_var(b)
			if not m is Array or m.is_empty() or not m[0] is int:
				continue
			if m[0] != 0:
				message.emit(from, m)
			elif m.size() == 2:            # "still here", with the sender's time: it goes back
				send(from, [0, m[1], 0])
			elif m.size() == 3 and m[1] is int:
				_delays[from] = float(now() - m[1])
		if not far:
			return


# --- What the way to the others allows -------------------------------------------

func smooth_most() -> float:
	return Config.SMOOTH_MOST_ONLINE if far else Config.SMOOTH_MOST


func shot_rewind() -> float:
	return Config.SHOT_REWIND_ONLINE_SECONDS if far else Config.SHOT_REWIND_SECONDS


## Units between what the host has heard and where somebody says they are.
func step_forgives() -> float:
	return Config.STEP_FORGIVES_ONLINE if far else 0.0


# --- Finding rooms ---------------------------------------------------------------

func start_finding() -> void:
	if _finding or state == State.HOSTING:
		return
	rooms.clear()
	_finding = true
	_asked = 0
	_ask_in = 0.0
	_ear.close()
	_ear.set_broadcast_enabled(true)
	_ear.bind(0, "0.0.0.0")
	if Platform.is_android:
		Platform.stay_awake(true)


func stop_finding() -> void:
	if not _finding:
		return
	_finding = false
	_ear.close()
	if state == State.OFF:
		Platform.stay_awake(false)


func _find(delta: float) -> void:
	if state == State.HOSTING:
		while _ear.is_bound() and _ear.get_available_packet_count() > 0:
			var q := _ear.get_packet().get_string_from_utf8()
			if q == QUESTION and Platform.arg("hidden") == "":
				_ear.set_dest_address(_ear.get_packet_ip(), _ear.get_packet_port())
				_ear.put_packet((ANSWER + JSON.stringify(answer)).to_utf8_buffer())
		return
	if not _finding:
		return
	while _ear.get_available_packet_count() > 0:
		var a := _ear.get_packet().get_string_from_utf8()
		var ip := _ear.get_packet_ip()
		if not a.begins_with(ANSWER) or a.length() > 600:
			continue
		var said = JSON.parse_string(a.substr(ANSWER.length()))
		if said is Dictionary:
			rooms[ip] = {"name": str(said.get("name", "")).left(16), "players": int(said.get("players", 1)), "version": str(said.get("version", "")).left(12), "playing": bool(said.get("playing", false)), "seen": now()}
			rooms_changed.emit()
	for ip in rooms.keys():
		if now() - rooms[ip].seen > Config.FIND_FORGET_SECONDS * 1000.0:
			rooms.erase(ip)
			rooms_changed.emit()
	_ask_in -= delta
	if _ask_in > 0.0:
		return
	_ask_in = Config.FIND_EVERY_SECONDS
	_asked += 1
	if Platform.arg("no_broadcast") == "":
		_ask("255.255.255.255")
	for ip: String in addresses():
		var net := ip.substr(0, ip.rfind(".") + 1)
		if Platform.arg("no_broadcast") == "":
			_ask(net + "255")
		# Some Wi-Fi swallows broadcasts: ask the neighbours one by one, but seldom
		if _asked in [2, 8] or _asked % 30 == 0:
			for i in range(1, 255):
				_ask(net + str(i))
	for ip in rooms:
		_ask(ip)
	if Platform.arg("find") != "":
		_ask(Platform.arg("find"))


func _ask(ip: String) -> void:
	_ear.set_dest_address(ip, Config.PORT_FIND)
	_ear.put_packet(QUESTION.to_utf8_buffer())


## Tests on machines that draw one picture in seconds: --patient waits longer for a silent device.
func _calm() -> int:
	return 20 if Platform.arg("patient") != "" else 1
