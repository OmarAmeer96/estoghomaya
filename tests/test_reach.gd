extends Node
## Walks and jumps through the whole map in every direction and draws a map of where one can get.
## Checks: every place where a hider can hide can be reached by a robot or be shot at, every shelf is reached,
## and from everywhere there is a way back to the floor (nobody is ever stuck).
## godot --headless --fixed-fps 60 --path . --script tests/test_reach.gd -- robot|can|kettle|rice_sack shop|flat [seed]
const CREW := 500
const TICKS := 84                       ## long enough to fall from a top shelf to the floor
const CELL := 1.5
var world: World
var who := "robot"
var crew: Array[Player] = []
var jobs := []
var doing := []
var cells := {}                          ## cell -> place
var ways := {}                           ## cell -> {cell: true}
var tick := -4
var frames := 0
var started := 0


func _ready() -> void:
	var a := preload("res://tests/run.gd").words()
	who = a[0] if a.size() else "robot"
	Mats.quality = "phone"
	Place.now = a[1] if a.size() > 1 else "shop"
	world = World.new()
	add_child(world)
	world.build()
	if a.size() > 2:
		world.arrange(int(a[2]))
	for i in CREW:
		var p := Player.new()
		p.own = true
		add_child(p)
		if who == "robot":
			p.hunter = true
			p._fit()
		else:
			p.kind = who
			p._fit()
		p.target.collision_layer = 0
		crew.append(p)
	started = Time.get_ticks_msec()
	_found(_door(), null)


func _door() -> Vector3:
	return Vector3(-10, 0.05, -12.5) if Place.now == "flat" else Vector3(0, 0.05, 6)


func _cell(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / CELL), roundi(p.y / 1.0), roundi(p.z / CELL))


func _found(p: Vector3, from) -> void:
	var c := _cell(p)
	if from != null:
		ways[from][c] = true
	if cells.has(c):
		return
	cells[c] = p
	ways[c] = {}
	for d in 8:
		for jump in [false, true]:
			jobs.append([p, d * TAU / 8 + (0.2 if jump else 0.0), jump, c])


func _physics_process(_delta: float) -> void:
	frames += 1
	tick += 1
	if tick < 0:
		return
	if tick >= TICKS:
		for i in doing.size():
			var p := crew[i]
			if p.is_on_floor() and p.global_position.y > -1:
				_found(p.global_position, doing[i][3])
		doing.clear()
		tick = 0
	if tick == 0:
		while doing.size() < CREW and not jobs.is_empty():
			doing.append(jobs.pop_front())
		if doing.is_empty():
			_judge()
			get_tree().quit()
			return
		for i in CREW:
			var p := crew[i]
			if i < doing.size():
				p.place(doing[i][0], doing[i][1])
				p.active = true
				p.wish.yaw = doing[i][1]
				p._held = false
				p._fall = 0.0
			else:
				p.active = false
	for i in doing.size():
		var w := crew[i].wish
		w.move = Vector2(0, -1) if tick < 38 else Vector2.ZERO
		w.jump = doing[i][2] and tick >= 3 and tick < 8
	return


func _judge() -> void:
	var back := {}
	var start := _cell(_door())
	var into := {}
	for c in ways:
		for d in ways[c]:
			into.get_or_add(d, []).append(c)
	var line := [start]
	back[start] = true
	while not line.is_empty():
		for c in into.get(line.pop_back(), []):
			if not back.has(c):
				back[c] = true
				line.append(c)
	var stuck := cells.keys().filter(func(c): return not back.has(c))
	var heights := {}
	for c in cells:
		heights[c.y] = heights.get(c.y, 0) + 1
	var keys := heights.keys()
	keys.sort()
	print("%s: %d places reached in %.0f s, heights %s" % [who, cells.size(), (Time.get_ticks_msec() - started) / 1000.0, keys.map(func(k): return "%d:%d" % [k, heights[k]])])
	var space := world.get_world_3d().direct_space_state
	var bad := 0
	var unreached := 0
	var places := cells.values()
	for s in Arrangement.plan().spots:
		var at := Vector3(s.at[0], s.at[1], s.at[2])
		if places.any(func(p): return Vector2(p.x - at.x, p.z - at.z).length() < 3.2 and absf(p.y - at.y) < 1.4):
			continue
		unreached += 1
		var seen := false
		for p in places:
			if p.distance_to(at) < Config.DART_RANGE and space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.86, at + Vector3.UP * 0.4, Layers.WORLD)).is_empty():
				seen = true
				break
		if not seen:
			bad += 1
			print("  neither reached nor seen: ", at)
		else:
			print("  only shot at: ", at)
	for c in stuck:
		print("  no way back from ", cells[c])
	print("RESULT reach %s %s: %s   (%d of %d hiding places not walked to, %d of those out of sight, %d dead ends)" % [Place.now, who, "OK" if (bad == 0 or who != "robot") and stuck.is_empty() else "FAILED", unreached, Arrangement.plan().spots.size(), bad, stuck.size()])
