extends Node
## Every difference between Android, Windows and test runs.

signal back_pressed()                      ## Android's back button or gesture

var is_android := OS.has_feature("android")
var is_pc := not OS.has_feature("mobile")
var mouse := is_pc                         ## mouse and keyboard; thumbs otherwise
var _args := {}
var _wifi_lock                             ## keeps the phone listening for "who has a room?"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var words := Array(OS.get_cmdline_user_args())
	if is_android and FileAccess.file_exists("user://test_args.txt"):     # the emulator test puts it there; an app has no command line
		words.append_array(FileAccess.get_file_as_string("user://test_args.txt").strip_edges().split(" ", false))
	for a: String in words:
		var parts := a.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	if arg("touch") != "":
		mouse = false
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false


## Options for the automatic tests, after "--" on the command line. A normal start has none.
func arg(key: String, fallback := "") -> String:
	return _args.get(key, fallback)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_pressed.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and is_pc:
		Settings.set_value("window", "full" if Settings.window == "windowed" else "windowed")


func vibrate(ms: int, strength := 1.0) -> void:
	if is_android and Settings.vibration:
		Input.vibrate_handheld(ms, strength)


## A room is open or a round is played: no sleeping, and the Wi-Fi listens to everybody.
func stay_awake(on: bool) -> void:
	DisplayServer.screen_set_keep_on(on)
	if is_android:
		_listen(on)


func _listen(on: bool) -> void:
	if on == (_wifi_lock != null):
		return
	if not on:
		_wifi_lock.release()
		_wifi_lock = null
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var context = runtime.getApplicationContext() if runtime else null
	var wifi = context.getSystemService("wifi") if context else null
	var lock = wifi.createMulticastLock("estoghomaya") if wifi else null
	if lock:
		lock.setReferenceCounted(false)
		lock.acquire()
		_wifi_lock = lock


## The parts of the screen hidden by a camera hole or round corners, in our own units: left, top, right, bottom.
func safe_margins() -> Vector4:
	if not is_android:
		return Vector4.ZERO
	var s := Vector2(DisplayServer.window_get_size())
	var r := DisplayServer.get_display_safe_area()
	var k := get_tree().root.get_visible_rect().size.x / maxf(s.x, 1.0)
	var side := maxf(r.position.x, s.x - r.end.x)
	return Vector4(maxf(side, 0), maxf(r.position.y, 0), maxf(side, 0), maxf(s.y - r.end.y, 0)) * k


## A name to start with.
func device_name() -> String:
	return OS.get_model_name() if is_android else OS.get_environment("USERNAME")
