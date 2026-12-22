extends GutTest
## The CPU (view/bot.gd) as the Jarl and against his specials, on the real content/, as tests/view/test_bot_chief.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT
const NSP := 16  # the four specials' ids, in Moves.SPECIALS order


func _sim(names: Array, seed_value := 1, lives := 3, stage := "") -> Sim:
	return Sim.new(names.size(), seed_value, lives, Tuning.from_file(), null, PackedStringArray(names), stage)


func test_he_comes_home() -> void:
	for level: int in [5, 9]:
		var home := 0
		var tries := 0
		var lost := []
		for stage: String in ["", "causeway"]:
			for side in 2:
				for out: int in [30, 60, 90]:
					for down: int in [-30, 20, 60]:
						for jumps in 2:
							var sim := _sim(["huscarl", "gladiator"], 7, 3, stage)
							sim.start_left = 0
							var f: Fighter = sim.fighters[0]
							f.spawn(0, 0)
							f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
							f.y = sim.stage.floor_y + down * SUB
							f.jumps_left = jumps
							tries += 1
							for n in 300:
								sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, level), N]))
								if f.ground >= 0 or f.state == S.LEDGE_HANG:
									home += 1
									break
								if f.lives < 3:
									lost.append([stage, side, out, down, jumps])
									break
		gut.p([home, tries, lost])
		assert_gte(home * 10, tries * 8, "level %d: home from %d of %d places" % [level, home, tries])


func test_he_never_throws_himself_off_and_uses_his_specials() -> void:
	var used := {}
	var caught := {}
	var falls := PackedStringArray()
	var wins := 0
	for m in 20:
		var foe: String = ["gladiator", "knight", "ronin", "chief", "huscarl"][m % 5]
		var sim := _sim(["huscarl", foe], m + 1, 1, ["", "fjord", "causeway"][m % 3])
		var f: Fighter = sim.fighters[0]
		var hit := false
		for n in 5400:
			if sim.winner() != -1:
				break
			var before: int = f.hit_frame
			var hung: bool = f.ground >= 0 or f.state == S.LEDGE_HANG
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), Bot.think(sim, 1, FIGHT, 9)]))
			hit = f.hit_frame != before or (hit and not hung)
			if f.state == S.SPECIAL:
				used[f.move] = used.get(f.move, 0) + 1
			for e in sim.events:
				if e.type in ["let_go", "turn_away"] and e.attacker == 0:
					caught[e.type] = caught.get(e.type, 0) + 1
		wins += int(sim.winner() == 0)
		if f.lives == 0 and not hit:
			falls.append("match %d" % m)
	gut.p("won %d of 20; frames in each special %s; caught %s" % [wins, used, caught])
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for id in range(NSP, NSP + 3):  # the cloak has its own test below
		assert_gt(used.get(id, 0), 0, "special %d" % id)
	assert_gt(caught.get("let_go", 0), 0, "the hook catches: %s" % caught)


## The cloak is rare in a match (14 in 60), so it is asked for: a smash at close range has begun when he looks up.
func test_he_turns_a_strong_blow_away() -> void:
	var caught := 0
	for seed_value in range(1, 41):
		var sim := _sim(["huscarl", "gladiator"], seed_value)
		sim.start_left = 0
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = (150 + i * 30) * SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
			f.facing = 1 - 2 * i
		for n in 60:
			sim.step(PackedInt32Array([N if n < 3 else Bot.think(sim, 0, FIGHT, 9), InputFrame.pack(InputFrame.SMASH, -127, 0) if n == 0 else N]))
			for e in sim.events:
				caught += int(e.type == "turn_away" and e.attacker == 0)
	gut.p("turned away %d of 40" % caught)
	assert_gt(caught, 0)


## The hook at a raised shield's distance: a high level gets out of its way more often than not.
func test_the_others_answer_the_hook() -> void:
	for foe: String in ["gladiator", "knight", "ronin", "chief"]:
		var hooked := 0
		for seed_value in range(1, 21):
			var sim := _sim(["huscarl", foe], seed_value)
			sim.start_left = 0
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.spawn(0, 0)
				f.x = (150 + i * 50) * SUB
				f.y = sim.stage.floor_y
				f.ground = 0
				f.state = S.IDLE
				f.facing = 1 - 2 * i
			for n in 30:
				sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 127, 0) if n == 0 else N, Bot.think(sim, 1, FIGHT, 9)]))
				for e in sim.events:
					hooked += int(e.type == "grab" and e.attacker == 0)
		assert_lte(hooked, 12, "%s: hooked %d of 20 times" % [foe, hooked])
