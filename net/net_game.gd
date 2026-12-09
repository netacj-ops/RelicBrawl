class_name NetGame
extends RefCounted
## One online 1v1 (docs/net/DESIGN.md): the room, the start, a Rollback session ticked at 60 Hz, the ping and the
## rematch. view/main.gd calls tick() every physics frame and draws `session.sim`; this never draws.
## The host (seat 0) picks the seed and the input delay and sends them in the start message.

const ROOMS := "wss://relic-brawl-rooms.scratch-2026-11-27-0a6e7c.workers.dev"
const LOBBY_TICKS := 90  # connected this long before the start, to measure the ping
const TIMEOUT_TICKS := 300  # 5 s without a packet: the connection is lost
const PING := 2
const PONG := 3

var net := WebRtcTransport.new()
var session: Rollback = null  # null until the match starts; a new one for each rematch
var status := ""  # what the lobby is doing, for the screen
var over := ""  # why the session ended (an error, a disconnect, a desync); empty while it is alive
var ping_ms := -1
var hosting := false
var _tuning: Tuning
var _moves: Moves
var _peer := -1
var _match := 0
var _ticks := 0
var _quiet := 0
var _slowest := 0  # the longest session tick since the last NET line, in usec (re-stepped frames included)


## code "" = host a new room; else join that room.
func _init(tuning: Tuning, moves: Moves, code: String, rooms := ROOMS) -> void:
	_tuning = tuning
	_moves = moves
	hosting = code == ""
	net.open("%s/room/%s" % [rooms, "new" if hosting else code], BuildId.value())


## One 60 Hz tick with this player's input. True when the sim stepped a new frame (its events are fresh).
func tick(local_input: int) -> bool:
	if over != "":
		return false
	for m: Array in net.poll():
		_read(m[0], m[1], m[2])
	if net.error != "":
		return _end(net.error)
	if net.me < 0:
		status = "Connecting to the room..."
		return false
	var others: PackedInt32Array = net.peers()
	if others.is_empty():
		if _peer >= 0:
			return _end("Your friend left the game")
		status = "Room code:  %s\nWaiting for your friend to join..." % net.code if hosting else "Joining room %s..." % net.code
		return false
	_peer = others[0]
	_ticks += 1
	if _ticks % 30 == 1:
		net.send(_peer, _stamp(PING, Time.get_ticks_msec()))
	if session == null:
		status = "Connected! The fight starts..."
		if hosting and _ticks == LOBBY_TICKS:
			_host_start()
		return false
	_quiet += 1
	if _quiet > TIMEOUT_TICKS:
		return _end("Connection lost")
	var began: int = Time.get_ticks_usec()
	var stepped: bool = session.tick(local_input)
	_slowest = maxi(_slowest, Time.get_ticks_usec() - began)
	net.send(_peer, session.make_packet(_peer))
	if stepped and session.sim.frame % 300 == 0:  # a line every 5 s for bug reports: both players' lines must agree
		var at: int = session.sums.keys().max() if not session.sums.is_empty() else 0
		print("NET seat %d frame %d  check %d %08x  ping %d  rollbacks %d  slowest tick %d us" % [net.me, session.sim.frame, at,
			session.sums.get(at, 0), ping_ms, session.rollbacks, _slowest])
		_slowest = 0
	if not session.desync.is_empty():
		var d: Dictionary = session.desync
		print("DESYNC ", JSON.stringify({"desync": d, "seat": net.me, "build": BuildId.value(), "seed": session.sim.rng.state, "replay": session.replay()}))
		return _end("DESYNC at frame %d (mine %08x, theirs %08x)\nThe games disagree: please report this" % [d.frame, d.mine, d.theirs])
	return stepped


## After a win: play again. The host starts it; the guest asks the host.
func again() -> void:
	if session == null or session.sim.winner() == -1:
		return
	if hosting:
		_host_start()
	else:
		net.send(_peer, JSON.stringify({"again": 1}).to_utf8_buffer(), true)


func leave() -> void:
	net.close()


func _end(why: String) -> bool:
	over = why
	net.close()
	return false


func _host_start() -> void:
	var start := {"start": (randi() & 0x7FFFFFFF) | 1, "delay": Rollback.delay_for(maxi(ping_ms, 0), 2), "match": _match % 255 + 1}
	net.send(_peer, JSON.stringify(start).to_utf8_buffer(), true)
	_begin(start)


func _begin(start: Dictionary) -> void:
	_match = start.match
	session = Rollback.new(Sim.new(2, start.start, _tuning.lives, _tuning, _moves), net.me, start.delay)
	session.match_id = _match
	_quiet = 0


func _read(peer: int, data: PackedByteArray, reliable: bool) -> void:
	_quiet = 0
	if reliable:
		var msg: Variant = JSON.parse_string(data.get_string_from_utf8())
		if not msg is Dictionary:
			return
		if hosting and msg.has("again") and session != null and session.sim.winner() != -1:
			_host_start()
		elif not hosting and peer == 0 and msg.get("start") is float and msg.get("delay") is float and msg.get("match") is float:
			_begin({"start": int(msg.start) & 0x7FFFFFFF, "delay": clampi(int(msg.delay), 0, 4), "match": clampi(int(msg.match), 1, 255)})
	elif data.size() == 5:
		if data.decode_u8(0) == PING:
			net.send(peer, _stamp(PONG, data.decode_u32(1)))
		elif data.decode_u8(0) == PONG:
			var rtt: int = (Time.get_ticks_msec() - data.decode_u32(1)) & 0xFFFFFFFF
			if rtt < 5000:
				ping_ms = rtt if ping_ms < 0 else (ping_ms * 3 + rtt) / 4
	elif session != null:
		session.read_packet(peer, data)


static func _stamp(kind: int, msec: int) -> PackedByteArray:
	var out := PackedByteArray([kind, 0, 0, 0, 0])
	out.encode_u32(1, msec & 0xFFFFFFFF)
	return out
