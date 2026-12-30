extends Node
## Picture memory of a whole map: xvfb-run godot --path . --rendering-method forward_plus|mobile res://tests/run.tscn -- --do=tests/memory.gd --window --preset=ultra [--map=flat] pc|phone
## Textures as this machine loads them, which is the size a graphics card gets them in.
var frames := 0
func _ready() -> void:
	Mats.quality = preload("res://tests/run.gd").words()[0]
	Graphics.kind = "android" if Mats.quality == "phone" else "pc"
	Place.now = Platform.arg("map", "shop")
	var shop := Place.build()
	shop.forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	add_child(shop)
	shop.build()
	for t in Arrangement.make(11):
		var m := Shop.thing(t.kind, t.look)
		m.transform = t.place
		shop.add_child(m)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(shop.measured()[0], shop.measured()[1])
	Graphics.shop = shop
	Graphics.use_preset(Platform.arg("preset", "high"))
	Settings.auto_resolution = false


func _process(_d: float) -> void:
	frames += 1
	if frames == 6:
		print("MEMORY %s %s %s: textures %d MB, meshes %d MB, all %d MB" % [Place.now, Mats.quality, Platform.arg("preset"), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
		OS.kill(OS.get_process_id())
