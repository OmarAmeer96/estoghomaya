class_name Arrangement
## Which thing stands where this round. The host picks a seed; every device works out the same places from it.

const HOW_MANY := [58, 46, 26]              ## the shop: small, medium, large: 130 things on 230 marked places
const LEAST := 3                            ## of every kind, so nothing is suspicious for being alone

static func plan() -> Dictionary:
	return Place.plan()


## [{kind, look, place: Transform3D}]
static func make(seed_: int) -> Array:
	return _flat(seed_) if Place.now == "flat" else _shop(seed_)


static func _shop(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := []
	for size in 3:
		var spots: Array = plan().spots.filter(func(s): return int(s.size) == size)
		_shuffle(spots, r)
		var bag := []
		var kinds: Array = Kinds.names().filter(func(k): return Kinds.size_of(k) == size)
		kinds.sort_custom(func(a, b): return _room_for(a, spots) < _room_for(b, spots) or (_room_for(a, spots) == _room_for(b, spots) and a < b))
		for k in kinds:                  # first three of each, those that fit in the fewest places before the others
			for i in LEAST:
				bag.append(k)
		while bag.size() < HOW_MANY[size]:
			bag.append(kinds[r.randi() % kinds.size()])
		for kind: String in bag:
			var at := -1
			for i in spots.size():
				if _fits(kind, spots[i]):
					at = i
					break
			if at < 0:
				continue
			var s: Dictionary = spots.pop_at(at)
			var yaw := float(s.yaw) + r.randf_range(-0.2, 0.2)
			out.append({"kind": kind, "look": r.randi() % int(Kinds.ALL[kind].get("looks", 1)), "place": Transform3D(Basis(Vector3.UP, yaw), Vector3(s.at[0], s.at[1], s.at[2]))})
	return out


static func _fits(kind: String, s: Dictionary) -> bool:
	return Kinds.bounds(kind).y < float(s.tall) - 0.05 and kind not in s.get("not", [])


static func _room_for(kind: String, spots: Array) -> int:
	return spots.filter(func(s): return _fits(kind, s)).size()


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## The flat: part of every room's marked places is filled. Most things belong to their room, but a fixed share of each room comes from
## another one, so that something odd is never remarkable. There are at least three of every kind.
static func _flat(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := []
	var rooms := {}
	for s in plan().spots:
		rooms.get_or_add(s.room, []).append(s)
	var chosen := []                     # {spot, odd}
	for room in rooms:
		var here := []
		for size in 3:
			var of_size: Array = rooms[room].filter(func(s): return int(s.size) == size)
			_shuffle(of_size, r)
			here.append_array(of_size.slice(0, roundi(of_size.size() * float(Place.rule("full")))))
		_shuffle(here, r)
		# which places get an odd thing: small, medium and large ones by their numbers, at least one of each
		var odd := roundi(here.size() * float(Place.rule("odd")))
		var left := [0, 0, 0]
		for s in here:
			left[int(s.size)] += 1
		var give := left.map(func(n): return mini(1, n))
		while give[0] + give[1] + give[2] < odd:
			var next := -1
			for size in 3:
				if left[size] > give[size] and (next < 0 or give[size] / float(left[size]) < give[next] / float(left[next])):
					next = size
			give[next] += 1
		# first those where nothing of the room's own fits
		var own := func(s): return Kinds.names().any(func(k): return Kinds.size_of(k) == int(s.size) and _suits(k, {"spot": s, "odd": false}))
		here = here.filter(func(s): return not own.call(s)) + here.filter(own)
		for s in here:
			var is_odd: bool = give[int(s.size)] > 0
			give[int(s.size)] -= int(is_odd)
			chosen.append({"spot": s, "odd": is_odd, "kind": ""})
	for size in 3:
		var places: Array = chosen.filter(func(c): return int(c.spot.size) == size)
		_shuffle(places, r)
		var kinds: Array = Kinds.names().filter(func(k): return Kinds.size_of(k) == size)
		var fits := {}
		for k in kinds:
			fits[k] = places.filter(func(c): return _suits(k, c)).size()
		kinds.sort_custom(func(a, b): return fits[a] < fits[b] or (fits[a] == fits[b] and a < b))
		for k in kinds:                  # three of each first, once out of its rooms if that can be
			for i in LEAST:
				for c in places:
					if c.kind == "" and _suits(k, c) and (i > 0 or c.odd):
						c.kind = k
						break
		for c in places:
			if c.kind == "":
				var can: Array = kinds.filter(func(k): return _suits(k, c))
				if can.is_empty():       # nothing of that sort fits here: anything that does
					can = kinds.filter(func(k): return _fits(k, c.spot))
				if can.size():
					c.kind = can[r.randi() % can.size()]
	for c in chosen:
		if c.kind:
			var s: Dictionary = c.spot
			out.append({"kind": c.kind, "look": r.randi() % int(Kinds.ALL[c.kind].get("looks", 1)), "place": Transform3D(Basis(Vector3.UP, float(s.yaw) + r.randf_range(-0.2, 0.2)), Vector3(s.at[0], s.at[1], s.at[2])), "room": s.room})
	return out


static func _suits(kind: String, c: Dictionary) -> bool:
	return (c.spot.room not in Kinds.HOMES[kind]) == c.odd and _fits(kind, c.spot)
