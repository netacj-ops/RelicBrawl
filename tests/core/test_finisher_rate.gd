extends GutTest
# Not for the game: CPU fights, how many deserved finishing blows the strict check lets through.
const NAMES: PackedStringArray = ["knight", "ronin", "gladiator", "huscarl", "chief", "monk"]
const STAGES: PackedStringArray = ["colosseum", "montsaintmichel", "swamp", "fjord"]


func test_rate() -> void:
	var c := {matches = 0, ended = 0, heavy_end = 0, shown = 0, wrong = 0, own_fall = 0, reach = 0, other = 0, late = 0, nothing = 0}
	var by := {}
	var why: Array = []
	var began: int = Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - began < 420000 and k < 180:
		var a: int = k % 6
		var b: int = (a + 1 + (k / 6) % 5) % 6
		var names := PackedStringArray([NAMES[a], NAMES[b]])
		var sim := Sim.new(2, 1000 + k * 37, 2, Tuning.new(), null, names, STAGES[k % 4])
		var level: int = [9, 7, 5][k % 3]
		k += 1
		c.matches += 1
		var cand := {}
		for n in 14400:
			if sim.winner() != -1: break
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, level), Bot.think(sim, 1, Bot.Mode.FIGHT, level)]))
			for e in sim.events:
				if e.type in ["hit", "throw"]:
					if Finisher.heavy(e, sim) and Finisher.last(sim, int(e.target)):
						cand = {above = Finisher._from_above(e, sim), t = int(e.target), a = int(e.attacker), move = sim.fighters[int(e.attacker)]._moves.names[int(e.get("move", sim.fighters[int(e.attacker)].move))]}
					elif not cand.is_empty() and int(e.target) == cand.t: cand = {}
				elif e.type == "ko" and not cand.is_empty() and e.player == cand.t and cand.has("t0"):
					cand.done = sim.frame - cand.t0
			if cand.is_empty(): continue
			var f: Fighter = sim.fighters[cand.t]
			if not cand.has("t0"):
				if f.state != Fighter.State.TUMBLE: cand = {}
				elif f.launched == 1 and f.hitlag == 0 and sim.finish_hold == 0:
					cand.t0 = sim.frame
					var st: PackedInt64Array = sim.save_state()
					cand.t_out = Finisher.flight(sim, st, cand.t, Finisher.CRUSHED if cand.above else Finisher.QUICK)
					if cand.t_out < 0:
						var g: Fighter = sim.fighters[cand.a]
						var lives: int = g.lives
						g.lives = 5
						var again: int = Finisher.flight(sim, sim.save_state(), cand.t, Finisher.CRUSHED if cand.above else Finisher.QUICK)
						g.lives = lives
						if again >= 0: cand.why = "own_fall"
						else:
							var x: int = g.x
							var y: int = g.y
							g.lives = 5
							g.x = -100000000
							cand.why = "reach" if Finisher.flight(sim, sim.save_state(), cand.t, Finisher.CRUSHED if cand.above else Finisher.QUICK) >= 0 else "other"
							g.lives = lives
							g.x = x
							g.y = y
					else: cand.why = "shown"
			elif not cand.has("done") and (f.state != Fighter.State.TUMBLE or f.stun == 0):
				c.late += 1 if cand.why == "shown" else 0  # shown, and then no KO
				cand = {}
		if sim.winner() == -1: continue
		c.ended += 1
		if cand.has("done"):
			c.heavy_end += 1
			c[cand.why] += 1
			var key: String = ("crush " if cand.above else "cut ") + "%s/%s" % [names[cand.a], cand.move]
			if not by.has(key): by[key] = [0, 0]
			by[key][1] += 1
			by[key][0] += 1 if cand.why == "shown" else 0
			if cand.why == "shown" and cand.t_out != cand.done: c.wrong += 1
			why.append("%s %s in %d (%d)" % [key, cand.why, cand.done, cand.t_out])
		elif not cand.is_empty(): c.nothing += 1
	print("RATE ", JSON.stringify(c))
	print("RATE by ", JSON.stringify(by))
	for w in why: print("RATE - ", w)
	assert_eq(c.wrong + c.late, 0)
