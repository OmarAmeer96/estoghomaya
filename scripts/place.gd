class_name Place
## Which map is on: "shop" or "flat". What differs between them in numbers is in Config.MAPS, what they look like in shop.gd and flat.gd.

static var now := "shop"
static var _plans := {}


static func rule(key: String, map := now):
	return Config.MAPS[map][key]


static func known(map) -> bool:
	return map is String and Config.MAPS.has(map)


## Solid shapes, marked places and marks, written by tools/blender.
static func plan() -> Dictionary:
	if not _plans.has(now):
		_plans[now] = JSON.parse_string(FileAccess.get_file_as_string("res://scenes/%s_plan.json" % now))
	return _plans[now]


static func build() -> Shop:
	return Flat.new() if now == "flat" else Shop.new()


## Every file this map draws with, so that all of it can be read behind the loading screen: its meshes and the surfaces they name.
static func files() -> Array:
	var out := {}
	var skins := {}
	var own := "res://assets/%s/%s" % [now, Mats.quality]
	for f in ResourceLoader.list_directory(own):
		if f.get_extension() == "res":
			out[own + "/" + f] = true
	for k in Kinds.names():
		out[Mats.path("objects", k + ".res")] = true
		for i in range(1, int(Kinds.ALL[k].get("looks", 1))):
			skins["%s_%d" % [k, i]] = true
	for f: String in out.keys():
		var m: ArrayMesh = load(f)
		_keep.append(m)
		for i in m.get_surface_count():
			skins[m.surface_get_name(i)] = true
	for s in ["robot", "cardboard"]:
		skins[s] = true
	for s: String in skins:
		for t in Mats.pictures(s):
			out[t] = true
	return out.keys()


static var _keep := []


## Another map: nothing of the old one stays in memory.
static func change(map: String) -> void:
	now = map
	_keep.clear()
	Mats.forget()
	Kinds.forget()
