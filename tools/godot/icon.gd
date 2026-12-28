extends Node3D
## Photographs what the icon shows: a robot looking for the object with the hat behind its back. Then tools/icon.py puts it on its background.
## xvfb-run godot --path . --resolution 1024x1024 --rendering-method forward_plus res://tests/run.tscn -- --do=tools/godot/icon.gd --window OUT.png
var n := 0
var e: WorldEnvironment
func _ready() -> void:
	Mats.quality = "pc"
	var v := get_tree().root
	v.msaa_3d = Viewport.MSAA_8X
	e = WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(1, 0.94, 0.86)
	e.environment.ambient_light_energy = 0.55
	e.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.tonemap_exposure = 1.25
	add_child(e)
	for l: Array in [[Vector3(-0.6, -0.7, -0.9), 2.6, Color(1, 0.93, 0.80)], [Vector3(0.9, -0.3, 0.5), 1.6, Color(1, 0.72, 0.42)]]:
		var d := DirectionalLight3D.new()
		d.look_at_from_position(Vector3.ZERO, l[0])
		d.light_energy = l[1]
		d.light_color = l[2]
		d.shadow_enabled = true
		add_child(d)
	var r := Robot.new()
	add_child(r)
	r.setup(0)
	r.position = Vector3(-0.25, 0, 0.5)
	r.rotation.y = 0.30
	var t := Shop.thing("tea_box")
	t.position = Vector3(0.62, 0.75, -1.3)
	t.rotation.y = -0.3
	add_child(t)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 13.5
	c.look_at_from_position(Vector3(0.3, 2.5, 9.6), Vector3(0.10, 1.72, 0))
	c.current = true
func _process(_d: float) -> void:
	n += 1
	if n in [12, 24]:              # once before black and once before white: the difference tells what is see-through
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(preload("res://tests/run.gd").words()[0] + (".black.png" if n == 12 else ".white.png"))
		e.environment.background_color = Color.WHITE * 8
		if n == 24:
			OS.kill(OS.get_process_id())
