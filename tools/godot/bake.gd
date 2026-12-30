extends Node
## Bakes the light that bounces round a map, and the light every object takes from the air (probes).
## Needs an editor build with tools/godot/bake_from_script.patch. godot --script tools/godot/bake.gd pc|phone [quality 0-3] [texel scale] [sun|-] [shop|flat]
var frames := 0
var shop: Shop
var lm: LightmapGI
var file := "light.tres"
var corners := []
func _ready() -> void:
	var a := preload("res://tests/run.gd").words()
	Mats.quality = a[0]
	var all: bool = a.size() > 3 and a[3] == "sun"
	if a.size() > 4:
		Place.now = a[4]
	if all:
		file = "light_sun.tres"
	var out := Mats.path(Place.now, file)
	if FileAccess.file_exists(out):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
	shop = Place.build()
	shop.baking = true
	add_child(shop)
	shop.build()
	if all:                         # "sun": all light in the map, for phones with shadows switched off
		for l: Light3D in shop.fixed_lights():
			l.light_bake_mode = Light3D.BAKE_STATIC
	lm = LightmapGI.new()
	lm.quality = int(a[1]) if a.size() > 1 else 1
	lm.bounces = 4
	lm.bounce_indirect_energy = 1.35
	lm.directional = false
	lm.interior = false
	lm.use_denoiser = true
	lm.denoiser_strength = 0.35
	lm.texel_scale = float(a[2]) if a.size() > 2 else 1.0
	lm.max_texture_size = 4096
	lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
	lm.environment_custom_color = Color(0.86, 0.92, 1.0)
	lm.environment_custom_energy = 17.0 if Place.now == "shop" else 11.0
	lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	shop.add_child(lm)
	for want: Vector3 in shop.probe_places():
		var at := _free(want)
		if at != Vector3.INF:
			var p := LightmapProbe.new()
			p.position = at
			lm.add_child(p)


## A probe inside a post or a board sees nothing and paints everything near it black: it steps aside.
func _free(at: Vector3) -> Vector3:
	for way in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.DOWN, Vector3(1, 1, 0), Vector3(-1, 1, 0), Vector3(0, 1, 1), Vector3(0, 1, -1)]:
		for far in ([0.0] if way == Vector3.ZERO else [0.6, 1.1]):
			var p: Vector3 = at + way * far
			if not _inside(p):
				return p
	return Vector3.INF


func _inside(p: Vector3) -> bool:
	for s in Arrangement.plan().solid:
		if s.kind == "cardboard" and s.size[1] < 5:
			continue                    # goods on the shelves do not stop the light
		var q := (p - Vector3(s.at[0], s.at[1], s.at[2])).rotated(Vector3.UP, -float(s.yaw)).abs()
		if q.x < s.size[0] / 2.0 + 0.3 and q.y < s.size[1] / 2.0 + 0.3 and q.z < s.size[2] / 2.0 + 0.3:
			return true
	return false


func _process(_d: float) -> void:
	frames += 1
	if frames < 3:
		return
	for n in shop.find_children("*", "", true, false):
		n.owner = shop                  # the baker skips nodes without one
	var t := Time.get_ticks_msec()
	var err: int = lm.bake_now(shop, Mats.path(Place.now, file))
	_even(Mats.path(Place.now, file))
	_fix(Mats.path(Place.now, file))
	print("baked: ", err, "  ", (Time.get_ticks_msec() - t) / 1000, " s")
	get_tree().quit()
	return



## Probes that see far less light than those around them stand in something: they take the light of their neighbours.
func _even(p: String) -> void:
	var data: LightmapGIData = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
	var d: Dictionary = data.get("probe_data")
	print("probe data: ", d.keys())
	var at: PackedVector3Array = d.points
	var sh: PackedColorArray = d.sh
	var bright := func(i: int) -> float: return sh[i * 9].r + sh[i * 9].g + sh[i * 9].b
	for one in at:
		corners.append(shop.corner_of(one))
	var dark := []
	var near := {}
	for i in at.size():
		var n := []
		for j in at.size():
			if i != j and at[i].distance_to(at[j]) < 4.5 and corners[i] == corners[j]:
				n.append(j)
		var b: Array = n.map(bright)
		b.sort()
		if n.size() > 2 and bright.call(i) < b[b.size() / 2] * 0.3:
			dark.append(i)
			near[i] = n
	for i in dark:
		var n: Array = near[i].filter(func(j): return j not in dark)
		if n.is_empty():
			continue
		for k in 9:
			var c := Color(0, 0, 0, 0)
			for j in n:
				c += sh[j * 9 + k]
			sh[i * 9 + k] = c / n.size()
	print(at.size(), " probes, ", dark.size(), " dark ones mended")
	d.sh = sh
	data.set("probe_data", d)
	ResourceSaver.save(data, p)


## The light data names the picture by the type it has after importing.
func _fix(p: String) -> void:
	var t := FileAccess.get_file_as_string(p)
	FileAccess.open(p, FileAccess.WRITE).store_string(t.replace('type="Texture2DArray"', 'type="CompressedTexture2DArray"'))
