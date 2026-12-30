class_name Robot
extends Node3D
## The wind-up tin robot: hard parts moved by simple sums, so it always fits what the player does.
## In its own player's eyes only the launcher is drawn (see view()).

const LAYER_OWN := 4                       ## seen by everybody but its own player
const HIP := 0.60
const SIZE := 0.90                         ## of the model
const LEG := 0.62

var _own := false
var _layers := 0
var energy := 100.0
var pitch := 0.0
var speed := 0.0                           ## over the floor, units a second
var on_floor := true
var up := 0.0                              ## speed upwards
var down := false                          ## the spring ran out
var winding := 0.0                         ## seconds left of being wound up
var _t := 0.0
var _walk := 0.0
var _kick := 0.0
var _slump := 0.0
var _air := 0.0
var _parts := {}
var _light := SpotLight3D.new()
var _hand: MeshInstance3D                  ## the launcher in front of its own player's eyes
var _color := -1


func _init() -> void:
	rotation.y = PI
	scale = Vector3.ONE * SIZE
	var hips := Node3D.new()
	add_child(hips)
	_parts.hips = hips
	_part("body", hips, Vector3.ZERO)
	_part("head", _parts.body, Vector3(0, 0.95, 0))
	_part("eyes", _parts.head, Vector3.ZERO)
	_part("key", _parts.body, Vector3(0, 0.50, -0.33))
	for side in ["l", "r"]:
		var x := 0.62 if side == "l" else -0.62
		_part("arm", _parts.body, Vector3(x, 0.68, 0), "arm_" + side)
		_part("forearm", _parts["arm_" + side], Vector3(0, -0.35, 0), "forearm_" + side)
		_part("leg", self, Vector3(x * 0.37, LEG, 0), "leg_" + side)
	_part("launcher", _parts.forearm_r, Vector3(0, -0.34, 0.0))
	_parts.launcher.rotation.x = PI / 2
	_light.light_color = Color(1.0, 0.72, 0.42)
	_light.light_energy = 3.0
	_light.spot_range = 14.0
	_light.spot_angle = 34.0
	_light.spot_attenuation = 1.4
	_light.spot_angle_attenuation = 1.6
	_light.shadow_enabled = false
	_light.position = Vector3(0, 0.33, 0.45)
	_light.rotation.y = PI
	_parts.head.add_child(_light)


func _part(mesh: String, to: Node3D, at: Vector3, key := "") -> void:
	var m := MeshInstance3D.new()
	m.name = key if key else mesh
	m.mesh = Mats.dress(load(Mats.path("robot", "robot_%s.res" % mesh)))
	m.position = at
	m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	m.layers = Shop.LAYER_THINGS | Shop.LAYER_IN_SUN
	to.add_child(m)
	_parts[key if key else mesh] = m


func meshes() -> Array:
	return _parts.values().filter(func(p): return p is MeshInstance3D)


func setup(color: int) -> void:
	if color == _color:
		return
	_color = color
	for m: MeshInstance3D in meshes():
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_name(i) == "robot_color":
				m.set_surface_override_material(i, Mats.find("robot_color_%d" % color))


## In the flat a robot belongs to the room it stands in, as things do.
func _dress_for_room() -> void:
	var want := LAYER_OWN if _own else (Shop.LAYER_THINGS | Shop.LAYER_IN_SUN)
	if Place.now == "flat" and not _own and is_inside_tree():
		want = Flat.thing_layers(global_position) | Flat.LAYER_ROBOTS
	if want == _layers:
		return
	_layers = want
	for m: MeshInstance3D in meshes():
		m.layers = want


## own: this device looks out of its eyes. camera: where the launcher is held.
func view(own: bool, camera: Camera3D) -> void:
	_own = own
	_layers = 0
	_dress_for_room()
	if _hand:
		_hand.queue_free()
		_hand = null
	if own and camera:
		camera.cull_mask = 0xFFFFF & ~LAYER_OWN
		_hand = _parts.launcher.duplicate()
		_hand.layers = Shop.LAYER_THINGS
		_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in _hand.mesh.get_surface_count():
			_hand.set_surface_override_material(i, _parts.launcher.get_surface_override_material(i))
		camera.add_child(_hand)


func _exit_tree() -> void:
	if _hand and is_instance_valid(_hand):
		_hand.queue_free()


func shoot() -> void:
	_kick = 1.0


func wind_down(on: bool) -> void:
	if down and not on:
		winding = 0.9
	down = on
	var eyes: MeshInstance3D = _parts.eyes
	eyes.set_surface_override_material(0, Mats.find("robot_eye_off") if on else null)
	_light.visible = not on


## Where a dart leaves the launcher.
func muzzle() -> Vector3:
	if _hand:
		return _hand.global_transform * Vector3(0, 0.09, 1.0)
	return _parts.launcher.get_global_transform_interpolated() * Vector3(0, 0.09, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var pace := clampf(speed / Config.ROBOT_SPEED, 0.0, 1.0)
	_walk += speed * delta * 2.1
	_kick = move_toward(_kick, 0.0, delta * 6.0)
	_slump = move_toward(_slump, 1.0 if down else 0.0, delta * (1.6 if down else 2.6))
	_air = move_toward(_air, 0.0 if on_floor else 1.0, delta * 9.0)
	winding = maxf(0.0, winding - delta)
	# a tin toy ticks: its pose moves in small steps that settle, not in one smooth wave
	var tick := floorf(_walk * 4.0) / 4.0 + smoothstep(0.0, 0.7, fposmod(_walk * 4.0, 1.0)) / 4.0
	var s := sin(tick) * (1.0 - _air) * (1.0 - _slump)
	var swing := lerpf(0.0, 0.75, pace)
	_parts.leg_l.rotation.x = -s * swing + _air * 0.5
	_parts.leg_r.rotation.x = s * swing - _air * 0.35
	_parts.leg_l.position.y = LEG + maxf(0.0, cos(tick)) * 0.05 * pace
	_parts.leg_r.position.y = LEG + maxf(0.0, -cos(tick)) * 0.05 * pace
	_dress_for_room()
	var idle := sin(_t * 1.7) * 0.012 * (1.0 - pace) * (1.0 - _slump)
	_parts.hips.position = Vector3(cos(tick) * 0.035 * pace, HIP + absf(sin(tick)) * 0.05 * pace + idle - _slump * 0.10, 0)
	_parts.body.rotation = Vector3(0.10 * pace + _slump * 0.55 - _air * 0.08 - winding * 0.1, s * 0.10 * pace, -cos(tick) * 0.05 * pace + sin(winding * 40.0) * 0.03 * winding)
	_parts.head.rotation = Vector3(-pitch * 0.7 * (1.0 - _slump) - 0.08 * pace + _slump * 0.45, sin(_t * 0.9) * 0.06 * (1.0 - pace) * (1.0 - _slump), 0)
	_parts.arm_l.rotation = Vector3(s * 0.7 * pace - _air * 0.9 - _slump * 0.3, 0, 0.10 + _air * 0.5)
	_parts.forearm_l.rotation.x = -0.35 - 0.3 * pace * (1.0 - _slump) + _slump * 0.2
	var aim := (-PI / 2 + 0.62 - pitch) * (1.0 - _slump) - _slump * 0.45
	_parts.arm_r.rotation = Vector3(aim * 0.55 - _kick * 0.10 - _parts.body.rotation.x, 0, -0.06)
	_parts.forearm_r.rotation.x = aim * 0.45 - 0.62 * (1.0 - _slump) - _kick * 0.18
	_parts.key.rotation.z += delta * (-22.0 if winding > 0.0 else 0.0 if down else 0.5 + energy * 0.045)
	_light.light_energy = 3.0 * (0.5 + 0.5 * clampf(energy / 40.0, 0.0, 1.0))
	if _hand:
		# smaller and nearer than it seems, so it never sticks into a wall
		var bob := Vector3(cos(tick) * 0.006, -absf(sin(tick)) * 0.008, 0) * pace + Vector3(0, idle * 0.2 - _slump * 0.16, 0)
		_hand.transform = Transform3D(Basis.from_euler(Vector3(_kick * 0.10 + _slump * 0.5, PI + 0.05, 0)).scaled(Vector3.ONE * 0.36), Vector3(0.150, -0.135, -0.27 + _kick * 0.035) + bob)
