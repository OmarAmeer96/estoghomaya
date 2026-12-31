extends Node
## Loading, the menus in front of the shop, and the way from Home through a round and back.

signal map_ready()

var world: World
var effects: Effects
var camera := CameraRig.new()
var game: Match
var hud: Hud
var ui := CanvasLayer.new()
var screen := ""                           ## home, join, lobby, practice, help, game, result, loading, message
var _now: Control                          ## the page on show
var _shade: TextureRect
var _dark: ColorRect                       ## for a moment, instead of flying through a wall
var _next: Array                           ## where the camera of the page goes after that moment
var _pose := Vector3.ZERO
var _aim := Vector3(0, 6, -10)
var _want: Array = Shop.POSES.home
var _t := 0.0
var _join_note: Label
var _join_list: VBoxContainer
var _roster: VBoxContainer
var _fly: Tween
var _result_ui: Control
var _loading: Control
var _steps: Array[Label] = []              ## while an online room is joined
var _cover: ColorRect                      ## hides the place while another one is being loaded
var _changing := false
var _places: Places
var _bar: ProgressBar
var _missed := false                       ## a friend could not connect to this online room


func _ready() -> void:
	ui.layer = 10
	add_child(ui)
	_shade = TextureRect.new()
	_shade.texture = _side_shade()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_shade)
	_dark = ColorRect.new()
	_dark.color = Color(0.05, 0.04, 0.03, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_dark)
	Net.rooms_changed.connect(_list_rooms)
	Room.roster_changed.connect(_show_roster)
	Room.roster_changed.connect(func(): _use_map(Room.map))
	Room.round_begins.connect(_on_round)
	Room.go.connect(func():
		if game:
			game.begin()
			hud.show_card())
	Room.event.connect(func(e): if game: game.on_event(e))
	Room.shot_seen.connect(func(s): if game: game.show_shot(s))
	Room.lock_answer.connect(func(ok, why): if game: game.on_lock_answer(ok, why))
	Room.to_lobby.connect(func(why):
		_end_game()
		show_lobby()
		if why:
			_message(tr(why)))
	Room.ended.connect(_on_ended)
	Net.step.connect(_show_step)
	Net.missed.connect(func():
		_missed = true
		_show_roster())
	Settings.changed.connect(func(k):
		if k == "language":
			get_window().title = tr("GAME_NAME")
			if screen == "home":
				show_home.call_deferred())
	Platform.back_pressed.connect(_on_back)
	get_window().title = tr("GAME_NAME")
	await _load()
	show_home()
	_auto()


func _side_shade() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.01, 0.30))
	g.set_color(1, Color(0.03, 0.02, 0.01, 0.10))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = Vector2(0.5, 1)
	t.fill_to = Vector2(0.5, 0)
	return t


# --- loading ---------------------------------------------------------------------

## Everything is read and every material drawn once behind the notebook's cover, so nothing stutters later.
func _load() -> void:
	screen = "loading"
	var cover := ColorRect.new()
	cover.color = Look.PAPER
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/page.gdshader")
	paint.set_shader_parameter("paper", preload("res://assets/ui/paper.jpg"))
	paint.set_shader_parameter("radius", 0.0)
	cover.material = paint
	cover.resized.connect(func(): paint.set_shader_parameter("size", cover.size))
	ui.add_child(cover)
	_loading = cover
	var mid := Look.column(14)
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mid.grow_vertical = Control.GROW_DIRECTION_BOTH
	cover.add_child(mid)
	var title := Look.label(tr("GAME_NAME"), 104, Look.PEN, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(title)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(360, 10)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for n in ["background", "fill"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(Look.PEN, 0.18) if n == "background" else Look.STAMP
		s.set_corner_radius_all(5)
		bar.add_theme_stylebox_override(n, s)
	mid.add_child(bar)
	var says := Look.label(tr("LOADING"), 24)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(says)
	paint.set_shader_parameter("size", get_viewport().get_visible_rect().size)
	await _frames(2)
	var started := Time.get_ticks_msec()
	add_child(camera)
	camera.current = true
	effects = Effects.new()
	add_child(effects)
	effects.build()
	Place.change(Settings.map)
	await _build_map(bar)
	print("[main] loaded in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	if not Settings.measured and Platform.arg("no_measure") == "":
		says.text = tr("MEASURING")
		await Graphics.measure(camera)
	Graphics.hold(3.0)
	var t := create_tween()
	t.tween_property(cover, "modulate:a", 0.0, 0.45)
	t.tween_callback(cover.queue_free)


## The map that Place names: files first, a few at a time, so the bar moves; then the place itself; then all of it drawn once.
func _build_map(bar: ProgressBar) -> void:
	var files := Place.files()
	var keep := []
	for f in files:
		ResourceLoader.load_threaded_request(f, "", true)
	for i in files.size():
		while ResourceLoader.load_threaded_get_status(files[i]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		keep.append(ResourceLoader.load_threaded_get(files[i]))
		if i % 12 == 0:
			bar.value = 70.0 * i / files.size()
			await get_tree().process_frame
	world = World.new()
	world.shop.forward = Graphics.forward
	add_child(world)
	world.build()
	bar.value = 80
	await _frames(1)
	Graphics.shop = world.shop
	Graphics.apply()
	world.arrange(randi() % 100000)
	bar.value = 88
	await _frames(1)
	await _warm_up()
	bar.value = 96
	Sound.no_hums()
	for h in world.shop.hums():
		Sound.hum(h[0], h[1], h[2], h[3])


## Changes to another map behind plain paper; the page in front stays. Tells the room when it is done.
func _use_map(map: String) -> void:
	if _changing or world == null or not Place.known(map) or game:
		return
	if map == Place.now:
		Room.map_loaded(map)
		return
	_changing = true
	Graphics.hold(5.0)
	var started := Time.get_ticks_msec()
	_cover = ColorRect.new()
	_cover.color = Look.PAPER.darkened(0.12)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.modulate.a = 0.0
	ui.add_child(_cover)
	ui.move_child(_cover, 1)
	var t := create_tween()
	t.tween_property(_cover, "modulate:a", 1.0, 0.25)
	await t.finished
	var bar := ProgressBar.new()            # its value is shown on the place's card
	_bar = bar
	add_child(bar)
	bar.visible = false
	Graphics.shop = null
	world.queue_free()
	world = null
	await _frames(2)
	Place.change(map)
	await _build_map(bar)
	bar.queue_free()
	_bar = null
	_want = world.shop.poses().get(screen, world.shop.poses().home)
	_pose = _want[0]
	_aim = _want[1]
	_next = _want
	Graphics.hold(3.0)
	print("[main] %s loaded in %.1f s" % [map, (Time.get_ticks_msec() - started) / 1000.0])
	_changing = false
	var c := _cover
	var o := create_tween()
	o.tween_property(c, "modulate:a", 0.0, 0.35)
	o.tween_callback(c.queue_free)
	map_ready.emit()
	var want: String = Room.map if Net.state != Net.State.OFF else Settings.map
	if want != Place.now:                    # the host changed his mind meanwhile
		_use_map(want)
	else:
		Room.map_loaded(map)


## Draws every mesh and every effect in front of the camera once, behind the cover.
func _warm_up() -> void:
	var shelf := Node3D.new()
	camera.add_child(shelf)
	camera.look_at_from_position(world.shop.warm()[0][0], world.shop.warm()[0][1])
	shelf.position = Vector3(0, 0, -9)
	var i := 0
	for k in Kinds.names():
		for look in int(Kinds.ALL[k].get("looks", 1)):
			var m := Shop.thing(k, look)
			m.position = Vector3((i % 8 - 3.5) * 1.2, (i / 8 - 1.5) * 1.2, 0)
			m.scale = Vector3.ONE * 0.35
			shelf.add_child(m)
			i += 1
	for c in Config.PLAYER_COLORS.size():
		var r := Robot.new()
		shelf.add_child(r)
		r.setup(c)
		r.position = Vector3((c - 3.5) * 1.1, -3.4, 0)
		if c == 0:
			r.wind_down(true)
	world.hideout.visible = true
	for k in 4:
		effects.puff(camera.global_position - camera.global_basis.z * 6.0, 1.0)
		effects.dust(camera.global_position - camera.global_basis.z * 5.0, Vector3.UP)
		effects.dart(camera.global_position - camera.global_basis.z * 3.0, camera.global_position - camera.global_basis.z * 8.0, Vector3.UP, false, Callable())
	await _frames(4)
	camera.look_at_from_position(World.INSIDE + Vector3(0, 2, 2), World.INSIDE + Vector3(0, 2, -3))
	await _frames(2)
	shelf.queue_free()
	world.hideout.visible = false
	for spot in world.shop.warm():
		camera.look_at_from_position(spot[0], spot[1])
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# --- pages -----------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if world == null or screen in ["game", "loading", "result"] and game != null:
		return
	# the camera breathes: slowly from pose to pose, never still, never quick
	var k := 1.0 - exp(-2.2 * delta)
	var sway := Vector3(sin(_t * 0.13) * 0.5, sin(_t * 0.17) * 0.25, cos(_t * 0.11) * 0.5)
	if _pose == Vector3.ZERO:
		_pose = _want[0]
		_aim = _want[1]
	_pose = _pose.lerp(_want[0], k)
	_aim = _aim.lerp(_want[1], k)
	camera.fov = lerpf(camera.fov, _want[2], k)
	camera.look_at_from_position(_pose + sway, _aim + sway * 0.4)


## Dark for a moment, and meanwhile the camera jumps.
func _blink(jump: Callable) -> void:
	var t := create_tween()
	t.tween_property(_dark, "color:a", 1.0, 0.13)
	t.tween_callback(jump)
	t.tween_interval(0.06)
	t.tween_property(_dark, "color:a", 0.0, 0.3)


## Puts a page up; the old one is turned away.
func _turn_to(name_: String, page: Control) -> void:
	screen = name_
	_next = world.shop.poses().get(name_, _want)
	if _pose != Vector3.ZERO and world.shop.apart(_pose, _next[0]):
		_blink(func():
			_want = _next
			_pose = _want[0]
			_aim = _want[1]
			camera.fov = _want[2])
	else:
		_want = _next
	if _places and is_instance_valid(_places):
		_places.visible = name_ in ["lobby", "practice"]
	_shade.visible = true
	var rtl := TranslationServer.get_locale().begins_with("ar")
	if _now and is_instance_valid(_now):
		var old := _now
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		old.process_mode = Node.PROCESS_MODE_DISABLED
		var t := create_tween().set_parallel()
		t.tween_property(old, "modulate:a", 0.0, 0.16)
		t.tween_property(old, "scale:x", 0.75, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		t.chain().tween_callback(old.queue_free)
		Sound.play("page")
	_now = page
	if page == null:
		return
	ui.add_child(page)
	await get_tree().process_frame
	if not is_instance_valid(page):
		return
	page.pivot_offset = Vector2(page.size.x if rtl else 0.0, page.size.y / 2)
	page.modulate.a = 0.0
	page.scale.x = 0.8
	var n := page.create_tween().set_parallel()
	n.tween_property(page, "modulate:a", 1.0, 0.18)
	n.tween_property(page, "scale:x", 1.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## A page at the reading side of the screen, the shop beside it.
func _side_page(width: float) -> Look.Page:
	var m := Platform.safe_margins()
	var rtl := TranslationServer.get_locale().begins_with("ar")
	var p := Look.page(Vector2(width, 0), 0)
	p.rotation = deg_to_rad(0.5 if rtl else -0.5)
	p.anchor_left = 0.0                    # the engine mirrors all of this for Arabic
	p.anchor_right = 0.0
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_left = 44 + m.x
	p.offset_right = width + 44 + m.x
	return p


func _head(p: Look.Page, title: String, back: Callable) -> void:
	var r := Look.row(10)
	p.inside.add_child(r)
	var l := Look.label(tr(title), 42, Look.PEN, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	if back.is_valid():
		r.add_child(Look.link(tr("BACK"), back))


func show_home() -> void:
	Net.stop_finding()
	Sound.in_box(false)
	var p := _side_page(470)
	var col := p.inside
	col.add_theme_constant_override("separation", 9)
	var title := Look.label(tr("GAME_NAME"), 84 if Settings.language == "ar" else 62, Look.PEN, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", -12)
	col.add_child(title)
	var sub := Look.label(tr("SUBTITLE_FLAT" if Place.now == "flat" else "SUBTITLE"), 22, Look.STAMP, false, 500)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var r := Look.row(10)
	col.add_child(r)
	var l := Look.label(tr("YOUR_NAME"), 22)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	var name_ := Look.field(Settings.player_name, 12, tr("PLAYER"))
	name_.text_changed.connect(func(t): Settings.set_value("player_name", Room.clean(t)))
	name_.text_submitted.connect(func(_x): name_.release_focus())
	r.add_child(name_)
	col.add_child(Colors.new())
	col.add_child(_where(func(): pass))
	col.add_child(Look.sticker("CREATE_ROOM", _create, Look.STICKER, 30))
	col.add_child(Look.sticker("JOIN_ROOM", show_join, Look.STICKER, 30))
	col.add_child(Look.sticker("PRACTICE", show_practice, Look.PAPER, 24))
	var low := Look.row(8)
	low.alignment = BoxContainer.ALIGNMENT_CENTER
	low.add_theme_constant_override("separation", 26)
	col.add_child(low)
	low.add_child(Look.link(tr("SETTINGS"), _settings))
	low.add_child(Look.link(tr("HOW_TO_PLAY"), show_help))
	if Platform.is_pc:
		low.add_child(Look.link(tr("QUIT"), func():
			Settings.save()
			get_tree().quit()))
	_turn_to("home", p)


func _settings() -> void:
	var was := _now
	if was:
		was.visible = false
	var s := SettingsPage.open(ui)
	s.closed.connect(func():
		if screen == "home":
			show_home()
		elif is_instance_valid(was):
			was.visible = true)


## Same Wi-Fi or online: for the room one opens and for the one one joins.
func _where(changed: Callable) -> Control:
	var c := Look.choice([tr("SAME_WIFI"), tr("ONLINE")], int(Settings.online), func(i: int):
		if Settings.online != (i == 1):
			Settings.set_value("online", i == 1)
			changed.call())
	c.alignment = FlowContainer.ALIGNMENT_CENTER
	return c


func _create() -> void:
	if Settings.online:
		_connecting(true)
		Room.open_online()
		return
	var why := Room.open()
	if why:
		_message(tr(why))
		return
	show_lobby()


func show_join() -> void:
	var p := _side_page(520)
	var online := Settings.online
	_head(p, "JOIN_ROOM", show_home)
	p.inside.add_child(_where(show_join))
	if online:
		p.inside.add_child(Look.words(tr("ONLINE_HINT"), 20))
	else:
		p.inside.add_child(Look.label(tr("ROOMS_NEAR"), 23, Look.STAMP, false, 600))
		_join_list = Look.column(8)
		_join_list.custom_minimum_size.y = 150
		p.inside.add_child(_join_list)
	p.inside.add_child(Look.label(tr("CODE"), 23, Look.STAMP, false, 600))
	var r := Look.row(10)
	p.inside.add_child(r)
	var f := Look.field("", 6, "000000")
	f.layout_direction = Control.LAYOUT_DIRECTION_LTR
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	f.add_theme_font_size_override("font_size", 36)
	r.add_child(f)
	var enter := func():
		f.release_focus()
		var six := Net.digits(f.text) != ""
		var near := not Net.read_code(f.text).is_empty()       # only rooms on Wi-Fi have such a code
		if online and six and not near:
			_connecting()
			Net.join_online(f.text)
		elif not online and Net.join_code(f.text):
			_connecting()
		else:
			_join_note.text = tr("WRONG_CODE" if not six else ("CODE_IS_WIFI" if online else "CODE_NOT_WIFI"))
			Sound.play("no")
	f.text_submitted.connect(func(_t): enter.call())
	r.add_child(Look.sticker("ENTER", enter, Look.STICKER, 26))
	_join_note = Look.words("", 20, Look.STAMP)
	p.inside.add_child(_join_note)
	_turn_to("join", p)
	if online:
		Net.stop_finding()
		return
	Net.start_finding()
	_list_rooms()


func _list_rooms() -> void:
	if screen != "join" or not is_instance_valid(_join_list):
		return
	for c in _join_list.get_children():
		_join_list.remove_child(c)
		c.queue_free()
	if Net.rooms.is_empty():
		_join_list.add_child(Look.words(tr("LOOKING"), 20))
		_join_list.add_child(Look.words(tr("NONE_FOUND"), 18, Color(Look.PEN, 0.7)))
		return
	for ip in Net.rooms:
		var r: Dictionary = Net.rooms[ip]
		var more := "%d/%d" % [r.players, Config.MAX_PLAYERS]
		var other: bool = r.version != Net.version()
		if other:
			more = tr("OTHER_VERSION_X") % r.version
		elif r.playing:
			more += " · " + tr("PLAYING_NOW")
		if not other:
			more = tr("MAP_" + str(r.get("map", "shop")).to_upper()) + " · " + more
		var b := Look.sticker("%s   %s" % [tr("ROOM_OF_X") % r.name, more], func():
			if other:
				_message(tr("NET_VERSION") + "\n" + tr("NET_VERSIONS_X") % [Net.version(), r.version])
				return
			Net.join(ip)
			_connecting(), Look.PAPER, 22)
		_join_list.add_child(b)


func _connecting(opening := false) -> void:
	Net.stop_finding()
	Platform.stay_awake(true)
	var p := _side_page(470)
	p.inside.add_child(Look.space(20))
	var l := Look.words(tr("OPENING_ONLINE" if opening else "CONNECTING"), 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.inside.add_child(l)
	_steps.clear()
	if Settings.online and not opening:
		for i in 3:
			var r := Look.row(12)
			var n := Look.label(str(i + 1), 26, Look.STAMP, true)
			var w := Look.words(tr("ONLINE_STEP_%d" % (i + 1)), 21)
			r.add_child(n)
			r.add_child(w)
			r.modulate.a = 0.35
			p.inside.add_child(r)
			_steps.append(w)
	p.inside.add_child(Look.space(20))
	p.inside.add_child(Look.sticker("CANCEL", func():
		Room.leave()
		if opening:
			show_home()
		else:
			show_join(), Look.PAPER, 24))
	_turn_to("connecting", p)


## Joining online: how far it is, so that everybody can say where it stopped.
func _show_step(n: int) -> void:
	for i in _steps.size():
		if is_instance_valid(_steps[i]):
			_steps[i].get_parent().modulate.a = 1.0 if i < n else 0.35


func show_lobby() -> void:
	Sound.in_box(false)
	var p := _side_page(560)
	var host := Room.is_host()
	_head(p, "LOBBY", Callable())
	var r := Look.row(12)
	p.inside.add_child(r)
	r.add_child(Look.label(tr("ROOM_CODE"), 22))
	var c := Look.label(Net.code, 40, Look.STAMP, false, 700)
	c.name = "code"
	r.add_child(c)
	_missed = false
	if host and Net.far:
		var copy := Look.link(tr("COPY"), Callable(), 20)
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(Net.code)
			copy.text = tr("COPIED"))
		r.add_child(copy)
	if host:
		p.inside.add_child(Look.words(tr("CODE_HINT_ONLINE" if Net.far else "CODE_HINT"), 17, Color(Look.PEN, 0.75)))
	_roster = Look.column(3)
	p.inside.add_child(_roster)
	p.inside.add_child(Look.space(2))
	_turn_to("lobby", p)
	_show_roster()


func _show_roster() -> void:
	if screen == "connecting" and not Room.members.is_empty():
		show_lobby()
		return
	if screen != "lobby" or not is_instance_valid(_roster):
		return
	for c in _roster.get_children():
		_roster.remove_child(c)
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	_roster.add_child(grid)
	for id in Room.members:
		var m: Dictionary = Room.members[id]
		var r := Look.row(8)
		r.custom_minimum_size = Vector2(238, 34)
		var d := TextureRect.new()
		d.texture = Look.dot(24, Color(Config.PLAYER_COLORS[m.color]))
		d.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.add_child(d)
		var n := Look.label(m.name, 22, Look.PEN, false, 600)
		r.add_child(n)
		var tag := []
		if id == Net.my_id():
			tag.append(tr("YOU"))
		if id == Net.HOST:
			tag.append(tr("HOST"))
		if m.points > 0:
			tag.append(tr("POINTS_X") % m.points)
		if not Room.has_map(id):
			tag = [tr("STILL_LOADING")]
		var t := Look.label(" · ".join(tag), 15, Color(Look.PEN, 0.65))
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(t)
		grid.add_child(r)
	_roster.add_child(Look.space(4))
	var host := Room.is_host()
	var row := Look.row(10)
	_roster.add_child(row)
	var l := Look.label(tr("ROUND_LENGTH"), 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var lengths: Array = Place.rule("minutes", Room.map)
	var len_ := Look.choice(lengths.map(func(x): return tr("MINUTES_X") % x), lengths.find(Room.minutes), func(i): Room.set_rules(lengths[i], Room.watch_only), 18)
	len_.lock(not host)
	row.add_child(len_)
	var row2 := Look.row(10)
	_roster.add_child(row2)
	var l2 := Look.words(tr("WATCH_ONLY"), 21)
	row2.add_child(l2)
	var w := Look.switch(Room.watch_only, func(on): Room.set_rules(Room.minutes, on))
	w.lock(not host)
	row2.add_child(w)
	_roster.add_child(Look.space(4))
	if host:
		var b := Look.sticker("START", Room.start, Look.STICKER, 30)
		b.disabled = not Room.can_start()
		_roster.add_child(b)
		if Room.members.size() < Config.MIN_PLAYERS:
			var need := Look.label(tr("NEEDS_TWO"), 18, Look.STAMP)
			need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_roster.add_child(need)
		elif not Room.all_have_map():
			var need := Look.label(tr("WAIT_LOADING"), 18, Look.STAMP)
			need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_roster.add_child(need)
	else:
		var wait := Look.words(tr("ROUND_RUNNING" if Room.playing and not Room.in_round else "HOST_STARTS"), 22, Look.STAMP)
		wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_roster.add_child(wait)
	_show_places(Room.map, host and not Room.playing, Room.set_map)
	if _missed:
		_roster.add_child(Look.words(tr("NET_MISSED"), 17, Look.STAMP))
	var out := Look.link(tr("LEAVE_ROOM"), func():
		Room.leave()
		show_home())
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_roster.add_child(out)


func show_practice() -> void:
	_use_map(Settings.map)
	var p := _side_page(480)
	_head(p, "PRACTICE", show_home)
	p.inside.add_child(Look.sticker("PRACTICE_HIDE", func(): start_practice("hider")))
	p.inside.add_child(Look.words(tr("PRACTICE_HIDE_HINT"), 19))
	p.inside.add_child(Look.space(10))
	p.inside.add_child(Look.sticker("PRACTICE_HUNT", func(): start_practice("hunter")))
	p.inside.add_child(Look.words(tr("PRACTICE_HUNT_HINT"), 19))
	_turn_to("practice", p)
	_show_places(Settings.map, true, func(m):
		Settings.set_value("map", m)
		_show_places(m, true, Callable())
		_use_map(m))


## The card with the photographs of the places, beside the page. Everybody sees it; the host chooses.
func _show_places(map: String, mine: bool, picked: Callable) -> void:
	if _places == null or not is_instance_valid(_places):
		_places = Places.new()
		ui.add_child(_places)
	_places.visible = true
	if picked.is_valid():
		_places.picked = picked
	_places.show_choice(map, mine)


func show_help() -> void:
	var p := _side_page(620)
	_head(p, "HOW_TO_PLAY", show_home)
	for i in 5:
		var r := Look.row(14)
		r.add_child(Look.label("%d" % (i + 1), 34, Look.STAMP, true))
		r.add_child(Look.words(tr("HOW_%d" % (i + 1)), 20))
		p.inside.add_child(r)
	_turn_to("help", p)


## Bad news, or something to know: a page in the middle.
func _message(text: String, more: Array = []) -> void:
	var c := Look.middle(0.45)
	var p := Look.page(Vector2(620, 0), 0)
	c.get_node("middle").add_child(p)
	p.inside.add_child(Look.words(text, 25))
	for i in more.size():
		var r := Look.row(12)
		r.add_child(Look.label(str(i + 1), 28, Look.STAMP, true))
		r.add_child(Look.words(more[i], 20))
		p.inside.add_child(r)
	p.inside.add_child(Look.space(4))
	c.name = "message"
	p.inside.add_child(Look.sticker("CLOSE", c.queue_free, Look.STICKER, 26))
	ui.add_child(c)
	Sound.play("page")


func _on_ended(reason: String, more: String) -> void:
	_end_game()
	show_home()
	if reason == "NET_NO_DIRECT":
		_message(tr(reason), _why_not_direct(Net.online.net.kind, Net.online.their_kind))
	elif reason in ["NET_NO_SERVER", "NET_HOST_SILENT"]:
		_message(tr(reason), [tr(reason + "_1"), tr(reason + "_2")])
	elif reason == "NET_NOT_REACHED":
		_message(tr(reason), [tr("NET_HELP_1"), tr("NET_HELP_2"), tr("NET_HELP_3")])
	elif reason == "NET_VERSION" and more:
		_message(tr(reason) + "\n" + tr("NET_VERSIONS_X") % [Net.version(), more])
	else:
		_message(tr(reason))


## What to try, beginning with the network that is in the way, if it is known.
func _why_not_direct(here: String, there: String) -> Array:
	var first := "NO_DIRECT_AGAIN"
	if here in [Stun.STRICT, Stun.BLOCKED]:
		first = "NO_DIRECT_HERE"
	elif there in [Stun.STRICT, Stun.BLOCKED]:
		first = "NO_DIRECT_THERE"
	return [tr(first), tr("NO_DIRECT_HOST"), tr("NO_DIRECT_WIFI")]


func _on_back() -> void:
	var m := ui.get_node_or_null("message")
	if m:
		m.queue_free()
	elif screen in ["join", "practice", "help"]:
		show_home()
	elif screen == "home" and not ui.get_children().any(func(c): return c is SettingsPage):
		Settings.save()
		get_tree().quit()


# --- the round -------------------------------------------------------------------

func _on_round(data: Dictionary) -> void:
	while _changing or Place.now != data.map:           # a device that was slower than the host wanted to wait
		_use_map(data.map)
		await map_ready
	_new_game()
	game.setup(data, Net.my_id(), world, camera, effects)
	_start_hud()
	await _frames(3)
	Room.ready_to_play()


func _new_game() -> void:
	_end_game()
	for c in ui.get_children():
		if c is SettingsPage or c.name == "message":
			c.queue_free()
	if _now and is_instance_valid(_now):
		_now.queue_free()
	_now = null
	if _places and is_instance_valid(_places):
		_places.visible = false
	_shade.visible = false
	screen = "game"
	Graphics.hold(3.0)
	game = Match.new()
	game.name = "match"
	add_child(game)
	Room.game = game


func _start_hud() -> void:
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(game)
	hud.leave_wanted.connect(_leave)
	game.finished.connect(_on_finished)
	Sound.in_box(game.me.hunter and game.practice == "")
	game.changed.connect(func(): Sound.in_box(game != null and game.me != null and game.me.hunter and game.stage <= Match.HIDE and game.practice == ""))


func _leave() -> void:
	var practice := game.practice != ""
	_end_game()
	if practice:
		show_practice()
	else:
		Room.leave()
		show_home()


func _end_game() -> void:
	if _fly:
		_fly.kill()
		_fly = null
	if _result_ui and is_instance_valid(_result_ui):
		_result_ui.queue_free()
	_result_ui = null
	if hud:
		hud.queue_free()
		hud = null
	if game:
		camera.follow(null)
		_pose = camera.global_position
		_aim = _pose - camera.global_basis.z * 14.0
		game.queue_free()
		game = null
		Room.game = null
	camera.cull_mask = 0xFFFFF
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if world:
		world.hideout.visible = false


func start_practice(role: String) -> void:
	while _changing:
		await map_ready
	_new_game()
	var hunter := role == "hunter"
	var data := {"seed": randi() % 1000000, "minutes": 60, "watch": true, "people": {1: {"name": Room.my_name(), "color": Settings.color, "hunter": hunter}}}
	if hunter:
		for i in 10:
			data.people[-1 - i] = {"name": "", "color": 0, "hunter": false}
	game.setup(data, 1, world, camera, effects, role)
	if hunter:
		game.hide_ten()
	_start_hud()
	game.begin_practice()


# --- the end of a round ----------------------------------------------------------

func _on_finished() -> void:
	screen = "result"
	hud.controls.playing = false
	hud.controls.release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var over := game
	await get_tree().create_timer(1.1).timeout
	if game == null or game != over or not game.result.has("places"):      # the next round can already have begun
		return
	camera.follow(null)
	hud.visible = false
	_result_ui = Control.new()
	_result_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_result_ui)
	var says := Look.label("", 34, Look.PAPER, false, 600)
	says.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.8))
	says.add_theme_constant_override("outline_size", 10)
	says.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	says.grow_horizontal = Control.GROW_DIRECTION_BOTH
	says.grow_vertical = Control.GROW_DIRECTION_BEGIN
	says.offset_bottom = -70
	says.name = "says"
	_result_ui.add_child(says)
	var skip := Look.sticker("SKIP", func():
		if _fly:
			_fly.kill()
			_fly = null
		_show_scores(), Look.PAPER, 22)
	skip.name = "skip"
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -30 - Platform.safe_margins().z
	skip.offset_bottom = -26
	_result_ui.add_child(skip)
	_fly = create_tween()
	var from := [camera.global_position, camera.global_position - camera.global_basis.z * 8.0]
	for id in game.result.places:
		var h: Dictionary = game.result.places[id]
		if not game.people.has(id):
			continue
		var b := Kinds.bounds(h.kind)
		var at: Vector3 = h.at + Vector3.UP * b.y * 0.5
		var eye := _good_view(at, 4.5 + b.length() * 1.3)
		var a: Vector3 = from[0]
		var c: Vector3 = from[1]
		_fly.tween_callback(func():
			says.text = tr("X_HID_HERE") % game.people[id].name + ("" if h.found else "  ·  " + tr("STILL_HIDDEN"))
			if h.found:
				game.show_again(h))
		if world.shop.apart(a, eye):
			_fly.tween_callback(_blink.bind(func(): camera.look_at_from_position(eye, at)))
			_fly.tween_interval(0.5)
		else:
			_fly.tween_method(func(k: float): camera.look_at_from_position(a.lerp(eye, k), c.lerp(at, minf(k * 1.3, 1.0))), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_fly.tween_interval(1.2)
		from = [eye, at]
	_fly.tween_callback(func():
		_fly = null
		_show_scores())


## A place near by from which this can be seen.
func _good_view(at: Vector3, far: float) -> Vector3:
	var space := world.get_world_3d().direct_space_state
	var best := at + Vector3(0, 2, far)
	var most := -1.0
	for i in 24:
		var dir := Vector3(cos(i * TAU / 12), 0.35 if i < 12 else 0.9, sin(i * TAU / 12)).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + dir * far, Layers.WORLD))
		var free: float = far if hit.is_empty() else at.distance_to(hit.position) - 0.4
		if free > most + 0.3:
			most = free
			best = at + dir * maxf(free, 0.5)
	return best


func _show_scores() -> void:
	if game == null or _result_ui == null or _result_ui.has_node("scores"):
		return
	_result_ui.get_node("skip").queue_free()
	_result_ui.get_node("says").queue_free()
	var p := _side_page(560)
	p.name = "scores"
	_result_ui.add_child(p)
	var win: String = {"hiders": "HIDERS_WIN", "hunters": "HUNTERS_WIN"}.get(game.result.winner, "NOBODY_WINS")
	var stamp := Look.Stamp.new()
	var many: bool = Room.members.size() > 5
	stamp.setup(win, 88.0 if many else 118.0)
	stamp.custom_minimum_size.x = 440
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.inside.add_child(stamp)
	stamp.land.call_deferred(0.3)
	p.inside.add_child(Look.label(tr("SCORES"), 26, Look.PEN, true))
	var list := Look.column(0 if many else 8)
	p.inside.add_child(list)
	var ids := Room.members.keys()
	ids.sort_custom(func(a, b): return Room.members[a].points > Room.members[b].points)
	for id in ids:
		var m: Dictionary = Room.members[id]
		var r := Look.row(10)
		var d := TextureRect.new()
		d.texture = Look.dot(22, Color(Config.PLAYER_COLORS[m.color]))
		d.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.add_child(d)
		var n := Look.label(m.name, 22, Look.PEN, false, 600 if id == Net.my_id() else 400)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(n)
		var got: int = game.result.points.get(id, 0)
		if got > 0:
			r.add_child(Look.label("\u200e+%d" % got, 20, Look.STAMP, false, 600))
		var all := Look.label(str(m.points), 26, Look.PEN, false, 700)
		all.custom_minimum_size.x = 54
		all.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.add_child(all)
		list.add_child(r)
	p.inside.add_child(Look.space(4))
	if Room.is_host():
		var again := Look.sticker("PLAY_AGAIN", Room.start, Look.STICKER, 28)
		again.disabled = not Room.can_start()
		p.inside.add_child(again)
		var back := Look.link(tr("TO_LOBBY"), func(): Room.back_to_lobby())
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.inside.add_child(back)
	else:
		var wait := Look.words(tr("WAIT_FOR_HOST"), 22, Look.STAMP)
		wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.inside.add_child(wait)
		var out := Look.link(tr("LEAVE_ROOM"), _leave)
		out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.inside.add_child(out)


# --- for the tests ---------------------------------------------------------------

## --host, --join=CODE or --join=ADDRESS, --practice=hider: goes there by itself. See tests/.
func _auto() -> void:
	if Platform.arg("bot") != "":
		var b = load("res://tests/gallery.gd" if Platform.arg("bot") == "gallery" else "res://scripts/bot.gd").new()
		b.main = self
		add_child(b)
	if Platform.arg("online") != "":
		Settings.online = true
	if Platform.arg("host") != "":
		_create()
	elif Platform.arg("join") != "":
		var to := Platform.arg("join")
		if to == "list":                   # the first room that shows itself
			show_join()
			while Net.rooms.is_empty():
				await get_tree().create_timer(0.2).timeout
			Net.join(Net.rooms.keys()[0])
		elif Settings.online:
			Net.join_online(to)
		elif to.contains("."):
			Net.join(to)
		else:
			Net.join_code(to)
		_connecting()
	elif Platform.arg("practice") != "":
		start_practice(Platform.arg("practice"))
	elif Platform.arg("page") != "":
		var go := Platform.arg("page")
		if go == "settings":
			SettingsPage.last = int(Platform.arg("tab", "2"))
			_settings()
		else:
			call("show_" + go)


## Eight colours to pick from; a pen ring marks yours.
class Colors:
	extends HBoxContainer

	func _ready() -> void:
		alignment = BoxContainer.ALIGNMENT_CENTER
		add_theme_constant_override("separation", 4)
		for i in Config.PLAYER_COLORS.size():
			var b := Button.new()
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(47, 48)
			b.pressed.connect(func():
				Sound.play("button")
				Settings.set_value("color", i)
				for c in get_children():
					c.queue_redraw())
			b.draw.connect(func():
				var mid := b.size / 2
				b.draw_circle(mid + Vector2(1, 2), 17, Color(0, 0, 0, 0.25), true, -1, true)
				b.draw_circle(mid, 17, Color(Config.PLAYER_COLORS[i]), true, -1, true)
				if Settings.color == i:
					b.draw_arc(mid, 21.5, 0.3, TAU - 0.15, 40, Look.PEN, 3.0, true))
			add_child(b)


## Two photographs on a piece of the notebook: the places one can play in, and for how many players they are made.
class Places:
	extends Control
	const WIDE := 268.0
	var picked: Callable
	var _photos := {}
	var _notes := {}
	var _box: Look.Page
	var _mine := false
	var _map := ""

	func _init() -> void:
		name = "places"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _ready() -> void:
		var m := Platform.safe_margins()
		_box = Look.page(Vector2(WIDE + 48, 0), 0)
		_box.anchor_left = 1.0
		_box.anchor_right = 1.0
		_box.anchor_top = 0.5
		_box.anchor_bottom = 0.5
		_box.grow_vertical = Control.GROW_DIRECTION_BOTH
		_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_box.offset_right = -40 - m.z
		_box.offset_left = _box.offset_right - WIDE - 48
		_box.rotation = deg_to_rad(0.6)
		add_child(_box)
		_box.inside.add_theme_constant_override("separation", 6)
		var title := Look.label(tr("PLACE"), 30, Look.PEN, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.inside.add_child(title)
		for map: String in Config.MAPS:
			var b := Button.new()
			b.name = "map_" + map
			b.focus_mode = Control.FOCUS_NONE
			b.flat = true
			b.custom_minimum_size = Vector2(WIDE, WIDE * 0.56)
			for st in ["normal", "hover", "pressed", "disabled", "focus"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			var photo: Texture2D = load("res://assets/ui/place_%s.jpg" % map)
			b.draw.connect(func():
				var on := _map == map
				b.draw_rect(Rect2(Vector2(3, 5), b.size), Color(0, 0, 0, 0.28))
				b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("FBF8F0"))
				b.draw_texture_rect(photo, Rect2(Vector2(7, 7), b.size - Vector2(14, 14)), false, Color.WHITE if on or _mine else Color(1, 1, 1, 0.45))
				if on:
					b.draw_rect(Rect2(Vector2(1, 1), b.size - Vector2(2, 2)), Look.STAMP, false, 5.0))
			b.pressed.connect(func():
				if map != _map and picked.is_valid():
					Sound.play("button")
					Platform.vibrate(8, 0.3)
					picked.call(map))
			_box.inside.add_child(b)
			_photos[map] = b
			var n := Look.label("", 19, Look.PEN, false, 600)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_box.inside.add_child(n)
			_notes[map] = n
		if _map:
			show_choice(_map, _mine)

	func show_choice(map: String, mine: bool) -> void:
		_map = map
		_mine = mine
		if _box == null:
			return
		for k in _photos:
			_photos[k].disabled = not mine
			_photos[k].queue_redraw()
			var s: Array = Place.rule("suits", k)
			_notes[k].text = tr("MAP_" + k.to_upper()) + "  ·  " + tr("SUITS_X") % [s[0], s[1]]
			_notes[k].modulate.a = 1.0 if k == map or mine else 0.55

	func _process(_delta: float) -> void:
		var main := get_tree().current_scene
		if _map and is_visible_in_tree() and main and main.get("_bar") and _notes.has(_map):
			_notes[_map].text = tr("MAP_" + _map.to_upper()) + "  ·  %d%%" % int(main._bar.value)
		elif _map and _notes.has(_map) and _notes[_map].text.ends_with("%"):
			show_choice(_map, _mine)
