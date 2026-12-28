class_name Shop
extends Node3D
## The shop of Uncle Shawky: building, furniture, light and air. Nothing here knows the rules.

## Lit by the light map. Everything else that stands still takes its light from the probes, as the objects do.
const GROUPS := ["floor", "ceiling", "walls", "trim", "shutter", "shelves", "furniture", "store", "fridge", "papers"]
const SUN := Vector3(-0.50, -0.44, -0.78)       ## the way the low sun looks in through the door
const BACK_LAMP := Vector3(-15.0, 0.0, -26.5)   ## from the lamp over the counter to the one in the store room
const LAYER_FIXED := 1
const LAYER_THINGS := 2
const LAYER_HIDEOUT := 8                    ## inside the robots' closed box, where the shop's light does not reach

var sun: DirectionalLight3D
var bulb: OmniLight3D
var back_bulb: OmniLight3D
var world: WorldEnvironment
var light_map: LightmapGI
var fan: MeshInstance3D
var baking := false
var forward := true                             ## Forward+ rather than the phone's renderer


func _init() -> void:
	name = "Shop"


func build() -> void:
	for g in GROUPS:
		var m := _piece(g)
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if g in ["walls", "ceiling", "floor"]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for f in ResourceLoader.list_directory(Mats.path("shop", "").trim_suffix("/")):
		var g := f.get_basename()
		if f.ends_with(".res") and g not in GROUPS:
			var m := _piece(g)
			m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			if g == "fan":
				m.position = Vector3(-4.0, 24.6, 1.0)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fan = m
			elif g == "lamp" or g == "fridge_glass":
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if g == "lamp":
					var second := _piece(g)
					second.name = "back_lamp"
					second.position = BACK_LAMP
					second.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
					second.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_street()
	_keep_light_out()
	_light()
	var baked := Mats.path("shop", "light.tres")
	if ResourceLoader.exists(baked):
		light_map = LightmapGI.new()
		light_map.name = "light_map"
		light_map.light_data = load(baked)
		add_child(light_map)
		world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED


func _piece(g: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = g
	m.mesh = Mats.dress(load(Mats.path("shop", g + ".res")))
	m.layers = LAYER_FIXED
	add_child(m)
	return m


func _process(delta: float) -> void:
	if fan:
		fan.rotate_y(delta * 2.4)


func _street() -> void:
	var q := MeshInstance3D.new()
	q.name = "street"
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var plane := QuadMesh.new()
	plane.size = Vector2(80, 53)
	q.mesh = plane
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://assets/shop/both/street.jpg")
	m.albedo_color = Color(3.2, 2.9, 2.5)
	q.material_override = m
	q.position = Vector3(-4, 17, 48)
	q.rotation.y = PI
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)


## Thick blocks round the building that only throw shadows, so no sun slips through where two walls meet.
func _keep_light_out() -> void:
	for b: Array in [[Vector3(0, 31, -11), Vector3(66, 5, 72)], [Vector3(-25.4, 14, 2), Vector3(5, 34, 44)], [Vector3(25.4, 14, -11), Vector3(5, 34, 72)], [Vector3(-25.4, 14, -36.8), Vector3(5, 34, 6)], [Vector3(-25.4, 8.6, -29.5), Vector3(5, 18, 9)], [Vector3(-25.4, 27, -29.5), Vector3(5, 5.6, 9)], [Vector3(-25.4, 14, -22.4), Vector3(5, 34, 8)],
			[Vector3(0, 14, -42.6), Vector3(60, 34, 5)], [Vector3(-20.6, 14, 19.2), Vector3(6.6, 34, 2.8)], [Vector3(17.6, 14, 19.2), Vector3(12.6, 34, 2.8)], [Vector3(-3, 27, 19.2), Vector3(30, 7.4, 2.8)], [Vector3(0, -3.2, -11), Vector3(66, 5, 60)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		m.mesh = box
		m.position = b[0]
		m.name = "dark_%d" % get_child_count()
		box.add_uv2 = true
		box.uv2_padding = 4.0
		m.layers = LAYER_FIXED
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		m.gi_lightmap_texel_scale = 0.1
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if baking else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(m)


func _light() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "sun"
	sun.look_at_from_position(Vector3.ZERO, SUN)
	sun.light_color = Color(1.0, 0.80, 0.56)
	sun.light_energy = 9.0
	sun.light_angular_distance = 0.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_fade_start = 1.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.6
	sun.shadow_opacity = 1.0
	sun.light_bake_mode = Light3D.BAKE_DYNAMIC
	sun.light_volumetric_fog_energy = 1.0
	sun.light_cull_mask = LAYER_FIXED | LAYER_THINGS | Robot.LAYER_OWN
	add_child(sun)
	bulb = OmniLight3D.new()
	bulb.name = "bulb"
	bulb.position = Vector3(12.5, 19.4, -3)
	bulb.light_color = Color(1.0, 0.70, 0.40)
	bulb.light_energy = 9.0
	bulb.omni_range = 34.0
	bulb.omni_attenuation = 1.2
	bulb.light_size = 0.35
	bulb.shadow_enabled = true
	bulb.shadow_bias = 0.06
	bulb.shadow_normal_bias = 1.0
	bulb.light_bake_mode = Light3D.BAKE_DYNAMIC
	add_child(bulb)
	back_bulb = OmniLight3D.new()                  # a weak one in the store room
	back_bulb.name = "back_bulb"
	back_bulb.position = bulb.position + BACK_LAMP
	back_bulb.light_color = Color(1.0, 0.76, 0.48)
	back_bulb.light_energy = 6.0
	back_bulb.omni_range = 30.0
	back_bulb.omni_attenuation = 1.1
	back_bulb.light_size = 0.35
	back_bulb.shadow_enabled = true
	back_bulb.shadow_bias = 0.06
	back_bulb.shadow_normal_bias = 1.0
	back_bulb.light_bake_mode = Light3D.BAKE_DYNAMIC
	add_child(back_bulb)
	var cold := AreaLight3D.new()                  # inside the drinks fridge
	cold.name = "cold"
	cold.area_size = Vector2(5.4, 13.0)
	cold.position = Vector3(18.6, 9.0, 9.2)
	cold.rotation.y = PI / 2
	cold.light_color = Color(0.72, 0.88, 1.0)
	cold.area_normalize_energy = false
	cold.light_energy = 0.9
	cold.area_range = 30.0
	cold.light_bake_mode = Light3D.BAKE_STATIC
	cold.visible = baking
	add_child(cold)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.025)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.66, 0.60)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.15
	if forward:
		e.ssao_enabled = true
		e.ssao_radius = 1.6
		e.ssao_intensity = 2.2
		e.ssil_enabled = true
		e.ssil_radius = 6.0
		e.ssr_enabled = true
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.006
		e.volumetric_fog_albedo = Color(1.0, 0.95, 0.86)
		e.volumetric_fog_length = 70.0
		e.volumetric_fog_anisotropy = 0.55
		e.volumetric_fog_ambient_inject = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_strength = 0.9
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.4
	world = WorldEnvironment.new()
	world.environment = e
	add_child(world)


## One thing: the same node, whether it is a real thing or a player.
static func thing(kind: String, look := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Kinds.mesh(kind, look)
	m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	m.layers = LAYER_THINGS
	return m
