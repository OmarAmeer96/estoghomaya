class_name Player
extends CharacterBody3D
## Somebody in the shop: a hider, who looks like a thing, or a robot. This device moves its own player;
## all others follow what the network tells.

signal landed(speed: float)
signal stepped()                           ## a tin foot, or an object scraping along

var id := 0
var own := false                           ## moved by this device
var hunter := false
var wish := Wish.new()
var kind := ""
var look := 0
var locked := false
var active := true                         ## may move
var facing := 0.0                          ## the way the object is turned
var color := 0

var body: MeshInstance3D                   ## as a hider
var robot: Robot                           ## as a hunter
var target := AnimatableBody3D.new()       ## what others can hit and bump into: exactly the thing's own shape
var _shape := CollisionShape3D.new()       ## for walking: a plain cylinder, so it never catches on edges
var _target_shape := CollisionShape3D.new()
var _air := 0.0                            ## seconds since the floor
var _jump_wanted := 9.0                    ## seconds since jump was pressed
var _held := false
var _fall := 0.0
var _walked := 0.0
var _wobble: Tween


func _init() -> void:
	add_child(_shape)
	target.sync_to_physics = false
	target.collision_mask = 0
	target.add_child(_target_shape)
	add_child(target)
	target.set_meta("player", self)
	collision_layer = 0
	collision_mask = Layers.SOLID
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.3
	safe_margin = 0.02
	max_slides = 5
	floor_block_on_wall = false


func _ready() -> void:
	add_collision_exception_with(target)


func height() -> float:
	return Config.ROBOT_HEIGHT if hunter else Kinds.bounds(kind).y


func radius() -> float:
	if hunter:
		return Config.ROBOT_RADIUS
	var b := Kinds.bounds(kind)
	return minf(b.x, b.z) / 2


func speed() -> float:
	return Config.ROBOT_SPEED if hunter else float(Config.HIDER_SPEED[Kinds.size_of(kind)])


## Turns into a thing.
func be_thing(kind_: String, look_ := 0) -> void:
	hunter = false
	kind = kind_
	look = look_
	if robot:
		robot.queue_free()
		robot = null
	if body == null:
		body = Shop.thing(kind, look)
		add_child(body)
	else:
		body.mesh = Kinds.mesh(kind, look)
		Shop.fit_patch(body, kind)
	body.basis = Basis.IDENTITY
	body.visible = true
	_target_shape.shape = Kinds.shape(kind)
	_target_shape.position.y = Kinds.bounds(kind).y / 2
	target.collision_layer = Layers.HIDERS
	_fit()


func be_robot(color_: int) -> void:
	hunter = true
	locked = false
	color = color_
	kind = ""
	if body:
		body.queue_free()
		body = null
	if robot == null:
		robot = Robot.new()
		add_child(robot)
	robot.setup(color)
	var c := CylinderShape3D.new()
	c.radius = 0.8
	c.height = Config.ROBOT_HEIGHT
	_target_shape.shape = c
	_target_shape.position.y = Config.ROBOT_HEIGHT / 2
	target.collision_layer = Layers.ROBOTS
	_fit()


func _fit() -> void:
	var c := CylinderShape3D.new()
	c.radius = radius() * 0.98
	c.height = height() * 0.98
	_shape.shape = c
	_shape.position.y = height() / 2 + 0.01


## Out of the round: not seen, not hit.
func vanish() -> void:
	active = false
	locked = false
	visible = false
	target.collision_layer = 0


func active_or_seen() -> bool:
	return visible


## For others: their steps are worked out from how far they were moved.
func follow_steps(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z).length()
	if not visible or locked or flat < 1.0 or not bool(get_meta("floor", true)):
		return
	_walked += flat * delta
	if _walked > (1.9 if hunter else 2.6):
		_walked = 0.0
		var m := get_parent() as Match
		if m:
			m.step_of(self)


func appear() -> void:
	active = true
	visible = true
	target.collision_layer = Layers.ROBOTS if hunter else Layers.HIDERS


func wobble(from: Vector3) -> void:
	if body:
		_wobble = Thing.shake(self, body, from, _wobble)


func place(at: Vector3, yaw: float) -> void:
	global_position = at
	facing = yaw
	_show_facing()
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _show_facing() -> void:
	# the whole node turns, so the shape others hit turns with the picture
	rotation.y = facing


## Which way the object must be drawn is part of the node, so a locked one is as still as any real thing.
func _physics_process(delta: float) -> void:
	if not own or not is_inside_tree():
		return
	if locked or not active:
		velocity = Vector3.ZERO
		_jump_wanted = 9.0
		wish.turn = 0.0
		return
	_jump_wanted = 0.0 if wish.jump and not _held else _jump_wanted + delta
	_held = wish.jump
	var on_ground := is_on_floor()
	_air = 0.0 if on_ground else _air + delta
	var want := Vector3(wish.move.x, 0, wish.move.y).rotated(Vector3.UP, wish.yaw) * speed()
	var flat := Vector3(velocity.x, 0, velocity.z)
	var time := Config.FULL_SPEED_SECONDS if want.length() > flat.length() * 0.7 else Config.STOP_SECONDS
	flat = flat.move_toward(want, speed() / time * (1.0 if on_ground else Config.AIR_CONTROL) * delta)
	var up := velocity.y
	if on_ground and up <= 0.0:
		up = -0.5
	else:
		up -= Config.GRAVITY * (Config.FALL_FASTER if up < 0.0 else 1.0) * delta
	if _jump_wanted < Config.JUMP_EARLY_SECONDS and _air < Config.COYOTE_SECONDS:
		up = sqrt(2.0 * Config.GRAVITY * (Config.ROBOT_JUMP if hunter else Config.HIDER_JUMP))
		_jump_wanted = 9.0
		_air = 9.0
	velocity = Vector3(flat.x, up, flat.z)
	_fall = minf(up, _fall)
	if on_ground:
		_step_up(flat, delta)
	var was := global_position
	move_and_slide()
	if is_on_floor() and _fall < -8.0:
		landed.emit(-_fall)
	if is_on_floor():
		_fall = 0.0
	# the way it is turned
	if hunter:
		facing = wish.yaw
	else:
		facing = wrapf(facing + wish.turn, -PI, PI)
		if flat.length() > 1.0:
			facing = lerp_angle(facing, atan2(flat.x, flat.z), 1.0 - exp(-Config.TURN_EASE * delta))
	wish.turn = 0.0
	_show_facing()
	if is_on_floor():
		_walked += Vector2(global_position.x - was.x, global_position.z - was.z).length()
		if _walked > (1.9 if hunter else 2.6):
			_walked = 0.0
			stepped.emit()
	if global_position.y < -20.0:            # can only happen if something goes very wrong
		place(Vector3(0, 0.1, 4), facing)


## Low edges are walked up, not bumped into.
func _step_up(flat: Vector3, delta: float) -> void:
	if flat.length() < 0.5:
		return
	var ahead := flat * delta + flat.normalized() * 0.08
	if not test_move(global_transform, ahead):
		return
	for h: float in [0.2, 0.4, Config.STEP_HEIGHT]:
		var up := global_transform.translated(Vector3.UP * h)
		if test_move(global_transform, Vector3.UP * h):
			return
		if not test_move(up, ahead):
			var hit := KinematicCollision3D.new()
			if test_move(up.translated(ahead), Vector3.DOWN * h, hit) and hit.get_normal().y > 0.6:
				global_position.y += h - hit.get_travel().length() + 0.01
			return


## The middle of it, for the camera and for shots.
func middle() -> Vector3:
	return get_global_transform_interpolated().origin + Vector3.UP * height() * 0.5


func eyes() -> Vector3:
	return get_global_transform_interpolated().origin + Vector3.UP * 1.86
