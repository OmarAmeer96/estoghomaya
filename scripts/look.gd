class_name Look
## How the menus look: the shopkeeper's credit notebook. Squared paper, blue pen, a red rubber stamp, yellow price stickers.

const PAPER := Color("F3EFE3")
const LINES := Color("A9C3DA")
const PEN := Color("1F3A6E")
const STAMP := Color("C0322B")
const STICKER := Color("E9B824")

static var _fonts := {}


static func font(title := false, weight := 400) -> Font:
	var key := "title" if title else str(weight)
	if not _fonts.has(key):
		if title:
			_fonts[key] = load("res://assets/fonts/ArefRuqaa-Bold.ttf")
		else:
			var f := FontVariation.new()
			f.base_font = load("res://assets/fonts/ReadexPro.ttf")
			f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
			_fonts[key] = f
	return _fonts[key]


static func label(text: String, size := 24, color := PEN, title := false, weight := 400) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(title, weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func words(text: String, size := 20, color := PEN) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func column(gap := 12) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func row(gap := 12) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func space(h := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func sticker(text: String, pressed: Callable, color := STICKER, size := 28) -> Sticker:
	var b := Sticker.new()
	b.setup(text, color, size)
	b.pressed.connect(pressed)
	return b


## A plain pen-drawn word to press: for small things.
static func link(text: String, pressed: Callable, size := 22, color := PEN) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(false, 500))
	b.add_theme_font_size_override("font_size", size)
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(s, color if s != "font_pressed_color" else color.darkened(0.3))
	var line := StyleBoxFlat.new()
	line.bg_color = Color.TRANSPARENT
	line.border_color = Color(color, 0.45)
	line.border_width_bottom = 2
	line.set_content_margin_all(6)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, line)
	b.custom_minimum_size.y = 48
	b.pressed.connect(func():
		Sound.play("button")
		Platform.vibrate(8, 0.3)
		pressed.call())
	return b


static func field(text: String, longest: int, hint := "") -> LineEdit:
	var f := LineEdit.new()
	f.text = text
	f.placeholder_text = hint
	f.max_length = longest
	f.context_menu_enabled = false
	f.add_theme_font_override("font", font(false, 500))
	f.add_theme_font_size_override("font_size", 28)
	f.add_theme_color_override("font_color", PEN)
	f.add_theme_color_override("caret_color", STAMP)
	f.add_theme_color_override("font_placeholder_color", Color(PEN, 0.35))
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.45)
	s.border_color = PEN
	s.border_width_bottom = 2
	s.set_content_margin_all(8)
	for n in ["normal", "focus", "read_only"]:
		f.add_theme_stylebox_override(n, s)
	f.custom_minimum_size.y = 54
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


## Choices beside each other; the chosen one has a ring drawn round it.
static func choice(names: Array, chosen: int, picked: Callable, size := 20) -> Choice:
	var c := Choice.new()
	c.setup(names, chosen, size)
	c.picked.connect(picked)
	return c


static func switch(on: bool, flipped: Callable) -> Choice:
	return choice([TranslationServer.translate("OFF"), TranslationServer.translate("ON")], int(on), func(i): flipped.call(i == 1))


static func slider(from: float, to: float, step: float, value: float, moved: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(250, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(PEN, 0.35)
	rail.content_margin_top = 2
	rail.content_margin_bottom = 2
	rail.set_corner_radius_all(2)
	var done := rail.duplicate()
	done.bg_color = PEN
	s.add_theme_stylebox_override("slider", rail)
	s.add_theme_stylebox_override("grabber_area", done)
	s.add_theme_stylebox_override("grabber_area_highlight", done)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(n, dot(26, STAMP))
	s.value_changed.connect(moved)
	return s


static var _dots := {}
static func dot(d: int, color: Color) -> Texture2D:
	var key := "%d%s" % [d, color.to_html()]
	if not _dots.has(key):
		var im := Image.create(d * 2, d * 2, false, Image.FORMAT_RGBA8)
		for y in d * 2:
			for x in d * 2:
				var r := Vector2(x + 0.5 - d, y + 0.5 - d).length()
				im.set_pixel(x, y, Color(color.darkened(0.28 * smoothstep(d - 5.0, d - 3.0, r)), clampf(d - 1.0 - r, 0, 1)))
		im.resize(d, d, Image.INTERPOLATE_LANCZOS)
		_dots[key] = ImageTexture.create_from_image(im)
	return _dots[key]


## Something in the middle of the screen, with the shop darkened behind it.
static func middle(darkness: float) -> Control:
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.01, darkness)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(shade)
	var c := CenterContainer.new()
	c.name = "middle"
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(c)
	return all


## A page to put things on. Returns its column.
static func page(size: Vector2, margin := 0.0) -> Page:
	var p := Page.new()
	p.setup(size, margin)
	return p


static func number(n: int) -> String:
	return str(n)


static func clock(seconds: float) -> String:
	var s := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


## A page of the notebook.
class Page:
	extends PanelContainer
	var inside: VBoxContainer
	var _paint: ShaderMaterial
	var _sheet: ColorRect

	func setup(size_: Vector2, margin: float) -> void:
		custom_minimum_size = size_
		var none := StyleBoxEmpty.new()
		add_theme_stylebox_override("panel", none)
		var shade := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0.0)
		s.shadow_color = Color(0.05, 0.03, 0.0, 0.5)
		s.shadow_size = 18
		s.shadow_offset = Vector2(3, 7)
		s.set_corner_radius_all(6)
		shade.add_theme_stylebox_override("panel", s)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		_sheet = ColorRect.new()
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://assets/shaders/page.gdshader")
		_paint.set_shader_parameter("paper", preload("res://assets/ui/paper.jpg"))
		_paint.set_shader_parameter("margin", margin)
		_sheet.material = _paint
		_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(_sheet)
		_sheet.resized.connect(_fit)
		var m := MarginContainer.new()
		for side in ["left", "right"]:
			m.add_theme_constant_override("margin_" + side, 30)
		m.add_theme_constant_override("margin_top", 22)
		m.add_theme_constant_override("margin_bottom", 22)
		add_child(m)
		inside = Look.column(12)
		m.add_child(inside)

	func _fit() -> void:
		_paint.set_shader_parameter("size", _sheet.size)
		_paint.set_shader_parameter("right_to_left", 1.0 if is_layout_rtl() else 0.0)


## A price sticker that is a button.
class Sticker:
	extends BaseButton
	var color := Look.STICKER
	var text := "": set = set_text
	var _size := 28
	var _press := 0.0
	var _outline: PackedVector2Array
	var _icon: Texture2D

	func setup(text_: String, color_: Color, size_: int) -> void:
		color = color_
		_size = size_
		text = text_
		focus_mode = Control.FOCUS_NONE
		pressed.connect(func():
			Sound.play("button")
			Platform.vibrate(8, 0.3))
		resized.connect(_shape)

	func icon(t: Texture2D) -> Sticker:
		_icon = t
		set_text(text)
		return self

	func set_text(t: String) -> void:
		text = t
		var w := Look.font(false, 600).get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x if text else 0.0
		custom_minimum_size = Vector2(w + _size * 2.0 + (_size * 1.3 if _icon and text else 0.0), _size * 2.35)
		if _icon and text == "":
			custom_minimum_size = Vector2.ONE * _size * 2.1
		queue_redraw()

	## Rounded, with a slightly uneven cut edge.
	func _shape() -> void:
		_outline = PackedVector2Array()
		var r := minf(size.y * 0.28, 18.0)
		var n := RandomNumberGenerator.new()
		n.seed = hash(text) + int(size.x)
		for c in 4:
			var mid := Vector2(r if c in [0, 3] else size.x - r, r if c < 2 else size.y - r)
			for i in 7:
				var a := PI + c * PI / 2 + i * PI / 12
				_outline.append(mid + Vector2(cos(a), sin(a)) * r + Vector2(n.randf_range(-0.7, 0.7), n.randf_range(-0.7, 0.7)))
		pivot_offset = size / 2
		queue_redraw()

	func _process(delta: float) -> void:
		var want := 1.0 if button_pressed or is_pressed() else 0.0
		if not is_equal_approx(_press, want):
			_press = move_toward(_press, want, delta * 12.0)
			queue_redraw()

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_TRANSLATION_CHANGED]:
			if what == NOTIFICATION_TRANSLATION_CHANGED:
				set_text(text)
			queue_redraw()

	func _draw() -> void:
		if _outline.size() < 3:
			_shape()
		var off := 0.38 if disabled else 1.0
		var lift := 1.0 - _press
		draw_set_transform(Vector2(2, 2 + 4 * lift), 0, Vector2.ONE)
		draw_colored_polygon(_outline, Color(0.05, 0.03, 0, 0.30 * off))
		draw_set_transform(Vector2(0, 2.0 * _press), 0, Vector2.ONE)
		var c := color.lightened(0.06) if is_hovered() and not disabled else color
		draw_colored_polygon(_outline, Color(c.darkened(0.08 * _press), 0.5 + 0.5 * off))
		var edge := _outline.duplicate()
		edge.append(edge[0])
		draw_polyline(edge, Color(c.darkened(0.25), 0.8 * off), 1.5, true)
		var ink := Look.PEN if color == Look.STICKER or color == Look.PAPER else Look.PAPER
		ink.a = off
		# the thin printed line inside, as on old price labels
		var inner := PackedVector2Array()
		for p in edge:
			inner.append(size / 2 + (p - size / 2) * ((size - Vector2(12, 12)) / size))
		draw_polyline(inner, Color(ink, 0.35 * off), 1.2, true)
		var f := Look.font(false, 600)
		var t := tr(text)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x if t else 0.0
		var x := (size.x - w) / 2
		if _icon:
			var s := _size * 1.15
			var all := w + (s * 1.2 if t else s)
			var start := (size.x - all) / 2
			var rtl := is_layout_rtl()
			draw_texture_rect(_icon, Rect2(Vector2(start + all - s if rtl and t else start, (size.y - s) / 2), Vector2(s, s)), false, ink)
			x = start if rtl else start + s * 1.2
		if t:
			draw_string(f, Vector2(x, size.y / 2 + (f.get_ascent(_size) - f.get_descent(_size)) / 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, ink)


## Words beside each other; a pen ring marks the chosen one.
class Choice:
	extends HFlowContainer
	signal picked(i: int)
	var chosen := 0

	func setup(names: Array, now: int, size_: int) -> void:
		add_theme_constant_override("h_separation", 6)
		chosen = now
		for i in names.size():
			var b := Button.new()
			b.text = names[i]
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_override("font", Look.font(false, 500))
			b.add_theme_font_size_override("font_size", size_)
			b.custom_minimum_size = Vector2(54, 46)
			b.pressed.connect(func():
				Sound.play("button")
				choose(i)
				picked.emit(i))
			add_child(b)
		choose(now)
		if names.size() <= 3:                     # few enough to stay beside each other
			var w := -6.0
			for n: String in names:
				w += maxf(54.0, Look.font(false, 500).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x + 26.0) + 6.0
			custom_minimum_size.x = ceilf(w) + 2.0

	func choose(i: int) -> void:
		chosen = i
		for n in get_child_count():
			var b: Button = get_child(n)
			var on := n == i
			var s := StyleBoxFlat.new()
			s.bg_color = Color(Look.STICKER, 0.75) if on else Color(1, 1, 1, 0.0)
			s.border_color = Look.PEN if on else Color(Look.PEN, 0.25)
			s.set_border_width_all(2 if on else 1)
			s.set_corner_radius_all(14)
			s.content_margin_left = 12
			s.content_margin_right = 12
			for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				b.add_theme_stylebox_override(k, s)
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, Look.PEN if on else Color(Look.PEN, 0.75))

	func lock(on: bool) -> void:
		for b: Button in get_children():
			b.disabled = on
			b.add_theme_color_override("font_disabled_color", Look.PEN)


## The red rubber stamp: a word in a ring, pressed on a little crooked.
class Stamp:
	extends Control
	var text := ""
	var ink := 0.0
	var _big := 1.0: set = _set_big          ## its own size and tilt: a container straightens whatever is in it

	func _set_big(v: float) -> void:
		_big = v
		queue_redraw()

	func setup(t: String, big := 150.0) -> void:
		text = t
		custom_minimum_size = Vector2(big * 2.3, big)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func land(after := 0.0) -> void:
		_big = 1.9
		ink = 0.0
		var t := create_tween()
		t.tween_interval(after)
		t.tween_callback(func(): ink = 1.0; queue_redraw())
		t.tween_property(self, "_big", 1.0, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(func():
			Sound.play("stamp")
			Platform.vibrate(45, 0.9))
		t.tween_property(self, "_big", 1.03, 0.05)
		t.tween_property(self, "_big", 1.0, 0.08)

	func _draw() -> void:
		if ink <= 0.0:
			return
		draw_set_transform_matrix(Transform2D(0.0, size / 2) * Transform2D(-0.07, Vector2.ONE * _big, 0.0, Vector2.ZERO) * Transform2D(0.0, -size / 2))
		var c := Color(Look.STAMP, 0.86 * ink)
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		for k in [[0.0, 5.0], [9.0, 1.8]]:
			var s := StyleBoxFlat.new()
			s.draw_center = false
			s.border_color = c
			s.set_border_width_all(int(k[1]) if k[1] > 2 else 2)
			s.set_corner_radius_all(16)
			draw_style_box(s, r.grow(-k[0]))
		var f := Look.font(true)
		var px := int(size.y * 0.42)
		var t := tr(text)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if w > size.x - 50:
			px = int(px * (size.x - 50) / w)
			w = size.x - 50
		draw_string(f, Vector2((size.x - w) / 2, size.y / 2 + (f.get_ascent(px) - f.get_descent(px)) / 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
