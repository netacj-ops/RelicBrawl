extends "res://tests/core/test_legionary.gd"


func test_zz_probe() -> void:
	var out := ""
	for bkb: int in [48, 50, 52, 54, 56, 58, 60]:
		for percent: int in [0, 30000, 60000, 90000]:
			var sim := _sim(16)
			for h: Moves.Hitbox in sim.fighters[0]._moves.get_move(Moves.id_of("utilt")).hitboxes:
				h.bkb = bkb
			sim.fighters[1].percent = percent
			var links := 0
			for n in 8:
				_begin(sim, "utilt")
				var had: int = sim.fighters[1].percent
				_step(sim, N, 28)
				if sim.fighters[1].percent == had or sim.fighters[1].state != S.HITSTUN and sim.fighters[1].state != S.TUMBLE:
					break
				links += 1
			out += "bkb %d at %d: %d; " % [bkb, percent / 1000, links]
	for foe: String in Sim.fighter_list():
		for move: String in ["usmash", "utilt", "fsmash"]:
			var far := 0
			for gap in range(14, 70):
				var sim := _sim(gap, foe)
				_begin(sim, move)
				if _hits(_step(sim, N, 60)) > 0:
					far = gap
			out += "%s %s %d; " % [foe, move, far]
	fail_test(out)
