extends SceneTree
## One share of jobs.json: [map, fighters, seed, lives]. Same sim as main.gd _restart, so the film shows the same match.
func _init() -> void:
	var a := {}
	for w in OS.get_cmdline_user_args():
		var kv := w.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://_film/jobs.json"))
	var out := FileAccess.open(a.out, FileAccess.WRITE)
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var t0 := Time.get_ticks_msec()
	for n in range(int(a.part), jobs.size(), 4):
		if Time.get_ticks_msec() - t0 > int(a.get("ms", "900000")):
			out.store_line("STOPPED at %d" % n)
			break
		var job: Array = jobs[n]
		var names := PackedStringArray(job[1])
		var rules := MatchRules.new()
		rules.lives = int(job[3])
		var sim := Sim.new(names.size(), int(job[2]), int(job[3]), tuning, moves, names, String(job[0]), 0, rules)
		sim.start_left = Sim.START_COUNT
		out.store_line("MATCH %d %s" % [n, JSON.stringify(job)])
		var inputs := PackedInt32Array()
		inputs.resize(names.size())
		while sim.winner() == -1 and sim.frame < 12000:
			for i in names.size():
				inputs[i] = Bot.think(sim, i, Bot.Mode.FIGHT, 9)
			sim.step(inputs)
			for e: Dictionary in sim.events:
				if e.type in ["hit", "throw"]:
					var by: int = e.attacker
					var m: Moves = sim.fighters[by]._moves
					var mv: String = "throw%d" % e.dir if e.type == "throw" else (String(m.names[e.move]) if e.move >= 0 and e.move < m.names.size() else str(e.move))
					var roll := ""
					if sim.fighters[e.target].lives == 1 and int(e.kb) > 0:
						roll = "FIN" if Finisher.rolls(e, sim) else ""
					out.store_line("%d %d>%d %s d%d kb%d %s @%d,%d %d,%d %s" % [sim.frame, by, e.target, mv, e.damage, e.kb, ",".join(PackedStringArray(e.get("tags", []))), sim.fighters[by].x / 256, sim.fighters[by].y / 256, sim.fighters[e.target].x / 256, sim.fighters[e.target].y / 256, roll])
				elif e.type == "ko":
					out.store_line("%d KO %d left %d line %s by %d%s" % [sim.frame, e.player, e.lives, e.line, e.attacker, " DECISIVE" if sim.winner() >= 0 and e.line is int and int(e.line) == Sim.Line.TOP and Decisive.due(sim, int(e.player)) else ""])
				elif e.type in ["parry", "shield_break", "clank"]:
					out.store_line("%d %s" % [sim.frame, e.type])
		out.store_line("END %d winner %d ms %d" % [sim.frame, sim.winner(), Time.get_ticks_msec() - t0])
		out.flush()
	out.close()
	quit()
