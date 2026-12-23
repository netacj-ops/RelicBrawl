extends GutTest
## A bird struck online (net/rollback.gd HELD): over a bad network both peers show the same one kill the true match has,
## none on a wrong guess and none lost.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const STAGE := "montsaintmichel"


## An air jump that reaches the birds: the net is tested here, not the reach.
func _springs() -> Tuning:
	var t := Tuning.new()
	t.air_jump = 1800
	return t


func _session(local: int) -> Rollback:
	return Rollback.new(Sim.new(2, 7, 3, _springs(), Fixture.moves(), PackedStringArray(), STAGE), local, 1)


## Player 0 stays under the bird, player 1 stands still; each jumps and strikes in his own changing rhythm, so guesses go wrong.
func _press(sim: Sim, p: int) -> int:
	var f: Fighter = sim.fighters[p]
	var here := Birds.flying(STAGE, 7, sim.frame)
	var to: int = here[0][1] if not here.is_empty() else 240 * Fighter.SUB
	to = clampi(to, 130 * Fighter.SUB, 350 * Fighter.SUB)
	var x: int = 127 if to > f.x + 2000 else (-127 if to < f.x - 2000 else 0)
	var held := 0
	if sim.frame % (17 + p * 6) < 8:
		held |= InputFrame.JUMP
	if f.ground < 0 and f.jumps_left == 0 and f.vy > -700 and sim.frame % 6 < 3:
		held |= InputFrame.ATTACK
	return InputFrame.pack(held, x, -127 if held & InputFrame.ATTACK else 0)


func test_a_rollback_across_a_kill_leaves_one_and_the_true_one() -> void:
	var peers: Array[Rollback] = [_session(0), _session(1)]
	var views: Array[BirdView] = [autofree(BirdView.new()), autofree(BirdView.new())]
	var hub := LoopbackTransport.hub(11, 4, 3, 150)
	var nets: Array[LoopbackTransport] = [LoopbackTransport.new(hub, 0), LoopbackTransport.new(hub, 1)]
	const TICKS := 18000  # few blows meet so quick a bird
	for t in TICKS + 200:
		LoopbackTransport.step(hub)
		for k in 2:
			var r: Rollback = peers[k]
			for m: Array in nets[k].poll():
				r.read_packet(m[0], m[1])
			if t < TICKS:
				r.tick(_press(r.sim, k))
			else:
				r._resim()
			var events := r.take_events()
			for e in events:
				if e.type == "bird" and e.f > r.confirmed():
					fail_test("peer %d: a kill of frame %d before its frame was confirmed" % [k, e.f])
			views[k].step(r.sim, events)
			for key: String in r.take_withdrawn():
				assert_false(" bird " in key, "a kill once shown is never taken back")
			nets[k].send(1 - k, r.make_packet(1 - k))
	var last: int = mini(peers[0].confirmed(), peers[1].confirmed())
	last = mini(last, mini(peers[0].sim.frame, peers[1].sim.frame) - 1)
	assert_gt(peers[0].rollbacks, 100, "it rolled back")
	var straight := Sim.new(2, 7, 3, _springs(), Fixture.moves(), PackedStringArray(), STAGE)
	var want := {}
	for f in last + 1:
		straight.step(PackedInt32Array([peers[0]._inputs[0][f], peers[0]._inputs[1][f]]))
		for e in straight.events:
			if e.type == "bird" and not want.has(e.n):
				want[e.n] = [f, e.player, e.move, e.x, e.y, e.angle]
	assert_gt(want.size(), 0, "birds were struck")
	for k in 2:
		var got := {}
		for n: int in views[k].struck:
			var e: Dictionary = views[k].struck[n]
			if e.f <= last:
				got[n] = [e.f, e.player, e.move, e.x, e.y, e.angle]
			assert_lte(int(e.seen) - int(e.f), 12, "shown soon after")
		assert_eq(got, want, "peer %d shows the true kills, each once" % k)


## A kill made on a wrong guess is held; the re-step does not make it again, so it never comes out and is not withdrawn.
func test_a_wrongly_guessed_kill_never_comes_out() -> void:
	var r := _session(0)
	for f in 6:
		r.tick(InputFrame.NEUTRAL)
	var guessed := {"type": "bird", "player": 1, "n": 0, "move": 3, "f": 4}
	guessed["key"] = Rollback.event_key(4, guessed)
	r._shown[guessed.key] = 4
	r._held.append(guessed)
	assert_eq(r.take_events().filter(func(e: Dictionary) -> bool: return e.type == "bird"), [], "held: frame 4 is not confirmed")
	for f in 6:
		r._add_remote(1, f, InputFrame.pack(InputFrame.JUMP, 0, 0))
	r.tick(InputFrame.NEUTRAL)
	assert_gt(r.rollbacks, 0, "the guess was wrong")
	assert_eq(r.take_events().filter(func(e: Dictionary) -> bool: return e.type == "bird"), [], "never handed out")
	assert_false(r._held.any(func(e: Dictionary) -> bool: return e.type == "bird"), "and let go")
	assert_false(Array(r.take_withdrawn()).any(func(k: String) -> bool: return " bird " in k), "nothing shown to withdraw")
