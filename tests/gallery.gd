extends Node
## Photographs every screen of the real game, one after the other, with three other copies in the room. tests/gallery.sh starts it all.
## --bot=gallery --out=FOLDER --players=N
var main: Node
var out := ""                 # --round_only: no menus. --hunter_only: only the hunter's half of the round
var number := 0
var warm := false              # the reflections have arrived


func _ready() -> void:
	out = Platform.arg("out")
	DirAccess.make_dir_recursive_absolute(out)
	_run()


var shooting := false
func _process(_d: float) -> void:
	if number > 0 or Platform.arg("round_only") != "":
		get_viewport().disable_3d = not shooting            # changed settings would switch it on again


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(what: Callable, longest := 60.0) -> bool:
	var end := Time.get_ticks_msec() + longest * 1000
	while not what.call():
		if Time.get_ticks_msec() > end:
			print("GALLERY waited too long")
			return false
		await get_tree().process_frame
	return true


func _shot(name_: String, pause := 0.8) -> void:
	if Platform.arg("round_only") != "" and main.game == null and name_ not in ["room"]:
		return
	await _wait(pause)
	# Without a graphics card one picture of the shop takes seconds. So the shop is drawn only for the picture, while time nearly stands still.
	Engine.time_scale = 0.01
	shooting = Platform.arg("blind") == ""
	get_viewport().disable_3d = not shooting
	for i in (3 if get_viewport().disable_3d else (14 if Graphics.forward else 5) + (0 if number or warm else 26)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	number += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, number, name_], 0.93)
	print("GALLERY ", name_)
	shooting = false
	Engine.time_scale = 1.0


func _run() -> void:
	await _until(func(): return main.screen == "home")
	await _shot("home", 2.0)
	for page in ["join", "practice", "help"]:
		main.call("show_" + page)
		await _shot(page, 1.6)
	main.show_home()
	for i in 5:
		SettingsPage.last = i
		main._settings()
		await _shot("settings_" + ["general", "controls", "graphics", "sound", "about"][i], 1.0)
		for c in main.ui.get_children():
			if c is SettingsPage:
				c.queue_free()
		await get_tree().process_frame
	main._message(tr("NET_NOT_REACHED"), [tr("NET_HELP_1"), tr("NET_HELP_2"), tr("NET_HELP_3")])
	await _shot("message", 1.0)
	for c in main.ui.get_children():
		if c.name == "message":
			c.queue_free()
	if number == 0:                             # the slow part before anybody is in the room, who would take the silence for a lost Wi-Fi
		shooting = true
		for i in 28:
			await get_tree().process_frame
		shooting = false
		warm = true
	main._create()
	await _until(func(): return Room.members.size() >= int(Platform.arg("players", "4")), 120)
	if Platform.arg("hunter_only") == "":
		await _hider()
	var g: Match = main.game
	# hunting
	Platform._args["hunter"] = "host"
	Room.start()
	await _until(func(): return main.game and main.game != g and main.game.stage == Match.CARD, 90)
	g = main.game
	await _shot("card_hunter", 0.9)
	await _until(func(): return g.stage == Match.HIDE)
	await _shot("box_waiting", 2.5)
	await _until(func(): return g.stage == Match.HUNT)
	await _wait(1.2)
	g.me.wish.move = Vector2(0, -1)
	await _wait(1.3)
	g.me.wish.move = Vector2.ZERO
	await _shot("hunt_hunter", 0.4)
	g.me.wish.yaw += 0.9
	g.me.wish.fire = true
	await _shot("hunt_shooting", 0.5)
	await _until(func(): return g.energy <= 0.0, 20)
	await _shot("hunt_spring_empty", 0.6)
	g.me.wish.fire = false
	print("GALLERY done")
	OS.kill(OS.get_process_id())


func _hider() -> void:
	await _shot("room", 1.6)
	# hiding
	Platform._args["hunter"] = "other"
	Room.start()
	await _until(func(): return main.game and main.game.stage == Match.CARD, 90)
	await _shot("card_hider", 0.9)
	await _until(func(): return main.game.stage == Match.HIDE)
	var g: Match = main.game
	await _aim(g)
	await _shot("hide_choosing", 0.5)
	g.become()
	await _wait(0.6)
	g.toggle_lock()
	g.me.wish.pitch = -0.25
	await _shot("hide_locked", 0.8)
	await _until(func(): return g.stage == Match.HUNT)
	await _shot("hunt_hider", 1.5)
	main.hud.open_menu(true)
	await _shot("menu", 0.8)
	main.hud.open_menu(false)
	g.rules.left = 1.0                          # nobody wants to wait four minutes
	await _until(func(): return main.screen == "result", 400)
	await _shot("result_flight", 2.6)
	await _until(func(): return main._result_ui and main._result_ui.has_node("scores"), 60)
	await _shot("scores", 1.8)


## Turns until an object is in the middle.
func _aim(g: Match) -> void:
	g.me.wish.pitch = -0.30
	for i in 160:
		g.me.wish.yaw += 0.08
		await get_tree().physics_frame
		await get_tree().physics_frame
		if not g.pointing.is_empty() and i > 12:
			return
