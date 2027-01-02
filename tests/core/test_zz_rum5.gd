extends GutTest
## The rollback session (net/rollback.gd, docs/net/DESIGN.md §8): two peers over a bad pretend network must agree
## with each other and with a plain Sim on every frame. Tuning.new() and the fixture moveset, like the core tests.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const N := InputFrame.NEUTRAL

var _taken: Array = []  # per peer: every event its take_events() handed out in the last _play
var _withdrawn: Array = []  # per peer: every key its take_withdrawn() listed in the last _play
var _sure: Array = []  # per peer: every blow its take_blows() handed out in the last _play


func _session(local: int, delay: int, players := 2) -> Rollback:
	var r := Rollback.new(Sim.new(players, 5, 3, Tuning.new(), Fixture.moves()), local, delay)
	r.bot = Bot.think.bind(Bot.Mode.FIGHT)
	return r


## Runs the peers for `ticks`, each fighting with the CPU's brain on its own (predicted) sim. Peer k starts
## `late[k]` ticks after the first. Then lets the wires drain, so every frame both stepped is confirmed.
func _play(peers: Array[Rollback], hub: Dictionary, ticks: int, late: PackedInt32Array) -> void:
	var nets: Array[LoopbackTransport] = []
	_taken.clear()
	_withdrawn.clear()
	_sure.clear()
	for r in peers:
		nets.append(LoopbackTransport.new(hub, r.local))
		_taken.append([])
		_withdrawn.append([])
		_sure.append([])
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
			_sure[k].append_array(r.take_blows())
			_withdrawn[k].append_array(Array(r.take_withdrawn()))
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


func test_eight_peers_have_the_same_rum() -> void:
	var fresh := func() -> Sim:
		var sim := Sim.new(8, 5, 9, Tuning.from_file(), null, PackedStringArray(["pirate", "knight", "shinobi", "medjay", "jaguar", "monk", "chief", "pirate"]), "causeway")
		sim.start_left = 0
		for t in 8:
			for i: int in [0, 7]:
				if t != i:
					sim.fighters[i].set_wet(t, -120 if t in [1, 2, 5, 6] else 480)
		return sim
	var peers: Array[Rollback] = []
	for k in 8:
		var r := Rollback.new(fresh.call(), k, 2)
		r.bot = Bot.think.bind(Bot.Mode.FIGHT)
		peers.append(r)
	_play(peers, LoopbackTransport.hub(7, 3, 2, 100), 1000, PackedInt32Array([0, 2, 0, 3, 0, 1, 0, 2]))
	var last: int = 1 << 30
	for r in peers:
		assert_true(r.desync.is_empty(), "peer %d: no desync reported: %s" % [r.local, r.desync])
		assert_gt(r.rollbacks, 20, "peer %d rolled back" % r.local)
		last = mini(last, mini(r.confirmed(), r.sim.frame - 1))
	assert_gt(last, 500, "the match really ran")
	var straight: Sim = fresh.call()
	var checks := 0
	var burning := 0  # frames with two or more alight at once
	var lit := 0
	for f in last + 1:
		if f > 0 and f % Rollback.CHECK_EVERY == 0:
			for r in peers:
				if r.sums.has(f):
					checks += 1
					assert_eq(r.sums[f], straight.checksum(), "peer %d at frame %d" % [r.local, f])
		straight.step(PackedInt32Array(range(8).map(func(p: int) -> int: return peers[0]._inputs[p][f])))
		burning += int(range(8).filter(func(t: int) -> bool: return straight.fighters[0].wet(t) < 0 or straight.fighters[7].wet(t) < 0).size() >= 2)
		lit += straight.events.filter(func(e: Dictionary) -> bool: return e.type == "ignite").size()
	assert_gt(checks, 60, "sync checks were compared")
	assert_gt(burning, 100, "several burn at once")
	assert_eq("", "x", "RUM 5: lit %d burning %d checks %d" % [lit, burning, checks])
	gut.p("RUM %d checks, %d frames with two or more alight, %d lit, rollbacks %s" % [checks, burning, lit, peers.map(func(r: Rollback) -> int: return r.rollbacks)])


## His inputs come `lag` frames late; the rolled-back sim must end as a straight one fed the real inputs.
func _late(his: PackedInt32Array, lag: int) -> Array:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	for t in his.size() + lag:
		if t >= lag:
			r._add_remote(1, t - lag, his[t - lag])
		if r.sim.frame < his.size():
			r.tick(N)
	r._resim()
	var straight := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	var states: Array = []  # his state on each frame of the straight run
	for f in his.size():
		straight.step(PackedInt32Array([N, his[f]]))
		states.append(straight.fighters[1].state)
	assert_gt(r.rollbacks, 0, "it rolled back")
	assert_eq(r.sim.frame, straight.frame)
	assert_eq(r.sim.save_state(), straight.save_state(), "the rolled-back sim equals a straight one")
	return states


