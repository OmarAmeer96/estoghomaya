extends Node
## Goes over the marked places in scenes/<map>_plan.json after tools/blender/<map>.py wrote it: moves a place a little where things would
## stand in a post or a wall, and notes the kinds that do not fit there at all ("not").
## godot --headless --path . res://tests/run.tscn -- --do=tools/godot/check_spots.gd [shop|flat]
func _ready() -> void:
	var said := preload("res://tests/run.gd").words()
	Place.now = said[0] if said.size() else "shop"
	var w := World.new()
	add_child(w)
	w.build()
	for i in 3:
		await get_tree().physics_frame
	var plan := Arrangement.plan()
	var none: Array[RID] = []
	var moved := 0
	var useless := []
	var left_out := 0
	var done := []
	for s: Dictionary in plan.spots:
		var kinds: Array = Kinds.names().filter(func(k): return Kinds.size_of(k) == int(s.size))
		var best := kinds.duplicate()
		var best_at: Array = s.at
		for ring: float in [0.0, 0.3, 0.6, 0.9, 1.3, 1.8, 2.4] if int(s.size) == 2 else [0.0, 0.2, 0.4, 0.6, 0.9]:
			for a in (1 if ring == 0.0 else 8):
				var at := Vector3(s.at[0], s.at[1], s.at[2]) + Vector3(cos(a * PI / 4), 0, sin(a * PI / 4)) * ring
				var here := {"at": [at.x, at.y, at.z], "yaw": s.yaw, "size": s.size, "tall": s.tall}
				var near := done.filter(func(n): return absf(n.at[1] - at.y) < 5.0 and Vector2(n.at[0] - at.x, n.at[2] - at.z).length() < 8.0)
				var wrong := kinds.filter(func(k): return not _fits(w, k, at, float(s.yaw), none) or near.any(func(n): return _allowed(n).any(func(kb): return _touch(k, here, kb, n))))
				if wrong.size() < best.size():
					best = wrong
					best_at = [snappedf(at.x, 0.01), s.at[1], snappedf(at.z, 0.01)]
				if best.is_empty():
					break
			if best.is_empty():
				break
		if best_at != s.at:
			moved += 1
		s.at = best_at
		s.erase("not")
		if best.size() == kinds.size():
			useless.append(s)
		elif best.size():
			s["not"] = best
			left_out += best.size()
		if best.size() < kinds.size():
			done.append(s)
	for s in useless:
		plan.spots.erase(s)
	# neighbours: no two kinds may touch, however they are turned; where they would, the bigger one does not come to that place
	var again := true
	while again:
		again = false
		for i in plan.spots.size():
			for j in i:
				var a: Dictionary = plan.spots[i]
				var b: Dictionary = plan.spots[j]
				if absf(a.at[1] - b.at[1]) > 5.0 or Vector2(a.at[0] - b.at[0], a.at[2] - b.at[2]).length() > 9.0:
					continue
				for ka in _allowed(a):
					for kb in _allowed(b):
						if _touch(ka, a, kb, b):
							var big: Dictionary = a if Kinds.bounds(ka).length() >= Kinds.bounds(kb).length() else b
							var kind: String = ka if big == a else kb
							if kind not in big.get("not", []):
								big["not"] = big.get("not", []) + [kind]
								again = true
								left_out += 1
	for s in plan.spots.filter(func(q): return _allowed(q).size() < 3):
		plan.spots.erase(s)
		useless.append(s)
	FileAccess.open("res://scenes/%s_plan.json" % Place.now, FileAccess.WRITE).store_string(JSON.stringify(plan, "", false))
	print("taken away: ", useless.map(func(q): return [q.at, q.size]))
	print("RESULT places: %d moved, %d taken away, %d kinds left out in all, %d places now" % [moved, useless.size(), left_out, plan.spots.size()])
	get_tree().quit()


func _fits(w: World, kind: String, at: Vector3, yaw: float, none: Array[RID]) -> bool:
	for turn in [-0.2, 0.0, 0.2]:
		if not w.is_free(kind, at, yaw + turn, none, 0.05):
			return false
	return _seen_from(w, kind, at) >= 5


## From how many of the fixed viewpoints, five at most: one or two are not enough, another object may stand in the way.
func _seen_from(w: World, kind: String, at: Vector3) -> int:
	var middle := at + Vector3.UP * Kinds.bounds(kind).y * 0.7
	var space := w.get_world_3d().direct_space_state
	var n := 0
	for v in w.viewpoints():
		if v.distance_to(middle) < Config.DART_RANGE and space.intersect_ray(PhysicsRayQueryParameters3D.create(v, middle, Layers.WORLD)).is_empty():
			n += 1
			if n >= 5:
				break
	return n


func _allowed(s: Dictionary) -> Array:
	return Kinds.names().filter(func(k): return Kinds.size_of(k) == int(s.size) and k not in s.get("not", []) and Kinds.bounds(k).y < float(s.tall) - 0.05)


## Two boxes standing on the same shelf, each turned by up to 0.2 either way.
func _touch(ka: String, a: Dictionary, kb: String, b: Dictionary) -> bool:
	if a.at[1] + Kinds.bounds(ka).y < b.at[1] or b.at[1] + Kinds.bounds(kb).y < a.at[1]:
		return false
	for ta: float in [-0.2, -0.1, 0.0, 0.1, 0.2]:
		for tb: float in [-0.2, -0.1, 0.0, 0.1, 0.2]:
			var x := Transform2D(-(float(a.yaw) + ta), Vector2(a.at[0], a.at[2]))
			var y := Transform2D(-(float(b.yaw) + tb), Vector2(b.at[0], b.at[2]))
			var ra := RectangleShape2D.new()
			ra.size = Vector2(Kinds.bounds(ka).x, Kinds.bounds(ka).z) 
			var rb := RectangleShape2D.new()
			rb.size = Vector2(Kinds.bounds(kb).x, Kinds.bounds(kb).z) 
			if ra.collide(x, rb, y):
				return true
	return false
