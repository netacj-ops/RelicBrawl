extends "res://tests/core/test_blackbeard.gd"
func test_tune() -> void:
	for kb: Array in [[20, 90], [30, 110], [30, 140], [40, 130], [30, 170], [20, 200]]:
		for foe: String in ["shinobi", "medjay", "knight"]:
			var line := ""
			for jumps in 2:
				line += " | jumps %d:" % jumps
				for percent: int in [0, 20, 40, 60, 70, 80, 90, 100, 120, 150]:
					var back := 0
					for at: Array in [[0, 25, 15], [1, 25, 15], [0, 45, 0], [1, 45, 0], [0, 15, 40], [1, 15, 40]]:  # ledge, px out, px his feet are under the edge
						var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]), "")
						sim.start_left = 0
						var me: Fighter = sim.fighters[0]
						var g: Fighter = sim.fighters[1]
						var out: int = sim.stage.ledge_side(at[0])
						var x: int = sim.stage.ledge_x(at[0]) / SUB - out * at[1]
						_put(sim, 1, x, -at[2])
						_put(sim, 0, x, 100)
						g.jumps_left = jumps
						g.percent = percent * 1000
						me.shot = _id(me, "monkey_down")
						me.shot_left = 14
						me.shot_age = 10
						me.hook_x = 1
						for h in me._moves.get_move(me.shot).hitboxes:
							if h.on == 1:
								h.bkb = kb[0]
								h.kbg = kb[1]
						for k in 400:
							sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
							if g.lives < 9 or g.ground >= 0 or g.state == S.LEDGE_HANG:
								break
						back += int(g.lives >= 9 and (g.ground >= 0 or g.state == S.LEDGE_HANG))
					line += " %d%%:%d" % [percent, back]
			gut.p("PUSH bkb %d kbg %d %s back of 6%s" % [kb[0], kb[1], foe, line])
	pass_test("")
