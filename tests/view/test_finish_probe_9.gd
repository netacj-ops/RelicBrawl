extends "res://tests/view/finish_probe.gd"

## The real screen: is everybody who is in the fight drawn, and once?
func test_part() -> void:
	var all: PackedStringArray = Sim.fighter_list()
	var t0 := Time.get_ticks_msec()
	Bindings.path = "user://test_finish_probe_%d.json" % OS.get_process_id()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	game.cpu_args.assign([0, 1])
	var k := 0
	while Time.get_ticks_msec() - t0 < 200000 and k < 56:
		game.picks[0] = all[k % all.size()]
		game.picks[1] = all[(k * 3 + k / all.size() + 1) % all.size()]
		game.seed_value = 50 + k
		game._seed_given = true
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		for f: Fighter in sim.fighters:
			f.lives = 1
			f.percent = 110000
			f.invuln = 0
		var name := "#%d %s v %s" % [k, game.picks[0], game.picks[1]]
		var bare := [0, 0]
		var after := 0
		for n in 1500:
			game._physics_process(1.0 / 60.0)
			if game.sim != sim:
				note("another match began", name)
				break
			for i in 2:
				var f: Fighter = sim.fighters[i]
				var drawn: bool = game.frames[i].visible or game.dolls[i].doll.visible
				var pieces: bool = game.finisher.has(i) and not game.finisher.holds(i, sim)
				var due: bool = f.state != Fighter.State.OUT and not pieces and not game.finisher._halves.any(func(h: Polygon2D) -> bool: return h.visible) and not game.decisive.plays()
				bare[i] = bare[i] + 1 if due and not drawn else 0
				if bare[i] == 3:
					note("in the fight and not drawn", "%s seat %d f%d state %d winner %d" % [name, i, sim.frame, f.state, sim.winner()])
				if pieces and drawn:
					note("whole and in pieces", "%s f%d" % [name, sim.frame])
			if sim.winner() != -1:
				after += 1
				if after > 60:
					break
		add("fights")
		add("won" if sim.winner() >= 0 else "open")
		k += 1
		await wait_process_frames(1)
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	tell("the real screen")
	assert_true(true)
