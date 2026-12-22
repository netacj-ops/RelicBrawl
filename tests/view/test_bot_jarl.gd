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


## Knocked far out with his air jump spent, still flying outward, where his climb falls short: he leaps home. Places from
## real matches; every one of them was a death before.
func test_he_leaps_home_from_far_out() -> void:
	var lost := PackedStringArray()
	for stage: String in ["", "castle"]:
		for side in 2:
			for at: Vector2i in [Vector2i(143, 5), Vector2i(130, 0), Vector2i(127, 23), Vector2i(125, 10), Vector2i(125, 47)]:
				for seed_value in [1, 2]:
					var sim := _sim(["huscarl", "gladiator"], seed_value, 3, stage)
					sim.start_left = 0
					var f: Fighter = sim.fighters[0]
					f.spawn(0, 0)
					f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * at.x * SUB
					f.y = sim.stage.floor_y + at.y * SUB
					f.vy = 972
					f.jumps_left = 0
					for n in 300:
						sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
						if f.lives < 3 or f.ground >= 0 or f.state == S.LEDGE_HANG:
							break
					if f.lives < 3:
						lost.append("%s side %d, %d out, %d down" % [stage, side, at.x, at.y])
	assert_eq(", ".join(lost), "", "not home")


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
				if e.type in ["stuck", "throw"] and e.attacker == 0:
					caught[e.type] = caught.get(e.type, 0) + 1
		wins += int(sim.winner() == 0)
		if f.lives == 0 and not hit:
			falls.append("match %d" % m)
	gut.p("won %d of 20; frames in each special %s; caught %s" % [wins, used, caught])
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for id in range(NSP, NSP + 3):  # the cloak has its own test below
		assert_gt(used.get(id, 0), 0, "special %d" % id)


## The cloak against a blow is rare in a match, so it is asked for: a smash at close range has begun when he looks up.
func test_he_catches_a_strong_blow() -> void:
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
				caught += int(e.type == "counter" and e.player == 0)
	gut.p("caught %d of 40" % caught)
	assert_gt(caught, 0)


## The leap from where it lands on them: a high level gets out of its way, or shields, more often than not.
func test_the_others_answer_the_leap() -> void:
	for foe: String in ["gladiator", "knight", "ronin", "chief"]:
		var stuck := 0
		for seed_value in range(1, 21):
			var sim := _sim(["huscarl", foe], seed_value)
			sim.start_left = 0
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.spawn(0, 0)
				f.x = (150 + i * 121) * SUB
				f.y = sim.stage.floor_y
				f.ground = 0
				f.state = S.IDLE
				f.facing = 1 - 2 * i
			for n in 50:
				sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 127, 0) if n == 0 else N, Bot.think(sim, 1, FIGHT, 9)]))
				for e in sim.events:
					stuck += int(e.type == "stuck" and e.attacker == 0)
		gut.p("%s: %d of 20" % [foe, stuck])
		assert_lte(stuck, 12, "%s: stuck %d of 20 times" % [foe, stuck])


## A foe who stands still at any distance it reaches is driven into the floor: he steers it onto him.
func test_his_leap_lands_on_one_who_stands() -> void:
	var stuck := 0
	for d in range(90, 150, 6):
		var sim := _sim(["huscarl", "gladiator"], d)
		sim.start_left = 0
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = (130 + i * d) * SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
			f.facing = 1 - 2 * i
		sim.fighters[0]._start_special(sim.fighters[0]._moves.names.find("sspecial"))
		for n in 45:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
			for e in sim.events:
				stuck += int(e.type == "stuck")
	assert_gte(stuck, 9, "of 10")


## A leap he wants shorter: the stick back waits until he is off the floor, or it would turn him round.
func test_he_does_not_turn_round_as_he_leaps() -> void:
	for d in range(89, 121, 4):
		var sim := _sim(["huscarl", "gladiator"], d)
		sim.start_left = 0
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = (150 + i * d) * SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
			f.facing = 1 - 2 * i
		var f: Fighter = sim.fighters[0]
		f._start_special(f._moves.names.find("sspecial"))
		for n in 34:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
			assert_eq(f.facing, 1, "%d px, tick %d" % [d, n])


## Swarm, bot 2: leaning on his axe with the other one behind him, he gets out of it by its own way out (Shield, into
## "rise"), where he let the big swing go at nothing.
func test_he_does_not_swing_at_one_behind_him() -> void:
	var sim := _sim(["huscarl", "gladiator"])
	sim.start_left = 0
	for i in 2:
		var o: Fighter = sim.fighters[i]
		o.spawn(0, 0)
		o.x = (240 - i * 30) * SUB
		o.y = sim.stage.floor_y
		o.ground = 0
		o.state = S.IDLE
		o.facing = 1
	var f: Fighter = sim.fighters[0]
	var lean: Moves.Move = f._moves.get_move(NSP)
	if lean.hold_at < 0 or lean.shot >= 0 or lean.branch[Moves.Branch.SHIELD] < 0:
		pass_test("his neutral special is no longer a hold with a Shield way out: nothing to test")
		return
	f.state = S.SPECIAL
	f.move = NSP
	f.state_frame = lean.hold_at
	f.charge = 1
	var rose := false
	var swung := false
	for n in 8:
		sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
		rose = rose or (f.state == S.SPECIAL and f.move == lean.branch[Moves.Branch.SHIELD])
		swung = swung or (f.state == S.SPECIAL and f.move == NSP and f.state_frame > lean.hold_at + 1)
	assert_true(rose, "he rises out of the lean")
	assert_false(swung, "and does not swing")
