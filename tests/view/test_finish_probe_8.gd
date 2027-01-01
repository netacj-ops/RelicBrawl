extends "res://tests/view/finish_probe.gd"

## Two screens, each hears the other's presses late: 2 to 8 frames, in bursts.
func test_part() -> void:
	var t0 := Time.get_ticks_msec()
	var k: int = 8 - 7
	while Time.get_ticks_msec() - t0 < 170000 and k < 400:
		_online(k)
		k += 2
		await wait_process_frames(1)
	tell("two online, part 8")
	assert_true(true)


func _online(k: int) -> void:
	var eyes: Array = []
	var peers: Array = []
	var pressed: Array = [{}, {}]
	var known: Array = [-1, -1]
	var dice := RandomNumberGenerator.new()
	dice.seed = k
	for me in 2:
		var got := _fight(k, 2, MatchRules.new(), 95)
		peers.append(Rollback.new(got.sim, me, 0))
		eyes.append(Eye.new(self, got.sim, got.stage, got.name + " screen %d" % me))
	var lag := 4
	var after := 0
	for n in 2000:
		if n % 20 == 0:
			lag = [2, 4, 6, 8, 11][dice.randi() % 5]
		var ready := [pressed[0].size(), pressed[1].size()]
		for me in 2:
			var peer: Rollback = peers[me]
			while known[me] < ready[1 - me] - 1 and known[me] < n - lag:
				known[me] += 1
				peer._add_remote(1 - me, known[me], pressed[1 - me][known[me]])
			var sim: Sim = peer.sim
			var f: int = sim.frame
			var press: int = pressed[me][f] if pressed[me].has(f) else Bot.think(sim, me, Bot.Mode.FIGHT, 9) if sim.winner() == -1 else 0
			if not peer.tick(press):
				add("waits for the other")
				continue
			pressed[me][f] = peer._inputs[me][f]
			var events := peer.take_events()
			var sure := peer.take_blows()
			sure.append_array(events.filter(func(e: Dictionary) -> bool: return e.type == "ko"))
			eyes[me].step(events, sure, peer.confirmed(), func(g: int) -> PackedInt64Array: return sim.save_state() if g == sim.frame else peer._states[g % Rollback.RING] if g > sim.frame - Rollback.RING else PackedInt64Array())
		if peers[0].decided() and peers[1].decided():
			after += 1
			if after > 90:
				break
	add("fights")
	for eye: Eye in eyes:
		eye.fx.queue_free()
		eye.show.queue_free()
		eye.decisive.queue_free()
