extends Node
## Nothing that can be seen may be left out: the flat from many places as the game draws it, and again with every room and without hiding behind walls.
## xvfb-run godot --path . --rendering-method mobile --resolution 320x180 res://tests/run.tscn -- --do=tests/test_sight.gd --window --no_auto [--seed=1] [--shots=40] phone|pc
var shop: Shop
var cam := Camera3D.new()
var spots := []
var i := 0
var step := 0
var first: Image
var bad := 0
var ready_ := false


func _ready() -> void:
	Mats.quality = preload("res://tests/run.gd").words()[0]
	Mats.smaller_by = 2
	Graphics.kind = "android" if Mats.quality == "phone" else "pc"
	Place.now = Platform.arg("map", "flat")
	shop = Place.build()
	add_child(shop)
	shop.build()
	for t in Arrangement.make(int(Platform.arg("seed", "1"))):
		var m := Shop.thing(t.kind, t.look)
		m.transform = t.place
		shop.add_child(m)
	add_child(cam)
	cam.near = 0.1
	cam.far = 120
	cam.fov = 75
	cam.current = true
	Graphics.shop = shop
	Graphics.use_preset("medium")
	for p in shop._probes:
		p.visible = false
	shop.set_process(false)
	var r := RandomNumberGenerator.new()
	r.seed = int(Platform.arg("seed", "1"))
	var from := shop.views()
	for n in int(Platform.arg("shots", "40")):
		var at: Vector3 = from[r.randi() % from.size()] + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(0.8, 4.5), r.randf_range(-0.6, 0.6))
		spots.append([at, at + Vector3(r.randf_range(-1, 1), r.randf_range(-0.45, 0.25), r.randf_range(-1, 1)).normalized()])
	shop._show(4095)


func _process(_d: float) -> void:
	step += 1
	if not ready_:                           # the first pictures are still getting ready
		if step == 8:
			ready_ = true
			step = 0
			look(true)
		return
	if step == 2:
		first = get_viewport().get_texture().get_image()
		look(false)
	elif step == 4:
		var other := get_viewport().get_texture().get_image()
		for im: Image in [first, other]:           # small blocks: the edges are smoothed a little differently in every picture
			im.resize(im.get_width() / 6, im.get_height() / 6, Image.INTERPOLATE_LANCZOS)
		var wrong := 0
		for y in first.get_height():
			for x in first.get_width():
				var a := first.get_pixel(x, y)
				var b := other.get_pixel(x, y)
				wrong += int(absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25)
		var part := 100.0 * wrong / (first.get_width() * first.get_height())
		if part > 0.6:
			bad += 1
			print("  not the same: %.2f%% from %s to %s" % [part, spots[i][0], spots[i][1]])
			if Platform.arg("out") != "":
				first.save_png("%s/%02d_a.png" % [Platform.arg("out"), i])
				other.save_png("%s/%02d_b.png" % [Platform.arg("out"), i])
		i += 1
		step = 0
		if i >= spots.size():
			print("RESULT sight %s: %s   (%d of %d pictures lack something)" % [Place.now, "OK" if bad == 0 else "FAILED", bad, spots.size()])
			OS.kill(OS.get_process_id())
			return
		look(true)


## game: as the game draws it. Otherwise everything.
func look(game: bool) -> void:
	cam.look_at_from_position(spots[i][0], spots[i][1])
	get_viewport().use_occlusion_culling = game
	if game:
		shop._all_for = 0
		shop._show_from(cam)
	else:
		shop._show(4095)
		cam.cull_mask = 0xFFFFF
