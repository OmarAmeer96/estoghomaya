extends Node
## Every sound, from a pool made at the start. Names are files in assets/sounds: "hit_tin" plays one of hit_tin_1, hit_tin_2 ...
## Sounds in the shop come from their place, and a wall in between muffles them.

const FOLDER := "res://assets/sounds/"
const LOUD := {"shoot": -3.0, "step": -12.0, "scrape": -7.0, "whistle": 1.0, "found": 2.0, "tick": -8.0, "button": -10.0, "hit_wall": -4.0, "land_tin": -6.0, "land_wood": -6.0, "land_cardboard": -6.0, "land_glass": -9.0, "land_sack": -6.0, "become": -6.0, "lock": -8.0, "no": -10.0, "mark": -6.0}

var _files := {}                           ## name -> [streams]
var _far: Array[AudioStreamPlayer3D] = []
var _near: Array[AudioStreamPlayer] = []
var _next_far := 0
var _next_near := 0
var _loops := {}
var _last := {}                            ## name -> which one was played, so the same never comes twice in a row
var heard: Array = []                      ## for the tests: [name, place, muffled]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Shop", "Room"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var hall := AudioEffectReverb.new()        # a small full room
	hall.room_size = 0.28
	hall.damping = 0.72
	hall.wet = 0.10
	hall.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Shop"), hall)
	var muffle := AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = 480
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Shop"), muffle)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Room"), muffle)
	in_box(false)
	for f in ResourceLoader.list_directory(FOLDER):
		if not (f.ends_with(".ogg") or f.ends_with(".wav")):
			continue
		var n := f.get_basename()
		var key := n.substr(0, n.rfind("_")) if n.substr(n.rfind("_") + 1).is_valid_int() else n
		_files.get_or_add(key, []).append(load(FOLDER + f))
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Shop"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 9.0
		p.panning_strength = 1.4
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(p)
		_far.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_near.append(p)
	Settings.changed.connect(func(k): if k in ["volume", "room_volume"]: _volumes())
	_volumes()


func _volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.volume, 0.0001)))
	AudioServer.set_bus_mute(0, Settings.volume < 0.01)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Room"), linear_to_db(maxf(Settings.room_volume, 0.0001)))


## Everything sounds as from inside the cardboard box.
func in_box(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Shop"), 1, on)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Room"), 0, on)


func _pick(name_: String) -> AudioStream:
	var list: Array = _files.get(name_, [])
	if list.is_empty():
		return null
	var i := randi() % list.size()
	if list.size() > 1 and i == _last.get(name_, -1):
		i = (i + 1) % list.size()
	_last[name_] = i
	return list[i]


func has(name_: String) -> bool:
	return _files.has(name_)


## For this player only.
func play(name_: String, volume := 1.0) -> void:
	var s := _pick(name_)
	if s == null:
		return
	var p := _near[_next_near]
	_next_near = (_next_near + 1) % _near.size()
	p.stream = s
	p.volume_db = LOUD.get(name_, -4.0) + linear_to_db(volume)
	p.pitch_scale = randf_range(0.97, 1.03)
	p.play()


## Somewhere in the shop. id: whistles of one player always have the same pitch. reach: farther away it is not heard.
func at(name_: String, place: Vector3, id := 0, reach := 60.0, volume := 1.0) -> void:
	var s := _pick(name_)
	var ear := get_viewport().get_camera_3d()
	if s == null or ear == null:
		return
	var far := ear.global_position.distance_to(place)
	if far > reach:
		return
	var wall := false
	var world := ear.get_world_3d()
	if world and far > 1.0:
		var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ear.global_position, place, Layers.WORLD)) if world.direct_space_state else {}
		wall = not hit.is_empty() and hit.position.distance_to(place) > 1.5
	if Platform.arg("bot") != "":
		heard.append([name_, place, wall])
	var p := _far[_next_far]
	_next_far = (_next_far + 1) % _far.size()
	p.stream = s
	p.global_position = place
	p.max_distance = reach
	p.volume_db = LOUD.get(name_, 0.0) + linear_to_db(volume) - (4.0 if wall else 0.0)
	p.attenuation_filter_cutoff_hz = 2600.0 if wall else 14000.0
	p.attenuation_filter_db = -20.0
	p.pitch_scale = 0.92 + 0.16 * fposmod(id * 0.37, 1.0) if id != 0 else randf_range(0.94, 1.06)
	p.play()


func no_hums() -> void:
	for p in _loops.values():
		p.queue_free()
	_loops.clear()


## Sounds that never stop: the fridge, the fan, the street.
func hum(name_: String, place: Vector3, reach: float, db: float) -> void:
	if _loops.has(name_) or not _files.has(name_):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "Room"
	var s: AudioStream = _files[name_][0]
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.max_distance = reach
	p.unit_size = 7.0
	p.volume_db = db
	p.position = place
	p.finished.connect(p.play)
	add_child(p)
	p.play()
	_loops[name_] = p
