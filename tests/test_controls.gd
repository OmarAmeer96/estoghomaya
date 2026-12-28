extends Node
## Thumbs and mouse: every finger by itself, all at once, left-handed too; and what the camera does in tight places.
var good := 0
var bad := 0
var c := Controls.new()
var w := Wish.new()
var pressed := []


func check(what: String, ok: bool) -> void:
	good += int(ok)
	bad += int(not ok)
	if not ok:
		print("  FAILED: ", what)


func touch(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = down
	c._input(e)


func drag(i: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at
	c._input(e)


func _ready() -> void:
	Platform.mouse = false
	Settings.left_handed = false
	Settings.sensitivity = 1.0
	Settings.invert_look = false
	c.wish = w
	add_child(c)
	c.playing = true
	c.lock_pressed.connect(func(): pressed.append("lock"))
	c.become_pressed.connect(func(): pressed.append("become"))
	c.whistle_pressed.connect(func(): pressed.append("whistle"))
	c.menu_wanted.connect(func(): pressed.append("menu"))
	await get_tree().process_frame
	for left in [false, true]:
		await thumbs(left)
	await mouse()
	await camera()
	print("RESULT controls: %s   (%d checks, %d failed)" % ["OK" if bad == 0 else "FAILED", good + bad, bad])
	get_tree().quit(bad)


func thumbs(left: bool) -> void:
	Settings.set_value("left_handed", left)
	c.release()
	pressed.clear()
	var s := c.size
	var stick := Vector2(s.x * (0.8 if left else 0.2), s.y * 0.7)
	var look := Vector2(s.x * (0.25 if left else 0.75), s.y * 0.25)
	var side := "left-handed: " if left else ""
	c.hunter = false
	# joystick
	touch(3, stick, true)
	drag(3, stick + Vector2(0, -c.stick_radius()))
	await get_tree().process_frame
	check(side + "forward at full speed", w.move.is_equal_approx(Vector2(0, -1)))
	# at the same time: look
	w.yaw = 0.0
	w.pitch = 0.0
	touch(1, look, true)
	drag(1, look + Vector2(-s.x / 4, 0))
	check(side + "a swipe of half a side turns 90 degrees, at once", is_equal_approx(rad_to_deg(w.yaw), Config.SWIPE_DEGREES / 2))
	# and at the same time: jump
	touch(5, c.button_place("jump"), true)
	await get_tree().process_frame
	check(side + "moving, looking and jumping together", w.jump and w.move.length() > 0.95)
	var yaw := w.yaw
	drag(5, c.button_place("jump") + Vector2(6, 3))
	check(side + "a thumb that trembles on a button turns nothing", w.yaw == yaw)
	touch(5, c.button_place("jump"), false)
	touch(3, stick, false)
	await get_tree().process_frame
	check(side + "lifting one finger stops only what it did", w.move == Vector2.ZERO and not w.jump and c._fingers.has(1))
	touch(1, look, false)
	# become, whistle, lock
	touch(2, c.button_place("become"), true)
	touch(2, c.button_place("become"), false)
	touch(2, c.button_place("whistle"), true)
	touch(2, c.button_place("whistle"), false)
	touch(2, c.button_place("lock"), true)
	check(side + "lock waits for the thumb to lift", "lock" not in pressed)
	touch(2, c.button_place("lock"), false)
	check(side + "become, whistle, lock: " + str(pressed), pressed == ["become", "whistle", "lock"])
	w.turn = 0.0
	touch(2, c.button_place("lock"), true)
	drag(2, c.button_place("lock") + Vector2(-120, 0))
	check(side + "dragging Lock turns the object", w.turn < -0.3)
	touch(2, c.button_place("lock"), false)
	check(side + "and does not lock", pressed.count("lock") == 1)
	c.locked = true
	w.turn = 0.0
	touch(2, c.button_place("lock"), true)
	drag(2, c.button_place("lock") + Vector2(-120, 0))
	check(side + "a locked object does not turn", w.turn == 0.0)
	touch(2, c.button_place("lock"), false)
	c.locked = false
	# hunter
	c.hunter = true
	touch(4, c.button_place("fire"), true)
	await get_tree().process_frame
	check(side + "hold to shoot", w.fire)
	yaw = w.yaw
	drag(4, c.button_place("fire") + Vector2(90, 0))
	check(side + "and aim with the same thumb", w.yaw != yaw and w.fire)
	touch(4, Vector2.ZERO, false)
	await get_tree().process_frame
	check(side + "let go", not w.fire)
	# everything lets go when a call comes
	touch(3, stick, true)
	c.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(side + "a phone call lets go of everything", c._fingers.is_empty() and w.move == Vector2.ZERO)
	# buttons do not cover each other and stay on the screen
	for h in [true, false]:
		c.hunter = h
		var b: Dictionary = c._buttons
		for m in b:
			check(side + m + " is on the screen", Rect2(Vector2.ZERO, s).encloses(Rect2(b[m][0] - Vector2.ONE * b[m][1], Vector2.ONE * b[m][1] * 2)))
			for n in b:
				if m != n:
					check(side + "%s and %s are apart" % [m, n], b[m][0].distance_to(b[n][0]) > b[m][1] + b[n][1])


func mouse() -> void:
	Platform.mouse = true
	Platform._args["free_mouse"] = "1"
	c.release()
	c.hunter = false
	pressed.clear()
	w.yaw = 0.0
	var e := InputEventMouseMotion.new()
	e.screen_relative = Vector2(100, 0)
	c._input(e)
	check("the mouse looks", is_equal_approx(rad_to_deg(w.yaw), -100 * Config.MOUSE_LOOK_SPEED))
	for b in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP]:
		var p := InputEventMouseButton.new()
		p.button_index = b
		p.pressed = true
		c._input(p)
	check("left click locks, the wheel turns 15 degrees", pressed == ["lock"] and is_equal_approx(rad_to_deg(w.turn), 15.0))
	for k in [KEY_E, KEY_Q, KEY_ESCAPE]:
		var p := InputEventKey.new()
		p.physical_keycode = k
		p.keycode = k
		p.pressed = true
		c._input(p)
	check("E, Q and Esc", pressed == ["lock", "become", "whistle", "menu"])
	c.menu_open = true
	w.yaw = 0.0
	c._input(e)
	check("nothing turns behind the menu", w.yaw == 0.0)
	c.menu_open = false


## The camera behind a hider, all round, in open and in tight places: never inside something, never without the player in sight.
func camera() -> void:
	c.queue_free()
	var world := World.new()
	add_child(world)
	world.build()
	world.arrange(5)
	var rig := CameraRig.new()
	add_child(rig)
	var ball := SphereShape3D.new()
	ball.radius = 0.12
	for kind in ["can", "radio", "rice_sack"]:
		var p := Player.new()
		p.own = true
		add_child(p)
		p.be_thing(kind)
		rig.follow(p)
		for at in [Vector3(-20.5, 1.05, 0.9), Vector3(-20.5, 6.55, 8.0), Vector3(-6, 0.05, 2), Vector3(16.5, 0.05, 2), Vector3(-9.4, 12.05, -15.0), Vector3(-15, 4.35, -35), Vector3(-6, 23.5, -15), Vector3(21.3, 0.05, 15.6)]:
			p.place(at, 0.0)
			rig._fresh = true
			var inside := 0
			var jumps := 0
			var last := Vector3.INF
			for i in 72:
				p.wish.yaw = i * TAU / 72
				p.wish.pitch = -0.2 + 0.4 * sin(i * 0.3)
				await get_tree().physics_frame
				rig._process(1.0 / 60)
				if world.touches(ball, Transform3D(Basis.IDENTITY, rig.global_position), Layers.WORLD):
					inside += 1
				if last != Vector3.INF and rig.global_position.distance_to(last) > 6.0:
					jumps += 1
				last = rig.global_position
			check("%s at %s: camera inside something %d times" % [kind, at, inside], inside == 0)
			check("%s at %s: camera jumps %d times" % [kind, at, jumps], jumps == 0)
		p.queue_free()
