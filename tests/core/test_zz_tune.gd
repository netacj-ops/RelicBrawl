extends "res://tests/core/test_blackbeard.gd"
func test_cpu() -> void:
	for n in 8:
		var u := {}
		var sim := Sim.new(2, n + 1, 3, Tuning.from_file(), null, PackedStringArray([WHO, FOE]))
		sim.start_left = 0
		var was := ""
		for k in 3600:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT, 1)]))
			var d: String = _doing(sim.fighters[0]) if sim.fighters[0].attacking() else ""
			if d != was:
				u[d] = u.get(d, 0) + 1
			was = d
		gut.p("TRACE cpu %d %s" % [n, u])

func test_tune() -> void:
	for kb: Array in [[5, 100], [10, 100], [5, 115], [12, 95], [0, 125]]:  # 0, 0: no push at all, what the CPU does by itself
		for foe: String in ["shinobi", "medjay", "knight"]:
			for at: Array in [[25, 15], [45, 10], [60, 30]]:  # px out, px his feet are under the edge
				var line := ""
				for jumps in 2:
					line += " | j%d" % jumps
					for percent: int in ([0] if kb[1] == 0 else [0, 20, 40, 50, 60, 70, 80, 90, 100, 120]):
						for side in 1:
							var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]), "")
							sim.start_left = 0
							var me: Fighter = sim.fighters[0]
							var g: Fighter = sim.fighters[1]
							_put(sim, 0, (sim.stage.floor_left + sim.stage.floor_right) / 2 / SUB, 0)
							_put(sim, 1, sim.stage.ledge_x(side) / SUB - sim.stage.ledge_side(side) * int(at[0]), -at[1])
							g.jumps_left = jumps
							g.percent = percent * 1000
							if kb[1] > 0:
								me.shot = _id(me, "monkey_down")
								me.shot_left = 14
								me.shot_age = 10
								me.hook_x = 1
								for h in me._moves.get_move(me.shot).hitboxes:
									if h.on == 1:
										h.bkb = kb[0]
										h.kbg = kb[1]
							var low := g.y
							var hit := 0
							var end := "?"
							for k in 500:
								sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
								hit += _of(sim.events, "hit").size()
								low = maxi(low, g.y)
								if g.lives < 9:
									end = "x"
									break
								if g.ground >= 0 or g.state == S.LEDGE_HANG:
									end = "o"
									break
							line += " %d%s%d%s" % [percent, end, (low - sim.stage.floor_y) / SUB, "" if hit == int(kb[1] > 0) else "!%d" % hit]
				gut.p("TRACE %s %s %s%s" % [kb, foe, at, line])
	pass_test("")
