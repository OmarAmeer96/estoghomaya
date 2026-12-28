class_name Track
extends RefCounted
## Another player as the network tells it: about 30 places a second, shown smoothly a moment late.
## The host also asks it where somebody was on a shooter's screen.

const SIZE := 14                       ## bytes per state

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var on_ground := true
var locked := false
var fresh := false                     ## something has arrived
var shown := 0.0                       ## the moment on the screen now, by the sender's clock, in ms

var _states: Array[PackedFloat64Array] = []    ## time, x, y, z, yaw, pitch, flags
var _late := INF                       ## smallest gap seen between the sender's clock and ours, in ms
var _uneven := 0.0                     ## how late the slow messages come after the quick ones, in ms
var _delay := Config.SMOOTH_MOST       ## how far behind the newest places it is shown, in seconds
var _last_look := 0.0


static func pack(time_ms: int, at: Vector3, body_yaw: float, look_pitch: float, ground: bool, lock: bool) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(SIZE)
	b.encode_u32(0, time_ms & 0xFFFFFFFF)
	b.encode_s16(4, clampi(roundi(at.x * 500.0), -32768, 32767))
	b.encode_s16(6, clampi(roundi(at.y * 500.0), -32768, 32767))
	b.encode_s16(8, clampi(roundi(at.z * 500.0), -32768, 32767))
	b.encode_s16(10, roundi(wrapf(body_yaw, -PI, PI) / PI * 32767.0))
	b.encode_s8(12, roundi(clampf(look_pitch, -PI / 2, PI / 2) / PI * 254.0))
	b.encode_u8(13, int(ground) | int(lock) << 1)
	return b


## A state from the network. Returns false if it makes no sense.
func add(b: PackedByteArray, now_ms: int) -> bool:
	if b.size() != SIZE:
		return false
	var t := float(b.decode_u32(0))
	if not _states.is_empty() and t <= _states[-1][0]:
		return true                      # old news
	var s := PackedFloat64Array([t, b.decode_s16(4) / 500.0, b.decode_s16(6) / 500.0, b.decode_s16(8) / 500.0,
		b.decode_s16(10) / 32767.0 * PI, b.decode_s8(12) / 254.0 * PI, b.decode_u8(13)])
	if not _states.is_empty() and _at(s).distance_to(_at(_states[-1])) > 8.0:
		_states.clear()                  # put somewhere else, not walked there
	_states.append(s)
	while _states.size() > 2 and t - _states[1][0] > Config.TRACK_SECONDS * 1000.0:
		_states.pop_front()
	var gap := now_ms - t
	# the quickest message is the best clock; forget it slowly, because clocks drift
	_late = gap if gap < _late or gap - _late > 1000.0 else _late + (gap - _late) * 0.01
	# remembers the worst for a few seconds
	_uneven = maxf(minf(gap - _late, 200.0), _uneven * 0.99)
	fresh = true
	return true


static func _at(s: PackedFloat64Array) -> Vector3:
	return Vector3(s[1], s[2], s[3])


## Works out where this player is shown at this moment.
func show_at(now_ms: float) -> void:
	if _states.is_empty():
		return
	# Just late enough for the next place to be here already. Changes slowly, so nobody sees it.
	var want := clampf(1.0 / Config.SEND_RATE + _uneven / 1000.0 + 0.004, Config.SMOOTH_LEAST, Config.SMOOTH_MOST)
	_delay = move_toward(_delay, want, clampf((now_ms - _last_look) / 1000.0, 0.0, 0.1) * 0.03)
	_last_look = now_ms
	var last := _states[-1]
	shown = clampf(now_ms - _late - _delay * 1000.0, _states[0][0], last[0] + Config.GUESS_SECONDS * 1000.0)
	position = place_at(shown)
	if shown >= last[0]:
		_turn(last, last, 1.0)
		var waiting := now_ms - _late - _delay * 1000.0 > shown
		velocity = Vector3.ZERO if waiting or _states.size() < 2 else _speed(_states[-2], last)
		return
	var i := _after(shown)
	velocity = _speed(_states[i - 1], _states[i])
	_turn(_states[i - 1], _states[i], (shown - _states[i - 1][0]) / (_states[i][0] - _states[i - 1][0]))


## The first state later than this moment. There must be one, and one before it.
func _after(t: float) -> int:
	var i := _states.size() - 1
	while i > 1 and _states[i - 1][0] > t:
		i -= 1
	return i


## Where the player was at a moment of the sender's clock: between two places, or straight on after the last one.
func place_at(t: float) -> Vector3:
	var last := _states[-1]
	if _states.size() == 1 or t <= _states[0][0]:
		return _at(_states[0])
	if t >= last[0]:
		var ahead := minf(t - last[0], Config.GUESS_SECONDS * 1000.0) / 1000.0
		return _at(last) + _speed(_states[-2], last) * ahead
	var i := _after(t)
	return _at(_states[i - 1]).lerp(_at(_states[i]), (t - _states[i - 1][0]) / (_states[i][0] - _states[i - 1][0]))


## For the host, who judges shots: where the shooter saw this player. Never further back than the rule allows.
func seen_at(moment: float, now_ms: float) -> Vector3:
	if _states.is_empty():
		return Vector3.INF
	var here := now_ms - _late
	return place_at(clampf(moment, here - Config.SHOT_REWIND_SECONDS * 1000.0, here))


func _speed(a: PackedFloat64Array, b: PackedFloat64Array) -> Vector3:
	return (_at(b) - _at(a)) / maxf((b[0] - a[0]) / 1000.0, 0.02)


func _turn(a: PackedFloat64Array, b: PackedFloat64Array, k: float) -> void:
	yaw = lerp_angle(a[4], b[4], k)
	pitch = lerpf(a[5], b[5], k)
	on_ground = int(b[6]) & 1 != 0
	locked = int(b[6]) & 2 != 0


func newest() -> Vector3:
	return Vector3.ZERO if _states.is_empty() else _at(_states[-1])


## How near this player was to a place during the last second.
func nearest_to(place: Vector3) -> float:
	var best := INF
	for s in _states:
		best = minf(best, _at(s).distance_to(place))
	return best


func newest_yaw() -> float:
	return 0.0 if _states.is_empty() else _states[-1][4]


func clear() -> void:
	_states.clear()
	fresh = false
