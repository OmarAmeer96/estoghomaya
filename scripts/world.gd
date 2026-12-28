class_name World
extends Node3D
## The shop with everything solid in it, the real things of this round, and the inside of the robots' box.
## It stays loaded all the time: the menus stand in front of it.

const INSIDE := Vector3(0, -60, 0)         ## far below: the dark inside of the cardboard box
const INSIDE_SIZE := Vector3(9, 5.2, 7)

var shop := Shop.new()
var things: Array[Thing] = []
var solids := StaticBody3D.new()
var seed_ := -1
var hideout: Node3D
var _views: Array[Vector3] = []


func build() -> void:
	name = "World"
	add_child(shop)
	shop.build()
	solids.collision_layer = Layers.WORLD
	solids.collision_mask = 0
	add_child(solids)
	for s: Dictionary in Arrangement.plan().solid:
		_solid(Vector3(s.at[0], s.at[1], s.at[2]), Vector3(s.size[0], s.size[1], s.size[2]), s.yaw, s.kind)
	_make_hideout()


func _solid(at: Vector3, size: Vector3, yaw: float, kind: String) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = at
	c.rotation.y = yaw
	c.set_meta("kind", kind)
	solids.add_child(c)


## What a dart sounds like there.
func sound_of(collider: Object, shape := 0) -> String:
	if collider is Thing:
		return Kinds.ALL[collider.kind].sound
	if collider and collider.has_meta("player"):
		var p: Player = collider.get_meta("player")
		return Kinds.ALL[p.kind].sound if p.kind else "tin"
	if collider == solids:
		var c = solids.shape_owner_get_owner(solids.shape_find_owner(shape))
		return str(c.get_meta("kind")) if c else "wall"
	return "wall"


## Puts this round's things in their places. The same seed gives the same shop on every device.
func arrange(new_seed: int) -> void:
	seed_ = new_seed
	var list := Arrangement.make(new_seed)
	while things.size() > list.size():
		things.pop_back().queue_free()
	for i in list.size():
		var t: Thing
		if i < things.size():
			t = things[i]
		else:
			t = Thing.new()
			t.name = "thing_%d" % i
			add_child(t)
			things.append(t)
		t.setup(list[i].kind, list[i].look, i)
		t.transform = list[i].place
		t.reset_physics_interpolation()


## The box from inside: dark cardboard, light only through the cracks.
func _make_hideout() -> void:
	hideout = Node3D.new()
	hideout.name = "hideout"
	hideout.position = INSIDE
	add_child(hideout)
	var s := INSIDE_SIZE
	for w: Array in [[Vector3(0, -0.1, 0), Vector3(s.x, 0.2, s.z)], [Vector3(0, s.y + 0.1, 0), Vector3(s.x, 0.2, s.z)],
			[Vector3(-s.x / 2 - 0.1, s.y / 2, 0), Vector3(0.2, s.y, s.z)], [Vector3(s.x / 2 + 0.1, s.y / 2, 0), Vector3(0.2, s.y, s.z)],
			[Vector3(0, s.y / 2, s.z / 2 + 0.1), Vector3(s.x, s.y, 0.2)], [Vector3(-s.x / 4 - 0.02, s.y / 2, -s.z / 2 - 0.1), Vector3(s.x / 2, s.y, 0.2)], [Vector3(s.x / 4 + 0.02, s.y / 2, -s.z / 2 - 0.1), Vector3(s.x / 2, s.y, 0.2)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = w[1]
		m.mesh = box
		m.position = w[0]
		m.layers = Shop.LAYER_HIDEOUT
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = _card()
		hideout.add_child(m)
		_solid(INSIDE + w[0], w[1], 0, "cardboard")
	# the light of the shop in the crack between the flaps, and under the lid
	for c: Array in [[Vector3(0, s.y / 2, -s.z / 2 - 0.12), Vector3(0.07, s.y * 0.96, 0.01)], [Vector3(-1.4, s.y - 0.03, -s.z / 2 - 0.0), Vector3(5.0, 0.035, 0.02)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = c[1]
		m.mesh = box
		m.position = c[0]
		m.layers = Shop.LAYER_HIDEOUT
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = _crack()
		hideout.add_child(m)
	var l := OmniLight3D.new()
	l.position = Vector3(0, s.y * 0.55, -s.z / 2 + 0.5)
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 0.55
	l.omni_range = 9.0
	l.light_cull_mask = Shop.LAYER_HIDEOUT | Shop.LAYER_THINGS | Robot.LAYER_OWN
	hideout.add_child(l)
	hideout.visible = false


func _card() -> Material:
	var m := ORMMaterial3D.new()
	m.albedo_texture = Mats.texture("shop", "Cardboard004", "diff")
	m.orm_texture = Mats.texture("shop", "Cardboard004", "arm")
	m.normal_enabled = true
	m.normal_texture = Mats.texture("shop", "Cardboard004", "nor")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.14
	return m


func _crack() -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(3.4, 2.5, 1.5)
	return m


## Where a robot stands: waiting inside the closed box, or in the open one in the shop.
func robot_place(i: int, waiting: bool) -> Vector3:
	var x := [-1.3, 1.3, 0.0, -1.9, 1.9][i % 5] as float
	if waiting:
		return INSIDE + Vector3(x * 1.4, 0.05, 1.2)
	var box: Array = Arrangement.plan().marks.box
	return Vector3(box[0] + x, 0.2, box[2] + (0.6 if i < 5 else -0.8))


## Free places on the floor where hiders begin, well apart.
func free_places(count: int, r: RandomNumberGenerator) -> Array:
	var all := []
	for x in range(-15, 9, 3):
		for z in range(-9, 11, 3):
			all.append(Vector3(x, 0.05, z))
	for i in range(all.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t: Vector3 = all[i]
		all[i] = all[j]
		all[j] = t
	var room := CylinderShape3D.new()
	room.radius = 1.7
	room.height = 4.0
	var out := []
	for apart in [5.0, 3.5, 0.0, 0.1]:
		if apart == 0.1:                 # a very full floor: closer to the things, too
			room.radius = 1.0
		for p: Vector3 in all:
			if out.size() < count and not touches(room, Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.1)) and out.all(func(o): return o.distance_to(p) >= maxf(apart, 0.1)):
				out.append(p)
	while out.size() < count:            # never too few; whoever stands inside another simply walks out
		out.append(out[out.size() % maxi(1, out.size() / 2)] if out.size() else Vector3(-4, 0.05, 2))
	return out


func touches(shape: Shape3D, at: Transform3D, mask := Layers.SOLID, skip: Array[RID] = []) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = at
	q.collision_mask = mask
	q.exclude = skip
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## A thing's own shape a little smaller, so that touching a neighbour is not being inside it.
static func smaller(kind: String, by: float) -> Shape3D:
	var s := Kinds.shape(kind)
	if s is BoxShape3D:
		s.size = (s.size - Vector3.ONE * by * 2).max(Vector3.ONE * 0.05)
	else:
		s.radius = maxf(s.radius - by, 0.05)
		s.height = maxf(s.height - by * 2, 0.05)
	return s


func is_free(kind: String, feet: Vector3, yaw: float, skip: Array[RID], by := 0.10) -> bool:
	return not touches(smaller(kind, by), Transform3D(Basis(Vector3.UP, yaw), feet + Vector3.UP * (Kinds.bounds(kind).y / 2 + 0.02)), Layers.SOLID, skip)


## About 30 places where a robot's eyes can be: all over the floor, on the counter, the crates and the top shelves.
func viewpoints() -> Array[Vector3]:
	if _views.is_empty():
		for p: Vector3 in [Vector3(-15, 0, 10), Vector3(-8, 0, 9), Vector3(-1, 0, 11), Vector3(12, 0, 14), Vector3(-15, 0, 2), Vector3(-7, 0, 2), Vector3(1, 0, 4), Vector3(7, 0, 3), Vector3(-14, 0, -6), Vector3(-7, 0, -7), Vector3(1, 0, -6), Vector3(7, 0, -8),
				Vector3(16.5, 0, 1), Vector3(16.5, 0, -9), Vector3(12, 0, -14.5), Vector3(5, 0, -13), Vector3(12.5, 0, -21.5), Vector3(4, 0, -23), Vector3(-4, 0, -24), Vector3(-12, 0, -26), Vector3(-5, 0, -30), Vector3(8, 0, -31), Vector3(15, 0, -28), Vector3(-14, 0, -32),
				Vector3(12, 10, -4), Vector3(-19, 23.4, 0), Vector3(-6, 23.4, -14.5), Vector3(19, 23.4, -6), Vector3(13, 11.8, -35), Vector3(-15, 19, -34.5), Vector3(20, 18.6, 8), Vector3(-5, 19, -34.5)]:
			_views.append(p + Vector3.UP * 1.9)
	return _views


## Could a hunter ever see something of this thing here?
func can_be_seen(kind: String, feet: Vector3, yaw: float, skip: Array[RID]) -> bool:
	var b := Kinds.bounds(kind)
	var turn := Basis(Vector3.UP, yaw)
	var space := get_world_3d().direct_space_state
	var parts := [Vector3(0, b.y * 0.5, 0), Vector3(0, b.y * 0.96, 0), Vector3(b.x * 0.42, b.y * 0.6, 0), Vector3(-b.x * 0.42, b.y * 0.6, 0), Vector3(0, b.y * 0.6, b.z * 0.42), Vector3(0, b.y * 0.6, -b.z * 0.42)]
	for v in viewpoints():
		for p: Vector3 in parts:
			var at: Vector3 = feet + turn * p
			if v.distance_to(at) < Config.DART_RANGE and space.intersect_ray(PhysicsRayQueryParameters3D.create(v, at, Layers.WORLD | Layers.THINGS, skip)).is_empty():
				return true
	return false
