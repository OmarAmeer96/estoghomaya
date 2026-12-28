class_name CameraRig
extends Camera3D
## Hiders: behind and above the object, never through a wall, never shaking. Hunters: the robot's own eyes.

var player: Player
var kick := 0.0                            ## the launcher's push, hunters only
var covers := []                           ## real things now faded because they stand in the way
var _distance := 5.0
var _hold := 0.0
var _probe := SphereShape3D.new()
var _anchor := Vector3.ZERO
var _fresh := true
var _hands: Wish


func _init() -> void:
	near = 0.05
	far = 120.0
	_probe.radius = Config.CAMERA_BALL
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## hands: who turns the camera, when it is not the player itself (somebody who only watches).
func follow(who: Player, hands: Wish = null) -> void:
	_uncover([])
	player = who
	_hands = hands
	_fresh = true
	cull_mask = 0xFFFFF
	fov = Config.HUNTER_VIEW if who and who.hunter else Config.HIDER_VIEW


func changed_size() -> void:
	_hold = 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var hands := _hands if _hands else player.wish
	var turn := Basis.from_euler(Vector3(hands.pitch, hands.yaw, 0))
	if player.hunter and _hands == null:
		fov = Config.HUNTER_VIEW
		kick = move_toward(kick, 0.0, delta * 7.0)
		global_transform = Transform3D(turn, player.eyes())
		_fresh = true
		return
	fov = Config.HIDER_VIEW
	var feet := player.get_global_transform_interpolated().origin
	var top := feet + Vector3.UP * minf(player.height() * 0.5 + 0.1, player.height())
	# up first, then back: so it never starts inside something
	var head := top + _travel(top, Vector3.UP * (player.height() * 0.5 + Config.CAMERA_LIFT))
	# rides steps and landings softly, the rest without any delay
	if _fresh:
		_anchor = head
	_anchor = Vector3(head.x, lerpf(_anchor.y, head.y, 1.0 - exp(-18.0 * delta)), head.z)
	if absf(_anchor.y - head.y) > 1.5:
		_anchor.y = head.y + signf(_anchor.y - head.y) * 1.5
	if _blocked(_anchor):
		_anchor = head
	var full: float = Config.CAMERA_DISTANCE[Kinds.size_of(player.kind) if player.kind else 1]
	var free := _travel(_anchor, turn.z * full).length()
	if _fresh:
		_distance = free
		_fresh = false
	if free < _distance:
		_distance = maxf(free, lerpf(_distance, free, 1.0 - exp(-Config.CAMERA_IN_SPEED * delta)))
		if _blocked(_anchor + turn.z * _distance):
			_distance = free
		_hold = Config.CAMERA_OUT_WAIT
	else:
		_hold -= delta
		if _hold <= 0.0:
			_distance = lerpf(_distance, free, 1.0 - exp(-Config.CAMERA_OUT_SPEED * delta))
	global_transform = Transform3D(turn, _anchor + turn.z * _distance)
	_see_through(top)


func _query(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform.origin = at
	q.collision_mask = Layers.WORLD
	return q


func _blocked(at: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_shape(_query(at), 1).is_empty()


func _travel(from: Vector3, motion: Vector3) -> Vector3:
	var q := _query(from)
	q.motion = motion
	var safe: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(q)
	return motion * maxf(0.0, safe[0] - 0.02 / maxf(motion.length(), 0.02)) if safe[0] < 1.0 else motion


## Real things and other hiders between the camera and the player fade, on this screen only.
func _see_through(at: Vector3) -> void:
	var now := []
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [player.get_rid(), player.target.get_rid()]
	for i in 5:
		var q := PhysicsRayQueryParameters3D.create(global_position, at, Layers.THINGS | Layers.HIDERS, skip)
		q.hit_from_inside = true
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		skip.append(hit.rid)
		var mesh: MeshInstance3D = hit.collider.body if hit.collider is Thing else hit.collider.get_meta("player").body
		if mesh:
			now.append(mesh)
	_uncover(now)
	for m: MeshInstance3D in now:
		if m not in covers:
			covers.append(m)
		m.transparency = move_toward(m.transparency, 0.82, 0.12)


func _uncover(keep: Array) -> void:
	for m in covers.duplicate():
		if not is_instance_valid(m):
			covers.erase(m)
		elif m not in keep:
			m.transparency = move_toward(m.transparency, 0.0, 0.12)
			if m.transparency <= 0.0:
				covers.erase(m)


func _exit_tree() -> void:
	for m in covers:
		if is_instance_valid(m):
			m.transparency = 0.0


## What is exactly in the middle of the screen: {collider, position, normal} or nothing. Hiders reach from their own place.
func looking_at(reach: float, mask := Layers.SOLID | Layers.ROBOTS) -> Dictionary:
	if not is_instance_valid(player):
		return {}
	var ahead := -global_basis.z
	var skip: Array[RID] = [player.get_rid()]
	if is_instance_valid(player.target):        # not there yet in a player's very first moment
		skip.append(player.target.get_rid())
	var start := global_position + (ahead * _distance * 0.9 if not player.hunter else Vector3.ZERO)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + ahead * reach, mask, skip))
