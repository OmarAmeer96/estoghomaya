class_name Thing
extends StaticBody3D
## A real thing on a shelf. It is drawn by the same node, mesh and surfaces as a player who looks like it.

var kind := ""
var look := 0
var number := 0                            ## its place in this round's arrangement, the same on every device
var body: MeshInstance3D
var _shape := CollisionShape3D.new()
var _wobble: Tween


func setup(kind_: String, look_: int, number_: int) -> void:
	kind = kind_
	look = look_
	number = number_
	collision_layer = Layers.THINGS
	collision_mask = 0
	if body == null:
		body = Shop.thing(kind, look)
		add_child(body)
		add_child(_shape)
	body.mesh = Kinds.mesh(kind, look)
	Shop.fit_patch(body, kind)
	body.basis = Basis.IDENTITY
	body.transparency = 0.0
	_shape.shape = Kinds.shape(kind)
	_shape.position.y = Kinds.bounds(kind).y / 2


func wobble(from: Vector3) -> void:
	_wobble = Thing.shake(self, body, from, _wobble)


## The same reaction for a real thing and for a hider: rocks away from the shot and settles.
static func shake(owner_: Node, mesh: Node3D, from: Vector3, old: Tween) -> Tween:
	if old:
		old.kill()
	var away: Vector3 = owner_.global_basis.inverse() * (owner_.global_position - from)
	away.y = 0.0
	var axis := Vector3.UP.cross(away.normalized()) if away.length() > 0.01 else Vector3.RIGHT
	var t: Tween = mesh.create_tween()
	t.tween_method(func(k: float): mesh.basis = Basis(axis, sin(k * 26.0) * 0.12 * (1.0 - k) * (1.0 - k)), 0.0, 1.0, 0.55)
	t.tween_callback(func(): mesh.basis = Basis.IDENTITY)
	return t
