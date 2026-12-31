class_name Flat
extends Shop
## The old Cairo flat on moving day: twelve rooms on one floor, morning sun from the street side, bulbs on their cords in the rooms behind.
## What stands where comes from tools/blender/flat.py.

const MORNING := Vector3(0.35, -0.62, -0.70)      ## the way the sun looks in from the street
## Where the sun comes in, on the outer side of the front wall: from x, to x, bottom, top
const SUN_DOORS := [[-41.0, -31.0, 0.0, 23.0], [-5.0, 5.0, 0.0, 23.0], [20.5, 29.0, 7.0, 23.0]]
const FRONT := 31.0                               ## z of that side
const SUNNY := ["salon", "dining", "bedroom", "balcony"]
const FIRST_ROOM_LAYER := 5                       ## every room has a layer of its own, so a room's walls are lit by its own lamp only
const LAYER_DARK := 1 << 17                       ## building and furniture that throw a sun shadow: the thick blocks round it all and the rooms on the street
const LAYER_ROBOTS := 1 << 18                     ## robots are drawn from everywhere, and lit like things: by the lamp of their room
const LAYER_MIRROR := 1 << 19                     ## the rooms themselves, for the mirrors, which see all of them at any time
const LAMP_REACH := 34.0

const SCENES := {
	"home": [Vector3(-21.5, 9.5, 6.5), Vector3(-44.0, 6.4, 20.0), 64],
	"join": [Vector3(-12.0, 9.5, 24.0), Vector3(9.0, 8.0, 8.0), 60],
	"lobby": [Vector3(-22.5, 10.0, -13.0), Vector3(6.0, 5.4, -4.0), 62],
	"practice": [Vector3(22.0, 9.5, 5.5), Vector3(42.0, 6.0, 22.0), 62],
	"help": [Vector3(-28.0, 9.5, -20.5), Vector3(-50.0, 7.6, -36.0), 60],
}

var lamps: Array[OmniLight3D] = []
var _lamp_rooms := []
var _pieces := {}                                 ## room: its meshes
var _seen := 0                                    ## the rooms that are drawn, one bit each
var _all_for := 90                                ## pictures for which nothing is left out: the mirrors are being filled
var _clock := 0.0
var _camera: Camera3D
var _here := ""                                   ## the room the camera is in


func _init() -> void:
	name = "Flat"


func views() -> Array:
	return Arrangement.plan().marks.views.map(func(v): return Vector3(v[0], v[1], v[2]))


func poses() -> Dictionary:
	return SCENES


func measured() -> Array:
	return [Vector3(-22.5, 11.0, -13.0), Vector3(12.0, 5.0, -3.0)]


func warm() -> Array:
	return [[Vector3(-21, 10, 8), Vector3(-45, 6, 22)], [Vector3(-12, 10, 24), Vector3(12, 8, 8)], [Vector3(22, 10, 6), Vector3(45, 6, 24)], [Vector3(-27, 10, -20), Vector3(-50, 6, -36)], [Vector3(9, 10, -19), Vector3(30, 6, -36)], [Vector3(-9, 10, -38), Vector3(0, 6, -20)], [Vector3(52, 10, -19), Vector3(42, 6, -38)], [Vector3(-10, 8, 36), Vector3(-45, 8, 36)]]


func hums() -> Array:
	return [["hum_street", Vector3(-20, 8, 40), 80.0, -13.0]]


func starts() -> Array:
	return Arrangement.plan().marks.starts.map(func(v): return Vector3(v[0], v[1], v[2]))


## The room a place belongs to; in a doorway the nearer one.
static func room_at(at: Vector3) -> String:
	var best := ""
	var far := INF
	var rooms: Dictionary = Arrangement.plan().rooms
	for r in rooms:
		var b: Array = rooms[r]
		var d := maxf(maxf(b[0] - at.x, at.x - b[2]), maxf(b[1] - at.z, at.z - b[3]))
		if d < far:
			far = d
			best = r
	return best


func apart(a: Vector3, b: Vector3) -> bool:
	return room_at(a) != room_at(b)


func corner_of(at: Vector3) -> String:
	return room_at(at)


func probe_places() -> Array:
	var out := []
	var rooms: Dictionary = Arrangement.plan().rooms
	for r in rooms:
		var b: Array = rooms[r]
		var nx := maxi(2, roundi((b[2] - b[0]) / 4.2))
		var nz := maxi(2, roundi((b[3] - b[1]) / 4.2))
		for i in nx:
			for j in nz:
				for y in [0.7, 2.6, 5.5, 9.0, 13.0, 18.0, 25.0]:
					out.append(Vector3(lerpf(b[0], b[2], (i + 0.5) / nx), y, lerpf(b[1], b[3], (j + 0.5) / nz)))
	for d in Arrangement.plan().doors:
		if d[3] == 0.0:
			for y in [0.7, 3.0, 7.0, 13.0]:
				out.append(Vector3((d[2][0] + d[2][2]) / 2.0, y, (d[2][1] + d[2][3]) / 2.0))
	return out


func fixed_lights() -> Array:
	return [sun] + lamps


func build() -> void:
	var names: Array = Arrangement.plan().rooms.keys()
	for f in ResourceLoader.list_directory(Mats.path("flat", "").trim_suffix("/")):
		if not f.ends_with(".res"):
			continue
		var g := f.get_basename()
		var m := _piece(g)
		var room := g.get_slice("_", 0)
		if room in names:
			m.layers = (LAYER_FIXED if baking else LAYER_MIRROR) | (1 << (FIRST_ROOM_LAYER + names.find(room))) | (LAYER_DARK if room in SUNNY else 0)
			_pieces.get_or_add(room, []).append(m)
		if g.ends_with("_glass") or g.ends_with("_lamp"):
			m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			if g == room:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_street()
	_keep_light_out()
	_light()
	var baked := Mats.path("flat", "light.tres")
	if ResourceLoader.exists(baked) and not baking:
		light_map = LightmapGI.new()
		light_map.name = "light_map"
		light_map.light_data = load(baked)
		add_child(light_map)
		world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	if not baking:
		_front_door()
		_hide_behind_walls()


## The frame of the flat's own front door and its step. Made here: after the light was baked, so it takes its light from the air.
func _front_door() -> void:
	var x := -55.0
	var a := -11.6                                # the opening, from here
	var b := -5.6                                 # to here
	var top := 21.0
	var wood := _plain_wood()
	for box: Array in [[Vector3(x - 0.3, top / 2.0, a - 0.35), Vector3(1.2, top, 0.86)], [Vector3(x - 0.3, top / 2.0, b + 0.35), Vector3(1.2, top, 0.86)],
			[Vector3(x - 0.3, top + 0.4, (a + b) / 2.0), Vector3(1.26, 0.9, b - a + 1.7)], [Vector3(x - 0.45, -0.1, (a + b) / 2.0), Vector3(0.94, 0.24, b - a)]]:
		var m := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = box[1]
		m.mesh = mesh
		m.position = box[0]
		m.material_override = wood
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = LAYER_MIRROR | room_layers(["entrance"])
		add_child(m)
		_pieces.entrance.append(m)


func _plain_wood() -> Material:
	var m := ORMMaterial3D.new()
	for map in [["albedo_texture", "diff"], ["orm_texture", "arm"], ["normal_texture", "nor"]]:
		m.set(map[0], Mats.texture("shop", "distressed_painted_planks", map[1]))
	m.albedo_color = Color(0.82, 0.74, 0.6)
	m.normal_enabled = true
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.09
	return m


func _piece(g: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = g
	m.mesh = Mats.dress(load(Mats.path("flat", g + ".res")))
	m.layers = LAYER_FIXED
	add_child(m)
	return m


## The camera goes on to other maps, where everything is drawn.
func _exit_tree() -> void:
	if is_instance_valid(_camera):
		_camera.cull_mask |= 0xFFFFF & ~Robot.LAYER_OWN


func _process(delta: float) -> void:
	if baking or _pieces.is_empty():
		return
	_all_for = maxi(0, _all_for - 1)
	_clock += delta
	if _all_for > 0:
		_clock = 1.0
	if _clock < 0.05:
		return
	_clock = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera:
		_show_from(camera)


## Rooms that cannot be seen from the camera's place are not drawn and their lamps are off. It goes by rooms alone, never by who is where.
func _show_from(camera: Camera3D) -> void:
	var at := camera.global_position
	var rooms: Dictionary = Arrangement.plan().rooms
	var here := room_at(at)
	var b: Array = rooms[here]
	var bits := (1 << rooms.size()) - 1
	if at.x > b[0] - 2.6 and at.x < b[2] + 2.6 and at.z > b[1] - 2.6 and at.z < b[3] + 2.6:
		var s: Array = Arrangement.plan().sights[here]
		var i := clampi(int((at.x - b[0]) / (b[2] - b[0]) * s[0]), 0, int(s[0]) - 1)
		var j := clampi(int((at.z - b[1]) / (b[3] - b[1]) * s[1]), 0, int(s[1]) - 1)
		bits = int(s[2][((0 if at.y < 9.0 else 1 if at.y < 18.0 else 2) * int(s[1]) + j) * int(s[0]) + i])
	_show(bits if _all_for == 0 else (1 << rooms.size()) - 1)          # the mirrors have to see every room, this camera does not
	_light_here(here)
	var all := ((1 << rooms.size()) - 1) << FIRST_ROOM_LAYER
	# LAYER_DARK and LAYER_IN_SUN stay: what the camera has no layer for throws no shadow either
	var mask := (camera.cull_mask & ~(all | LAYER_MIRROR)) | LAYER_DARK | LAYER_IN_SUN | (bits << FIRST_ROOM_LAYER)
	_camera = camera
	if camera.cull_mask != mask:
		camera.cull_mask = mask


## The player's own robot and the darts have layers that say nothing about the room. The lamp of the camera's room lights them, no other:
## every lamp whose light something moves in has to draw its shadows again.
func _light_here(room: String) -> void:
	if room == _here:
		return
	_here = room
	for i in lamps.size():
		var mask := room_layers([_lamp_rooms[i]]) | ((LAYER_THINGS | Robot.LAYER_OWN) if _lamp_rooms[i] == room else 0)
		if lamps[i].light_cull_mask != mask:
			lamps[i].light_cull_mask = mask
			lamps[i].shadow_caster_mask = mask


func _show(bits: int) -> void:
	if bits == _seen:
		return
	_seen = bits
	var names: Array = Arrangement.plan().rooms.keys()
	var sunny_ := SUNNY.any(func(r): return bits >> names.find(r) & 1)
	for r in _pieces:                  # the shutters of the balcony throw their stripes into the rooms behind them
		var on: bool = bits >> names.find(r) & 1 or (r == "balcony" and sunny_)
		for m: MeshInstance3D in _pieces[r]:
			m.visible = on
	for i in lamps.size():
		lamps[i].visible = bool(bits >> names.find(_lamp_rooms[i]) & 1) and sun.visible


func _street() -> void:
	super()
	var q: MeshInstance3D = get_node("street")
	q.scale = Vector3(1.55, 1.25, 0.9)
	q.position = Vector3(-20, 14, 38.4)          # its ends stay outside the front wall


## Thick blocks that only throw shadows, so that no sun slips in where two walls meet.
func _keep_light_out() -> void:
	_dark([[Vector3(0, 35.6, 0), Vector3(124, 6, 90)], [Vector3(-59.5, 16, -5), Vector3(6, 34, 74)], [Vector3(59.5, 16, -5), Vector3(6, 34, 74)], [Vector3(0, -3.6, 0), Vector3(124, 6, 90)],
			[Vector3(16.4, 16, 32.2), Vector3(7, 34, 2)], [Vector3(42.6, 16, 32.2), Vector3(26, 34, 2)], [Vector3(24.7, 3.2, 32.2), Vector3(10, 6.8, 2)], [Vector3(24.7, 28.4, 32.2), Vector3(10, 10, 2)], [Vector3(-54, 16, 32.2), Vector3(5, 34, 2)]])
	for c in get_children():
		if c.name.begins_with("dark_"):
			c.layers |= LAYER_DARK


## The layer of a thing or a hider: that of the room it is in, so that only this room's lamp lights it and it is drawn with this room.
static func thing_layers(at: Vector3) -> int:
	return room_layers([room_at(at)]) | (LAYER_IN_SUN if sunny(at) else 0)


## The layers of these rooms' walls, furniture and things.
static func room_layers(which: Array) -> int:
	var names: Array = Arrangement.plan().rooms.keys()
	return which.reduce(func(sum, r): return sum | (1 << (FIRST_ROOM_LAYER + names.find(r))), 0)


func _light() -> void:
	super()
	if not baking:                          # the sun never reaches the rooms behind: nothing there is drawn for it
		sun.shadow_caster_mask = LAYER_DARK | LAYER_IN_SUN | Robot.LAYER_OWN
		sun.light_cull_mask = room_layers(SUNNY) | LAYER_THINGS | Robot.LAYER_OWN
	sun.look_at_from_position(Vector3.ZERO, MORNING)
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 8.0
	sun.directional_shadow_max_distance = 95.0
	for old: Light3D in [bulb, back_bulb, get_node("cold")]:
		remove_child(old)
		old.free()
	for l: Array in Arrangement.plan().marks.lamps:
		var o := OmniLight3D.new()
		o.name = "lamp_%d" % lamps.size()
		o.position = Vector3(l[1], l[2], l[3])
		o.light_color = Color(1.0, 0.78, 0.53)
		o.light_energy = 10.0 * float(l[4])
		o.omni_range = LAMP_REACH
		o.omni_attenuation = 1.15
		o.light_size = 0.35
		o.shadow_enabled = true
		o.shadow_bias = 0.06
		o.shadow_normal_bias = 1.0
		o.light_bake_mode = Light3D.BAKE_DYNAMIC
		o.light_cull_mask = room_layers([l[0]])
		o.shadow_caster_mask = o.light_cull_mask
		add_child(o)
		lamps.append(o)
		_lamp_rooms.append(l[0])
	if baking:                              # what the light well and the street give through the windows
		for w: Array in [[Vector3(-41, 19, -40.6), Vector2(10, 10), 1.5, PI], [Vector3(-18, 18.5, -40.6), Vector2(6, 9), 1.6, PI], [Vector3(0.5, 18.5, -40.6), Vector2(5, 7), 1.6, PI], [Vector3(22, 17, -40.6), Vector2(8, 12), 1.5, PI],
				[Vector3(-36, 12, 30.0), Vector2(10, 22), 0.4, 0.0], [Vector3(0, 12, 30.0), Vector2(10, 22), 0.4, 0.0], [Vector3(24.7, 15, 30.0), Vector2(8, 16), 0.5, 0.0]]:
			var a := AreaLight3D.new()
			a.area_size = w[1]
			a.position = w[0]
			a.rotation.y = w[3]
			a.light_color = Color(0.86, 0.93, 1.0) if w[3] > 0.0 else Color(1.0, 0.95, 0.86)
			a.area_normalize_energy = false
			a.light_energy = w[2]
			a.area_range = 40.0
			a.light_bake_mode = Light3D.BAKE_STATIC
			add_child(a)
	var e := world.environment
	e.tonemap_exposure = 1.12
	e.volumetric_fog_density = 0.0025


func use_lamps(on: bool, _all: bool, big: float) -> void:
	for l in lamps:
		l.shadow_enabled = on
		l.light_size = big


## Sun without shadows would shine through the walls, so then all light comes from a second light map.
func use_sun_map(on: bool) -> void:
	sun.visible = not on
	for i in lamps.size():
		lamps[i].visible = not on and (_seen == 0 or bool(room_layers([_lamp_rooms[i]]) >> FIRST_ROOM_LAYER & _seen))
	var file := Mats.path("flat", "light_sun.tres" if on else "light.tres")
	if light_map and ResourceLoader.exists(file):
		var data: LightmapGIData = load(file)
		if light_map.light_data != data:
			light_map.light_data = data


## Soft shafts behind the two balcony doors and the bedroom window.
func _make_beams() -> Node3D:
	var n := Node3D.new()
	n.name = "beams"
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/beam.gdshader")
	var way := MORNING.normalized()
	for d: Array in SUN_DOORS:
		for i in 6:
			var q := QuadMesh.new()
			q.size = Vector2(d[1] - d[0], 34.0)
			var m := MeshInstance3D.new()
			m.mesh = q
			m.material_override = paint
			m.layers = LAYER_FIXED
			m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var side := (Vector3.RIGHT - way * Vector3.RIGHT.dot(way)).normalized()
			m.basis = Basis(side, -way, side.cross(-way))
			m.position = Vector3((d[0] + d[1]) / 2.0, lerpf(d[2] + 2.0, d[3] - 1.0, i / 5.0), FRONT - 1.0) + way * 17.0
			m.set_instance_shader_parameter("strength", 0.55)
			n.add_child(m)
	return n


func show_dust(on: bool) -> void:
	super(on)
	if _dust:
		_dust.position = Vector3(-18, 9, 16)
		_dust.visibility_aabb = AABB(Vector3(-38, -9, -16), Vector3(76, 20, 34))
		(_dust.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(35, 8, 13)
		_dust.amount = 380 if forward else 120


## One mirror picture for each room: only the building and furniture, never an object or a player.
func use_probes(level: int) -> void:
	var rooms: Dictionary = Arrangement.plan().rooms
	if _probes.is_empty():
		for r in ["family", "salon", "dining", "bedroom", "kitchen", "kids", "lobby", "bathroom", "entrance", "store", "laundry", "balcony"]:
			var b: Array = rooms[r]
			var p := ReflectionProbe.new()
			p.position = Vector3((b[0] + b[2]) / 2.0, 16, (b[1] + b[3]) / 2.0)
			p.size = Vector3(b[2] - b[0] + 1.6, 33, b[3] - b[1] + 1.6)
			p.origin_offset = Vector3(0, -6, 0)
			p.box_projection = true
			p.interior = r != "balcony"
			p.enable_shadows = forward
			p.cull_mask = LAYER_FIXED | LAYER_MIRROR
			p.reflection_mask = 0xFFFFF
			p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			p.update_mode = ReflectionProbe.UPDATE_ONCE
			p.max_distance = 70.0
			p.intensity = 0.8
			p.blend_distance = 0.8
			add_child(p)
			_probes.append(p)
		_all_for = 90
	for i in _probes.size():
		_probes[i].visible = i < (12 if level > 0 else 5)


## Whether the morning sun can come near this place.
static func sunny(at: Vector3) -> bool:
	if at.z > FRONT - 1.5:                       # on the balcony
		return at.z < 60.0
	var k := (FRONT - at.z) / -MORNING.z
	var x := at.x - MORNING.x * k
	var y := at.y - MORNING.y * k
	return at.z > 1.0 and y < 26.0 and SUN_DOORS.any(func(d): return x > d[0] - 3.0 and x < d[1] + 3.0 and y > d[2] - 4.5)
