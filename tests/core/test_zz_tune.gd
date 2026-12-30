extends "res://tests/core/test_blackbeard.gd"
func test_tune() -> void:
	for kb: Array in [[5, 125], [5, 105], [5, 90], [0, 110], [0, 95], [0, 80]]:
		for foe: String in ["shinobi", "medjay", "knight"]:
			for jumps in 2:
				var line := ""
				for up: int in [20, 45]:
					line += " | up %d:" % up
					for percent: int in [0, 20, 40, 50, 60, 70, 80, 90, 100, 120]:
						var sim := _down_on(foe, percent, 0, up, 60)
						var me: Fighter = sim.fighters[0]
						var g: Fighter = sim.fighters[1]
						for h in me._moves.get_move(_id(me, "monkey_down")).hitboxes:
							if h.on == 1:
								h.bkb = kb[0]
								h.kbg = kb[1]
						var hits := 0
						var at := []
						var end := "?"
						for k in 500:
							g.jumps_left = jumps if hits == 0 else g.jumps_left
							sim.step(PackedInt32Array([_in(SP, 0, 127) if k < 2 else N, Bot.think(sim, 1, Bot.Mode.FIGHT, 9) if hits > 0 else N]))
							if not _of(sim.events, "hit").is_empty():
								hits += 1
								at.append((g.y - sim.stage.floor_y) / SUB)
							if g.lives < 9 or g.ground >= 0 or g.state == S.LEDGE_HANG:
								end = "x" if g.lives < 9 else "o"
								break
						line += " %d%s%s" % [percent, end, "" if hits == 2 and percent > 0 else str(at)]
				gut.p("TRACE %s %s j%d%s" % [kb, foe, jumps, line])
	pass_test("")
