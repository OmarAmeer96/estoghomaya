extends Node
## Plays by itself, for the automatic tests (--bot=what). Never there in a normal start.
## The tests read what it prints: lines beginning with "BOT".
##   lobby      only sits in the room; the host starts when --players=N are there
##   play       hides or hunts like somebody in a hurry

var main: Node
var _t := 0.0
var _clock := 0.0
var _said := {}
var _goal := Vector3.ZERO
var _new_goal := 0.0
var _stuck := 0.0
var _was := Vector3.ZERO
var _r := RandomNumberGenerator.new()
var _rounds := 0
var _done_in := -1.0
var _seen := {}


func _ready() -> void:
	_r.seed = hash(Settings.player_name) + int(Platform.arg("seed", "1"))
	Room.event.connect(_on_event)
	Room.ended.connect(func(why, more):
		if Platform.arg("retry") != "" and why in ["NET_NO_ROOM", "NET_HOST_SILENT", "NET_NO_INTERNET", "NET_NO_SERVER"]:      # the other machine is not that far yet
			await get_tree().create_timer(5.0).timeout
			main._connecting()
			Net.join_online(Platform.arg("join"))
			return
		say("ended %s %s" % [why, more]))
	Room.to_lobby.connect(func(why): say("lobby " + why))
	Net.joined.connect(func(): say("joined"))
	Net.rooms_changed.connect(func(): say("sees %s" % JSON.stringify(Net.rooms.keys())))


func say(what: String) -> void:
	print("BOT %s %.1f %s" % [Settings.player_name, Time.get_ticks_msec() / 1000.0, what])


func once(key: String, what := "") -> void:
	if not _said.has(key):
		_said[key] = true
		say(what if what else key)


func _on_event(e: Dictionary) -> void:
	if e.what in ["sync", "energy"]:
		return
	_seen[e.what] = _seen.get(e.what, 0) + 1
	say("event " + JSON.stringify(e.duplicate()))
	if e.what == "over":
		_rounds += 1
		say("round %d done, winner %s" % [_rounds, e.winner])


## --shot=FILE after --frames=N pictures of the screen once it is ready, then the end.
var _pictures := 0
func _picture() -> void:
	if main.screen == "loading":
		return
	_pictures += 1
	if _pictures == int(Platform.arg("frames", "12")):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(Platform.arg("shot"))
		say("picture saved, %d triangles, %d draw calls" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		OS.kill(OS.get_process_id())


func _process(delta: float) -> void:
	if Platform.arg("shot") != "":
		_picture()
	_t += delta
	_clock += delta
	if Net.code:
		once("code", "code %s at %s" % [Net.code, ",".join(Net.addresses())])
	if _clock > 1.0:
		_clock = 0.0
		_each_second()
	if Platform.arg("bot") == "play" and main.game and main.game.me:
		_play(delta)
	if _done_in > 0.0:
		_done_in -= delta
		if _done_in <= 0.0:
			say("bye")
			if Platform.arg("kill") != "":
				OS.kill(OS.get_process_id())
			get_tree().quit()
	elif Platform.arg("for") != "" and _t > float(Platform.arg("for")):
		_finish()


func _finish() -> void:
	if _done_in <= 0.0:
		_done_in = float(Platform.arg("linger", "1"))
		if main.game and main.game.me:
			var where := {}
			for id in main.game.players:
				var p: Player = main.game.players[id]
				where[id] = [snapped(p.global_position.x, 0.01), snapped(p.global_position.y, 0.01), snapped(p.global_position.z, 0.01), p.kind, p.locked, p.visible]
			say("places " + JSON.stringify(where))
		say("points " + JSON.stringify(Room.members))
		if Net.far:
			for id in Room.members:
				if id != Net.my_id() and Net.delay_to(id) > 0.0:
					say("delay to %s %d ms" % [Room.members[id].name, Net.delay_to(id)])


## --tell: where every button is, in pixels of the screen, for tests that press them like a person.
var _told := ""
func _tell() -> void:
	var out := {}
	var k := get_tree().root.get_screen_transform()
	for b: BaseButton in get_tree().root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled:
			var name_ := tr(str(b.get("text"))) if b.get("text") else str(b.name)
			var at: Vector2 = k * b.get_global_rect().get_center()
			out[name_] = [int(at.x), int(at.y)]
	var line := JSON.stringify({"screen": main.screen, "buttons": out})
	if line != _told:
		_told = line
		say("tell " + line)


func _each_second() -> void:
	if Platform.arg("tell") != "":
		_tell()
	if Room.is_host() and Room.can_start() and Platform.arg("then_map") != "" and Room.members.size() >= int(Platform.arg("players", "2")) and _rounds == 0 and Room.map != Platform.arg("then_map"):
		say("changes to " + Platform.arg("then_map"))
		Room.set_map(Platform.arg("then_map"))
		return
	if Room.is_host() and Room.can_start() and Room.members.size() >= int(Platform.arg("players", "2")) and _rounds < int(Platform.arg("rounds", "1")) and _t > float(Platform.arg("start_after", "0")):
		say("starts with %d" % Room.members.size())
		Room.start()
	if _rounds >= int(Platform.arg("rounds", "1")) and main.screen == "result":
		_finish()
	if main.game and main.game.me and main.game.stage in [Match.HIDE, Match.HUNT]:
		var g: Match = main.game
		once("role%d" % _rounds, "role %s seed %d first %s on %s" % ["hunter" if g.me.hunter else "hider", g.world.seed_, str(g.world.things[0].position.snapped(Vector3.ONE * 0.01)), Place.now])


## Quick and simple, but by the same buttons as anybody: it only fills in the wish and presses.
func _play(delta: float) -> void:
	var g: Match = main.game
	var w := g.me.wish
	w.move = Vector2.ZERO
	w.fire = false
	w.jump = false
	if not g.me.active or g.stage not in [Match.HIDE, Match.HUNT]:
		return
	var at := g.me.global_position
	_new_goal -= delta
	if _new_goal <= 0.0:
		_new_goal = _r.randf_range(2.0, 5.0)
		var all: Array = g.world.shop.views()
		_goal = Vector3(_r.randf_range(-15, 8), 0, _r.randf_range(-9, 12)) if Place.now == "shop" else all[_r.randi() % all.size()]
	if not g.me.hunter:
		if g.stage == Match.HIDE and g.left > 8.0:
			_walk(_goal, delta)
			w.pitch = -0.35
			if not g.pointing.is_empty() and _r.randf() < delta * 0.7:
				g.become()
		elif not g.me.locked:
			if _r.randf() < delta * 2.0:
				g.toggle_lock()
				if g.me.locked:
					say("locked as %s at %s" % [g.me.kind, str(at.snapped(Vector3.ONE * 0.01))])
			elif _r.randf() < 0.5:
				_walk(_goal, delta)
		elif g.whistles > 0 and g.stage == Match.HUNT and _r.randf() < delta * 0.1:
			g.whistle()
		return
	# hunters know where everybody is; this tests the rules, not the eyes
	var best: Player = null
	for p: Player in g.players.values():
		if not p.hunter and p.visible and (best == null or p.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = p
	if best == null:
		return
	var target := best.global_position + Vector3.UP * best.height() * 0.5
	var eye := g.me.eyes()
	var to := (target - eye).normalized()
	w.yaw = atan2(-to.x, -to.z)
	w.pitch = asin(clampf(to.y, -1, 1))
	var hit := g.camera.looking_at(Config.DART_RANGE, Layers.SOLID)
	if Platform.arg("why") != "" and int(_t) % 15 == 0 and int(_t - delta) % 15 != 0:
		say("hunts %s at %s from %s, sees %s at %s, energy %d, down %s" % [best.kind, best.global_position, at, hit.get("collider"), hit.get("position"), g.energy, g.down])
	if hit and hit.collider.has_meta("player") and _t > float(Platform.arg("mercy", "0")):
		w.fire = true
	else:
		_walk(best.global_position if _stuck < 1.5 else _goal, delta, false)


func _walk(to: Vector3, delta: float, look := true) -> void:
	var g: Match = main.game
	var at := g.me.global_position
	var way := Vector2(to.x - at.x, to.z - at.z)
	if look and way.length() > 0.5:
		g.me.wish.yaw = lerp_angle(g.me.wish.yaw, atan2(-way.x, -way.y), minf(1.0, delta * 5.0))
	if way.length() > 1.5:
		g.me.wish.move = way.normalized().rotated(g.me.wish.yaw)
	_stuck = _stuck + delta if at.distance_to(_was) < delta * 2.0 else maxf(0.0, _stuck - delta * 0.5)
	_was = at
	if _stuck > 0.4:
		g.me.wish.jump = fmod(_t, 0.6) < 0.3
