class_name Arrangement
## Which thing stands where this round. The host picks a seed; every device works out the same places from it.

const HOW_MANY := [58, 46, 26]              ## small, medium, large: 130 things on 230 marked places
const LEAST := 3                            ## of every kind, so nothing is suspicious for being alone

static var _plan := {}


static func plan() -> Dictionary:
	if _plan.is_empty():
		_plan = JSON.parse_string(FileAccess.get_file_as_string("res://scenes/shop_plan.json"))
	return _plan


## [{kind, look, place: Transform3D}]
static func make(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := []
	for size in 3:
		var spots: Array = plan().spots.filter(func(s): return int(s.size) == size)
		_shuffle(spots, r)
		var bag := []
		var kinds: Array = Kinds.names().filter(func(k): return Kinds.size_of(k) == size)
		for i in LEAST:
			bag.append_array(kinds)
		while bag.size() < HOW_MANY[size]:
			bag.append(kinds[r.randi() % kinds.size()])
		_shuffle(bag, r)
		for kind: String in bag:
			var at := -1
			for i in spots.size():
				if Kinds.bounds(kind).y < float(spots[i].tall) - 0.05:
					at = i
					break
			if at < 0:
				continue
			var s: Dictionary = spots.pop_at(at)
			var yaw := float(s.yaw) + r.randf_range(-0.2, 0.2)
			out.append({"kind": kind, "look": r.randi() % int(Kinds.ALL[kind].get("looks", 1)), "place": Transform3D(Basis(Vector3.UP, yaw), Vector3(s.at[0], s.at[1], s.at[2]))})
	return out


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
