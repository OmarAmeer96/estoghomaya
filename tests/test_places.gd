extends Node
## Where hiders may lock: every object of five arrangements stands where a hider could lock too; inside things and where nobody could
## look, they may not. And the arrangement keeps its promises. In the flat also: how many things stand out of their own rooms.
## godot --headless res://tests/run.tscn -- --do=tests/test_places.gd [shop|flat]
var good := 0
var bad := 0


func check(what: String, ok: bool) -> void:
	good += int(ok)
	bad += int(not ok)
	if not ok:
		print("  FAILED: ", what)


func _ready() -> void:
	var a := preload("res://tests/run.gd").words()
	Place.now = a[0] if a.size() else "shop"
	var flat := Place.now == "flat"
	if flat:
		_mix()
	var w := World.new()
	add_child(w)
	w.build()
	for s in [1, 22, 333, 4444, 55555]:
		w.arrange(s)
		for i in 3:
			await get_tree().physics_frame
		var count := {}
		check("enough things: %d" % w.things.size(), w.things.size() >= (220 if flat else 120))
		for t: Thing in w.things:
			count[t.kind] = count.get(t.kind, 0) + 1
			var skip: Array[RID] = [t.get_rid()]
			check("seed %d: %s at %s stands inside something" % [s, t.kind, t.position.snapped(Vector3.ONE * 0.1)], w.is_free(t.kind, t.position, t.rotation.y, skip))
			check("seed %d: %s at %s cannot be seen by anybody" % [s, t.kind, t.position.snapped(Vector3.ONE * 0.1)], w.can_be_seen(t.kind, t.position, t.rotation.y, skip))
		for k in Kinds.names():
			check("seed %d: at least 3 of %s: %d" % [s, k, count.get(k, 0)], count.get(k, 0) >= 3)
	var none: Array[RID] = []
	var t: Thing = w.things[0]
	check("inside another object", not w.is_free("can", t.position, 0.0, none))
	check("inside a wall", not w.is_free("tea_box", Vector3(-24.0, 0.05, -30.0) if flat else Vector3(-22.6, 0.05, 0), 0.0, none))
	check("inside the counter", not w.is_free("can", Vector3(-43.0, 4.0, -38.0) if flat else Vector3(12.1, 4.0, -1.7), 0.0, none))
	var hole := Vector3(-16, 0, -12) if flat else Vector3(-4, 0, 3)
	for t2 in w.things:                    # room for it
		if t2.position.distance_to(hole) < 6.0:
			t2.collision_layer = 0
	# a corner that nobody looks into: a hole boxed in on all sides
	for side: Array in [[Vector3(0, 1, 1.2), Vector3(3, 3, 0.2)], [Vector3(0, 1, -1.2), Vector3(3, 3, 0.2)], [Vector3(1.2, 1, 0), Vector3(0.2, 3, 3)], [Vector3(-1.2, 1, 0), Vector3(0.2, 3, 3)], [Vector3(0, 2.6, 0), Vector3(3, 0.2, 3)]]:
		w._solid(hole + side[0], side[1], 0.0, "wood")
	for i in 3:
		await get_tree().physics_frame
	check("free, but hidden from everybody", w.is_free("can", hole + Vector3.UP * 0.02, 0.0, none) and not w.can_be_seen("can", hole + Vector3.UP * 0.02, 0.0, none))
	print("RESULT places %s: %s   (%d checks, %d failed)" % [Place.now, "OK" if bad == 0 else "FAILED", good + bad, bad])
	get_tree().quit(bad)


## Over many rounds: every room mostly holds its own things, but always several from elsewhere, of different kinds and sizes,
## and every kind stands out of place somewhere. So whoever hides as something odd is not remarkable for that alone.
func _mix() -> void:
	var share_low := 1.0
	var share_high := 0.0
	var fewest := 99
	var same := 0
	var last := ""
	const ROUNDS := 200
	for s in ROUNDS:
		var rooms := {}
		var kinds := {}
		var odd_kinds := {}
		var text := ""
		for t in Arrangement.make(s * 7919 + 3):
			var odd: bool = t.room not in Kinds.HOMES[t.kind]
			var r: Dictionary = rooms.get_or_add(t.room, {"all": 0, "odd": 0, "kinds": {}, "sizes": {}})
			r.all += 1
			kinds[t.kind] = kinds.get(t.kind, 0) + 1
			text += t.kind + str(t.place.origin)
			if odd:
				r.odd += 1
				r.kinds[t.kind] = true
				r.sizes[Kinds.size_of(t.kind)] = true
				odd_kinds[t.kind] = true
		same += int(text == last)
		last = text
		check("round %d: things in all 12 rooms" % s, rooms.size() == 12)
		for name_ in rooms:
			var r: Dictionary = rooms[name_]
			var share: float = float(r.odd) / r.all
			share_low = minf(share_low, share)
			share_high = maxf(share_high, share)
			fewest = mini(fewest, r.odd)
			check("round %d, %s: %d of %d out of place" % [s, name_, r.odd, r.all], share >= 0.35 and share <= 0.60 and r.odd >= 3)
			check("round %d, %s: out of place in %d kinds, %d sizes" % [s, name_, r.kinds.size(), r.sizes.size()], r.kinds.size() >= mini(3, r.odd) and r.sizes.size() >= 2)
		for k in Kinds.names():
			check("round %d: at least 3 of %s: %d" % [s, k, kinds.get(k, 0)], kinds.get(k, 0) >= 3)
			check("round %d: %s stands out of place somewhere" % [s, k], odd_kinds.has(k))
	check("never the same twice", same == 0)
	print("  out of place in each room: %d%% to %d%%, never fewer than %d things" % [roundi(share_low * 100), roundi(share_high * 100), fewest])
