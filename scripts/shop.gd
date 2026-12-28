class_name Shop
extends Node3D
## The shop of Uncle Shawky: building, furniture, light and air. Nothing here knows the rules.

## Lit by the light map. Everything else that stands still takes its light from the probes, as the objects do.
const GROUPS := ["floor", "ceiling", "walls", "trim", "shutter", "shelves", "furniture", "store", "fridge", "papers"]
const SUN := Vector3(-0.50, -0.44, -0.78)       ## the way the low sun looks in through the door
const BACK_LAMP := Vector3(-15.0, 0.0, -26.5)   ## from the lamp over the counter to the one in the store room
const LAYER_FIXED := 1
const LAYER_THINGS := 2
const LAYER_IN_SUN := 16                    ## things the sun can reach: only these throw a sun shadow
const LAYER_HIDEOUT := 8                    ## inside the robots' closed box, where the shop's light does not reach

var sun: DirectionalLight3D
var bulb: OmniLight3D
var back_bulb: OmniLight3D
var world: WorldEnvironment
var light_map: LightmapGI
var fan: MeshInstance3D
static var _patch_paint: ShaderMaterial
var _beams: Node3D
var _dust: GPUParticles3D
var _probes: Array[ReflectionProbe] = []
var baking := false
var forward := true                             ## Forward+ rather than the phone's renderer


func _init() -> void:
	name = "Shop"


## Walls and the counter hide what is behind them, so it is not drawn. The same for every object, player or not.
func _hide_behind_walls() -> void:
	for s in Arrangement.plan().solid:
		var size := Vector3(s.size[0], s.size[1], s.size[2])
		if s.kind != "wall" and not (s.kind == "wood" and size.y > 5.0 and size[size.min_axis_index()] > 1.5):
			continue
		var o := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = size - Vector3.ONE * (0.1 if s.kind == "wall" else 0.6)
		o.occluder = box
		o.position = Vector3(s.at[0], s.at[1], s.at[2])
		o.rotation.y = float(s.yaw)
		add_child(o)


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
	if not baking:
		_hide_behind_walls()            # last, because the light map knows the pieces by their names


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
	# a picture bent round the door, so that nobody can look past its edge; mirrored where it runs out
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(-19, 20):
		var a := deg_to_rad(5.3 * i)
		var u := pingpong(0.5 - i / 20.0, 1.0)
		for up in [1.0, -1.0]:
			st.set_uv(Vector2(u, 0.5 - 0.5 * up))
			st.add_vertex(Vector3(sin(a) * 34.0, up * 26.5, cos(a) * 34.0))
	q.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://assets/shop/both/street.jpg")
	m.albedo_color = Color(1.75, 1.6, 1.42)
	q.material_override = m
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.position = Vector3(-4, 17, 14)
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
	sun.light_color = Color(1.0, 0.84, 0.64)
	sun.light_energy = 7.5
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
	sun.shadow_caster_mask = LAYER_FIXED | LAYER_IN_SUN | Robot.LAYER_OWN
	sun.light_cull_mask = LAYER_FIXED | LAYER_THINGS | Robot.LAYER_OWN
	add_child(sun)
	bulb = OmniLight3D.new()
	bulb.name = "bulb"
	bulb.position = Vector3(12.5, 19.4, -3)
	bulb.light_color = Color(1.0, 0.76, 0.50)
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
	back_bulb.light_energy = 8.5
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


## Sun without shadows would shine through the walls, so then its light comes from a second light map.
func use_sun_map(on: bool) -> void:
	sun.visible = not on
	bulb.visible = not on
	back_bulb.visible = not on
	var file := Mats.path("shop", "light_sun.tres" if on else "light.tres")
	if light_map and ResourceLoader.exists(file):
		var data: LightmapGIData = load(file)
		if light_map.light_data != data:
			light_map.light_data = data


## Phones: soft shafts of light behind the slats, instead of real haze.
func show_beams(on: bool) -> void:
	if on and _beams == null:
		_beams = _make_beams()
		add_child(_beams)
	if _beams:
		_beams.visible = on


func _make_beams() -> Node3D:
	var n := Node3D.new()
	n.name = "beams"
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/beam.gdshader")
	# each shaft is a flat sheet along the sun's way, from the opening to the floor and the shelves
	var way := SUN.normalized()
	var across := Vector3.RIGHT
	for i in 9:
		var q := QuadMesh.new()
		q.size = Vector2(27.0, 34.0)
		var m := MeshInstance3D.new()
		m.mesh = q
		m.material_override = paint
		m.layers = LAYER_FIXED
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var top := Vector3(-3.0, 1.5 + i * 2.5, 17.2)
		var side := (across - way * across.dot(way)).normalized()
		m.basis = Basis(side, -way, side.cross(-way))
		m.position = top + way * 17.0
		m.set_instance_shader_parameter("strength", 1.0 if i < 4 else 0.45)
		n.add_child(m)
	return n


## Dust hanging in the sun.
func show_dust(on: bool) -> void:
	if on and _dust == null:
		_dust = GPUParticles3D.new()
		_dust.name = "dust"
		_dust.amount = 260 if forward else 90
		_dust.lifetime = 14.0
		_dust.preprocess = 14.0
		_dust.layers = LAYER_FIXED
		_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dust.visibility_aabb = AABB(Vector3(-20, -9, -16), Vector3(40, 20, 34))
		_dust.position = Vector3(-4, 9, 2)
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(17, 8, 14)
		m.gravity = Vector3.ZERO
		m.initial_velocity_min = 0.1
		m.initial_velocity_max = 0.45
		m.direction = Vector3(1, 0.4, 0)
		m.spread = 180.0
		m.turbulence_enabled = forward
		m.turbulence_noise_strength = 0.12
		m.scale_min = 0.5
		m.scale_max = 1.3
		_dust.process_material = m
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.045
		var s := StandardMaterial3D.new()
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if not forward else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		s.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		s.roughness = 1.0
		s.albedo_texture = Effects._smoke()
		s.albedo_color = Color(1, 0.95, 0.85, 0.75)
		q.material = s
		_dust.draw_pass_1 = q
		add_child(_dust)
	if _dust:
		_dust.visible = on
		_dust.emitting = on


## What shiny things mirror: only the building and furniture, never an object or a player.
func use_probes(level: int) -> void:
	if _probes.is_empty():
		for b: Array in [[Vector3(-2, 14, 0), Vector3(45, 28, 35), Vector3(-1, -4, 2)], [Vector3(0, 14, -29.5), Vector3(45, 28, 20), Vector3(0, -3, 0)], [Vector3(18, 9, 2), Vector3(9, 18.5, 31), Vector3(-1, 1, 0)]]:
			var p := ReflectionProbe.new()
			p.position = b[0]
			p.size = b[1]
			p.origin_offset = b[2]
			p.box_projection = true
			p.interior = true
			p.enable_shadows = forward
			p.cull_mask = LAYER_FIXED
			p.reflection_mask = 0xFFFFF
			p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			p.update_mode = ReflectionProbe.UPDATE_ONCE
			p.max_distance = 70.0
			p.intensity = 0.8
			p.blend_distance = 1.5
			add_child(p)
			_probes.append(p)
	for i in _probes.size():
		_probes[i].visible = i < (3 if level > 0 else 2)


## Whether light through the street door can come near this place (the door is from x -17 to 11, 23 high, at z 17.5).
static func in_sun(at: Vector3) -> bool:
	var k := (17.5 - at.z) / -SUN.z
	var x := at.x - SUN.x * k
	var y := at.y - SUN.y * k
	return at.z > -20.0 and x > -21.0 and x < 15.0 and y < 26.0


## One thing: the same node, whether it is a real thing or a player.
static func thing(kind: String, look := 0) -> MeshInstance3D:
	var m := ThingBody.new()
	m.mesh = Kinds.mesh(kind, look)
	m.add_child(_patch())
	fit_patch(m, kind)
	return m


## The soft dark patch under an object, seen only when shadows are switched off. Part of every thing and every hider alike.
static func _patch() -> MeshInstance3D:
	if _patch_paint == null:
		_patch_paint = ShaderMaterial.new()
		_patch_paint.shader = preload("res://assets/shaders/patch.gdshader")
	var p := MeshInstance3D.new()
	p.name = "patch"
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	p.mesh = q
	p.material_override = _patch_paint
	p.layers = LAYER_THINGS
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.03
	p.visible = Graphics.contact
	p.add_to_group("contact")
	return p


static func fit_patch(m: MeshInstance3D, kind: String) -> void:
	var b := Kinds.bounds(kind)
	m.get_node("patch").scale = Vector3(b.x * 1.5 + 0.25, 1, b.z * 1.5 + 0.25)
