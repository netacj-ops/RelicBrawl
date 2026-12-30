extends "res://tests/core/test_knight_specials.gd"


func test_measure() -> void:
	for set: Array in [["old", 0, 0], ["kbg", 36, 110], ["kbg", 42, 110], ["kbg", 48, 110], ["kbg", 54, 110]]:
		for way: String in ["slash_4", "slash_4_back", "slash_4_up", "slash_4_down"]:
			var out_at := []
			for who: String in ["shinobi", "monk", "huscarl", "jaguar"]:
				var from := 200
				for p in range(70, 200, 5):
					var sim := _sim([180, 240], ["knight", who])
					var g: Fighter = sim.fighters[1]
					g.percent = p * 1000
					var f: Fighter = sim.fighters[0]
					if way == "slash_4_back":
						f.x = 235 * SUB
						f.facing = -1
					if way == "slash_4_up":
						f.x = 178 * SUB
					var mv: Moves.Move = f._moves.get_move(f._moves.names.find(way))
					var kept := []
					for h: Moves.Hitbox in mv.hitboxes:
						kept.append([h.damage, h.kbg])
						var side: bool = way in ["slash_4", "slash_4_back"]
						h.damage = (75 if side else 70) if set[0] == "old" else (110 if side else 105)
						h.kbg = (58 if way == "slash_4_down" else 62) if set[0] == "old" else set[1]
					f._start_special(f._moves.names.find(way))
					var out := false
					for t in 300:
						_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND) if t > 34 else N])
						out = out or g.state == S.RESPAWN or g.state == S.OUT
						if out:
							break
					for k in mv.hitboxes.size():
						mv.hitboxes[k].damage = kept[k][0]
						mv.hitboxes[k].kbg = kept[k][1]
					if out:
						from = p
						break
				out_at.append(from)
			gut.p("MEASURE %s %d %s shinobi/monk/huscarl/jaguar %s" % [set[0], set[1], way, out_at])
	assert_true(true)
