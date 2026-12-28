class_name Effects
extends Node3D
## Darts, puffs of dust and small chips, all made at the start and used again and again: nothing is created during a match.

const DARTS := 24
const PUFFS := 10
const CHIPS := 16

class Dart:
	var node: MeshInstance3D
	var from: Vector3
	var to: Vector3
	var normal: Vector3
	var time := 0.0
	var long := 0.1
	var soft := false                    ## falls off things and hiders alike; stays on walls and furniture for a moment
	var arrived := false
	var then: Callable
	var spin := Vector3.ZERO
	var speed := Vector3.ZERO

var _darts: Array[Dart] = []
var _puffs: Array[GPUParticles3D] = []
var _chips: Array[GPUParticles3D] = []
var _next := [0, 0, 0]


func _init() -> void:
	name = "Effects"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func build() -> void:
	for i in DARTS:
		var d := Dart.new()
		d.node = MeshInstance3D.new()
		d.node.mesh = Mats.dress(load(Mats.path("robot", "robot_dart.res")))
		d.node.layers = Shop.LAYER_THINGS
		d.node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		d.node.visible = false
		add_child(d.node)
		_darts.append(d)
	for i in PUFFS:
		_puffs.append(_cloud(26, 1.1, 1.5, 2.6, 0.5))
	for i in CHIPS:
		_chips.append(_cloud(8, 0.45, 0.35, 2.2, 0.35))


func _cloud(count: int, life: float, size: float, speed: float, alpha: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = count
	g.lifetime = life
	g.one_shot = true
	g.explosiveness = 0.95
	g.emitting = false
	g.layers = Shop.LAYER_THINGS
	g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(-Vector3.ONE * 5, Vector3.ONE * 10)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = size * 0.35
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = speed * 0.3
	m.initial_velocity_max = speed
	m.damping_min = speed * 1.0
	m.damping_max = speed * 1.6
	m.gravity = Vector3(0, -0.6, 0)
	m.angle_min = -180
	m.angle_max = 180
	m.scale_min = 0.6
	m.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.25, 0.85))
	grow.add_point(Vector2(1, 1.25))
	var gt := CurveTexture.new()
	gt.curve = grow
	m.scale_curve = gt
	var fade := Gradient.new()
	fade.set_color(0, Color(0.50, 0.44, 0.36, alpha))
	fade.set_color(1, Color(0.46, 0.41, 0.34, 0.0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL      # by corner it would miss the light of the probes and turn black
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = _smoke()
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a fog right in front of the eyes
	paint.distance_fade_min_distance = 1.0
	paint.distance_fade_max_distance = 5.0
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	q.material = paint
	g.draw_pass_1 = q
	add_child(g)
	return g


static var _smoke_picture: Texture2D
static func _smoke() -> Texture2D:
	if _smoke_picture == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.045
		n.fractal_octaves = 4
		var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf((1.0 - r) * 1.5 + n.get_noise_2d(x, y) * 0.9 - 0.15, 0.0, 1.0) * clampf((1.0 - r) * 3.0, 0.0, 1.0)
				im.set_pixel(x, y, Color(1, 1, 1, a))
		im.generate_mipmaps()
		_smoke_picture = ImageTexture.create_from_image(im)
	return _smoke_picture


func dart(from: Vector3, to: Vector3, normal: Vector3, soft: bool, then: Callable) -> void:
	var d := _darts[_next[0]]
	_next[0] = (_next[0] + 1) % DARTS
	d.from = from
	d.to = to
	d.normal = normal
	d.soft = soft
	d.then = then
	d.time = 0.0
	d.arrived = false
	d.long = maxf(from.distance_to(to) / Config.DART_SPEED, 0.02)
	d.node.visible = true
	d.node.transparency = 0.0
	if from.distance_to(to) > 0.05:
		d.node.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	d.node.scale = Vector3.ONE


func puff(at: Vector3, size: float) -> void:
	var g := _puffs[_next[1]]
	_next[1] = (_next[1] + 1) % PUFFS
	g.global_position = at
	g.scale = Vector3.ONE * size
	g.restart()


func dust(at: Vector3, normal: Vector3) -> void:
	var g := _chips[_next[2]]
	_next[2] = (_next[2] + 1) % CHIPS
	g.global_position = at + normal * 0.12
	g.restart()


func box_opens(world: World) -> void:
	puff(world.robot_place(2, false) + Vector3(0, 2.0, -3.4), 1.8)


func _process(delta: float) -> void:
	for d in _darts:
		if not d.node.visible:
			continue
		d.time += delta
		if not d.arrived:
			d.node.global_position = d.from.lerp(d.to, minf(d.time / d.long, 1.0))
			if d.time >= d.long:
				d.arrived = true
				d.time = 0.0
				if d.then.is_valid():
					d.then.call()
				if d.normal == Vector3.ZERO:
					d.node.visible = false
				# a foam dart: bounces off and falls
				var back := (d.from - d.to).normalized()
				d.speed = back * 3.0 + d.normal * 2.0 + Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1))
				d.spin = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
			continue
		if d.time < (0.0 if d.soft else 2.5):
			continue
		d.speed.y -= 30.0 * delta
		d.node.global_position += d.speed * delta
		d.node.rotation += d.spin * delta
		var gone := d.time - (0.0 if d.soft else 2.5)
		d.node.scale = Vector3.ONE * clampf(1.6 - gone * 2.0, 0.01, 1.0)
		if gone > 0.8:
			d.node.visible = false
