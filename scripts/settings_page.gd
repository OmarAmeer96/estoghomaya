class_name SettingsPage
extends Control
## Settings, five tabs. The shop stays visible beside it, so a change can be seen at once.

signal closed()

const TABS := ["TAB_GENERAL", "TAB_CONTROLS", "TAB_GRAPHICS", "TAB_SOUND", "TAB_ABOUT"]
static var last := 0

var _page: Look.Page
var _rows: VBoxContainer
var _tabs: Look.Choice


static func open(over: Node) -> SettingsPage:
	var s := SettingsPage.new()
	over.add_child(s)
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Platform.back_pressed.connect(close)
	Sound.play("page")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var m := Platform.safe_margins()
	_page = Look.page(Vector2(620, 0), 0)
	add_child(_page)
	# at the reading side, whole height; the engine mirrors it for Arabic
	_page.anchor_left = 0.0
	_page.anchor_right = 0.0
	_page.anchor_top = 0.0
	_page.anchor_bottom = 1.0
	_page.offset_top = 14 + m.y
	_page.offset_bottom = -14 - m.w
	_page.offset_left = 20 + m.x
	_page.offset_right = 640 + m.x
	var head := Look.row(10)
	_page.inside.add_child(head)
	var t := Look.label(tr("SETTINGS"), 40, Look.PEN, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Look.sticker("CLOSE", close, Look.STICKER, 22))
	_tabs = Look.choice(TABS.map(func(k): return tr(k)), last, func(i):
		last = i
		_fill(), 19)
	_page.inside.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	_page.inside.add_child(scroll)
	_rows = Look.column(6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_fill()


func _row(name_: String, thing: Control) -> void:
	var r := Look.row(12)
	r.custom_minimum_size.y = 52
	var l := Look.words(tr(name_), 21)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_stretch_ratio = 0.52
	r.add_child(l)
	thing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(thing)
	_rows.add_child(r)


func _switch(name_: String, key: String) -> void:
	_row(name_, Look.switch(Settings.get(key), func(on): Settings.set_value(key, on)))


func _slider(name_: String, key: String, from: float, to: float, step: float, shown: Callable) -> void:
	var r := Look.row(8)
	var v := Look.label(shown.call(Settings.get(key)), 20, Look.STAMP, false, 600)
	v.custom_minimum_size.x = 62
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var whole := typeof(Settings.get(key)) == TYPE_INT
	r.add_child(Look.slider(from, to, step, Settings.get(key), func(x):
		v.text = shown.call(x)
		Settings.set_value(key, int(x) if whole else x)
		_mark_preset()))
	r.add_child(v)
	_row(name_, r)


func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var percent := func(x): return "%d%%" % roundi(x * 100)
	match last:
		0:
			_row("LANGUAGE", Look.choice(["العربية", "English"], 0 if Settings.language == "ar" else 1, func(i):
				Settings.set_value("language", ["ar", "en"][i])
				_build.call_deferred()))
			if Platform.is_android or not Platform.mouse:
				_switch("VIBRATION", "vibration")
		1:
			_slider("SENSITIVITY", "sensitivity", 0.3, 3.0, 0.05, percent)
			_switch("INVERT_LOOK", "invert_look")
			if not Platform.mouse:
				_switch("LEFT_HANDED", "left_handed")
			else:
				_rows.add_child(Look.words(tr("KEYS_HIDER"), 18))
				_rows.add_child(Look.space(4))
				_rows.add_child(Look.words(tr("KEYS_HUNTER"), 18))
		2:
			_graphics()
		3:
			_slider("VOLUME", "volume", 0.0, 1.0, 0.05, percent)
			_slider("ROOM_VOLUME", "room_volume", 0.0, 1.0, 0.05, percent)
		4:
			_rows.add_child(Look.label(tr("GAME_NAME"), 52, Look.PEN, true))
			_rows.add_child(Look.label(tr("VERSION_X") % Net.version(), 22, Look.STAMP, false, 600))
			_rows.add_child(Look.space(8))
			_rows.add_child(Look.words(tr("CREDITS"), 20))
			_rows.add_child(Look.space(8))
			var l := Look.words("Godot Engine %s · godotengine.org/license" % Engine.get_version_info().string, 16, Color(Look.PEN, 0.7))
			_rows.add_child(l)


var _presets: Look.Choice


func _preset_names() -> Array:
	return ["low", "medium", "high", "ultra", "custom"]


func _mark_preset() -> void:
	if _presets and is_instance_valid(_presets):
		_presets.choose(_preset_names().find(Settings.preset))


func _graphics() -> void:
	var g := Graphics
	_presets = Look.choice(_preset_names().map(func(p): return tr(p.to_upper())), _preset_names().find(Settings.preset), func(i):
		if i < 4:
			g.use_preset(_preset_names()[i])
			_fill.call_deferred(), 18)
	_row("PRESET", _presets)
	_slider("RESOLUTION", "resolution", 50, 100, 5, func(x): return "%d%%" % x)
	_switch("AUTO_RESOLUTION", "auto_resolution")
	var o: Dictionary = g.OPTIONS[g.kind]
	if g.kind == "pc" and g.forward:
		_switch("FSR", "fsr")
	for k in o:
		if k == "ambient" and not g.forward:
			continue
		_row(k.to_upper(), Look.choice(o[k].map(func(n): return tr(n)), Settings.get(k), func(i):
			Settings.set_value(k, i)
			_mark_preset(), 18))
		if k == "textures":
			_rows.add_child(Look.words(tr("TEXTURES_LATER"), 16, Color(Look.PEN, 0.65)))
	var limits: Array = g.FRAME_LIMITS[g.kind]
	_row("FRAME_LIMIT", Look.choice(limits.map(func(n): return tr("NO_LIMIT") if n == 0 else tr("VSYNC") if n == -1 else str(n)), limits.find(Settings.frame_limit), func(i): Settings.set_value("frame_limit", limits[i]), 17))
	if Platform.is_pc:
		_row("WINDOW", Look.choice([tr("WINDOW_FULL"), tr("WINDOW_WINDOWED")], 0 if Settings.window == "full" else 1, func(i): Settings.set_value("window", ["full", "windowed"][i]), 18))
		_row("WINDOW_SIZE", Look.choice(g.WINDOW_SIZES.map(func(s): return "%d×%d" % [s.x, s.y]), Settings.window_size, func(i): Settings.set_value("window_size", i), 16))
		if DisplayServer.get_screen_count() > 1:
			_row("MONITOR", Look.choice(range(DisplayServer.get_screen_count()).map(func(i): return str(i + 1)), Settings.monitor, func(i): Settings.set_value("monitor", i)))
	_switch("SHOW_FPS", "show_fps")
	_rows.add_child(Look.space(20))
