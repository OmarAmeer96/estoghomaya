extends Node
## Photographs the shop from the 12 fixed cameras.
## godot --path . --rendering-method forward_plus|mobile res://tests/run.tscn -- --do=tools/godot/views.gd [--preset=ultra] pc|phone folder [numbers|all] [seed]
const VIEWS := [
	["corner", Vector3(-5.5, 8.6, 9.0), Vector3(-19.6, 6.8, -0.2), 52],
	["whole_front", Vector3(9.0, 17.5, 15.6), Vector3(-9.5, 6.0, -11), 68],
	["counter", Vector3(4.5, 13.0, 6.5), Vector3(13.6, 9.6, -4.5), 52],
	["from_the_floor", Vector3(-3.0, 1.9, 9.5), Vector3(3.5, 6.0, -14), 70],
	["shutter", Vector3(-8.0, 6.0, -11.0), Vector3(-2.5, 7.4, 17), 68],
	["back_shelves", Vector3(-6.5, 11.0, -3.0), Vector3(-7.5, 10.4, -16), 60],
	["fridge", Vector3(6.0, 9.5, 12.5), Vector3(20.0, 8.8, 8.0), 55],
	["sacks", Vector3(-10.0, 5.6, -3.4), Vector3(-11.2, 1.8, -12), 50],
	["store", Vector3(18.5, 13.5, -21.5), Vector3(-6.0, 5.5, -36), 66],
	["store_racks", Vector3(-9.0, 7.6, -23.5), Vector3(-10.0, 8.4, -38), 60],
	["close_shelf", Vector3(-15.6, 8.6, 3.2), Vector3(-20.6, 7.4, 1.6), 50],
	["from_the_top", Vector3(-19.0, 25.4, 8.0), Vector3(6.0, 4.0, -6.0), 62],
]
var shots := []
var frames := 0
var first := true
var out := ""
var shop: Shop
var cam := Camera3D.new()
var name_ := ""
func _ready() -> void:
	var a := preload("res://tests/run.gd").words()
	Mats.quality = a[0]
	Mats.smaller_by = 0
	Graphics.kind = "android" if a[0] == "phone" else "pc"
	out = a[1]
	var want: Array = Array(a[2].split(",")).map(func(s): return int(s)) if a.size() > 2 and a[2] != "all" else range(12)
	for i in want:
		shots.append(VIEWS[i])
	shop = Shop.new()
	shop.forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	add_child(shop)
	shop.build()
	for t in Arrangement.make(int(a[3]) if a.size() > 3 else 11):
		var m := Shop.thing(t.kind, t.look)
		m.transform = t.place
		shop.add_child(m)
	if Platform.arg("robots") != "":         # to look at the robot: two of them in the way
		for i in 2:
			var r := Robot.new()
			shop.add_child(r)
			r.setup([0, 3][i])
			r.position = [Vector3(-6.5, 0, 6.0), Vector3(-10.0, 0, 3.0)][i]
			r.rotation.y = [PI + 0.6, 0.4][i]
			r.speed = [0.0, 10.0][i]
	add_child(cam)
	cam.near = 0.1
	cam.far = 120
	cam.current = true
	Graphics.shop = shop
	Graphics.use_preset(Platform.arg("preset", "ultra"))
	Settings.auto_resolution = false
func _process(_d: float) -> void:
	if frames == 0:
		if shots.is_empty():
			OS.kill(OS.get_process_id())      # the software renderer can hang when it closes
			get_tree().quit()
			return
		var v: Array = shots.pop_front()
		name_ = v[0]
		cam.look_at_from_position(v[1], v[2])
		cam.fov = v[3]
	frames += 1
	if frames >= (int(OS.get_environment("FRAMES")) if OS.has_environment("FRAMES") else (14 if shop.forward else 4)) + (24 if first else 0):       # reflections take a while to arrive
		first = false
		frames = 0
		get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
		var view := get_tree().root.get_viewport_rid()
		var count := func(pass_: int, what: int) -> int: return RenderingServer.viewport_get_render_info(view, pass_, what)
		print("saved %-14s seen: %7d triangles %4d draw calls   shadows: %7d triangles %4d draw calls   memory: %d MB pictures" % [name_, count.call(0, 1), count.call(0, 2), count.call(1, 1), count.call(1, 2), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576])
	return
