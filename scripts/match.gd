class_name Match
extends Node3D
## One round, or practice. The host runs the referee (rules.gd) and judges; everybody shows what it says.
## Knows nothing about menus. hud.gd reads it, room.gd carries its messages.

signal changed()                           ## something the hud shows
signal notice(key: String, kind: String)   ## a short message; kind: "", "good", "bad"
signal mark()                              ## a dart of ours hit somebody
signal finished()                          ## the results are ready to be shown

enum { WAIT, CARD, HIDE, HUNT, RESULT }

var world: World
var camera: CameraRig
var effects: Effects
var stage := WAIT
var left := 0.0                            ## seconds, as shown
var practice := ""                         ## "hider" or "hunter"
var my_id := 1
var me: Player
var players := {}                          ## id -> Player
var people := {}                           ## id -> {name, color, hunter}
var tracks := {}                           ## id -> Track
var rules: Rules                           ## host and practice only
var result := {}                           ## {winner, points, places}
var watching := false                      ## found, and only watches
var menu_open := false
# --- what the hud shows about me ---
var energy := Config.ENERGY
var changes := Config.BECOME_IN_HUNT
var whistles := Config.WHISTLE_EXTRA
var next_whistle := 0.0
var hits_left := 1
var back_in := 0.0
var down := false
var pointing := {}                         ## {kind, look} of the thing in the middle of the screen, when it can be become

var _reload := 0.0
var _order := []                           ## ids in a fixed order, to send places with one byte
var _latest := {}                          ## id -> newest packed place
var _send_in := 0.0
var _sync_in := 0.0
var _card_left := 0.0
var _looks := {}
var _hiders := {}                          ## id -> {at, yaw, kind, look, found}: everybody who hid, for the end
var _asked_lock := false
var _watch := 0
var _point_in := 0.0
var _sure_until := 0.0


func _is_judge() -> bool:
	return practice != "" or Room.is_host()


# --- beginning -------------------------------------------------------------------

func setup(data: Dictionary, my: int, world_: World, camera_: CameraRig, effects_: Effects, practice_ := "") -> void:
	practice = practice_
	my_id = my
	world = world_
	camera = camera_
	effects = effects_
	people = data.people
	_order = people.keys()
	_order.sort()
	world.arrange(data.seed)
	world.hideout.visible = true
	var r := RandomNumberGenerator.new()
	r.seed = int(data.seed) + 1
	var hunters := 0
	var starts := _starts(r)
	for id in _order:
		var p := Player.new()
		p.name = "player_%d" % id
		p.id = id
		p.own = id == my_id
		add_child(p)
		players[id] = p
		tracks[id] = Track.new()
		if people[id].hunter:
			p.be_robot(people[id].color)
			p.place(world.robot_place(hunters, true), 0.0)
			hunters += 1
		else:
			var s: Array = starts.pop_front()
			p.be_thing(s[0], s[1])
			p.color = people[id].color
			p.place(s[2], s[3])
			_looks[id] = s[1]
			_hiders[id] = {"found": false}
		p.active = false
		if not p.own:
			p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	me = players[my_id]
	me.wish.yaw = 0.0 if me.hunter else me.facing + PI
	me.landed.connect(_on_landed)
	me.stepped.connect(_on_step.bind(me))
	hits_left = _needs(me.kind)
	if _is_judge():
		var starting := _order.filter(func(id): return people[id].hunter)
		rules = Rules.new(_order, starting, data.minutes, data.watch)
		if Net.far:
			rules.early = Config.SHOTS_EARLY_ONLINE
		for id in _hiders:
			rules.players[id].kind = players[id].kind
	camera.follow(me)
	_see()


## Every hider begins as some medium or small thing on the floor: [kind, look, place, yaw]
func _starts(r: RandomNumberGenerator) -> Array:
	var spots := world.free_places(maxi(Config.MAX_PLAYERS, _order.size()), r)
	var kinds: Array = Kinds.names().filter(func(k): return Kinds.size_of(k) < Kinds.LARGE)
	return spots.map(func(at): return [kinds[r.randi() % kinds.size()], 0, at, r.randf() * TAU])


func _needs(kind: String) -> int:
	return int(Config.HITS_NEEDED[Kinds.size_of(kind)]) if kind else 0


func _see() -> void:
	if me.robot:
		me.robot.view(true, camera)
	world.hideout.visible = me.hunter and stage <= HIDE


## Everybody is ready.
func begin() -> void:
	stage = CARD
	_card_left = Config.ROLE_CARD_SECONDS if practice == "" else 0.0
	left = Place.rule("hide")
	changed.emit()


func begin_practice() -> void:
	if practice == "hunter":
		stage = HUNT
		rules.stage = Rules.HUNT
		rules.left = 3600.0
		left = 3600.0
		_out_of_the_box(2)
	else:
		stage = HIDE
		rules.left = 1.0e9
		left = 1.0e9
		me.active = true
	changed.emit()


## Practice for hunters: ten things that are not what they seem, locked somewhere among the others.
func hide_ten() -> void:
	var spare := Arrangement.make(randi() % 1000000)
	spare.shuffle()
	for id in _order:
		if id >= 0:
			continue
		var p: Player = players[id]
		while not spare.is_empty():
			var t: Dictionary = spare.pop_back()
			var at: Vector3 = t.place.origin + Vector3.UP * 0.01
			var yaw: float = t.place.basis.get_euler().y
			if world.is_free(t.kind, at, yaw, [p.get_rid(), p.target.get_rid()], 0.02) and world.can_be_seen(t.kind, at, yaw, [p.get_rid(), p.target.get_rid()]):
				p.be_thing(t.kind, t.look)
				p.place(at, yaw)
				p.locked = true
				rules.players[id].kind = t.kind
				break


## At the end: a found hider once more as the thing it was.
func show_again(h: Dictionary) -> void:
	var m := Shop.thing(h.kind, h.look)
	m.position = h.at
	m.rotation.y = h.yaw
	add_child(m)
	effects.puff(h.at + Vector3.UP * 0.8, 0.5)


func _begin_hide() -> void:
	stage = HIDE
	left = Place.rule("hide")
	if not me.hunter:
		me.active = true
	changed.emit()


# --- each moment -----------------------------------------------------------------

func _process(delta: float) -> void:
	if me == null:
		return
	if stage == CARD:
		_card_left -= delta
		if _card_left <= 0.0:
			_begin_hide()
	elif stage in [HIDE, HUNT]:
		left = maxf(0.0, left - delta)
		next_whistle = maxf(0.0, next_whistle - delta)
		back_in = maxf(0.0, back_in - delta)
	_reload = maxf(0.0, _reload - delta)
	_show_others()
	_animate(delta)
	if stage in [HIDE, HUNT] and not me.hunter and me.active:
		_point_in -= delta
		if _point_in <= 0.0:
			_point_in = 0.08
			_look_at_things()
	elif not pointing.is_empty():
		pointing = {}
		changed.emit()


func _physics_process(delta: float) -> void:
	if rules and stage in [HIDE, HUNT]:
		rules.tick(delta)
		_tell_events()
		_sync_in -= delta
		if _sync_in <= 0.0 and practice == "":
			_sync_in = 1.0
			var n := {}
			for p: Rules.One in rules.hiders():
				n[p.id] = p.next_whistle
			Room.tell({"what": "sync", "left": rules.left, "next": n})
	if me and me.hunter and me.active and stage == HUNT and not down and me.wish.fire and _reload <= 0.0 and energy > 0.0 and not menu_open:
		_shoot()
	_send_places(delta)


func _show_others() -> void:
	var now := float(Net.now())
	for id in players:
		var p: Player = players[id]
		if p.own or practice != "":
			continue
		var t: Track = tracks[id]
		if not t.fresh:
			continue
		t.show_at(now)
		p.position = t.position
		p.facing = t.yaw
		p.rotation.y = t.yaw
		p.velocity = t.velocity
		p.wish.yaw = t.yaw
		p.wish.pitch = t.pitch
		p.locked = t.locked
		p.set_meta("floor", t.on_ground)
		p.follow_steps(get_process_delta_time())


func _animate(_delta: float) -> void:
	for id in players:
		var p: Player = players[id]
		if p.robot == null:
			continue
		var r := p.robot
		r.pitch = p.wish.pitch
		r.speed = Vector2(p.velocity.x, p.velocity.z).length() if p.active or not p.own else 0.0
		r.on_floor = p.is_on_floor() if p.own else bool(p.get_meta("floor", true))
		r.up = p.velocity.y


func _send_places(delta: float) -> void:
	if practice != "" or me == null or stage == WAIT:
		return
	_send_in -= delta
	if _send_in > 0.0:
		return
	_send_in = maxf(_send_in + 1.0 / Config.SEND_RATE, 0.0)
	var b := Track.pack(Net.now(), me.global_position, me.facing, me.wish.pitch, me.is_on_floor() or me.locked, me.locked)
	if not Room.is_host():
		Net.send_places(Net.HOST, b)
		return
	_latest[my_id] = b
	tracks[my_id].add(b, Net.now())
	for to in _order:
		if to == my_id or not Room.members.has(to):
			continue
		var all := PackedByteArray()
		for id in _latest:
			if id != to:
				all.append(_order.find(id))
				all.append_array(_latest[id])
		Net.send_places(to, all)


func on_places(from: int, b: PackedByteArray) -> void:
	if Room.is_host():
		if tracks.has(from) and players.has(from) and tracks[from].add(b, Net.now()):
			_latest[from] = b
		return
	var step := Track.SIZE + 1
	for i in b.size() / step:
		var n := b[i * step]
		if n < _order.size() and tracks.has(_order[n]) and _order[n] != my_id:
			tracks[_order[n]].add(b.slice(i * step + 1, (i + 1) * step), Net.now())


# --- hiders ----------------------------------------------------------------------

func _look_at_things() -> void:
	var was: String = pointing.get("kind", "")
	pointing = {}
	if not me.locked and (stage == HIDE or changes > 0):
		var hit := camera.looking_at(60.0, Layers.SOLID)
		if hit and hit.position.distance_to(me.global_position + Vector3.UP * me.height() * 0.5) <= Config.BECOME_REACH + me.radius():
			var other := _thing_of(hit.collider)
			if other and other.kind != me.kind:
				pointing = {"kind": other.kind, "look": other.look}
	if was != pointing.get("kind", ""):
		changed.emit()


## A real thing, or a hider that looks like one: from here nobody can tell.
func _thing_of(collider: Object) -> Object:
	if collider is Thing:
		return collider
	if collider and collider.has_meta("player"):
		var p: Player = collider.get_meta("player")
		return p if p.kind else null
	return null


func become() -> void:
	if stage not in [HIDE, HUNT] or me.hunter or not me.active or me.locked or menu_open:
		return
	if pointing.is_empty():
		if stage == HUNT and changes <= 0:
			notice.emit("NO_CHANGES_LEFT", "bad")
		return
	become_kind(pointing.kind, pointing.look)


func become_kind(kind: String, look: int) -> void:
	if room_for(kind) == Vector3.INF:
		notice.emit("NO_ROOM_HERE", "bad")
		return
	if _is_judge():
		judge_become(my_id, kind, look, me.global_position)
	else:
		Net.send(Net.HOST, [Room.BECOME, kind, look, me.global_position])


## Near enough to where it stands, with space for the new shape.
func room_for(kind: String) -> Vector3:
	var skip: Array[RID] = [me.get_rid(), me.target.get_rid()]
	for up in [0.0, 0.25]:
		for out in [0.0, 0.35, 0.7, 1.1, 1.6]:
			for i in (1 if out == 0.0 else 10):
				var at: Vector3 = me.global_position + Vector3(cos(i * TAU / 10), 0, sin(i * TAU / 10)) * out + Vector3.UP * up
				if world.is_free(kind, at, me.facing, skip, 0.04):
					return at
	return Vector3.INF


func toggle_lock() -> void:
	if stage not in [HIDE, HUNT] or me.hunter or not me.active or menu_open:
		return
	if me.locked:
		me.locked = false
		_say_lock(false)
		changed.emit()
		return
	var why := _why_no_lock(me, me.global_position, me.facing)
	if why == "" and not me.is_on_floor():
		why = "LOCK_AIR"
	if why:
		notice.emit(why, "bad")
		Sound.play("no")
		return
	me.velocity = Vector3.ZERO
	me.locked = true
	_say_lock(true)
	Platform.vibrate(20, 0.5)
	Sound.play("lock")
	changed.emit()


func _say_lock(on: bool) -> void:
	if _is_judge():
		judge_lock(my_id, on, me.global_position, me.facing)
	else:
		_asked_lock = on
		Net.send(Net.HOST, [Room.LOCK, on, me.global_position, me.facing])


func on_lock_answer(ok: bool, why: String) -> void:
	_lock_said(ok, why)


func _lock_said(ok: bool, why: String) -> void:
	if ok or not me.locked:
		return
	me.locked = false
	notice.emit(why, "bad")
	changed.emit()


func _why_no_lock(p: Player, at: Vector3, yaw: float) -> String:
	var skip: Array[RID] = [p.get_rid(), p.target.get_rid()]
	if not world.is_free(p.kind, at, yaw, skip):
		return "LOCK_INSIDE"
	if not world.can_be_seen(p.kind, at, yaw, skip):
		return "LOCK_HIDDEN"
	return ""


func whistle() -> void:
	if stage != HUNT or me.hunter or not me.active or whistles <= 0 or menu_open:
		return
	if _is_judge():
		judge_whistle(my_id)
	else:
		Net.send(Net.HOST, [Room.WHISTLE])


# --- hunters ---------------------------------------------------------------------

func _shoot() -> void:
	_reload = 1.0 / Config.DARTS_PER_SECOND
	var from := camera.global_position
	var dir := -camera.global_basis.z
	var hit := camera.looking_at(Config.DART_RANGE, Layers.SOLID)
	var s := {"from": from, "dir": dir, "to": hit.position if hit else from + dir * Config.DART_RANGE, "normal": hit.normal if hit else Vector3.ZERO, "thing": -1, "target": 0, "sound": "", "moment": 0.0, "by": my_id}
	if hit:
		s.sound = world.sound_of(hit.collider, hit.get("shape", 0))
		if hit.collider is Thing:
			s.thing = hit.collider.number
		elif hit.collider.has_meta("player"):
			var p: Player = hit.collider.get_meta("player")
			s.target = p.id
			s.moment = tracks[p.id].shown if practice == "" else 0.0
	camera.kick = 1.0
	Platform.vibrate(12, 0.8)
	show_shot(s)
	if _is_judge():
		judge_shot(my_id, s)
	else:
		Net.send(Net.HOST, [Room.SHOT, s])


## A dart flies: ours at once, others' as the host passes them on.
func show_shot(s: Dictionary) -> void:
	var p: Player = players.get(s.by)
	var start: Vector3 = s.from
	if p and p.robot:
		p.robot.shoot()
		start = p.robot.muzzle()
	Sound.at("shoot", start)
	var soft: bool = s.thing >= 0 or s.target != 0
	effects.dart(start, s.to, s.normal, soft, func():
		if s.sound:
			Sound.at("hit_" + s.sound, s.to)
		if s.normal != Vector3.ZERO:
			effects.dust(s.to, s.normal)
		if s.thing >= 0 and s.thing < world.things.size():
			world.things[s.thing].wobble(s.from)
		elif players.has(s.target):
			players[s.target].wobble(s.from))


# --- the host judges -------------------------------------------------------------

func judge_shot(by: int, s: Dictionary) -> void:
	if rules == null or stage != HUNT or not rules.can_shoot(by) or not players.has(by):
		return
	for key in ["from", "to", "dir", "normal"]:
		if typeof(s.get(key)) != TYPE_VECTOR3 or not s[key].is_finite():
			return
	for key in ["thing", "target"]:
		if typeof(s.get(key)) != TYPE_INT:
			return
	if typeof(s.get("sound")) != TYPE_STRING or typeof(s.get("moment")) != TYPE_FLOAT:
		return
	s.by = by
	if s.target != 0 and practice == "" and not _really_hit(by, s):
		s.target = 0
		if Platform.arg("bot") != "":
			print("[match] a hit of %d did not count" % by)
	if s.target != 0 and (not rules.players.has(s.target) or rules.players[s.target].hunter or rules.players[s.target].found):
		s.target = 0
	if practice == "":
		for id in Room.members:
			if id != by and id != Net.HOST:
				Net.send(id, [Room.SHOWN, s])
		if by != my_id:
			show_shot(s)
	rules.dart(by, s.target)
	_tell_events()


## Was it there, on the shooter's screen, when they shot?
func _really_hit(by: int, s: Dictionary) -> bool:
	var target: int = s.target
	if not tracks.has(target) or not players.has(target) or players[target].kind == "":
		return false
	var now := float(Net.now())
	if by != my_id and tracks[by].nearest_to(s.from - Vector3.UP * 1.8) > 3.0:
		return false
	var feet: Vector3 = tracks[target].seen_at(s.moment, now)
	if feet == Vector3.INF:
		return false
	var b := Kinds.bounds(players[target].kind)
	var middle := feet + Vector3.UP * b.y / 2
	var dir: Vector3 = s.dir.normalized()
	var along := clampf((middle - s.from).dot(dir), 0.0, Config.DART_RANGE)
	if (s.from + dir * along).distance_to(middle) > b.length() / 2 + Config.SHOT_FORGIVES:
		return false
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(s.from, s.from + dir * along, Layers.WORLD))
	return wall.is_empty() or wall.position.distance_to(s.from) > along - b.length() / 2 - 0.6


func judge_lock(id: int, on: bool, at: Vector3, yaw: float) -> void:
	if rules == null or not players.has(id) or not at.is_finite() or players[id].kind == "":
		return
	var why := ""
	if on and id != my_id:
		if tracks[id].newest().distance_to(at) > 1.5 + Net.step_forgives():
			why = "LOCK_HIDDEN"
		else:
			why = _why_no_lock(players[id], at, yaw)
	if why == "" and not rules.lock(id, on):
		why = "LOCK_HIDDEN"
	if id == my_id:
		_lock_said(why == "", why)
	else:
		Net.send(id, [Room.LOCKED, why == "", why])


func judge_become(id: int, kind: String, look: int, at: Vector3) -> void:
	if rules == null or not players.has(id) or kind not in Kinds.ALL:
		return
	# there must be such a thing within reach of where that player is
	if practice == "":
		var feet: Vector3 = players[id].global_position if id == my_id else tracks[id].newest()
		if feet.distance_to(at) > 2.0 + Net.step_forgives():
			return
		var reach := Config.BECOME_REACH + 3.5
		var near := world.things.any(func(t): return t.kind == kind and t.global_position.distance_to(feet) < reach + Kinds.bounds(kind).length())
		near = near or players.values().any(func(p): return p.id != id and p.kind == kind and p.global_position.distance_to(feet) < reach + Kinds.bounds(kind).length())
		if not near:
			return
	_looks[id] = clampi(look, 0, int(Kinds.ALL[kind].get("looks", 1)) - 1)
	rules.become(id, kind)
	_tell_events()


func judge_whistle(id: int) -> void:
	if rules:
		rules.whistle(id)
		_tell_events()


## What the referee decided goes to those who may know it.
func _tell_events() -> void:
	while not rules.events.is_empty():
		var e: Dictionary = rules.events.pop_front()
		var only := []
		match e.what:
			"become":
				e.look = _looks.get(e.id, 0)
			"whistle_soon":
				only = [e.id]
			"whistle":
				e.next = rules.players[e.id].next_whistle
			"hit":
				only = [e.id, e.by]
			"found":
				_hiders[e.id] = _place_of(e.id, true)
			"over":
				var places := {}
				for id in _hiders:
					if players.has(id):
						places[id] = _hiders[id] if _hiders[id].found else _place_of(id, false)
				e.places = places
				if practice == "":
					Room.add_points(e.points)
		if practice != "":
			on_event(e)
		else:
			Room.tell(e, only)
			if e.what == "over":
				Room.round_done()
			elif e.what == "cancelled":
				Room.back_to_lobby("LAST_HUNTER_LEFT")
				return


func _place_of(id: int, found: bool) -> Dictionary:
	var p: Player = players[id]
	var at: Vector3 = p.global_position if id == my_id or practice != "" else tracks[id].newest()
	return {"at": at, "yaw": p.facing if id == my_id or practice != "" else tracks[id].newest_yaw(), "kind": p.kind, "look": p.look, "found": found}


func on_left(id: int) -> void:
	if rules:
		rules.leave(id)
		if Room.playing:
			Room.tell({"what": "left", "id": id})
			_tell_events()


# --- what happened ---------------------------------------------------------------

func on_event(e: Dictionary) -> void:
	var id: int = e.get("id", 0)
	var p: Player = players.get(id)
	var mine := id == my_id
	if id != 0 and p == null:
		return
	match e.what:
		"sync":
			left = e.left
			if e.next.has(my_id):
				next_whistle = e.next[my_id]
		"hunt":
			stage = HUNT
			left = rules.left if rules else Room.minutes * 60.0
			next_whistle = Config.WHISTLE_EVERY
			var i := 0
			for o in _order:
				if players.has(o) and players[o].hunter:
					if o == my_id:
						_out_of_the_box(i)
					i += 1
			effects.box_opens(world)
			Sound.at("box", world.robot_place(2, false))
			notice.emit("ROBOTS_ARE_OUT" if not me.hunter else "GO_FIND_THEM", "")
		"become":
			var at := p.global_position
			if mine:
				var free := room_for(e.kind)
				at = at if free == Vector3.INF else free
			p.be_thing(e.kind, e.look)
			if mine:
				p.place(at, p.facing)
				changes = e.changes
				hits_left = e.hits_left
				camera.changed_size()
				Platform.vibrate(15, 0.5)
			effects.puff(p.global_position + Vector3.UP * p.height() / 2, 0.5)
			Sound.at("become", p.global_position)
		"whistle_soon":
			notice.emit("WHISTLE_SOON", "")
			Sound.play("tick")
		"whistle":
			Sound.at("whistle", p.global_position + Vector3.UP, id, Place.rule("whistle_reach"))
			if mine:
				next_whistle = e.get("next", Config.WHISTLE_EVERY)
				if e.own:
					whistles = e.whistles
					notice.emit("WHISTLE_POINT", "good")
		"hit":
			if mine:
				hits_left = e.hits_left
				Platform.vibrate(180, 1.0)
				notice.emit("YOU_WERE_HIT", "bad")
			if e.by == my_id:
				mark.emit()
				Sound.play("mark")
				Platform.vibrate(40, 1.0)
		"found":
			effects.puff(p.global_position + Vector3.UP * p.height() / 2, 1.0 + 0.3 * Kinds.size_of(p.kind))
			Sound.at("found", p.global_position)
			p.vanish()
			if e.by == my_id:
				mark.emit()
				Sound.play("mark")
				Platform.vibrate(90, 1.0)
			if mine:
				Platform.vibrate(350, 1.0)
				back_in = Config.RETURN_SECONDS
				if e.watch:
					watching = true
					notice.emit("FOUND_WATCH", "bad")
					get_tree().create_timer(2.0).timeout.connect(watch_next)
				else:
					notice.emit("FOUND_RETURN", "bad")
			elif practice == "":
				notice.emit(tr("X_WAS_FOUND") % people[id].name, "")
		"back":
			p.be_robot(people[id].color)
			p.appear()
			if mine:
				energy = Config.ENERGY
				down = false
				_out_of_the_box(randi() % 5)
			else:
				tracks[id].clear()
		"energy":
			if p.robot:
				p.robot.energy = e.energy
			if mine:
				energy = e.energy
		"wound_down":
			if p.robot:
				p.robot.wind_down(true)
			Sound.at("wind_down", p.global_position + Vector3.UP)
			if mine:
				down = true
				p.active = false
				Platform.vibrate(250, 0.7)
		"wound_up":
			if p.robot:
				p.robot.wind_down(false)
				p.robot.energy = Config.ENERGY
			Sound.at("wind_up", p.global_position + Vector3.UP)
			if mine:
				down = false
				energy = Config.ENERGY
				p.active = true
		"left":
			if p:
				if not p.hunter:
					effects.puff(p.global_position + Vector3.UP, 0.6)
				p.queue_free()
				players.erase(id)
				tracks.erase(id)
				_latest.erase(id)
				_hiders.erase(id)
				notice.emit(tr("X_LEFT") % people[id].name, "")
				if camera.player == p:
					watch_next()
		"over":
			_finish(e)
	changed.emit()


func _out_of_the_box(i: int) -> void:
	me.place(world.robot_place(i, false), 0.0)
	me.wish.yaw = 0.0
	me.wish.pitch = 0.0
	me.active = true
	me.visible = true
	camera.follow(me)
	_see()


## Found, and only watching: goes round everybody still playing.
func watch_next() -> void:
	if stage != HUNT or not watching:
		return
	var ids := _order.filter(func(id): return players.has(id) and players[id].active_or_seen() and id != my_id)
	if ids.is_empty():
		return
	_watch = (_watch + 1) % ids.size()
	camera.follow(players[ids[_watch]], me.wish)
	changed.emit()


func hiders_left() -> int:
	return players.values().filter(func(p): return not p.hunter and p.visible).size()


func _finish(e: Dictionary) -> void:
	if practice != "":
		notice.emit("FOUND_ALL", "good")
		Sound.play("win")
		rules = null
		return
	stage = RESULT
	result = e
	for p: Player in players.values():
		p.active = false
	me.wish.fire = false
	pointing = {}
	Sound.play("win" if (e.winner == "hunters") == (me.hunter or not _hiders.has(my_id)) else "lose")
	finished.emit()


func _on_landed(speed: float) -> void:
	Sound.at("land_" + ("tin" if me.hunter else Kinds.ALL[me.kind].sound), me.global_position, 0, 20.0, clampf(speed / 22.0, 0.25, 1.0))


## A tin foot, or an object scraping over the floor: hiders are heard only during the hunt.
func _on_step(p: Player) -> void:
	if p.hunter:
		Sound.at("step", p.global_position, 0, 26.0, 0.6)
	elif stage == HUNT or p.own:
		Sound.at("scrape", p.global_position + Vector3.UP * 0.2, 0, Config.SCRAPE_REACH, 0.8 if stage == HUNT else 0.35)


func step_of(p: Player) -> void:
	_on_step(p)
