extends Node
## Bakes the light that bounces round the shop, and the light every object takes from the air (probes).
## Needs an editor build with tools/godot/bake_from_script.patch. godot --script tools/godot/bake.gd pc|phone [quality 0-3] [texel scale] [sun]
var frames := 0
var shop: Shop
var lm: LightmapGI
var file := "light.tres"
func _ready() -> void:
	var a := preload("res://tests/run.gd").words()
	Mats.quality = a[0]
	if a.size() > 3:
		file = "light_sun.tres"
	var out := Mats.path("shop", file)
	if FileAccess.file_exists(out):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
	shop = Shop.new()
	shop.baking = true
	add_child(shop)
	shop.build()
	if a.size() > 3:                # "sun": all light in the map, for phones with shadows switched off
		file = "light_sun.tres"
		for l: Light3D in [shop.sun, shop.bulb, shop.back_bulb]:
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
	lm.environment_custom_energy = 11.0
	lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	shop.add_child(lm)
	for x in range(-21, 22, 3):
		for z in range(-38, 17, 3):
			for y in [0.7, 2.5, 5.0, 8.0, 11.0, 14.0, 17.5, 21.5, 26.0]:
				var p := LightmapProbe.new()
				p.position = Vector3(x, y, z)
				lm.add_child(p)
func _process(_d: float) -> void:
	frames += 1
	if frames < 3:
		return
	for n in shop.find_children("*", "", true, false):
		n.owner = shop                  # the baker skips nodes without one
	var t := Time.get_ticks_msec()
	var err: int = lm.bake_now(shop, Mats.path("shop", file))
	_fix(Mats.path("shop", file))
	print("baked: ", err, "  ", (Time.get_ticks_msec() - t) / 1000, " s")
	get_tree().quit()
	return



## The light data names the picture by the type it has after importing.
func _fix(p: String) -> void:
	var t := FileAccess.get_file_as_string(p)
	FileAccess.open(p, FileAccess.WRITE).store_string(t.replace('type="Texture2DArray"', 'type="CompressedTexture2DArray"'))
