extends GutTest
## The CPU (view/bot.gd) as the Vanguard, on the real content/: he gets home, counters with his neutral special, uses all four and
## never throws himself off. As tests/view/test_bot_ronin.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "knight", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["han_vanguard", foe]), stage)
	sim.start_left = 0
	return sim


func test_the_rules_are_his_alone() -> void:
	for who in Array(Sim.fighter_list()).filter(func(id: String) -> bool: return id != "han_vanguard"):
		assert_false(Bot._stabs_back(Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray([who, who])).fighters[0]), who)
	var f: Fighter = _sim().fighters[0]
	assert_true(Bot._stabs_back(f))
	assert_false(Bot._aims(f) or Bot._chains(f) or Bot._suns(f) or Bot._crewed(f), "and nobody else's are his")


## The low sweep, ahead and behind, at one who has missed beside him; not at one who lies: he rolls away first.
func test_he_sweeps_one_who_missed_close_by() -> void:
	for side: int in [1, -1]:
		for lies: bool in [false, true]:
			var sim := _sim()
			for n in 5:
				sim.step(PackedInt32Array([N, N]))
			var f: Fighter = sim.fighters[0]
			var foe: Fighter = sim.fighters[1]
			f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2
			f.facing = 1
			foe.x = f.x + side * 24 * SUB
			foe.y = f.y
			foe.percent = 85000
			if lies:
				foe._enter(S.KNOCKDOWN)
			else:
				foe._start_attack(Moves.id_of("fsmash"), 1)
				var last := 0
				for h: Moves.Hitbox in foe._now().hitboxes:
					last = maxi(last, h.last)
				foe.state_frame = last + 1
				assert_gt(Bot._lag(foe), 18)
			var swept := false
			for n in 30:
				sim.frame += 1
				swept = swept or Bot.think(sim, 0, FIGHT, 9) == InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
			assert_eq(swept, not lies, "side %d, lying %s" % [side, lies])


func test_he_gets_home() -> void:
	for level: int in [1, 5, 9]:
		var tries := 0
		var lost := []
		for stage: String in ["", "causeway"]:
			for side in 2:
				for out: int in [2, 15, 40, 70]:
					for down: int in [-50, -10, 30, 60]:
						for jumps in 2:
							var sim := _sim("knight", 7, 3, stage)
							var f: Fighter = sim.fighters[0]
							f.spawn(0, 0)
							f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
							f.y = sim.stage.floor_y + down * SUB
							f.jumps_left = jumps
							tries += 1
							var home := false
							for n in 300:
								sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, level), N]))
								if f.lives < 3 or f.ground >= 0 or f.state == S.LEDGE_HANG:
									home = f.lives == 3
									break
							if not home:
								lost.append([stage, side, out, down, jumps])
		gut.p("level %d: %d of %d lost: %s" % [level, lost.size(), tries, lost])
		assert_lte(lost.size() * 20, tries, "level %d" % level)


func test_he_never_throws_himself_off_and_uses_his_specials() -> void:
	var used := {}
	var falls := PackedStringArray()
	for m in 20:
		var foe: String = ["ronin", "knight", "medjay", "chief", "huscarl", "monk", "shinobi"][m % 7]
		var sim := _sim(foe, m + 1, 1, ["", "fjord", "causeway", "oldstones"][m % 4])
		var f: Fighter = sim.fighters[0]
		var hit := false
		var last := ""
		var was := ""
		for n in 5400:
			if sim.winner() != -1:
				break
			var before: int = f.hit_frame
			var hung: bool = f.ground >= 0 or f.state == S.LEDGE_HANG
			var press: int = Bot.think(sim, 0, FIGHT, 9)
			if n % 600 == 0:
				assert_eq(Bot.think(sim, 0, FIGHT, 9), press, "the same state, the same press")
			sim.step(PackedInt32Array([press, Bot.think(sim, 1, FIGHT, 9)]))
			hit = f.hit_frame != before or (hit and not hung)
			var now: String = f._moves.names[f.move] if f.state == S.SPECIAL else ""
			if now != was and now != "":
				last = now
				used[now] = used.get(now, 0) + 1
			was = now
		if f.lives == 0 and not hit:
			falls.append("match %d, %s" % [m, last])
	gut.p(str(used))
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for name: String in ["nspecial", "kick_off", "sspecial", "cut_2", "uspecial", "dspecial"]:
		assert_gt(used.get(name, 0), 0, name)
