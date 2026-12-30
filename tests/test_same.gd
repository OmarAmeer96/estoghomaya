extends Node
## A hidden player must look exactly like a real object. Photographs 20 places twice, with the real thing and with a locked
## player in its place, and once more with the real thing to know how much two pictures differ anyway.
## xvfb-run godot --path . --rendering-method forward_plus|mobile res://tests/run.tscn -- --do=tests/test_same.gd [--set=phone] [--map=flat] [--preset=low|medium|high|ultra] [folder for pictures]
var world: World
var cam := Camera3D.new()
var worst := 0.0
var bad := []
const SPOTS := 20


func _ready() -> void:
	seed(4)
	Place.now = Platform.arg("map", "shop")
	world = World.new()
	world.shop.forward = Graphics.forward
	add_child(world)
	world.build()
	world.arrange(4711)
	Graphics.shop = world.shop
	Graphics.apply()
	if world.shop.fan:
		world.shop.fan.visible = false
	if world.shop._dust:
		world.shop._dust.visible = false            # it moves by itself
	add_child(cam)
	cam.fov = 40
	cam.near = 0.05
	cam.current = true
	for i in 40:                                 # until reflections and textures have settled
		await get_tree().process_frame
	await _run()
	print("RESULT same %s %s %s: %s   (%d places, largest difference beyond the usual noise %.3f of 255)" % [Place.now, Graphics.kind, Settings.preset, "OK" if bad.is_empty() else "FAILED " + str(bad), SPOTS, worst])
	OS.kill(OS.get_process_id())


func _shot() -> Image:
	# TAA and FSR shake the camera a little in a fixed rhythm (16 frames, or 17 at this size). Pictures are taken at the same beat.
	for i in (51 if get_tree().root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 else 32 if Graphics.forward else 6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func _difference(a: Image, b: Image) -> Array:
	var small_a := a.duplicate()              # half the size: the edges of a still picture always tremble a little
	var small_b := b.duplicate()
	small_a.resize(a.get_width() / 2, a.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	small_b.resize(b.get_width() / 2, b.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	var x: PackedByteArray = small_a.get_data()
	var y: PackedByteArray = small_b.get_data()
	var sum := 0
	var most := 0
	for i in x.size():
		var d := absi(x[i] - y[i])
		sum += d
		most = maxi(most, d)
	return [float(sum) / x.size(), most]


func _run() -> void:
	var kinds := {}
	var picks: Array[Thing] = []
	for t in world.things:                       # different kinds first
		if picks.size() < SPOTS and not kinds.has(t.kind):
			kinds[t.kind] = true
			picks.append(t)
	var space := world.get_world_3d().direct_space_state
	await get_tree().physics_frame
	await get_tree().physics_frame
	for n in picks.size():
		var t := picks[n]
		var b := Kinds.bounds(t.kind)
		var middle := t.global_position + Vector3.UP * b.y / 2
		var eye := middle + Vector3(0, 1, 3)
		var free := -1.0
		for i in 16:                              # from where it can be seen
			var dir := Vector3(cos(i * TAU / 16), 0.35, sin(i * TAU / 16)).normalized()
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle, middle + dir * (3.0 + b.length() * 1.2), Layers.WORLD | Layers.THINGS, [t.get_rid()]))
			var far: float = (3.0 + b.length() * 1.2) if hit.is_empty() else middle.distance_to(hit.position) - 0.2
			if far > free:
				free = far
				eye = middle + dir * far
		cam.look_at_from_position(eye, middle)
		var real := await _shot()
		var again := await _shot()
		var p := Player.new()
		add_child(p)
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		p.be_thing(t.kind, t.look)
		p.place(t.global_position, t.rotation.y)
		p.locked = true
		t.visible = false
		var player := await _shot()
		t.visible = true
		p.queue_free()
		var usual := _difference(real, again)
		var seen := _difference(real, player)
		var beyond: float = seen[0] - usual[0]
		worst = maxf(worst, beyond)
		if beyond > 0.25 or seen[1] > usual[1] + 40:
			bad.append("%s: mean %.2f against %.2f, most %d against %d" % [t.kind, seen[0], usual[0], seen[1], usual[1]])
		var w := preload("res://tests/run.gd").words()
		if w.size():
			real.save_png("%s/%s_%s_%d_thing.png" % [w[0], Graphics.kind, Settings.preset, n])
			player.save_png("%s/%s_%s_%d_player.png" % [w[0], Graphics.kind, Settings.preset, n])
