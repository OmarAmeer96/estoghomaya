class_name Hud
extends Control
## The screen during a round. Almost empty, so the shop is what people see: small slips of notebook paper at the edges.

signal leave_wanted()

var game: Match
var controls := Controls.new()
var _timer: Label
var _stage: Label
var _count: Label
var _slip: Control                       ## what belongs to me
var _facts := {}
var _note: Label
var _note_box: PanelContainer
var _note_left := 0.0
var _hint: Label
var _middle: Label
var _cross := Control.new()
var _hit := 0.0
var _down := ColorRect.new()
var _card: Control
var _menu: Control
var _menu_button: Look.Sticker
var _next_button: Look.Sticker
var _tick := -1


func setup(g: Match) -> void:
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR      # places stay; only the words turn
	_down.color = Color(0.02, 0.015, 0.01, 0.0)
	_down.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_down.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_down)
	add_child(controls)
	controls.wish = game.me.wish
	controls.hunter = game.me.hunter
	controls.lock_pressed.connect(game.toggle_lock)
	controls.become_pressed.connect(game.become)
	controls.whistle_pressed.connect(game.whistle)
	controls.menu_wanted.connect(func(): open_menu(_menu == null))
	Platform.back_pressed.connect(func(): if is_visible_in_tree(): open_menu(_menu == null))
	game.changed.connect(_refresh)
	game.notice.connect(note)
	game.mark.connect(func(): _hit = 1.0)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	add_child(_cross)
	_make_top()
	_make_slip()
	_make_notes()
	_refresh()


func _slip_of_paper() -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Look.PAPER, 0.88)
	s.set_corner_radius_all(5)
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 5
	s.shadow_offset = Vector2(1, 2)
	s.border_color = Color(Look.LINES, 0.9)
	s.border_width_bottom = 2
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 5
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _make_top() -> void:
	var m := Platform.safe_margins()
	var box := _slip_of_paper()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = m.y + 10
	add_child(box)
	var row := Look.row(16)
	row.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
	box.add_child(row)
	_stage = Look.label("", 20, Look.PEN, false, 500)
	_timer = Look.label("0:30", 32, Look.STAMP, false, 700)
	_timer.custom_minimum_size.x = 78
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count = Look.label("", 20, Look.PEN, false, 500)
	for l in [_stage, _timer, _count]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	if not Platform.mouse:
		_menu_button = Look.sticker("", func(): open_menu(true), Look.PAPER, 24).icon(preload("res://assets/ui/menu.svg"))
		_menu_button.modulate.a = 0.85
		_menu_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_menu_button.position = Vector2(m.x + 14, m.y + 12)
		_menu_button.layout_direction = Control.LAYOUT_DIRECTION_LTR
		add_child(_menu_button)
		controls.covers.append(_menu_button)


## The few facts about me, under each other at the side.
func _make_slip() -> void:
	var m := Platform.safe_margins()
	var box := _slip_of_paper()
	_slip = box
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -m.z - 14
	box.offset_top = m.y + 10
	add_child(box)
	var col := Look.column(1)
	box.add_child(col)
	for key in ["ENERGY", "NEXT_WHISTLE", "CHANGES", "HITS_LEFT"]:
		var row := Look.row(10)
		col.add_child(row)
		row.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
		var l := Look.label(tr(key), 18, Look.PEN)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if key == "ENERGY":
			var bar := SpringBar.new()
			row.add_child(bar)
			_facts[key] = [row, bar]
		else:
			var v := Look.label("", 20, Look.STAMP, false, 700)
			row.add_child(v)
			_facts[key] = [row, v]


func _make_notes() -> void:
	_note_box = _slip_of_paper()
	_note_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note_box.offset_top = Platform.safe_margins().y + 84
	_note = Look.label("", 25, Look.PEN, false, 600)
	_note_box.add_child(_note)
	_note_box.modulate.a = 0.0
	add_child(_note_box)
	_hint = Look.label("", 22, Look.PAPER, false, 500)
	_hint.set_anchors_preset(Control.PRESET_CENTER)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 46
	_shade(_hint)
	add_child(_hint)
	_middle = Look.label("", 54, Look.PAPER, true)
	_middle.set_anchors_preset(Control.PRESET_CENTER)
	_middle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_middle.grow_vertical = Control.GROW_DIRECTION_BOTH
	_middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shade(_middle)
	add_child(_middle)
	_next_button = Look.sticker("WATCH_NEXT", func(): game.watch_next(), Look.STICKER, 24)
	_next_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_next_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_next_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_next_button.offset_bottom = -24
	_next_button.visible = false
	add_child(_next_button)
	controls.covers.append(_next_button)


func _shade(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.75))
	l.add_theme_constant_override("outline_size", 8)


func note(key: String, kind := "") -> void:
	_note.text = tr(key)
	_note.add_theme_color_override("font_color", Look.STAMP if kind == "bad" else Look.PEN)
	_note_left = 3.2 if _note.text.length() > 25 else 2.3
	_note_box.pivot_offset = _note_box.size / 2
	var t := create_tween()
	_note_box.scale = Vector2(0.92, 0.92)
	t.tween_property(_note_box, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The role, for three seconds.
func show_card() -> void:
	var hunter := game.me.hunter
	var p := Look.page(Vector2(560, 300), 0)
	p.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
	_card = CenterContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(p)
	add_child(_card)
	var col := p.inside
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var stamp := Look.Stamp.new()
	stamp.setup("YOU_HUNT" if hunter else "YOU_HIDE", 130.0)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stamp.custom_minimum_size.x = 420
	col.add_child(stamp)
	col.add_child(Look.space(6))
	var w := Look.words(tr("YOU_HUNT_HINT" if hunter else "YOU_HIDE_HINT"), 23)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(w)
	stamp.land(0.18)
	_card.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 0.18)
	Sound.play("page")


func _hide_card() -> void:
	if _card == null:
		return
	var c := _card
	_card = null
	var t := create_tween()
	t.tween_property(c, "modulate:a", 0.0, 0.25)
	t.tween_callback(c.queue_free)


func _refresh() -> void:
	var me := game.me
	if me == null:
		return
	var alive := game.stage in [Match.HIDE, Match.HUNT] and not game.watching and game.back_in <= 0.0
	controls.hunter = me.hunter
	controls.locked = me.locked
	controls.may_become = not game.pointing.is_empty()
	controls.may_whistle = game.stage == Match.HUNT and game.whistles > 0
	controls.playing = game.stage in [Match.HIDE, Match.HUNT]
	controls.visible = not (game.watching and not Platform.mouse and game.stage == Match.RESULT)
	_stage.text = tr("PRACTICE") if game.practice else tr("HUNT_NOW" if game.stage == Match.HUNT else "HIDE_NOW")
	_timer.visible = game.practice == ""
	_count.text = "%s  %d" % [tr("HIDERS_LEFT"), game.hiders_left()] if game.stage == Match.HUNT or game.practice == "hunter" else ""
	_count.visible = _count.text != ""
	_slip.visible = alive and (game.stage == Match.HUNT or not me.hunter) and not (game.practice == "hider")
	_facts.ENERGY[0].visible = me.hunter
	_facts.ENERGY[1].value = game.energy
	_facts.NEXT_WHISTLE[0].visible = not me.hunter and game.stage == Match.HUNT
	_facts.CHANGES[0].visible = not me.hunter
	_facts.CHANGES[1].text = tr("UNLIMITED") if game.stage != Match.HUNT else str(game.changes)
	_facts.HITS_LEFT[0].visible = not me.hunter
	_facts.HITS_LEFT[1].text = str(game.hits_left)
	_next_button.visible = game.watching and game.stage == Match.HUNT
	_hint.text = ""
	if not game.pointing.is_empty() and not me.locked:
		_hint.text = tr("BECOME_X") % tr("KIND_" + game.pointing.kind)
		if Platform.mouse:
			_hint.text = "[E]  " + _hint.text if TranslationServer.get_locale() != "ar" else _hint.text + "  [E]"
	elif me.locked:
		_hint.text = ""
	_cross.queue_redraw()


func _process(delta: float) -> void:
	if game == null or game.me == null:
		return
	if _card and game.stage != Match.CARD and game.stage != Match.WAIT:
		_hide_card()
		_refresh()
	var left := ceili(game.left)
	_timer.text = Look.clock(game.left)
	if left != _tick:
		_tick = left
		if game.practice == "" and game.stage in [Match.HIDE, Match.HUNT] and left <= 5 and left > 0:
			Sound.play("tick")
		_refresh()
	_facts.NEXT_WHISTLE[1].text = "%d" % ceili(game.next_whistle)
	_facts.ENERGY[1].value = game.energy
	controls.reload = game._reload * Config.DARTS_PER_SECOND
	_note_left -= delta
	_note_box.modulate.a = move_toward(_note_box.modulate.a, 1.0 if _note_left > 0.0 else 0.0, delta * 6.0)
	_hit = move_toward(_hit, 0.0, delta * 3.5)
	_down.color.a = move_toward(_down.color.a, 0.55 if game.down else 0.0, delta * 2.0)
	var says := ""
	if game.stage == Match.HIDE and game.me.hunter and game.practice == "":
		says = "%s\n%d" % [tr("BOX_OPENS_IN"), left]
	elif game.down:
		says = tr("WOUND_DOWN")
	elif game.back_in > 0.0 and not game.watching:
		says = tr("BACK_IN_X") % ceili(game.back_in)
	elif game.watching and game.stage == Match.HUNT and game.camera.player and game.camera.player != game.me:
		says = ""
		_hint.text = tr("WATCHING_X") % game.people[game.camera.player.id].name
	if _middle.text != says:
		_middle.text = says
		_middle.add_theme_font_size_override("font_size", 54 if says.length() < 24 else 38)
	_cross.position = size / 2
	_cross.queue_redraw()


## The crosshair: always the same, whatever is behind it. For a hider only a small dot to choose things with.
func _draw_cross() -> void:
	if game.stage not in [Match.HIDE, Match.HUNT] or _menu:
		return
	var ink := Color(Look.PAPER, 0.92)
	var dark := Color(0.08, 0.05, 0.02, 0.6)
	if game.me.hunter and game.stage == Match.HUNT and game.back_in <= 0.0 and not game.down:
		for pass_ in 2:
			var c := dark if pass_ == 0 else ink
			var w := 5.0 if pass_ == 0 else 2.4
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				_cross.draw_line(d * (8.0 - w / 4), d * (18.0 + w / 4), c, w, true)
			_cross.draw_circle(Vector2.ZERO, w * 0.75, c, true, -1, true)
		if _hit > 0.0:
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				_cross.draw_line(d * 9.0, d * (9.0 + 12.0 * _hit), Color(Look.STAMP, minf(1.0, _hit * 2.0)), 4.0, true)
	elif not game.me.hunter and not game.me.locked and not game.watching and game.back_in <= 0.0:
		_cross.draw_circle(Vector2.ZERO, 4.0, dark, true, -1, true)
		_cross.draw_circle(Vector2.ZERO, 2.4, ink, true, -1, true)


## Esc or the small sticker. The round goes on.
func open_menu(on: bool) -> void:
	if on == (_menu != null) or (on and game.stage == Match.RESULT):
		return
	controls.menu_open = on
	game.menu_open = on
	if not on:
		_menu.queue_free()
		_menu = null
		return
	_menu = CenterContainer.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.01, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(shade)
	var p := Look.page(Vector2(480, 0), 0)
	p.layout_direction = Control.LAYOUT_DIRECTION_APPLICATION_LOCALE
	_menu.add_child(p)
	add_child(_menu)
	var col := p.inside
	var note_ := Look.words(tr("PAUSE_NOTE") if game.practice == "" else tr("PRACTICE"), 20)
	note_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note_)
	col.add_child(Look.sticker("RESUME", func(): open_menu(false)))
	var settings := Look.sticker("SETTINGS", func():
		_menu.visible = false
		var s := SettingsPage.open(get_parent())
		s.closed.connect(func():
			if _menu:
				_menu.visible = true), Look.PAPER)
	col.add_child(settings)
	col.add_child(Look.sticker("END_PRACTICE" if game.practice else "LEAVE_ROOM", func(): leave_wanted.emit(), Look.STAMP))
	if Platform.mouse:
		var keys := Look.words(tr("KEYS_HUNTER" if game.me.hunter else "KEYS_HIDER"), 17, Color(Look.PEN, 0.8))
		keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(keys)


## The spring: a coil that is wound tight when full and loose when empty.
class SpringBar:
	extends Control
	var value := 100.0: set = _set_value

	func _init() -> void:
		custom_minimum_size = Vector2(150, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _set_value(v: float) -> void:
		if not is_equal_approx(v, value):
			value = v
			queue_redraw()

	func _draw() -> void:
		var k := clampf(value / 100.0, 0.0, 1.0)
		var c := Look.STAMP if k < 0.25 else Look.PEN
		draw_line(Vector2(0, size.y / 2), Vector2(size.x, size.y / 2), Color(Look.PEN, 0.18), 2.0, true)
		var pts := PackedVector2Array()
		var long := maxf(size.x * k, 4.0)
		for i in 97:
			var t := i / 96.0
			pts.append(Vector2(t * long, size.y / 2 + sin(t * TAU * 12) * size.y * 0.40))
		draw_polyline(pts, c, 3.0, true)
