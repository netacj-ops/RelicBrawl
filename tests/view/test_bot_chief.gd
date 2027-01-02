extends GutTest
## The CPU (view/bot.gd) as the Warchief and against him, on the real content/. The other fighters' CPU is unchanged:
## tests/view/test_bot.gd holds it, and the last test here their play against each other.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT
const NSP := 16  # the four specials' ids, in Moves.SPECIALS order
const USP := 18
const DSP := 19


func _sim(names: Array, seed_value := 1, lives := 3, stage := "") -> Sim:
	return Sim.new(names.size(), seed_value, lives, Tuning.from_file(), null, PackedStringArray(names), stage)


## Fighter 0 at x 150 and fighter 1 `gap` px to his right, standing face to face.
func _pair(names: Array, gap: int, seed_value := 1) -> Sim:
	var sim := _sim(names, seed_value)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (150 + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	return sim


## Moves the clock on to an even frame on which CPU `me` rolls lo to hi.
func _roll(sim: Sim, me: int, lo: int, hi: int) -> void:
	for n in 20000:
		var d: int = Bot._dice(sim.frame, me, Bot._salt(sim))
		if sim.frame % 2 == 0 and d >= lo and d <= hi:
			return
		sim.frame += 1
	fail_test("no roll from %d to %d" % [lo, hi])


## With and without his air jump, off both ends, above and under the floor, with and without ledges.
func test_he_comes_home() -> void:
	for level: int in [5, 9]:
		var home := 0
		var birds := 0  # of those, with his up special
		var tries := 0
		for stage: String in ["", "causeway"]:
			for side in 2:
				for out: int in [30, 60, 90, 120]:
					for down: int in [-30, 20, 60]:
						for jumps in 2:
							var sim := _sim(["chief", "gladiator"], 7, 3, stage)
							sim.start_left = 0
							var f: Fighter = sim.fighters[0]
							f.spawn(0, 0)
							f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
							f.y = sim.stage.floor_y + down * SUB
							f.jumps_left = jumps
							var called := false
							tries += 1
							for n in 300:
								sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, level), N]))
								called = called or (f.state == S.SPECIAL and f.move == USP)
								if f.lives < 3:
									break
								if f.ground >= 0 or f.state == S.LEDGE_HANG:
									home += 1
									birds += int(called)
									break
		assert_gte(home * 10, tries * 9, "level %d: home from %d of %d places" % [level, home, tries])
		gut.p("level %d: %d of %d by the vulture" % [level, birds, home])
		assert_gte(birds * 5, home, "level %d: the vulture brings him home where his jump does not: %d of %d" % [level, birds, home])


## 20 matches at mixed levels against everybody: he is never KO'd without a hit since he last stood or hung, and his three
## fighting specials come out. The up special is his way home, seldom needed in a match: test_he_comes_home holds it.
func test_he_never_throws_himself_off_and_uses_his_specials() -> void:
	var used := {}
	var falls := PackedStringArray()
	for m in 20:
		var foe: String = ["gladiator", "knight", "ronin", "chief"][m % 4]
		var sim := _sim(["chief", foe], m + 1, 1, ["", "fjord", "causeway"][m % 3])
		var f: Fighter = sim.fighters[0]
		var hit := false
		for n in 5400:
			if sim.winner() != -1:
				break
			var before: int = f.hit_frame
			var hung: bool = f.ground >= 0 or f.state == S.LEDGE_HANG
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9 if m % 2 == 0 else m % 9 + 1), Bot.think(sim, 1, FIGHT, 9 - m % 9)]))
			hit = f.hit_frame != before or (hit and not hung)
			if f.state == S.SPECIAL and f.move >= NSP and f.move <= DSP:
				used[f.move] = used.get(f.move, 0) + 1
		if f.lives == 0 and not hit:
			falls.append("match %d" % m)
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	assert_true(used.has_all([NSP, NSP + 1, DSP]), "frames in each special: %s" % used)


func test_he_throws_the_axe_where_it_bites_and_only_one() -> void:
	for gap: int in [90, 160]:
		var sim := _pair(["chief", "gladiator"], gap)
		_roll(sim, 0, 0, 34)
		assert_eq(Bot.think(sim, 0, FIGHT, 9), InputFrame.pack(InputFrame.SPECIAL, 40, 0), "%d px" % gap)
		sim.fighters[0].shot = 20
		sim.fighters[0].shot_left = -5
		assert_false(InputFrame.held(Bot.think(sim, 0, FIGHT, 9), InputFrame.SPECIAL), "the axe is out")
	var bit := 0
	for gap: int in [90, 160]:
		var sim := _pair(["chief", "gladiator"], gap)
		_roll(sim, 0, 0, 34)
		for n in 70:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9) if n == 0 or sim.fighters[0].state == S.SPECIAL else N, N]))
			for e in sim.events:
				bit += int(e.type == "hit" and int(e.damage) > 10000)
	assert_eq(bit, 2, "a tap bites near, the hold far")


func test_with_a_coup_he_smashes_and_does_not_run_for_another() -> void:
	var sim := _pair(["chief", "gladiator"], 30)
	sim.fighters[0].coup = 300
	_roll(sim, 0, 20, 34)
	assert_eq(Bot.think(sim, 0, FIGHT, 9), InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	sim = _pair(["chief", "gladiator"], 100)
	_roll(sim, 0, 35, 79)
	while posmod(sim.frame, Bot.ROLL_AGAIN.x) >= Bot.ROLL_AGAIN.y:  # and only now and then
		sim.frame += 1
		_roll(sim, 0, 35, 79)
	assert_eq(Bot.think(sim, 0, FIGHT, 9), InputFrame.pack(InputFrame.SPECIAL, 127, 0), "the wind ball")
	sim.fighters[0].coup = 300
	assert_false(InputFrame.held(Bot.think(sim, 0, FIGHT, 9), InputFrame.SPECIAL))


## With the foe behind him he turns, in the axe's wind-up and in the counter.
func test_he_turns_to_a_foe_behind_him() -> void:
	for stick: int in [0, 127]:
		var sim := _pair(["chief", "gladiator"], 40)
		var f: Fighter = sim.fighters[0]
		f.facing = -signi(sim.fighters[1].x - f.x)
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, stick), N]))
		for n in 8:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
		assert_eq([f.state, f.facing], [S.SPECIAL, signi(sim.fighters[1].x - f.x)])


## The Gladiator's side smash at him: a high level counters it more often than a low one.
func test_he_counters_a_strong_blow_now_and_then() -> void:
	var counters := []
	for level: int in [3, 9]:
		var count := 0
		for seed_value in range(1, 101):
			var sim := _pair(["chief", "gladiator"], 40, seed_value)
			for n in 30:
				sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, level) if n > 0 else N, InputFrame.pack(InputFrame.SMASH, 0, 0) if n == 0 else N]))
				if sim.fighters[0].move == DSP:
					count += 1
					break
		counters.append(count)
	gut.p("counters in 100, levels 3 and 9: %s" % [counters])
	assert_between(counters[1], 5, 60)
	assert_lt(counters[0], counters[1])


## Every fighter: a thrown axe that comes is mostly shielded or jumped, and nobody hits into the counter at level 9.
func test_the_others_answer_his_specials() -> void:
	for foe: String in ["gladiator", "knight", "ronin", "chief"]:
		var hit := 0
		for seed_value in range(1, 21):
			var sim := _pair(["chief", foe], 100, seed_value)  # each CPU has a distance at which every axe finds its run's stop
			for n in 60:
				sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 0) if n < 26 else N, Bot.think(sim, 1, FIGHT, 9)]))
				for e in sim.events:
					hit += int(e.type == "hit" and e.attacker == 0)
		assert_lte(hit, 8 if foe != "chief" else 13, "%s: hit by %d of 20 axes" % [foe, hit])  # he is often throwing his own
		var caught := 0
		for seed_value in range(1, 21):
			var sim := _pair(["chief", foe], 40, seed_value)
			for n in 30:
				sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 127) if n == 0 else N, Bot.think(sim, 1, FIGHT, 9) if n > 0 else N]))
				for e in sim.events:
					caught += int(e.type == "counter")
		assert_eq(caught, 0, "%s hit into the counter" % foe)


## The Gladiator and the Knight fight each other as they did before the Warchief's part came in (commit 371b262). A
## change of tuning, moves or the CPU's rules that is meant changes these numbers too: put the printed ones in.
func test_the_others_among_themselves_play_as_before() -> void:
	var ends := []
	for seed_value in range(1, 4):
		var sim := _sim(["gladiator", "knight"], seed_value, 1)
		for n in 3600:
			if sim.winner() != -1:
				break
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), Bot.think(sim, 1, FIGHT, 5)]))
		var a: Fighter = sim.fighters[0]
		var b: Fighter = sim.fighters[1]
		ends.append([sim.frame, a.x, a.y, a.percent, a.lives, b.x, b.y, b.percent, b.lives])
	gut.p(ends)
	assert_eq(ends, [[1723, 38400, 19456, 0, 0, 61926, 51200, 116407, 1], [2996, 38955, 51200, 125381, 1, 84480, 19456, 0, 0],
		[2380, 38400, 19456, 0, 0, 73651, 51200, 159296, 1]])  # recorded again: faster walks, quick starts and stops for all, shorter recoveries, the Knight's quicker dash, stop and turns, super armour on the slow ground moves, the Knight's body on his drawings, the Knight's hit areas on his drawings, his softer burning sword, wider kill lines, the Knight's CPU uses his four specials, attacks out of a run, stale throws, teching CPUs, no hop off the stage, no air dodge at a ledge in reach, a slower Knight and slower walks, the Knight 109 % as big, his thrust home from far out and low, his weight of 130 and his higher climb, the bigger maps, their wider kill lines, the Knight 113 % as big, his new side special, Ultimate's techs, his slower side special


func test_he_calls_no_vulture_from_under_the_stage() -> void:
	var sim := _sim(["chief", "gladiator"])
	var f: Fighter = sim.fighters[0]
	f.state = S.AIR
	f.ground = -1
	f.jumps_left = 0
	f.vy = 500
	f.y = sim.stage.floor_y + 90 * Fighter.SUB
	for side: int in 2:
		var home: int = 1 - 2 * side
		for out: int in [-30, Fighter.HALF_W / Fighter.SUB]:  # under the floor, and beside its end
			f.x = sim.stage.ledge_x(side) - out * home * Fighter.SUB
			assert_eq(InputFrame.held(Bot._bird_home(f, sim.stage, home, true), InputFrame.SPECIAL), out > 0, "side %d, %d px out" % [side, out])


## The wind ball: seldom, never twice in a row, and he is never lost by one.
func test_he_rolls_now_and_then_and_not_twice_in_a_row() -> void:
	var rolls := 0
	for seed_value in range(1, 13):
		var sim := _sim(["chief", ["gladiator", "ronin", "monk"][seed_value % 3]], seed_value, 3, ["", "hotgates"][seed_value % 2])
		var f: Fighter = sim.fighters[0]
		var last := -1000
		var was := false
		for n in 3600:
			if sim.winner() != -1:
				break
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), Bot.think(sim, 1, FIGHT, 6)]))
			var is_roll: bool = f.state == S.SPECIAL and f.move == NSP + 1
			if is_roll and not was and f.ground >= 0:
				assert_gt(n - last, 120, "seed %d" % seed_value)
				last = n
				rolls += 1
			was = is_roll
	gut.p("%d rolls" % rolls)
	assert_gt(rolls, 3)
