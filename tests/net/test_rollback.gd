extends GutTest
## The rollback session (net/rollback.gd, docs/net/DESIGN.md §8): two peers over a bad pretend network must agree
## with each other and with a plain Sim on every frame. Tuning.new() and the fixture moveset, like the core tests.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const N := InputFrame.NEUTRAL

var _taken: Array = []  # per peer: every event its take_events() handed out in the last _play


func _session(local: int, delay: int, players := 2) -> Rollback:
	var r := Rollback.new(Sim.new(players, 5, 3, Tuning.new(), Fixture.moves()), local, delay)
	r.bot = Bot.think.bind(Bot.Mode.FIGHT)
	return r


## Runs the peers for `ticks`, each fighting with the CPU's brain on its own (predicted) sim. Peer k starts
## `late[k]` ticks after the first. Then lets the wires drain, so every frame both stepped is confirmed.
func _play(peers: Array[Rollback], hub: Dictionary, ticks: int, late: PackedInt32Array) -> void:
	var nets: Array[LoopbackTransport] = []
	_taken.clear()
	for r in peers:
		nets.append(LoopbackTransport.new(hub, r.local))
		_taken.append([])
	for t in ticks + 200:
		LoopbackTransport.step(hub)
		for k in peers.size():
			var r: Rollback = peers[k]
			for m: Array in nets[k].poll():
				r.read_packet(m[0], m[1])
			if t >= late[k] and t < ticks:
				r.tick(Bot.think(r.sim, r.local, Bot.Mode.FIGHT))
			elif t >= ticks:
				r._resim()
				r._check()
			_taken[k].append_array(r.take_events())
			for other in nets[k].peers():
				nets[k].send(other, r.make_packet(other))


## Asserts the peers agree with each other and with a plain Sim stepped straight through the same inputs.
func _assert_in_sync(peers: Array[Rollback]) -> void:
	var a: Rollback = peers[0]
	var last: int = a.confirmed()
	for r in peers:
		assert_true(r.desync.is_empty(), "no desync reported: %s" % [r.desync])
		last = mini(last, mini(r.confirmed(), r.sim.frame - 1))  # with input delay, inputs are known past the present
	assert_gt(last, 600, "the match really ran")
	for r in peers:
		for p in peers.size():
			assert_eq(r._inputs[p].slice(0, last + 1), a._inputs[p].slice(0, last + 1), "peer %d's log of player %d" % [r.local, p])
	var straight := Sim.new(peers.size(), 5, 3, Tuning.new(), Fixture.moves())
	var hits := 0
	var checks := 0
	for f in last + 1:
		if f > 0 and f % Rollback.CHECK_EVERY == 0:
			for r in peers:
				if r.sums.has(f):
					checks += 1
					assert_eq(r.sums[f], straight.checksum(), "peer %d at frame %d" % [r.local, f])
		var inputs := PackedInt32Array()
		for p in peers.size():
			inputs.append(a._inputs[p][f])
		straight.step(inputs)
		for e in straight.events:
			hits += 1 if e.type == "hit" else 0
	assert_gt(checks, 30, "sync checks were taken")
	assert_gt(hits, 3, "the script really fights")
	for r in peers:  # each peer is ahead of `last` by its own guesses: wind a copy of the plain sim on with them
		var copy := Sim.new(peers.size(), 5, 3, Tuning.new(), Fixture.moves())
		copy.load_state(straight.save_state())
		while copy.frame < r.sim.frame:
			var inputs := PackedInt32Array()
			for p in peers.size():
				inputs.append(r._inputs[p][copy.frame])
			copy.step(inputs)
		assert_eq(r.sim.checksum(), copy.checksum(), "peer %d's rolled-back sim equals a straight one" % r.local)


func test_two_peers_stay_identical_over_a_bad_network() -> void:
	# 4 ticks each way (about 130 ms ping), up to 3 more of jitter, 15 % loss, one peer starting 5 ticks late.
	var peers: Array[Rollback] = [_session(0, 1), _session(1, 1)]
	_play(peers, LoopbackTransport.hub(11, 4, 3, 150), 1500, PackedInt32Array([0, 5]))
	_assert_in_sync(peers)
	assert_gt(peers[0].rollbacks, 20, "it rolled back")
	assert_gt(peers[1].rollbacks, 20)
	assert_lt(absi(peers[0].sim.frame - peers[1].sim.frame), 3, "the late peer caught up (time sync)")


func test_the_effects_get_every_event_of_the_true_match_once_rollbacks_and_all() -> void:
	var peers: Array[Rollback] = [_session(0, 1), _session(1, 1)]
	_play(peers, LoopbackTransport.hub(11, 4, 3, 150), 1500, PackedInt32Array([0, 5]))
	var last: int = mini(peers[0].sim.frame, peers[1].sim.frame) - 1
	var straight := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	var want: Dictionary = {}  # [type, attacker, target, player] -> how many, in the match as it truly went
	for f in last:
		straight.step(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
		for e in straight.events:
			var key: Array = [e.type, e.get("attacker"), e.get("target"), e.get("player")]
			want[key] = want.get(key, 0) + 1
	assert_gt(want.get(["hit", 0, 1, null], 0) + want.get(["hit", 1, 0, null], 0), 3, "the script really fights")
	for k in peers.size():
		var got: Dictionary = {}
		for e: Dictionary in _taken[k]:
			var key: Array = [e.type, e.get("attacker"), e.get("target"), e.get("player")]
			got[key] = got.get(key, 0) + 1
		for key: Array in want:
			assert_true(got.get(key, 0) >= want[key], "peer %d shows every %s (%d of %d)" % [k, key, got.get(key, 0), want[key]])
	assert_gt(peers[0].rollbacks, 20, "it rolled back")


func test_a_perfect_network_with_enough_delay_never_rolls_back() -> void:
	var peers: Array[Rollback] = [_session(0, 2), _session(1, 2)]
	_play(peers, LoopbackTransport.hub(3, 1, 0, 0), 900, PackedInt32Array([0, 0]))
	_assert_in_sync(peers)
	assert_eq(peers[0].rollbacks + peers[1].rollbacks, 0)


func test_four_peers_stay_identical() -> void:
	var peers: Array[Rollback] = [_session(0, 2, 4), _session(1, 2, 4), _session(2, 2, 4), _session(3, 2, 4)]
	_play(peers, LoopbackTransport.hub(7, 3, 2, 100), 900, PackedInt32Array([0, 2, 0, 3]))
	_assert_in_sync(peers)


func test_it_waits_at_eight_frames_instead_of_running_on() -> void:
	var r := _session(0, 0)
	var stepped := 0
	for t in 30:
		stepped += 1 if r.tick(N) else 0
	assert_eq(stepped, Rollback.MAX_ROLLBACK, "nothing from the other peer: 8 guessed frames, then it waits")
	assert_true(r.stalled)


func test_a_different_sim_is_reported_as_a_desync() -> void:
	var peers: Array[Rollback] = [_session(0, 1), _session(1, 1)]
	peers[1].sim.fighters[0].percent = 1000  # what a different build would do
	_play(peers, LoopbackTransport.hub(2, 2, 1, 0), 200, PackedInt32Array([0, 0]))
	assert_eq(peers[0].desync.get("frame"), Rollback.CHECK_EVERY, "caught at the first check")
	assert_eq(peers[1].desync.get("frame"), Rollback.CHECK_EVERY)
	assert_ne(peers[0].desync.mine, peers[0].desync.theirs)


func test_bad_packets_are_dropped() -> void:
	var r := _session(0, 0)
	r.tick(N)
	var before: PackedInt32Array = r._known.duplicate()
	r.read_packet(1, PackedByteArray([1, 2, 3]))  # too short
	var p: PackedByteArray = _session(1, 0).make_packet(0)
	p.encode_u8(13, 40)  # more inputs than it carries
	r.read_packet(1, p)
	p = _session(1, 0).make_packet(0)
	p.encode_s32(5, 999)  # acks an input we never sent
	r.read_packet(1, p)
	r.read_packet(0, _session(1, 0).make_packet(0))  # claims to be us
	r.read_packet(7, _session(1, 0).make_packet(0))  # no such player
	assert_eq(r._known, before)


func test_checksum_and_delay_table() -> void:
	var sim := Sim.new(2, 9)
	for f in 50:
		sim.step(PackedInt32Array([N, InputFrame.pack(InputFrame.JUMP, 100, 0)]))
	assert_eq(Rollback.checksum(sim.save_state()), sim.checksum())
	assert_eq([Rollback.delay_for(40, 2), Rollback.delay_for(100, 2), Rollback.delay_for(101, 2), Rollback.delay_for(180, 2),
		Rollback.delay_for(181, 2), Rollback.delay_for(60, 4)], [0, 0, 1, 1, 2, 1], "PLAN §8.3's table")


func test_the_cpu_takes_over_a_dropped_player_the_same_on_every_peer() -> void:
	# Three play; player 3 vanishes at tick 300. The others agree on his last real frame (the newest input either
	# holds), the one with fewer gets the rest, and from the next frame the CPU's brain plays him on both.
	var peers: Array[Rollback] = [_session(0, 1, 3), _session(1, 1, 3), _session(2, 1, 3)]
	var hub := LoopbackTransport.hub(21, 3, 2, 100)
	_play(peers, hub, 300, PackedInt32Array([0, 0, 0]))
	hub.wire.clear()
	hub.ids.clear()
	var left: Array[Rollback] = [peers[0], peers[1]]
	var most: Rollback = left[0] if left[0].known(2) >= left[1].known(2) else left[1]
	var last: int = most.known(2)
	for r in left:
		assert_true(r.set_bot(2, last, most.tail(2, 40)))
	_play(left, hub, 900, PackedInt32Array([0, 0]))
	var a: Rollback = left[0]
	var upto: int = mini(mini(a.confirmed(), left[1].confirmed()), mini(a.sim.frame, left[1].sim.frame) - 1)
	assert_gt(upto, last + 600, "they played on")
	assert_true(a.desync.is_empty() and left[1].desync.is_empty(), "no desync")
	var straight := Sim.new(3, 5, 3, Tuning.new(), Fixture.moves())
	var checks := 0
	for f in upto + 1:
		if f > last:
			assert_eq(a._inputs[2][f], Bot.think(straight, 2, Bot.Mode.FIGHT), "frame %d is the CPU's own input" % f)
		for r in left:
			assert_eq(r._inputs[2][f], a._inputs[2][f])
			if f % Rollback.CHECK_EVERY == 0 and r.sums.has(f):
				checks += 1
				assert_eq(r.sums[f], straight.checksum(), "peer %d at frame %d" % [r.local, f])
		straight.step(PackedInt32Array([a._inputs[0][f], a._inputs[1][f], a._inputs[2][f]]))
	assert_gt(checks, 40)
	assert_false(a.set_bot(2, last, PackedInt32Array()), "not twice")
	assert_false(a.set_bot(1, a.known(1) - 1, PackedInt32Array()), "never before an input this peer already has")
