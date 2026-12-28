class_name Controls
extends Control
## Thumbs: a floating joystick on one side, swiping and round buttons on the other. Every finger is followed by its own number,
## so moving, looking and pressing work together. On a computer: WASD, mouse, Space, left click, E, wheel, Q, Esc.

signal lock_pressed()
signal become_pressed()
signal whistle_pressed()
signal menu_wanted()

const INK := Color("1F3A6E")
const PAPER := Color("F3EFE3")
const RED := Color("C0322B")
const YELLOW := Color("E9B824")

class Finger:
	var role := ""                       ## stick, look, or a button's name
	var at := Vector2.ZERO
	var from := Vector2.ZERO
	var sliding := false                 ## it turns the camera (or, on Lock, the object)

var wish: Wish
var hunter := false: set = _set_hunter
var locked := false
var only_look := false: set = _set_only_look      ## found, watching or waiting: no buttons, but the thumb still turns the camera
var may_become := false                  ## something in the middle can be become
var may_whistle := false
var playing := false                     ## the mouse belongs to the game
var menu_open := false: set = _set_menu
var reload := 0.0
var covers: Array[Control] = []          ## things on top: fingers there are not ours

var _fingers := {}
var _stick_at := Vector2.ZERO
var _stick := Vector2.ZERO
var _knob := Vector2.ZERO
var _buttons := {}                       ## name -> [centre, radius]
var _press := {}
var _icons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	for n in ["fire", "jump", "become", "lock", "unlock", "whistle"]:
		_icons[n] = load("res://assets/ui/%s.svg" % n)
	resized.connect(_arrange)
	Settings.changed.connect(func(_k): _arrange())
	_arrange()


func _set_hunter(on: bool) -> void:
	if hunter != on:
		hunter = on
		release()
		_arrange()


func _set_only_look(on: bool) -> void:
	if only_look != on:
		only_look = on
		release()
		_arrange()


func _arrange() -> void:
	var m := Platform.safe_margins()
	var h := size.y - maxf(m.w, 10.0)
	var place := func(from_edge: float, up: float) -> Vector2:
		return Vector2(m.x + from_edge if Settings.left_handed else size.x - m.z - from_edge, h - up)
	if hunter:
		_buttons = {"fire": [place.call(150.0, 150.0), 92.0], "jump": [place.call(330.0, 104.0), 64.0]}
	else:
		_buttons = {"lock": [place.call(142.0, 142.0), 84.0], "jump": [place.call(310.0, 100.0), 62.0], "become": [place.call(292.0, 256.0), 62.0], "whistle": [place.call(120.0, 306.0), 46.0]}
	if only_look:
		_buttons = {}
	queue_redraw()


## Where a button is, for the tests.
func button_place(n: String) -> Vector2:
	return _buttons[n][0] if _buttons.has(n) else Vector2(-1, -1)


func stick_radius() -> float:
	return size.y * Config.STICK_SIZE


func release() -> void:
	_fingers.clear()
	_stick = Vector2.ZERO
	if wish:
		wish.move = Vector2.ZERO
		wish.jump = false
		wish.fire = false


# --- the mouse -------------------------------------------------------------------

func _set_menu(on: bool) -> void:
	menu_open = on
	release()
	_mind_mouse()


func _mind_mouse() -> void:
	if not Platform.mouse:
		return
	var want := Input.MOUSE_MODE_CAPTURED if playing and not menu_open and get_window().has_focus() and Platform.arg("free_mouse") == "" else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _exit_tree() -> void:
	if Platform.mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _computer(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		menu_wanted.emit()
		get_viewport().set_input_as_handled()
		return
	if menu_open or not playing:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Platform.arg("free_mouse") != "":
			_look(event.screen_relative * Config.MOUSE_LOOK_SPEED)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and not hunter:
			lock_pressed.emit()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and not hunter:
			wish.turn += deg_to_rad(Config.WHEEL_TURN)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and not hunter:
			wish.turn -= deg_to_rad(Config.WHEEL_TURN)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E and not hunter:
			become_pressed.emit()
		elif event.physical_keycode == KEY_Q and not hunter:
			whistle_pressed.emit()


# --- thumbs ----------------------------------------------------------------------

func _notification(what: int) -> void:
	# a call can swallow the moment a finger lifts
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		release()


func _button_at(p: Vector2) -> String:
	var best := ""
	var near := INF
	for n in _buttons:
		var d: float = p.distance_to(_buttons[n][0]) / (_buttons[n][1] + 14.0)
		if d < 1.0 and d < near:
			near = d
			best = n
	return best


func _finger_with(role: String) -> Finger:
	for f: Finger in _fingers.values():
		if f.role == role:
			return f
	return null


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or wish == null:
		return
	if Platform.mouse:
		_computer(event)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch(event.index, event.position)
		else:
			_lift(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)


func _touch(number: int, p: Vector2) -> void:
	if menu_open or not playing:
		return
	for c in covers:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return
	var f := Finger.new()
	f.at = p
	f.from = p
	f.role = _button_at(p)
	if f.role == "":
		var stick_side := p.x > size.x / 2 if Settings.left_handed else p.x < size.x / 2
		f.role = "stick" if stick_side and not only_look and _finger_with("stick") == null else "look"
	_fingers[number] = f
	f.sliding = f.role == "look"
	match f.role:
		"stick":
			_stick_at = p                # the joystick appears under the thumb
			_pull_stick(p)
		"become":
			become_pressed.emit()
			Platform.vibrate(12, 0.4)
		"whistle":
			whistle_pressed.emit()
			Platform.vibrate(12, 0.4)


func _drag(number: int, p: Vector2) -> void:
	var f: Finger = _fingers.get(number)
	if f == null:
		return
	var moved := p - f.at
	f.at = p
	if f.role == "stick":
		_pull_stick(p)
		return
	if not f.sliding:
		# pressing a button never nudges the camera; sliding away from it does
		var slid := p - f.from
		var start := size.y * Config.BUTTON_DRAG_START
		if slid.length() < start:
			return
		f.sliding = true
		moved = slid - slid.normalized() * start
	if f.role == "lock":                 # turns the object instead
		if not locked:
			wish.turn += deg_to_rad(moved.x * Config.LOCK_TURN_DEGREES / (size.x / 2.0))
		return
	# a swipe across half the screen always turns the same, on every phone
	_look(moved * Config.SWIPE_DEGREES / (size.x / 2.0))


func _lift(number: int, canceled := false) -> void:
	var f: Finger = _fingers.get(number)
	if f == null:
		return
	_fingers.erase(number)
	if f.role == "stick":
		_stick = Vector2.ZERO
	elif f.role == "lock" and not f.sliding and not canceled:
		lock_pressed.emit()


## Turns the camera at once, by this many degrees. No acceleration.
func _look(degrees: Vector2) -> void:
	var k := Settings.sensitivity
	var up := degrees.y * (-1.0 if Settings.invert_look else 1.0)
	wish.yaw = wrapf(wish.yaw - deg_to_rad(degrees.x * k), -PI, PI)
	wish.pitch = clampf(wish.pitch - deg_to_rad(up * k), -deg_to_rad(Config.LOOK_LIMIT), deg_to_rad(Config.LOOK_LIMIT))


func _pull_stick(p: Vector2) -> void:
	var v := (p - _stick_at) / stick_radius()
	if v.length() > 1.0:                 # it follows a thumb that slides too far
		v = v.normalized()
		_stick_at = p - v * stick_radius()
	var far := clampf((v.length() - Config.STICK_DEAD_ZONE) / (0.95 - Config.STICK_DEAD_ZONE), 0.0, 1.0)
	_stick = v.normalized() * pow(far, Config.STICK_CURVE)
	_knob = v


func _process(delta: float) -> void:
	if wish == null:
		return
	if Platform.mouse:
		_mind_mouse()
		if Platform.arg("bot") != "":
			return
		var on := playing and not menu_open and get_window().has_focus()
		var key := func(k: Key) -> float: return float(on and Input.is_physical_key_pressed(k))
		wish.move = Vector2(key.call(KEY_D) - key.call(KEY_A), key.call(KEY_S) - key.call(KEY_W)).limit_length(1.0)
		wish.jump = key.call(KEY_SPACE) > 0.0
		wish.fire = on and hunter and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		return
	if Platform.arg("bot") == "":
		wish.move = _stick
		wish.jump = _finger_with("jump") != null
		wish.fire = hunter and _finger_with("fire") != null
	for n in _buttons:
		_press[n] = move_toward(_press.get(n, 0.0), 1.0 if _finger_with(n) else 0.0, delta * 9.0)
	queue_redraw()


func _draw() -> void:
	if Platform.mouse or not playing or menu_open:
		return
	if _finger_with("stick"):
		var r := stick_radius()
		draw_circle(_stick_at, r, Color(PAPER, 0.16), true, -1, true)
		draw_arc(_stick_at, r, 0, TAU, 64, Color(PAPER, 0.55), 3.0, true)
		draw_circle(_stick_at + _knob * r * 0.72, 42.0, Color(PAPER, 0.85), true, -1, true)
	for n in _buttons:
		var color := {"fire": RED, "lock": INK, "jump": PAPER, "become": YELLOW, "whistle": PAPER}[n] as Color
		var alpha := 0.82
		if (n == "become" and not may_become) or (n == "whistle" and not may_whistle) or (n == "jump" and locked):
			alpha = 0.22
		if n == "lock" and locked:
			color = RED
		_round(n, color, alpha, "unlock" if n == "lock" and locked else n)


## A round price sticker with a mark on it.
func _round(n: String, color: Color, alpha: float, icon: String) -> void:
	var c: Vector2 = _buttons[n][0]
	var down: float = _press.get(n, 0.0)
	var r: float = _buttons[n][1] * (1.0 - 0.07 * down)
	draw_circle(c + Vector2(0, 4), r + 1, Color(0, 0, 0, 0.28 * alpha), true, -1, true)
	draw_circle(c, r, Color(color.darkened(0.14 * down), alpha), true, -1, true)
	var ink := PAPER if color in [RED, INK] else INK
	draw_arc(c, r - 6, 0, TAU, 64, Color(ink, 0.55 * alpha), 2.0, true)
	if n == "fire" and reload > 0.0:
		draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * (1.0 - reload), 48, Color(YELLOW, 0.95), 5.0, true)
	var t: Texture2D = _icons[icon]
	var s := r * 1.05
	draw_texture_rect(t, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false, Color(ink, minf(1.0, alpha + 0.12)))
