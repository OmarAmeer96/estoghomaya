extends Node
## Where hiders may lock: every object of five arrangements stands where a hider could lock too; inside things and where nobody could
## look, they may not. And the arrangement keeps its promises. godot --headless res://tests/run.tscn -- --do=tests/test_places.gd
var good := 0
var bad := 0


func check(what: String, ok: bool) -> void:
	good += int(ok)
	bad += int(not ok)
	if not ok:
		print("  FAILED: ", what)


func _ready() -> void:
	var w := World.new()
	add_child(w)
	w.build()
	for s in [1, 22, 333, 4444, 55555]:
		w.arrange(s)
		for i in 3:
			await get_tree().physics_frame
		var count := {}
		check("about 130 things: %d" % w.things.size(), w.things.size() >= 120)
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
	check("inside a wall", not w.is_free("tea_box", Vector3(-22.6, 0.05, 0), 0.0, none))
	check("inside the counter", not w.is_free("can", Vector3(12.1, 4.0, -1.7), 0.0, none))
	# a corner that nobody looks into: a hole boxed in on all sides
	for side: Array in [[Vector3(0, 1, 1.2), Vector3(3, 3, 0.2)], [Vector3(0, 1, -1.2), Vector3(3, 3, 0.2)], [Vector3(1.2, 1, 0), Vector3(0.2, 3, 3)], [Vector3(-1.2, 1, 0), Vector3(0.2, 3, 3)], [Vector3(0, 2.6, 0), Vector3(3, 0.2, 3)]]:
		w._solid(Vector3(-4, 0, 3) + side[0], side[1], 0.0, "wood")
	for i in 3:
		await get_tree().physics_frame
	check("free, but hidden from everybody", w.is_free("can", Vector3(-4, 0.02, 3), 0.0, none) and not w.can_be_seen("can", Vector3(-4, 0.02, 3), 0.0, none))
	print("RESULT places: %s   (%d checks, %d failed)" % ["OK" if bad == 0 else "FAILED", good + bad, bad])
	get_tree().quit(bad)
