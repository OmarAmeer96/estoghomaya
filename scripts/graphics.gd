extends Node
## All graphics choices and what they do. Every choice shows at once, except the textures, which are read when the game starts.
## None of them ever moves, removes or simplifies an object: things and hiders always change together.

const PRESETS := {
	"android": {
		"low": {"resolution": 65, "textures": 0, "shadows": 0, "reflections": 0, "effects": 0, "edges": 0},
		"medium": {"resolution": 80, "textures": 1, "shadows": 1, "reflections": 0, "effects": 1, "edges": 1},
		"high": {"resolution": 90, "textures": 2, "shadows": 2, "reflections": 1, "effects": 1, "edges": 1},
		"ultra": {"resolution": 100, "textures": 2, "shadows": 2, "reflections": 1, "effects": 1, "edges": 2},
	},
	"pc": {
		"low": {"resolution": 67, "fsr": true, "textures": 1, "shadows": 0, "reflections": 0, "effects": 0, "ambient": 0, "edges": 2},
		"medium": {"resolution": 85, "fsr": false, "textures": 2, "shadows": 1, "reflections": 0, "effects": 1, "ambient": 1, "edges": 2},
		"high": {"resolution": 100, "fsr": false, "textures": 3, "shadows": 2, "reflections": 1, "effects": 2, "ambient": 1, "edges": 2},
		"ultra": {"resolution": 100, "fsr": false, "textures": 3, "shadows": 3, "reflections": 2, "effects": 2, "ambient": 2, "edges": 2},
	},
}
## What can be chosen: the setting, its values' names.
const OPTIONS := {
	"android": {"textures": ["LOW", "MEDIUM", "HIGH"], "shadows": ["OFF", "LOW", "HIGH"], "reflections": ["LOW", "HIGH"], "effects": ["OFF", "ON"], "edges": ["OFF", "2x", "4x"]},
	"pc": {"textures": ["LOW", "MEDIUM", "HIGH", "ULTRA"], "shadows": ["LOW", "MEDIUM", "HIGH", "ULTRA"], "reflections": ["LOW", "HIGH", "ULTRA"], "effects": ["OFF", "LOW", "HIGH"], "ambient": ["OFF", "ON", "HIGH"], "edges": ["OFF", "MSAA", "TAA"]},
}
const FRAME_LIMITS := {"android": [30, 60, 90, 120], "pc": [30, 60, 90, 120, 144, 165, 240, 0, -1]}
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const LEAST_SCALE := 0.5                   ## automatic resolution never goes below this part of the screen

var kind := "pc"                           ## which set of choices this device has
var forward := true                        ## Forward+, with the finer effects
var shop: Shop
var contact := false                       ## shadows are off: a soft dark patch under every object instead
var _auto := 1.0                           ## what automatic resolution takes away
var _clock := 0.0
var _frames := 0
var _good := 0.0
var _bad := 0
var _fps := CanvasLayer.new()
var _fps_text := Label.new()
var _fps_clock := 0.0
var _fps_frames := 0
var _hold := 3.0                           ## seconds before judging again: something is being loaded


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	kind = "android" if Platform.is_android or Platform.arg("set") == "phone" else "pc"
	forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	Mats.quality = "phone" if kind == "android" else "pc"
	if Platform.arg("preset") != "":
		use_preset(Platform.arg("preset"))
		Settings.measured = true
	elif Settings.preset == "":
		use_preset("medium")
	Mats.smaller_by = maxi(0, OPTIONS[kind].textures.size() - 1 - Settings.textures)
	Settings.changed.connect(_on_changed)
	_fps.layer = 90
	_fps_text.position = Vector2(12, 690)
	_fps_text.add_theme_font_size_override("font_size", 16)
	_fps_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps_text.add_theme_constant_override("outline_size", 5)
	_fps.add_child(_fps_text)
	add_child(_fps)
	_window()
	apply()


func use_preset(name_: String) -> void:
	if not PRESETS[kind].has(name_):
		return
	for k in PRESETS[kind][name_]:
		Settings.set(k, PRESETS[kind][name_][k])
	Settings.set_value("preset", name_)
	apply()


func _on_changed(key: String) -> void:
	if PRESETS[kind].high.has(key) and Settings.preset != "custom":
		Settings.preset = "custom"
	if key in ["window", "monitor", "window_size"]:
		_window()
	if key in ["resolution", "fsr", "textures", "shadows", "reflections", "effects", "ambient", "edges", "frame_limit", "auto_resolution", "show_fps"]:
		_auto = 1.0
		apply()


func _window() -> void:
	if not Platform.is_pc or Platform.arg("window") != "" or DisplayServer.get_name() == "headless":
		return
	var screen := clampi(Settings.monitor, 0, DisplayServer.get_screen_count() - 1)
	if Settings.window == "full":
		DisplayServer.window_set_current_screen(screen)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var s: Vector2i = WINDOW_SIZES[clampi(Settings.window_size, 0, WINDOW_SIZES.size() - 1)]
		var room := DisplayServer.screen_get_usable_rect(screen)
		s = s.min(room.size)
		DisplayServer.window_set_size(s)
		DisplayServer.window_set_position(room.position + (room.size - s) / 2)


## Puts every choice into effect.
func apply() -> void:
	var view := get_tree().root
	var limit: int = Settings.frame_limit
	Engine.max_fps = maxi(0, limit) if Platform.arg("no_limit") == "" else 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if limit == -1 or kind == "android" else DisplayServer.VSYNC_DISABLED)
	_scale()
	var edges: int = Settings.edges
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.use_taa = false
	if kind == "android":
		view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(edges, 0, 2)]
	elif edges == 1 or (edges == 2 and not forward):
		view.msaa_3d = Viewport.MSAA_4X
	elif edges == 2 and not _uses_fsr():
		view.use_taa = true
	# how finely far surfaces are drawn, to match a picture that is scaled up
	view.texture_mipmap_bias = 0.0
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_4X if kind == "android" else Viewport.ANISOTROPY_16X
	var s: int = Settings.shadows
	var sun: int
	var small: int
	if kind == "android":
		contact = s == 0
		sun = [1024, 1024, 2048][clampi(s, 0, 2)]
		small = [0, 512, 1024][clampi(s, 0, 2)]
		var soft := [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][clampi(s, 0, 2)] as RenderingServer.ShadowQuality
		RenderingServer.directional_soft_shadow_filter_set_quality(soft)
		RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	else:
		contact = false
		sun = [2048, 4096, 4096, 8192][clampi(s, 0, 3)]
		small = [1024, 2048, 4096, 4096][clampi(s, 0, 3)]
		var soft := [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][clampi(s, 0, 3)] as RenderingServer.ShadowQuality
		RenderingServer.directional_soft_shadow_filter_set_quality(soft)
		RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.directional_shadow_atlas_set_size(sun, kind == "android")
	# In the flat many lamps can be in sight: room for each at the same size, or they would push one another out and be drawn anew again and again.
	var many := Place.now == "flat"
	view.positional_shadow_atlas_size = small * (2 if many else 1)
	view.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if many else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	view.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if many else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	view.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
	view.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if many else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64
	_fps_text.visible = Settings.show_fps
	if shop:
		_light()


func _uses_fsr() -> bool:
	return forward and Settings.fsr and Settings.resolution < 100


func _scale() -> void:
	var view := get_tree().root
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if _uses_fsr() else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = clampf(Settings.resolution / 100.0 * (_auto if Settings.auto_resolution else 1.0), LEAST_SCALE if Platform.arg("tiny") == "" else 0.25, 1.0)
	if Platform.arg("tiny") != "":         # tests on machines without a graphics card
		view.scaling_3d_scale = 0.25
	view.disable_3d = Platform.arg("blind") != ""


## What belongs to the shop itself: shadows, sunbeams, reflections, haze.
func _light() -> void:
	var s: int = Settings.shadows
	var real := kind == "pc" or s > 0
	var e := shop.world.environment
	shop.sun.shadow_enabled = real
	shop.use_sun_map(not real)
	shop.sun.shadow_blur = 1.0 if forward else 0.6           # few samples: a narrower edge shows no dots
	shop.sun.light_angular_distance = [0.0, 0.25, 0.35, 0.4][clampi(s, 0, 3)] if forward else 0.0
	var big: float = [0.0, 0.0, 0.3, 0.4][clampi(s, 0, 3)] if forward else 0.0
	shop.use_lamps(real, kind == "pc" or s > 1, big)
	var fx: int = Settings.effects
	e.glow_enabled = fx > 0
	shop.show_beams(fx > 0 and not forward)
	shop.show_dust(fx > 0)
	if forward:
		e.volumetric_fog_enabled = fx > 0
		if fx > 0:
			RenderingServer.environment_set_volumetric_fog_volume_size(64 if fx == 1 else 128, 48 if fx == 1 else 96)
		var r: int = Settings.reflections
		e.ssr_enabled = r > 0
		e.ssr_max_steps = 48 if r < 2 else 96
		var a: int = Settings.ambient
		e.ssao_enabled = a > 0
		e.ssil_enabled = a > 1
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if a < 2 else RenderingServer.ENV_SSAO_QUALITY_HIGH, a < 2, 0.5, 2, 50, 300)
	shop.use_probes(Settings.reflections if kind == "pc" else Settings.reflections)
	get_tree().call_group("contact", "set_visible", contact)


# --- automatic resolution --------------------------------------------------------

func target_fps() -> float:
	var screen := DisplayServer.screen_get_refresh_rate()
	if screen < 20.0:
		screen = 60.0
	var limit: int = Settings.frame_limit
	return screen if limit == -1 else minf(float(limit) if limit > 0 else 60.0, screen if kind == "android" else 1000.0)


## Something is being loaded: what happens now says nothing about the graphics.
func hold(seconds := 2.0) -> void:
	_hold = maxf(_hold, seconds)
	_clock = 0.0
	_frames = 0


func _process(delta: float) -> void:
	if Settings.show_fps:
		_fps_clock += delta
		_fps_frames += 1
		if _fps_clock > 0.5:
			_fps_text.text = "%d fps   %d%%" % [roundi(_fps_frames / _fps_clock), roundi(get_tree().root.scaling_3d_scale * 100)]
			_fps_text.position.y = get_tree().root.get_visible_rect().size.y - 30
			_fps_clock = 0.0
			_fps_frames = 0
	if not Settings.auto_resolution or shop == null or Platform.arg("no_auto") != "":
		return
	if _hold > 0.0 or delta > 0.3 or not get_window().has_focus():
		_hold = maxf(_hold - delta, 0.0)
		_clock = 0.0
		_frames = 0
		return
	_clock += delta
	_frames += 1
	if _clock < 0.6:
		return
	var fps := _frames / _clock
	_clock = 0.0
	_frames = 0
	var want := target_fps()
	if fps < want * 0.90:
		_good = 0.0
		_bad += 1
		if _bad >= 2 and Settings.resolution / 100.0 * _auto > LEAST_SCALE:
			_bad = 0
			_auto = maxf(_auto - (0.10 if fps < want * 0.7 else 0.05), 0.4)
			_scale()
	else:
		_bad = 0
		_good += 0.6
		# room again: a small step back, and not too soon, so it does not swing to and fro
		if _good > 6.0 and _auto < 1.0:
			_good = 0.0
			_auto = minf(_auto + 0.05, 1.0)
			_scale()


# --- the first start -------------------------------------------------------------

## Five hidden seconds of the shop, at the middle setting; then the preset that suits this device.
func measure(camera: Camera3D, seconds := 5.0) -> String:
	use_preset("medium")
	var view := get_tree().root
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var limit := Engine.max_fps
	Engine.max_fps = 0
	camera.look_at_from_position(shop.measured()[0], shop.measured()[1])
	camera.fov = 70
	var start := Time.get_ticks_msec()
	var frames := 0
	var gpu := []
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		await get_tree().process_frame
		if Time.get_ticks_msec() - start > seconds * 300.0:        # the first pictures are still getting ready
			frames += 1
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
	var each := seconds * 700.0 / maxi(frames, 1)
	gpu.sort()
	var ms: float = gpu[gpu.size() / 2] if gpu.size() else 0.0
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), false)
	Engine.max_fps = limit
	if ms < 0.05 or ms > each:             # not every driver tells; then the frames themselves
		ms = each
	var name_ := choose(kind, ms)
	print("[graphics] measured %.1f ms a picture (%.1f ms between pictures): %s" % [ms, each, name_])
	use_preset(name_)
	Settings.set_value("measured", true)
	return name_


## ms: how long one picture takes on the medium preset.
static func choose(kind_: String, ms: float) -> String:
	if kind_ == "android":
		return "high" if ms < 8.0 else "medium" if ms < 15.5 else "low"
	return "ultra" if ms < 3.0 else "high" if ms < 7.5 else "medium" if ms < 14.0 else "low"
