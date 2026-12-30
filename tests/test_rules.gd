extends Node
## Every row of section 2 of GAME.md, on the referee alone, and the room codes of section 9.
var good := 0
var bad := 0


func check(what: String, ok: bool) -> void:
	if ok:
		good += 1
	else:
		bad += 1
		print("  FAILED: ", what)


func run(r: Rules, seconds: float) -> void:
	for i in roundi(seconds * 60):
		r.tick(1.0 / 60)


func happened(r: Rules, what: String) -> Array:
	return r.events.filter(func(e): return e.what == what)


func shoot(r: Rules, by: int, at: int, times := 1) -> void:
	for i in times:
		run(r, 0.35)
		r.dart(by, at)


func hunt(r: Rules) -> void:
	run(r, 30.05)


func _ready() -> void:
	roles()
	stages()
	hiders()
	whistles()
	hunters()
	found()
	ends()
	leaving()
	codes()
	finding()
	far()
	flat()
	print("RESULT rules: %s   (%d checks, %d failed)" % ["OK" if bad == 0 else "FAILED", good + bad, bad])
	get_tree().quit(0 if bad == 0 else 1)


func roles() -> void:
	for n in range(2, 9):
		check("%d players: number of hunters" % n, Rules.hunters_for(n) == (1 if n <= 5 else 2))
	var rnd := RandomNumberGenerator.new()
	for n in range(2, 9):
		for t in 40:
			rnd.seed = t * 100 + n
			var ids := range(1, n + 1)
			var been := []
			var times := {}
			var per := Rules.hunters_for(n)
			for round_ in 12:
				var h := Rules.pick_hunters(ids, been, rnd)
				check("hunters are different people", h.size() == per and (per == 1 or h[0] != h[1]))
				for id in h:
					times[id] = times.get(id, 0) + 1
				# nobody a second time before everybody had a first
				var most: int = times.values().max()
				var least: int = times.values().min() if times.size() == n else 0
				check("nobody twice until everyone was one", most - least <= 1 + int(per == 2 and n % 2 == 1))


func stages() -> void:
	var r := Rules.new([1, 2, 3], [1], 4)
	check("hiding first", r.stage == Rules.HIDE and is_equal_approx(r.left, 30.0))
	run(r, 29.9)
	check("30 s to hide", r.stage == Rules.HIDE)
	run(r, 0.2)
	check("then the hunt", r.stage == Rules.HUNT and happened(r, "hunt").size() == 1)
	for m in [3, 4, 5]:
		var q := Rules.new([1, 2], [1], m)
		hunt(q)
		run(q, m * 60 - 0.2)
		check("%d minutes long" % m, q.stage == Rules.HUNT)
		run(q, 0.3)
		check("and then over", q.stage == Rules.OVER)
	check("default 4", Config.HUNT_MINUTES_DEFAULT == 4 and Config.HUNT_MINUTES == [3, 4, 5])


func hiders() -> void:
	var r := Rules.new([1, 2], [1], 4)
	for k in Kinds.names():
		r.become(2, k)
	check("no limit while hiding", r.players[2].changes == 2 and happened(r, "become").size() >= 23)
	check("hunters cannot become", not r.become(1, "can"))
	check("unknown kinds are refused", not r.become(2, "car"))
	r.lock(2, true)
	check("a locked one cannot change", not r.become(2, "can"))
	r.lock(2, false)
	check("unlocked again", r.become(2, "can"))
	hunt(r)
	check("2 changes in the hunt", r.become(2, "radio") and r.become(2, "kettle") and not r.become(2, "radio") and r.players[2].changes == 0)
	for k in Kinds.names():
		var q := Rules.new([1, 2], [1], 4)
		q.players[2].kind = k
		var need: int = [1, 2, 3][Kinds.size_of(k)]
		hunt(q)
		check(k + " hits left at the start", q.hits_left(2) == need)
		shoot(q, 1, 2, need - 1)
		check(k + " is not found too early", not q.players[2].found)
		shoot(q, 1, 2)
		check(k + " is found", q.players[2].found)
	check("small ones quicker, large ones slower", Config.HIDER_SPEED[0] > Config.HIDER_SPEED[1] and Config.HIDER_SPEED[1] > Config.HIDER_SPEED[2])
	check("reach 6", Config.BECOME_REACH == 6.0 and Config.SCRAPE_REACH == 12.0 and Config.WHISTLE_REACH == 18.0)
	# damage stays when changing: a hit large one that becomes small still has one hit left
	var d := Rules.new([1, 2, 3], [1], 4)
	d.players[2].kind = "rice_sack"
	hunt(d)
	shoot(d, 1, 2, 2)
	d.become(2, "can")
	check("one hit left after changing", d.hits_left(2) == 1 and not d.players[2].found)


func whistles() -> void:
	var r := Rules.new([1, 2, 3], [1], 3)
	run(r, 30.0)
	r.events.clear()
	var at := []
	var warned := []
	for i in 180 * 60:
		r.tick(1.0 / 60)
		for e in r.events:
			if e.what == "whistle" and e.id == 2:
				at.append(snappedf(i / 60.0, 0.1))
			if e.what == "whistle_soon" and e.id == 2:
				warned.append(snappedf(i / 60.0, 0.1))
		r.events.clear()
	check("every 35 s: " + str(at), at.size() >= 6 and absf(at[0] - 35) < 0.3 and absf(at[1] - 70) < 0.3 and absf(at[2] - 105) < 0.3)
	var late := at.filter(func(t): return t >= 149.9)
	var close := true
	for i in range(1, late.size()):
		close = close and absf(late[i] - late[i - 1] - 10) < 0.3
	check("every 10 s in the last 30: " + str(late), late.size() >= 2 and close and late[0] <= 160.3)
	var long := 0.0
	for i in range(1, at.size()):
		long = maxf(long, at[i] - at[i - 1])
	check("never longer than 35 s apart", long < 35.3)
	for i in mini(at.size(), warned.size()):
		check("3 s warning", absf(at[i] - warned[i] - 3) < 0.2)
	var q := Rules.new([1, 2], [1], 4)
	check("not while hiding", not q.whistle(2))
	hunt(q)
	check("three on purpose", q.whistle(2) and q.whistle(2) and q.whistle(2) and not q.whistle(2) and q.points[2] == 3)
	check("hunters do not whistle", not q.whistle(1))


func hunters() -> void:
	var r := Rules.new([1, 2], [1], 4)
	check("no shooting while hiding", not r.dart(1, 0))
	hunt(r)
	check("energy starts at 100", r.players[1].energy == 100.0)
	check("a miss costs 8", r.dart(1, 0) and r.players[1].energy == 92.0)
	check("not quicker than 3 a second", not r.dart(1, 0))
	run(r, 0.34)
	check("again after a third of a second", r.dart(1, 0) and r.players[1].energy == 84.0)
	r.players[2].kind = "radio"
	run(r, 0.34)
	r.dart(1, 2)
	check("a hit gives 10", r.players[1].energy == 94.0)
	var q := Rules.new([1, 2, 3], [1], 4)
	hunt(q)
	q.players[1].energy = 50.0
	q.players[2].kind = "can"
	q.dart(1, 2)
	check("a find gives 40", q.players[1].energy == 90.0)
	run(q, 0.4)
	q.players[3].kind = "radio"
	q.dart(1, 3)
	check("never above 100", q.players[1].energy == 100.0)
	shoot(q, 1, 0, 12)
	check("12 misses leave 4", q.players[1].energy == 4.0)
	shoot(q, 1, 0)
	check("at 0 the spring runs out", q.players[1].energy == 0.0 and happened(q, "wound_down").size() == 1)
	run(q, 5.8)
	check("6 s down, no shooting", not q.can_shoot(1))
	run(q, 0.4)
	check("back with 100", q.can_shoot(1) and q.players[1].energy == 100.0 and happened(q, "wound_up").size() == 1)
	var n := Rules.new([1, 2], [1], 4)
	hunt(n)
	var fired := 0
	for i in 600:
		n.tick(1.0 / 60)
		n.players[1].energy = 100.0
		if n.dart(1, 0):
			fired += 1
	check("3 darts a second, whatever is asked: %d in 10 s" % fired, fired <= 31 and fired >= 28)
	check("range 60", Config.DART_RANGE == 60.0 and Config.DARTS_PER_SECOND == 3.0)


func found() -> void:
	var r := Rules.new([1, 2, 3], [1], 4)
	hunt(r)
	r.players[2].kind = "can"
	r.dart(1, 2)
	check("found, not yet a robot", r.players[2].found and not r.players[2].hunter)
	run(r, 2.8)
	check("3 s", not r.players[2].hunter)
	run(r, 0.4)
	check("a robot with 100", r.players[2].hunter and r.players[2].energy == 100.0 and r.can_shoot(2))
	r.players[3].kind = "can"
	r.dart(2, 3)
	check("the point goes to who fired last", r.points[2] >= 1 and r.players[3].found)
	var w := Rules.new([1, 2, 3], [1], 4, true)
	hunt(w)
	w.players[2].kind = "can"
	w.dart(1, 2)
	run(w, 5)
	check("found players only watch", w.players[2].watching and not w.players[2].hunter)


func ends() -> void:
	var r := Rules.new([1, 2, 3], [1], 3)
	hunt(r)
	for id in [2, 3]:
		r.players[id].kind = "can"
		shoot(r, 1, id)
	check("all found: hunters win", r.winner == "hunters" and r.stage == Rules.OVER)
	check("2 finds and +2: " + str(r.points), r.points == {1: 4, 2: 0, 3: 0})
	var h := Rules.new([1, 2, 3], [1], 3)
	hunt(h)
	h.players[2].kind = "can"
	h.dart(1, 2)
	run(h, 181)
	check("time up: hiders win", h.winner == "hiders")
	check("+3 for the hidden one only: " + str(h.points), h.points == {1: 1, 2: 0, 3: 3})
	var two := Rules.new([1, 2, 3, 4, 5, 6], [1, 2], 3)
	hunt(two)
	for id in [3, 4, 5, 6]:
		two.players[id].kind = "can"
		shoot(two, 1, id)
	check("+2 for each starting hunter, not for found ones: " + str(two.points), two.points == {1: 6, 2: 2, 3: 0, 4: 0, 5: 0, 6: 0})
	check("nothing more happens", not two.dart(1, 3) and not two.whistle(3))


func leaving() -> void:
	var r := Rules.new([1, 2, 3], [1], 4)
	hunt(r)
	r.leave(2)
	check("a hider leaves: it goes on", r.stage == Rules.HUNT and not r.players.has(2))
	r.leave(3)
	check("the last hider leaves: hunters win", r.winner == "hunters")
	var h := Rules.new([1, 2, 3], [1], 4)
	hunt(h)
	h.leave(1)
	check("the last hunter leaves: cancelled", h.winner == "nobody" and happened(h, "cancelled").size() == 1)
	var hide := Rules.new([1, 2, 3], [1], 4)
	hide.leave(1)
	check("also while hiding", happened(hide, "cancelled").size() == 1)
	var two := Rules.new([1, 2, 3, 4, 5, 6], [1, 2], 4)
	hunt(two)
	two.leave(1)
	check("one of two hunters leaves: it goes on", two.stage == Rules.HUNT)
	var back := Rules.new([1, 2, 3], [1], 4)
	hunt(back)
	back.players[2].kind = "can"
	back.dart(1, 2)
	back.leave(1)
	check("a found one is about to come back as a hunter: it goes on", back.stage == Rules.HUNT)
	run(back, 3.2)
	check("and hunts", back.hunters().size() == 1)


func codes() -> void:
	var wrong := 0
	for n in 65536:
		var ip := "192.168.%d.%d" % [n / 256, n % 256]
		var c := Net.code_for(ip)
		if c.length() != 6 or Net.read_code(c) != [n / 256, n % 256]:
			wrong += 1
	check("all 65536 codes lead back", wrong == 0)
	check("as GAME.md says", Net.code_for("192.168.1.20").left(5) == "%05d" % (((1 * 256 + 20) * 40503 + 12345) % 65536))
	var c := Net.code_for("192.168.1.20")
	check("a wrong check digit is noticed", Net.read_code(c.left(5) + str((int(c[5]) + 1) % 10)).is_empty())
	check("too short, letters, nothing", Net.read_code("123").is_empty() and Net.read_code("abcdef").is_empty() and Net.read_code("").is_empty())
	var ar := ""
	for x in c:
		ar += "٠١٢٣٤٥٦٧٨٩"[int(x)]
	check("Arabic digits", Net.read_code(ar) == [1, 20])
	check("own networks are tried", Net.to_try([1, 20], ["192.168.1.7", "10.0.3.4", "192.168.9.9"]) == ["192.168.1.20", "10.0.1.20"])


func finding() -> void:
	var list := [
		{"name": "eth5", "friendly": "vEthernet (WSL)", "addresses": ["172.20.1.1"]},
		{"name": "eth3", "friendly": "VirtualBox Host-Only", "addresses": ["192.168.56.1"]},
		{"name": "eth0", "friendly": "Ethernet", "addresses": ["fe80::1", "192.168.1.9"]},
		{"name": "wlan0", "friendly": "Wi-Fi", "addresses": ["192.168.1.8"]},
		{"name": "tun0", "friendly": "MyVPN", "addresses": ["10.8.0.2"]},
		{"name": "rmnet0", "friendly": "rmnet0", "addresses": ["10.140.2.2"]},
		{"name": "lo", "friendly": "lo", "addresses": ["127.0.0.1"]},
		{"name": "x", "friendly": "x", "addresses": ["8.8.8.8", "169.254.3.3"]}]
	check("Wi-Fi first, then the cable, nothing virtual: " + str(Net.rank(list)), Net.rank(list) == ["192.168.1.8", "192.168.1.9"])
	var phone := [{"name": "rmnet_data0", "friendly": "rmnet_data0", "addresses": ["10.1.1.1"]}, {"name": "swlan0", "friendly": "swlan0", "addresses": ["192.168.43.1"]}]
	check("a phone's hotspot", Net.rank(phone) == ["192.168.43.1"])
	var pc := [{"name": "a", "friendly": "Local Area Connection* 10", "addresses": ["192.168.137.1"]}, {"name": "b", "friendly": "Wi-Fi", "addresses": ["192.168.1.3"]}]
	check("a computer that shares its Wi-Fi", Net.rank(pc) == ["192.168.1.3", "192.168.137.1"])


## Online rooms: their codes, the servers' answers, and more patience for a slow line.
func far() -> void:
	var ok := true
	for i in 3000:
		var c := Online.new_code()
		ok = ok and c.length() == 6 and Net.digits(c) == c and Net.read_code(c).is_empty()
	check("an online code is never a Wi-Fi code", ok)
	check("typed in Arabic, with a space: " + Net.digits("١٢٣ ٤٥٦"), Net.digits("١٢٣ ٤٥٦") == "123456")
	var id := Crypto.new().generate_random_bytes(12)
	var head := PackedByteArray([1, 1, 0, 24, 0x21, 0x12, 0xA4, 0x42]) + id
	var other := PackedByteArray([0x80, 0x22, 0, 5, 65, 66, 67, 68, 69, 0, 0, 0])
	check("the port a server saw", Stun.seen_port(head + other + PackedByteArray([0, 0x20, 0, 8, 0, 1, 0x21 ^ 0xC3, 0x12 ^ 0x50, 1, 2, 3, 4])) == 0xC350)
	check("nonsense is no answer", Stun.seen_port(PackedByteArray([1, 1, 0, 9])) == 0 and Stun.seen_port(head) == 0 and Stun.seen_port(Stun.question(id)) == 0)
	for online in [false, true]:
		Net.far = online
		var t := Track.new()
		for i in 60:                           # runs 10 units a second
			t.add(Track.pack(1000 + i * 33, Vector3(i * 0.33, 0, 0), 0, 0, true, false), 1000 + i * 33)
		var now := 1000.0 + 59 * 33
		var back := (t.newest().x - t.seen_at(now - 550.0, now).x) / 10.0
		check("%s: a hit counts as the shooter saw it, %.2f s back" % ["online" if online else "Wi-Fi", back], absf(back - (0.55 if online else 0.3)) < 0.03)
		var r := Rules.new([1, 2], [1], 3)
		hunt(r)
		if online:
			r.early = Config.SHOTS_EARLY_ONLINE
		var hits := 0
		for i in 9:                            # nine darts of three seconds arrive in three bunches
			if i % 3 == 0 and i:
				run(r, 1.0)
			hits += int(r.dart(1, 0))
		check("%s: darts in bunches, %d counted" % ["online" if online else "Wi-Fi", hits], hits <= 6 and (hits > 3) == online)
	Net.far = false


## The flat's own numbers; the shop's stay as they were.
func flat() -> void:
	for n in range(2, 9):
		check("flat, %d players: number of hunters" % n, Rules.hunters_for(n, "flat") == (1 if n <= 3 else 2 if n <= 6 else 3))
		check("shop, %d players: number of hunters" % n, Rules.hunters_for(n, "shop") == (1 if n <= 5 else 2))
	Place.now = "flat"
	var r := Rules.new([1, 2, 3], [1], 5)
	run(r, 44.9)
	check("flat: 45 s to hide", r.stage == Rules.HIDE)
	run(r, 0.2)
	check("flat: then the hunt", r.stage == Rules.HUNT)
	check("flat: 4, 5 or 6 minutes, 5 at first", Place.rule("minutes") == [4, 5, 6] and Place.rule("minutes_default") == 5)
	check("flat: whistles reach further", Place.rule("whistle_reach") == 28.0)
	var here := Kinds.names()
	check("flat: 24 kinds, 8 of them new", here.size() == 24 and here.filter(func(k): return Kinds.ALL[k].has("maps")).size() == 8)
	for size in 3:
		check("flat: enough kinds of size %d" % size, here.filter(func(k): return Kinds.size_of(k) == size).size() >= 6)
	for k in here:
		check("flat: %s belongs somewhere" % k, Kinds.HOMES[k].size() > 0 and Kinds.HOMES[k].size() < 9)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 3
	var three := Rules.pick_hunters([1, 2, 3, 4, 5, 6, 7, 8], [], rnd, "flat")
	check("flat: three different hunters among eight", three.size() == 3 and three[0] != three[1] and three[1] != three[2] and three[0] != three[2])
	Place.now = "shop"
	check("shop: 24 kinds as before", Kinds.names().size() == 24 and Place.rule("hide") == 30.0 and Place.rule("whistle_reach") == 18.0)
