extends Node
## The room: who is here, their colours and points, the host's choices, and the messages of a round.
## The host owns all of it; everybody else has a copy.

signal roster_changed()
signal round_begins(data: Dictionary)      ## build it, then call ready_to_play()
signal go()                                ## everybody is ready
signal event(e: Dictionary)                ## something the referee decided
signal shot_seen(s: Dictionary)            ## a dart of somebody else
signal lock_answer(ok: bool, why: String)
signal to_lobby(why: String)               ## the round is over or cancelled
signal ended(reason: String, more: String) ## no room any more

enum { HELLO = 1, ME, READY, SHOT, LOCK, BECOME, WHISTLE, LOADED, WELCOME = 20, REFUSED, ROSTER, ROUND, GO, EVENT, SHOWN, LOCKED, LOBBY }

var members := {}                          ## id -> {name, color, points, map: the one this device has loaded}
var map := "shop"                          ## the one the host chose
var minutes := Config.HUNT_MINUTES_DEFAULT
var watch_only := false
var playing := false                       ## a round is on
var in_round := false                      ## and this device is part of it
var game: Match                            ## the round, while there is one
var _been := []                            ## who was a starting hunter already
var _waiting := {}                         ## who still has to get ready
var _wait_until := 0
var _random := RandomNumberGenerator.new()
var _map_since := 0                        ## ms: since when everybody has been loading


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_random.randomize()
	if Platform.arg("seed") != "":
		_random.seed = int(Platform.arg("seed"))
	Net.joined.connect(func(): Net.send(Net.HOST, [HELLO, Net.version(), Config.PROTOCOL_VERSION, my_name(), Settings.color]))
	Net.closed.connect(func(reason: String): _over(reason))
	Net.opened.connect(_furnish)
	Net.player_left.connect(_on_left)
	Net.message.connect(_on_message)
	Net.places.connect(func(from: int, b: PackedByteArray):
		if game and in_round:
			game.on_places(from, b))
	Settings.changed.connect(func(key: String):
		if key in ["player_name", "color"] and Net.state != Net.State.OFF and not members.is_empty():
			set_me(my_name(), Settings.color))


func my_name() -> String:
	return clean(Settings.player_name) if clean(Settings.player_name) else tr("PLAYER")


static func clean(name: String) -> String:
	return name.replace("\n", " ").replace("\t", " ").strip_edges().left(12)


func is_host() -> bool:
	return Net.is_host()


func open() -> String:
	var why := Net.host()
	if why == "":
		_furnish()
	return why


## roster_changed or ended follows.
func open_online() -> void:
	_reset()
	Net.host_online()


func _furnish() -> void:
	_reset()
	map = Settings.map
	_map_since = Net.now()
	minutes = _usual_minutes()
	watch_only = Settings.watch_only
	members[Net.HOST] = {"name": my_name(), "color": Settings.color, "points": 0, "here": true, "map": Place.now}
	_changed()


func _reset() -> void:
	members.clear()
	_been.clear()
	_waiting.clear()
	playing = false
	in_round = false
	Net.patient = false


func leave() -> void:
	Net.leave()
	_reset()


func _over(reason: String, more := "") -> void:
	Net.leave()
	_reset()
	ended.emit(reason, more)


func set_me(name: String, color: int) -> void:
	if is_host():
		_dress(Net.HOST, name, color)
	else:
		Net.send(Net.HOST, [ME, name, color])


func _usual_minutes() -> int:
	var m: int = Settings.minutes_flat if map == "flat" else Settings.minutes
	return m if m in Place.rule("minutes", map) else int(Place.rule("minutes_default", map))


## Host: another place for the next rounds. Everybody loads it now, in the room.
func set_map(new_map: String) -> void:
	if not is_host() or playing or new_map == map or not Place.known(new_map):
		return
	map = new_map
	Settings.set_value("map", map)
	minutes = _usual_minutes()
	_map_since = Net.now()
	_changed()


## This device has the map ready.
func map_loaded(name_: String) -> void:
	if is_host():
		if members.has(Net.HOST) and members[Net.HOST].get("map") != name_:
			members[Net.HOST].map = name_
			_changed()
	elif Net.state == Net.State.JOINED:
		Net.send(Net.HOST, [LOADED, name_])


func has_map(id: int) -> bool:
	return members.has(id) and members[id].get("map", "") == map


func all_have_map() -> bool:
	return members.keys().all(has_map)


func set_rules(new_minutes: int, new_watch: bool) -> void:
	minutes = new_minutes
	watch_only = new_watch
	Settings.set_value("minutes_flat" if map == "flat" else "minutes", minutes)
	Settings.set_value("watch_only", watch_only)
	_changed()


func _dress(id: int, name: String, color: int) -> void:
	var m: Dictionary = members[id]
	name = clean(name) if clean(name) else "%s %d" % [tr("PLAYER"), members.size()]
	var plain := name
	var n := 2
	while members.keys().any(func(o): return o != id and members[o].name == name):
		name = "%s %d" % [plain.left(10), n]
		n += 1
	m.name = name
	color = clampi(color, 0, Config.PLAYER_COLORS.size() - 1)
	var taken := members.keys().filter(func(o): return o != id).map(func(o): return members[o].color)
	if color in taken:
		for c in Config.PLAYER_COLORS.size():
			if c not in taken:
				color = c
				break
	m.color = color
	_changed()


## Host only: tells everybody how the room looks now.
func _changed() -> void:
	if not is_host():
		return
	Net.answer = {"name": members[Net.HOST].name, "players": members.size(), "version": Net.version(), "playing": playing, "map": map}
	Net.send_all([ROSTER, members, minutes, watch_only, playing, map])
	_be_patient()
	roster_changed.emit()


func _on_left(id: int) -> void:
	if not members.has(id):
		return
	members.erase(id)
	_been.erase(id)
	_waiting.erase(id)
	if game and playing:
		game.on_left(id)
	_changed()


# --- the round -------------------------------------------------------------------

func can_start() -> bool:
	return is_host() and not playing and members.size() >= Config.MIN_PLAYERS and has_map(Net.HOST) and (all_have_map() or waited_long())


## Somebody's device is too slow or stuck: the others need not wait for ever.
func waited_long() -> bool:
	return Net.now() - _map_since > Config.MAP_WAIT_SECONDS * 1000.0 * Net._calm()


## Whoever loads a map may be silent for a while.
func _be_patient() -> void:
	if not playing:
		Net.patient = not all_have_map()


func start() -> void:
	if not can_start():
		return
	var ids := members.keys()
	var hunters := Rules.pick_hunters(ids, _been, _random, map)
	if Platform.arg("hunter") != "":       # tests only: the host hunts, or does not
		hunters = [Net.HOST] if Platform.arg("hunter") == "host" else [ids[1]]
	var data := {"seed": _random.randi() % 1000000, "minutes": minutes, "watch": watch_only, "map": map, "people": {}}
	for i in ids.size():
		var m: Dictionary = members[ids[i]]
		data.people[ids[i]] = {"name": m.name, "color": m.color, "hunter": ids[i] in hunters}
	playing = true
	Net.patient = true
	_waiting.clear()
	for id in ids:
		_waiting[id] = true
	_wait_until = Net.now() + int(Config.LOAD_WAIT_SECONDS * 1000.0)
	_changed()
	Net.send_all([ROUND, data])
	in_round = true
	round_begins.emit(data)


## This device has built the round.
func ready_to_play() -> void:
	if is_host():
		_is_ready(Net.HOST)
	elif Net.state == Net.State.JOINED:
		Net.send(Net.HOST, [READY])


func _is_ready(id: int) -> void:
	_waiting.erase(id)
	if _waiting.is_empty() and Net.patient and playing:
		_go()


func _go() -> void:
	Net.patient = false
	_waiting.clear()
	Net.send_all([GO])
	go.emit()


func _process(_delta: float) -> void:
	if is_host() and playing and Net.patient and not _waiting.is_empty() and Net.now() > _wait_until:
		for id in _waiting.keys():
			if id != Net.HOST:
				Net.drop(id)
				_on_left(id)
		if playing:
			_go()


## Host: what the referee decided, for everybody or only for some.
func tell(e: Dictionary, only: Array = []) -> void:
	if only.is_empty():
		Net.send_all([EVENT, e])
	else:
		for id in only:
			if id != Net.HOST and id > 0:
				Net.send(id, [EVENT, e])
	if only.is_empty() or Net.HOST in only:
		event.emit(e)


func add_points(points: Dictionary) -> void:
	for id in points:
		if members.has(id):
			members[id].points += points[id]


func round_done() -> void:
	playing = false
	_changed()


## Host: back to the lobby, everybody.
func back_to_lobby(why := "") -> void:
	playing = false
	in_round = false
	Net.patient = false
	_changed()
	Net.send_all([LOBBY, why])
	to_lobby.emit(why)


# --- messages --------------------------------------------------------------------

func _on_message(from: int, m: Array) -> void:
	if is_host():
		_from_player(from, m)
	elif from == Net.HOST:
		_from_host(m)


func _good(m: Array, kinds: Array) -> bool:
	if m.size() != kinds.size() + 1:
		return false
	for i in kinds.size():
		if typeof(m[i + 1]) != kinds[i]:
			return false
	return true


func _from_player(from: int, m: Array) -> void:
	if m[0] == HELLO:
		if members.has(from) or m.size() < 3:
			return
		if not _good(m, [TYPE_STRING, TYPE_INT, TYPE_STRING, TYPE_INT]) or m[2] != Config.PROTOCOL_VERSION or m[1] != Net.version():
			_refuse(from, "NET_VERSION")
		elif members.size() >= Config.MAX_PLAYERS:
			_refuse(from, "NET_FULL")
		else:
			members[from] = {"name": "", "color": 0, "points": 0, "here": true, "map": ""}
			_map_since = Net.now()
			Net.send(from, [WELCOME, Net.code])
			_dress(from, m[3], m[4])
		return
	if not members.has(from):
		return
	match m[0]:
		ME:
			if _good(m, [TYPE_STRING, TYPE_INT]):
				_dress(from, m[1], m[2])
		READY:
			_is_ready(from)
		LOADED:
			if _good(m, [TYPE_STRING]) and Place.known(m[1]) and members[from].map != m[1]:
				members[from].map = m[1]
				_changed()
		SHOT:
			if game and playing and _good(m, [TYPE_DICTIONARY]):
				game.judge_shot(from, m[1])
		LOCK:
			if game and playing and _good(m, [TYPE_BOOL, TYPE_VECTOR3, TYPE_FLOAT]):
				game.judge_lock(from, m[1], m[2], m[3])
		BECOME:
			if game and playing and _good(m, [TYPE_STRING, TYPE_INT, TYPE_VECTOR3]):
				game.judge_become(from, m[1], m[2], m[3])
		WHISTLE:
			if game and playing:
				game.judge_whistle(from)


func _refuse(id: int, why: String) -> void:
	Net.send(id, [REFUSED, why, Net.version()])
	get_tree().create_timer(1.0).timeout.connect(func():
		if not members.has(id):
			Net.drop(id))


func _from_host(m: Array) -> void:
	match m[0]:
		WELCOME:
			Net.code = m[1]
		REFUSED:
			_over(m[1], m[2])
		ROSTER:
			members = m[1]
			minutes = m[2]
			watch_only = m[3]
			playing = m[4]
			map = m[5] if Place.known(m[5]) else "shop"
			_be_patient()
			roster_changed.emit()
		ROUND:
			in_round = true
			Net.patient = true
			round_begins.emit(m[1])
		GO:
			Net.patient = false
			go.emit()
		EVENT:
			if in_round:
				event.emit(m[1])
		SHOWN:
			if in_round:
				shot_seen.emit(m[1])
		LOCKED:
			lock_answer.emit(m[1], m[2])
		LOBBY:
			in_round = false
			to_lobby.emit(m[1])
