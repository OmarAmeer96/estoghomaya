class_name Rules
extends RefCounted
## The referee. Runs only on the host's device and knows nothing about the network or the screen.
## Feed it time and what people do; read what happened from `events`.

enum { HIDE, HUNT, OVER }

class One:
	var id := 0
	var hunter := false
	var starter := false                 ## a hunter from the beginning
	var watching := false                ## found, and only watches
	var kind := "tea_tin"
	var locked := false
	var damage := 0
	var changes := Config.BECOME_IN_HUNT
	var whistles := Config.WHISTLE_EXTRA
	var next_whistle := 0.0              ## seconds until the forced one
	var warned := false
	var found := false
	var back_in := 0.0                   ## seconds until a found player returns
	var energy := Config.ENERGY
	var wound_down := 0.0                ## seconds left lying there
	var reload := 0.0

var players := {}                        ## id -> One, everybody still here
var stage := HIDE
var left: float = Place.rule("hide")          ## seconds left in this stage
var events: Array[Dictionary] = []       ## {what, ...} in the order they happened
var points := {}                         ## id -> points of this round
var winner := ""                         ## "hunters", "hiders" or "nobody"
var watch_only := false                  ## found players only watch
var hunt_seconds := 0.0
var early := 0.34                        ## how much of a reload a dart may come too soon


## ids: everybody in the round. hunters: who starts as one (see pick_hunters).
func _init(ids: Array, hunters: Array, minutes: int, found_watch := false) -> void:
	hunt_seconds = minutes * 60.0
	watch_only = found_watch
	for id in ids:
		var p := One.new()
		p.id = id
		p.next_whistle = Config.WHISTLE_EVERY
		p.hunter = id in hunters
		p.starter = p.hunter
		players[id] = p
		points[id] = 0


static func hunters_for(count: int, map := Place.now) -> int:
	return 1 + Place.rule("hunters_from", map).filter(func(n): return count >= n).size()


## Picks at random, but nobody twice until everyone has been one. been: ids who already were; it is updated.
static func pick_hunters(ids: Array, been: Array, r: RandomNumberGenerator, map := Place.now) -> Array:
	var out := []
	for i in hunters_for(ids.size(), map):
		var free := ids.filter(func(id): return id not in been and id not in out)
		if free.is_empty():
			been.clear()
			been.append_array(out)
			free = ids.filter(func(id): return id not in out)
		var id = free[r.randi() % free.size()]
		out.append(id)
		been.append(id)
	return out


func hiders() -> Array:
	return players.values().filter(func(p): return not p.hunter and not p.found)


func hunters() -> Array:
	return players.values().filter(func(p): return p.hunter)


func _tell(what: String, more := {}) -> void:
	more["what"] = what
	events.append(more)


func tick(delta: float) -> void:
	if stage == OVER:
		return
	left -= delta
	if stage == HIDE:
		if left <= 0.0:
			_open_box()
		return
	for p: One in players.values():
		p.reload = maxf(0.0, p.reload - delta)
		if p.back_in > 0.0:
			p.back_in -= delta
			if p.back_in <= 0.0:
				p.found = false
				p.hunter = true
				p.energy = Config.ENERGY
				_tell("back", {"id": p.id})
		if p.wound_down > 0.0:
			p.wound_down -= delta
			if p.wound_down <= 0.0:
				p.energy = Config.ENERGY
				_tell("wound_up", {"id": p.id})
	for p: One in hiders():
		p.next_whistle -= delta
		if p.next_whistle <= Config.WHISTLE_WARNING and not p.warned:
			p.warned = true
			_tell("whistle_soon", {"id": p.id, "in": maxf(0.0, p.next_whistle)})
		if p.next_whistle <= 0.0:
			_tell("whistle", {"id": p.id, "own": false})
			_next_whistle(p)
	if left <= 0.0:
		_end("hiders" if not hiders().is_empty() else "hunters")


func _open_box() -> void:
	stage = HUNT
	left = hunt_seconds
	for p: One in hiders():
		_next_whistle(p)
	_tell("hunt")
	_check_end()


func _next_whistle(p: One) -> void:
	p.warned = false
	var every := Config.WHISTLE_EVERY
	if left <= Config.WHISTLE_LAST_SECONDS:
		every = Config.WHISTLE_EVERY_LAST
	elif left - every < Config.WHISTLE_LAST_SECONDS - Config.WHISTLE_EVERY_LAST:
		every = left - Config.WHISTLE_LAST_SECONDS + Config.WHISTLE_EVERY_LAST      # so the quick ones start in time
	p.next_whistle = every


# --- what hiders do ---

func can_become(id: int, kind: String) -> bool:
	var p: One = players.get(id)
	if p == null or p.hunter or p.found or p.locked or stage == OVER or kind not in Kinds.ALL or kind == p.kind:
		return false
	return stage == HIDE or p.changes > 0


func become(id: int, kind: String) -> bool:
	if not can_become(id, kind):
		return false
	var p: One = players[id]
	p.kind = kind
	if stage == HUNT:
		p.changes -= 1
	_tell("become", {"id": id, "kind": kind, "changes": p.changes, "hits_left": hits_left(id)})
	return true


func lock(id: int, on: bool) -> bool:
	var p: One = players.get(id)
	if p == null or p.hunter or p.found or stage == OVER:
		return false
	p.locked = on
	return true


## On purpose, for a point.
func whistle(id: int) -> bool:
	var p: One = players.get(id)
	if p == null or p.hunter or p.found or stage != HUNT or p.whistles <= 0:
		return false
	p.whistles -= 1
	points[id] += Config.POINTS_WHISTLE
	_tell("whistle", {"id": id, "own": true, "whistles": p.whistles})
	return true


func hits_left(id: int) -> int:
	var p: One = players[id]
	return maxi(1, int(Config.HITS_NEEDED[Kinds.size_of(p.kind)]) - p.damage)


# --- what hunters do ---

func can_shoot(id: int) -> bool:
	var p: One = players.get(id)
	# some forgiveness: messages do not arrive evenly. Who shot early waits longer afterwards.
	return p != null and p.hunter and stage == HUNT and p.wound_down <= 0.0 and p.reload <= early / Config.DARTS_PER_SECOND


## A dart landed. target: the hider it hit, or 0 for a real thing, a wall or nothing.
func dart(id: int, target := 0) -> bool:
	if not can_shoot(id):
		return false
	var p: One = players[id]
	p.reload += 1.0 / Config.DARTS_PER_SECOND
	var t: One = players.get(target)
	if t == null or t.hunter or t.found:
		_energy(p, Config.ENERGY_MISS)
		return true
	t.damage += 1
	if t.damage < int(Config.HITS_NEEDED[Kinds.size_of(t.kind)]):
		_energy(p, Config.ENERGY_HIT)
		_tell("hit", {"id": target, "by": id, "hits_left": hits_left(target)})
		return true
	_energy(p, Config.ENERGY_FOUND)
	points[id] += Config.POINTS_FIND
	t.found = true
	t.locked = false
	if watch_only:
		t.watching = true
	else:
		t.back_in = Config.RETURN_SECONDS
	_tell("found", {"id": target, "by": id, "watch": watch_only})
	_check_end()
	return true


func _energy(p: One, by: float) -> void:
	p.energy = clampf(p.energy + by, 0.0, Config.ENERGY)
	if p.energy <= 0.0:
		p.wound_down = Config.WOUND_DOWN_SECONDS
	_tell("energy", {"id": p.id, "energy": p.energy})
	if p.wound_down > 0.0:
		_tell("wound_down", {"id": p.id})


# --- leaving and winning ---

func leave(id: int) -> void:
	var p: One = players.get(id)
	if p == null:
		return
	players.erase(id)
	points.erase(id)
	if stage == OVER:
		return
	if hunters().is_empty() and not players.values().any(func(q): return q.back_in > 0.0):
		stage = OVER
		winner = "nobody"
		_tell("cancelled")
		return
	_check_end()


func _check_end() -> void:
	if stage == HUNT and hiders().is_empty():
		_end("hunters")
	elif stage == HIDE and hiders().is_empty():
		_end("nobody")


func _end(who: String) -> void:
	stage = OVER
	winner = who
	if who == "hiders":
		for p: One in hiders():
			points[p.id] += Config.POINTS_HIDDEN
	elif who == "hunters":
		for p: One in players.values():
			if p.starter:
				points[p.id] += Config.POINTS_ALL_FOUND
	_tell("over", {"winner": who, "points": points.duplicate()})
