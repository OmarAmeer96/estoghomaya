extends Node
## What this player chose, kept on this device. Graphics choices are here too; graphics.gd puts them into effect.

signal changed(key: String)

const FILE := "user://settings.cfg"

# --- general ---
var player_name := ""
var color := 0
var language := "ar"
var vibration := true
# --- controls ---
var left_handed := false
var sensitivity := 1.0                     ## 0.3 to 3
var invert_look := false
# --- sound, 0 to 1 ---
var volume := 0.9
var room_volume := 0.7                     ## the shop's own hum
# --- graphics, see graphics.gd ---
var measured := false                      ## the first start's measurement was made
var preset := ""                           ## low, medium, high, ultra or custom
var resolution := 100
var fsr := false
var textures := 2
var shadows := 2
var reflections := 1
var effects := 1
var ambient := 1
var edges := 1
var frame_limit := 60                      ## 0: none, -1: VSync
var auto_resolution := true
var show_fps := false
var window := "full"                       ## full or windowed
var monitor := 0
var window_size := 1                       ## in Graphics.WINDOW_SIZES
# --- the host's last choices ---
var minutes := Config.HUNT_MINUTES_DEFAULT  ## in the shop
var minutes_flat := 5
var map := "shop"                          ## see Config.MAPS
var watch_only := false
var online := false                        ## the last choice between the same Wi-Fi and online

const KEYS := ["player_name", "color", "language", "vibration", "left_handed", "sensitivity", "invert_look", "volume", "room_volume",
	"measured", "preset", "resolution", "fsr", "textures", "shadows", "reflections", "effects", "ambient", "edges", "frame_limit", "auto_resolution",
	"show_fps", "window", "monitor", "window_size", "minutes", "minutes_flat", "map", "watch_only", "online"]
var _save_in := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := ConfigFile.new()
	var known := f.load(FILE) == OK
	color = randi() % Config.PLAYER_COLORS.size()
	if known:
		for k in KEYS:
			var v = f.get_value("game", k, get(k))
			if typeof(v) == typeof(get(k)) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(get(k)) in [TYPE_INT, TYPE_FLOAT]):
				set(k, v)
	color = clampi(color, 0, Config.PLAYER_COLORS.size() - 1)
	sensitivity = clampf(sensitivity, 0.3, 3.0)
	if Platform.arg("map") != "":
		map = Platform.arg("map")
	if not Place.known(map):
		map = "shop"
	if Platform.arg("name") != "":
		player_name = Platform.arg("name")
	if Platform.arg("language") != "":
		language = Platform.arg("language")
	TranslationServer.set_locale(language)


func set_value(key: String, value) -> void:
	set(key, value)
	if key == "language":
		TranslationServer.set_locale(language)
	_save_in = 0.4                         # a slider changes many times a second
	changed.emit(key)


func _process(delta: float) -> void:
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0:
			save()


func save() -> void:
	_save_in = -1.0
	if Platform.arg("no_save") != "":
		return
	var f := ConfigFile.new()
	for k in KEYS:
		f.set_value("game", k, get(k))
	f.save(FILE)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and _save_in > 0.0:
		save()
