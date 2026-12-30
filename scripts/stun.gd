class_name Stun
extends Node
## Asks public servers "which address do you see me at?", so that two devices on different networks can find each other.
## Two servers are asked from one port. If they see two different ports, this network makes a new way out for everybody
## it talks to ("strict", usual on mobile data), and a direct connection to another such network is not possible.

const EASY := "easy"                       ## friends can be reached directly
const STRICT := "strict"
const BLOCKED := "blocked"                 ## nobody answered: this network lets no game data out
const COOKIE := 0x2112A442

var kind := ""                             ## what the last look found
var server := ""                           ## the quickest server, "" if none answered
var _when := -1000000
var _busy := false


## Looks again if the last look is old. A phone changes networks.
func look() -> void:
	while _busy:
		await get_tree().process_frame
	if Time.get_ticks_msec() - _when < Config.STUN_FRESH_SECONDS * 1000.0:
		return
	_busy = true
	await _look()
	_when = Time.get_ticks_msec()
	_busy = false
	print("[online] this network: %s, by %s" % [kind, server])


func _look() -> void:
	kind = BLOCKED
	server = ""
	var names: Array = Array(Platform.arg("stun").split(",")) if Platform.arg("stun") != "" else Config.STUN_SERVERS
	var udp := PacketPeerUDP.new()
	if udp.bind(0, "0.0.0.0") != OK:
		return
	var asked := []                        ## [name, lookup or -1, address, port, transaction, seen port or 0]
	for n: String in names:
		var host := n.get_slice(":", 0)
		var direct := host.is_valid_ip_address()
		asked.append([n, -1 if direct else IP.resolve_hostname_queue_item(host, IP.TYPE_IPV4), host if direct else "", int(n.get_slice(":", 1)), Crypto.new().generate_random_bytes(12), 0])
	var start := Time.get_ticks_msec()
	var again := 0
	while Time.get_ticks_msec() - start < Config.STUN_SECONDS * 1000.0:
		for a in asked:
			if a[1] >= 0:
				var s := IP.get_resolve_item_status(a[1])
				if s == IP.RESOLVER_STATUS_WAITING:
					continue
				var ip := IP.get_resolve_item_address(a[1]) if s == IP.RESOLVER_STATUS_DONE else ""
				IP.erase_resolve_item(a[1])
				a[1] = -1
				a[2] = ip
				_ask(udp, a)
		if Time.get_ticks_msec() - start >= again:
			again += 500
			for a in asked:
				if a[5] == 0:
					_ask(udp, a)
		while udp.get_available_packet_count() > 0:
			var b := udp.get_packet()
			for a in asked:
				if a[5] == 0 and b.size() >= 20 and b.slice(8, 20) == a[4]:
					a[5] = seen_port(b)
					if a[5] and server == "":
						server = a[0]
		var ports := {}
		var places := {}
		for a in asked:
			if a[5]:
				ports[a[5]] = true
				places[a[2]] = true
		if server:
			kind = STRICT if ports.size() > 1 else EASY
		if places.size() > 1:
			break
		await get_tree().process_frame
	for a in asked:
		if a[1] >= 0:
			IP.erase_resolve_item(a[1])
	udp.close()


func _ask(udp: PacketPeerUDP, a: Array) -> void:
	if a[2] == "" or udp.set_dest_address(a[2], a[3]) != OK:
		return
	udp.put_packet(question(a[4]))


static func question(transaction: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	b.append_array(transaction)
	return b


## The port a server saw us at, or 0 if this is no such answer.
static func seen_port(b: PackedByteArray) -> int:
	if b.size() < 20 or b[0] != 1 or b[1] != 1:
		return 0
	var at := 20
	while at + 4 <= b.size():
		var what := b[at] << 8 | b[at + 1]
		var size := b[at + 2] << 8 | b[at + 3]
		if what in [0x0020, 0x0001] and size >= 8 and at + 8 <= b.size():
			var port := b[at + 6] << 8 | b[at + 7]
			return port ^ (COOKIE >> 16) if what == 0x0020 else port
		at += 4 + (size + 3) / 4 * 4
	return 0
