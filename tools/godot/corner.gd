extends SceneTree
## Step 1 of the build order: one perfect corner. godot --script tools/godot/corner.gd --rendering-method forward_plus -- pc|phone out.png [w h]
const THINGS := [["biscuit_tin", -20.6, 6.35, -1.2, 0.5], ["tea_tin", -20.9, 6.35, 1.7, 1.2], ["tea_tin", -20.2, 6.35, 3.2, 1.9], ["alarm_clock", -19.6, 6.35, 0.6, 1.35], ["oil_lantern", -20.3, 11.3, -0.6, 0.9], ["tea_box", -20.0, 11.3, 1.1, 1.75], ["tea_box", -20.1, 11.3, 1.95, 1.5], ["can", -19.6, 11.3, 2.9, 1.2], ["can", -20.3, 11.3, 3.4, 2.2, 1], ["soda_bottle", -20.4, 11.3, 4.2, 0.9], ["soda_bottle", -19.8, 11.3, 4.95, 2.0, 1], ["enamel_pot", -20.4, 6.35, 5.6, 1.1], ["radio", -20.6, 11.3, -3.6, 1.45], ["kettle", -20.4, 6.35, -4.0, 2.3], ["rice_sack", -16.6, 0, -1.2, 1.35], ["bottle_crate", -15.6, 0, 3.8, 1.75], ["detergent_box", -20.0, 1.0, 5.9, 1.6], ["detergent_box", -20.1, 1.0, 7.9, 1.45], ["oil_tin", -20.3, 1.0, 2.4, 1.6], ["paint_bucket", -20.3, 1.0, -2.2, 0.3], ["sweets_jar", -20.2, 6.35, 7.6, 0], ["coffee_pot", -20.0, 11.3, 6.6, 0.4], ["wooden_stool", -11.6, 0, 0.4, 0.4], ["tuna_tin", -20.0, 15.9, 0.5, 1], ["tuna_tin", -20.0, 16.32, 0.55, 2], ["matchbox", -19.9, 15.9, 2.0, 1.5], ["bulb_box", -20.0, 15.9, 3.2, 1.7], ["soap_bar", -20, 15.9, 4.6, 1.5], ["tea_glass", -11.6, 4.37, 0.4, 0]]
var frames := 0
var file := "user://corner.png"
var shop: Shop
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	Mats.quality = a[0]
	file = a[1]
	root.size = Vector2i(int(a[2]), int(a[3])) if a.size() > 3 else Vector2i(1600, 900)
	shop = Shop.new()
	shop.forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	root.add_child(shop)
	shop.build()
	for t in THINGS:
		var m := Shop.thing(t[0], t[5] if t.size() > 5 else 0)
		m.position = Vector3(t[1], t[2], t[3])
		m.rotation.y = t[4]
		shop.add_child(m)
	var c := Camera3D.new()
	c.fov = 52
	c.near = 0.1
	c.far = 150
	root.add_child(c)
	c.look_at_from_position(Vector3(-5.5, 8.6, 9.0), Vector3(-19.6, 6.6, -0.2))
	c.current = true
	if shop.forward:
		root.use_taa = true
	else:
		root.msaa_3d = Viewport.MSAA_4X
func _process(_d: float) -> bool:
	frames += 1
	if frames == (24 if shop.forward else 4):
		root.get_texture().get_image().save_png(file)
		print("saved ", file, "  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		return true
	return false
