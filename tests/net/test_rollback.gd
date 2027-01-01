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


## Blackbeard twice among eight, everybody soaked and four of them burning at the start, over a bad network: the rum goes back and forth with
## each correction, and every peer has it as a plain Sim does.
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
	_play(peers, LoopbackTransport.hub(7, 3, 2, 100), 700, PackedInt32Array([0, 2, 0, 3, 0, 1, 0, 2]))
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
	assert_gt(lit, 0, "and one is lit in the fight")
	gut.p("RUM %d checks, %d frames with two or more alight, %d lit, rollbacks %s" % [checks, burning, lit, peers.map(func(r: Rollback) -> int: return r.rollbacks)])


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
	# decision 165: at least 1 frame above 50 ms; 3 or 4 players add 1, at most 4
	assert_eq([Rollback.delay_for(40, 2), Rollback.delay_for(50, 2), Rollback.delay_for(51, 2), Rollback.delay_for(110, 2),
		Rollback.delay_for(111, 2), Rollback.delay_for(180, 2), Rollback.delay_for(181, 2), Rollback.delay_for(40, 4),
		Rollback.delay_for(60, 4), Rollback.delay_for(400, 4)], [0, 0, 1, 1, 2, 2, 3, 1, 2, 4], "the delay table")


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


## Ruling 13 and 15 (overhaul FINAL_PLAN): over the bad network, what each peer hands out, less what it withdrew,
## is the true match's events exactly: no copy, no phantom, every KO once and only when real.
func test_handed_out_less_withdrawn_is_the_true_match_and_kos_are_never_false() -> void:
	var peers: Array[Rollback] = [_session(0, 1), _session(1, 1)]
	_play(peers, LoopbackTransport.hub(12, 4, 3, 150), 1500, PackedInt32Array([0, 5]))
	var last: int = mini(peers[0].confirmed(), peers[1].confirmed())
	var straight := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	var want: Dictionary = {}  # key -> 1, the match as it truly went
	for f in last + 1:
		straight.step(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
		for e in straight.events:
			want[Rollback.event_key(f, e)] = 1
	var withdrawn := 0
	for k in peers.size():
		var got: Dictionary = {}  # key -> times handed out less times withdrawn (a real one may go and come back)
		for e: Dictionary in _taken[k]:
			if e.f <= last:
				got[e.key] = got.get(e.key, 0) + 1
				assert_eq(e.key, Rollback.event_key(e.f, e), "the key is the event's own")
				if e.type == "ko":
					assert_true(want.has(e.key), "peer %d: a KO handed out is a real one (%s)" % [k, e.key])
		for key: String in _withdrawn[k]:
			if int(key.get_slice(" ", 0)) <= last:
				got[key] = got.get(key, 0) - 1
				withdrawn += 1
		var wrong: Array = []
		for key: String in want.keys() + got.keys():
			if got.get(key, 0) != want.get(key, 0):
				wrong.append([key, got.get(key, 0), want.get(key, 0)])
		assert_eq(wrong, [], "peer %d: [key, handed out less withdrawn, true]" % k)
	assert_gt(withdrawn, 0, "there were wrong guesses to withdraw")


## The finishing blow is rolled from a blow's own numbers (view/finisher.gd), so every peer must roll from the same ones: those
## of the match as it truly went, each blow once, in order, none that never was. take_events() hands out the first guess's.
func test_every_peer_gets_the_same_blows_to_roll_from() -> void:
	var numbers := func(e: Dictionary) -> Array: return [e.f, e.type, e.attacker, e.target, e.x, e.y, e.kb, e.angle, e.damage]
	var guessed := 0  # blows first shown with other numbers than they truly had
	for hub_seed: int in [11, 12, 13]:
		var peers: Array[Rollback] = [_session(0, 1), _session(1, 1)]
		_play(peers, LoopbackTransport.hub(hub_seed, 4, 3, 150), 1500, PackedInt32Array([0, 5]))
		var last: int = mini(peers[0].confirmed(), peers[1].confirmed())
		var straight := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
		var want: Array = []
		for f in last + 1:
			straight.step(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
			for e in straight.events:
				if e.type in ["hit", "throw"]:
					want.append(numbers.call(e.merged({f = f})))
		assert_gt(want.size(), 3, "the script really fights")
		for k in 2:
			var got: Array = _sure[k].filter(func(e: Dictionary) -> bool: return e.f <= last).map(numbers)
			assert_eq(got, want, "network %d, peer %d" % [hub_seed, k])
			guessed += _taken[k].filter(func(e: Dictionary) -> bool: return e.type in ["hit", "throw"] and e.f <= last and not numbers.call(e) in want).size()
	assert_gt(guessed, 0, "and some were first guessed wrong")


func test_a_hit_moved_by_a_pixel_or_a_knockback_point_keeps_its_key() -> void:
	var hit := {"type": "hit", "attacker": 0, "target": 1, "x": 100, "y": 50, "kb": 70, "damage": 8, "move": 3, "n": 1}
	var moved := hit.duplicate()
	moved.x += 1
	moved.kb += 1
	assert_eq(Rollback.event_key(40, moved), Rollback.event_key(40, hit), "the same hit")
	for change: Array in [["n", 2], ["move", 4], ["target", 0], ["attacker", 1], ["type", "shield_hit"]]:
		var other := hit.duplicate()
		other[change[0]] = change[1]
		assert_ne(Rollback.event_key(40, other), Rollback.event_key(40, hit), "another %s" % change[0])
	assert_ne(Rollback.event_key(41, hit), Rollback.event_key(40, hit), "another frame")
	assert_eq(Rollback.event_key(9, {"type": "ko", "player": 1}), "9 ko 1 -1 -1 -1", "a player stands in for the attacker")
	# Two KOs on one frame credited to one attacker are two KOs: the player comes before the attacker (its credit).
	assert_ne(Rollback.event_key(9, {"type": "ko", "player": 1, "attacker": 0}), Rollback.event_key(9, {"type": "ko", "player": 2, "attacker": 0}))


func test_two_damages_on_one_frame_have_their_own_keys() -> void:
	var sim := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	sim._extra(1, 1000, 0)
	sim._extra(1, 1800, 0)
	assert_ne(Rollback.event_key(40, sim.events[0]), Rollback.event_key(40, sim.events[1]), "his burning rum and his monkey")
	var burn := Rollback.event_key(40, sim.events[0])
	sim.events.clear()
	sim._extra(1, 1000, -1)  # the late input brings another's before it
	sim._extra(1, 1000, 0)
	assert_eq(Rollback.event_key(40, sim.events[1]), burn, "his burn is still the same one")
	assert_ne(Rollback.event_key(40, sim.events[0]), burn)


## A guessed KO: he is guessed to fall out, but his real input jumped. The KO is never handed out; the real one later
## is handed out once, as soon as its frame is confirmed.
func test_a_wrongly_guessed_ko_is_never_handed_out_and_the_real_one_once() -> void:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	var him: Fighter = r.sim.fighters[1]
	him.spawn(40, 405)  # left of the stage, 5 px above the bottom line, falling (as tests/net/test_decided.gd)
	him.vy = 600
	var taken: Array[Dictionary] = []
	while r.sim.frame < Rollback.MAX_ROLLBACK:
		r.tick(N)
		taken.append_array(r.take_events())
	assert_true(r._held.any(func(e: Dictionary) -> bool: return e.type == "ko"), "the guess made a KO")
	for f in r.sim.frame:
		r._add_remote(1, f, N | InputFrame.JUMP)
	r.tick(N)
	taken.append_array(r.take_events())
	assert_eq(r.take_withdrawn(), PackedStringArray(), "nothing shown to withdraw: the KO was held")
	assert_eq(taken.filter(func(e: Dictionary) -> bool: return e.type == "ko"), [], "the guessed KO never came out")
	var at := -1
	while r.sim.frame < 600:
		r._add_remote(1, r.sim.frame, N | InputFrame.JUMP)
		r.tick(N)
		for e in r.take_events():
			if e.type == "ko":
				taken.append(e)
				at = r.sim.frame
				assert_lte(at - 1 - e.f, Rollback.MAX_ROLLBACK, "at most 8 frames late")
	assert_eq(taken.filter(func(e: Dictionary) -> bool: return e.type == "ko").size(), 1, "the real KO, once")


## He is guessed standing still and is hit; his real input shielded. The phantom hit's key is withdrawn once.
func test_a_held_ko_takes_the_corrected_way_out() -> void:
	var r := _session(0, 2)
	var f: int = r.sim.frame
	var guess := {"type": "ko", "player": 1, "target": 1, "line": Sim.Line.TOP, "f": f}
	guess["key"] = Rollback.event_key(f, guess)
	r._held.append(guess)
	r._shown[guess.key] = f
	r.sim.start_left = 0
	r.sim.fighters[1].x = r.sim.stage.blast_right + 100 * Fighter.SUB
	r._step()
	assert_eq(r._held.map(func(e: Dictionary) -> Array: return [e.type, e.line, e.f, e.key]), [["ko", Sim.Line.RIGHT, f, guess.key]])


func test_a_phantom_hit_is_withdrawn_once() -> void:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	var guard := N | InputFrame.SHIELD
	for i in 2:  # standing 20 px apart, facing each other (as tests/core/test_defence.gd _defence())
		var f: Fighter = r.sim.fighters[i]
		f.spawn(220 + 20 * i, 200)
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1 - 2 * i
	var taken: Array[Dictionary] = []
	for f in 30:
		if f >= Rollback.MAX_ROLLBACK and f - Rollback.MAX_ROLLBACK < 30:
			r._add_remote(1, f - Rollback.MAX_ROLLBACK, guard)  # his real input comes 8 frames late
		r.tick(N | InputFrame.ATTACK if f == 0 else N)
		taken.append_array(r.take_events())
	var hits: Array = taken.filter(func(e: Dictionary) -> bool: return e.type == "hit")
	assert_gt(hits.size(), 0, "the guess showed a hit")
	var gone: PackedStringArray = r.take_withdrawn()
	for e: Dictionary in hits:
		assert_eq(Array(gone).count(e.key), 1, "%s withdrawn once" % e.key)
	assert_eq(r.take_withdrawn(), PackedStringArray(), "and not again")


## Time sync: a game ahead skips an eighth of its ticks for each frame of lead, never two in a row under 5 frames, and
## stands still only at 8. Before, 3 frames ahead skipped every 2nd tick and 5 every tick: stop and go.
func test_a_game_ahead_skips_an_even_share_of_its_ticks() -> void:
	var r := _session(0, 0)
	for lead in range(1, 9):
		r._owed = 0
		var row := 0
		var longest := 0
		var skipped := 0
		for t in 80:
			row = row + 1 if r._skip(lead) else 0
			longest = maxi(longest, row)
			skipped += 1 if row > 0 else 0
		assert_eq(skipped, lead * 10, "%d ahead" % lead)
		if lead <= 4:
			assert_eq(longest, 1, "%d ahead: never two ticks in a row" % lead)
	r._owed = 0
	var flicker := 0  # a lead that comes and goes, 1 and 0 by turns, is worked off too: it stood for ever before this
	for t in 160:
		flicker += 1 if r._skip(t % 2) else 0
	assert_eq(flicker, 10, "half of one frame's share")
	assert_false(r._skip(0), "level: none")


## Time sync: one late burst (every packet of 8 ticks, 133 ms, held back) must not make a peer wait. Waiting on the
## newest lead alone, it stalled once here.
func test_one_late_packet_does_not_move_the_clock() -> void:
	var a := _session(0, 1)
	var b := _session(1, 1)
	var wire: Array = []  # [due tick, to, data]
	var stalls := 0
	for t in 400:
		var keep: Array = []
		for m: Array in wire:
			if m[0] <= t:
				(a if m[1] == 0 else b).read_packet(1 - m[1], m[2])
			else:
				keep.append(m)
		wire = keep
		a.tick(N)
		b.tick(N)
		if t >= 300:
			stalls += 1 if a.stalled else 0
		wire.append([t + 2, 1, a.make_packet(1)])
		wire.append([(308 if t >= 300 and t < 308 else t + 2), 0, b.make_packet(0)])
	assert_eq(stalls, 0, "the late burst did not make it wait")
	assert_lt(absi(a.sim.frame - b.sim.frame), 3)


## Save on a frame where a swing sweeps, run ahead, load it back and step again: the same hits and state as a
## straight run (the sweep's scratch is rebuilt at each step, not carried over from the run-ahead).
func test_a_load_on_any_frame_steps_the_same_as_a_straight_run() -> void:
	var a := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	var b := Sim.new(2, 5, 3, Tuning.new(), Fixture.moves())
	var differ := 0
	var hits := 0
	for f in 900:
		var inputs := PackedInt32Array([Bot.think(a, 0, Bot.Mode.FIGHT), Bot.think(a, 1, Bot.Mode.FIGHT)])
		var saved: PackedInt64Array = b.save_state()
		for k in 3:
			b.step(inputs)
		b.load_state(saved)
		b.step(inputs)
		a.step(inputs)
		hits += a.events.filter(func(e: Dictionary) -> bool: return e.type == "hit").size()
		differ += 0 if a.checksum() == b.checksum() and str(a.events) == str(b.events) else 1
	assert_eq(differ, 0, "frames that stepped differently after a load")
	assert_gt(hits, 3, "swings landed")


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


func test_a_buffered_press_across_a_rollback_comes_out_as_in_a_straight_run() -> void:
	var his := PackedInt32Array()
	his.resize(60)
	his.fill(N)
	his[10] = N | InputFrame.JUMP
	his[11] = N | InputFrame.JUMP | InputFrame.ATTACK  # pressed in the jump's squat: buffered
	for f in range(12, 16):
		his[f] = N | InputFrame.ATTACK
	var states: Array = _late(his, 6)
	assert_true(Fighter.State.AIR_ATTACK in states, "the buffered press came out as an air attack")


func test_a_predicted_hold_corrected_to_released_leaves_no_action_behind() -> void:
	var his := PackedInt32Array()
	his.resize(80)
	his.fill(N)
	his[10] = N | InputFrame.ATTACK  # one frame's press: guessed held for the next 6
	var states: Array = _late(his, 6)
	assert_true(Fighter.State.ATTACK in states, "the press was a jab")


## Decision 168: he walked while guessed standing. The correction does not snap him: he is drawn from where he was
## shown, 2/3 and 1/3 of the way back, then at his true place on the third frame. The sim is not touched.
func test_a_remote_fighter_corrected_in_a_calm_state_eases_over_three_frames() -> void:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	var walk: int = InputFrame.pack(0, 40, 0)
	for f in 80:  # both land and stand
		r._add_remote(1, f, N)
		r.tick(N)
	for f in 6:  # he walks, his inputs come 6 frames late: guessed standing
		r.tick(N)
	for f in range(80, 87):
		r._add_remote(1, f, walk)
	r.tick(N)
	assert_gt(r.last_rollback, 0, "it rolled back")
	assert_true(r.sim.fighters[1].state in Rollback.EASE_STATES, "a calm state: %d" % r.sim.fighters[1].state)
	var d: int = r._ease[1][0]
	assert_lt(d, 0, "he was shown left of where he truly is")
	var shown: Array = [r.ease_offset(1).x]
	for f in 3:
		r._add_remote(1, r.sim.frame, walk)
		r.tick(N)
		shown.append(r.ease_offset(1).x)
	assert_eq(shown, [d * 2 / 3, d / 3, 0, 0], "eased over 3 frames, then exact")
	assert_eq(r.ease_offset(0), Vector2i.ZERO, "this player's own fighter is never eased")


## A dash guessed as standing puts him some 24 px off: he is drawn no more than 8 px from where he can be hit.
func test_a_long_correction_is_drawn_near() -> void:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	var dash: int = InputFrame.pack(0, -127, 0)
	for f in 80:
		r._add_remote(1, f, N)
		r.tick(N)
	for f in 6:
		r.tick(N)
	for f in range(80, 87):
		r._add_remote(1, f, dash)
	r.tick(N)
	assert_true(r.sim.fighters[1].state in Rollback.EASE_STATES, "a calm state: %d" % r.sim.fighters[1].state)
	assert_eq(r.ease_offset(1), Vector2i(8 * Fighter.SUB, 0))


## A correction that leaves him rolling (a shield and a tilt, guessed standing) snaps: easing a dodge would lie
## about where he can be hit.
func test_a_correction_into_a_dodge_is_not_eased() -> void:
	var r := Rollback.new(Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()), 0, 0)
	var roll: int = InputFrame.pack(InputFrame.SHIELD, 100, 0)
	for f in 80:
		r._add_remote(1, f, N)
		r.tick(N)
	for f in 6:
		r.tick(N)
	for f in range(80, 87):
		r._add_remote(1, f, roll)
	r.tick(N)
	assert_false(r.sim.fighters[1].state in Rollback.EASE_STATES, "not calm: %d" % r.sim.fighters[1].state)
	assert_ne(r._ease[1][0], 0, "the correction moved him")
	assert_eq(r.ease_offset(1), Vector2i.ZERO, "snapped")
