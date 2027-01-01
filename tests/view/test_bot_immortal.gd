extends GutTest
## The CPU (view/bot.gd) as the Immortal, on the real content/: he gets home, uses all his specials, calls his falcon down, keeps off the open wharf and
## never throws himself off. As tests/view/test_bot_ronin.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "knight", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["immortal", foe]), stage)
	sim.start_left = 0
	return sim


func test_the_rules_are_his_alone() -> void:
	for who in Array(Sim.fighter_list()).filter(func(id: String) -> bool: return id != "immortal"):
		assert_false(Bot._falcons(Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray([who, who])).fighters[0]), who)
	var f: Fighter = _sim().fighters[0]
	assert_true(Bot._falcons(f))
	assert_false(Bot._stabs_back(f) or Bot._aims(f) or Bot._chains(f) or Bot._suns(f) or Bot._crewed(f), "and nobody else's are his")


## One who cannot get away is struck by her; and on the wharf that runs on into the picture's edge he never rides out.
func test_he_calls_her_down_on_one_who_lies_and_halts_on_the_open_wharf() -> void:
	var struck := 0
	for m in 12:
		var sim := _sim("knight", m + 1)
		var f: Fighter = sim.fighters[0]
		f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2
		f.facing = 1
		sim.fighters[1].x = f.x + 100 * SUB
		f._start_special(Moves.NAMES.size())
		for n in 40:
			sim.step(PackedInt32Array([N, N]))
		for n in 90:
			if sim.fighters[1].state != S.DIZZY and sim.fighters[1].percent == 0:
				sim.fighters[1]._enter(S.DIZZY)
				sim.fighters[1].stun = 200
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
			struck += int(sim.events.any(func(e: Dictionary) -> bool: return e.type == "hit" and f._moves.names[e.move] == "falcon_stoop"))
	gut.p("struck %d of 12" % struck)
	assert_gt(struck, 5)
	for m in 8:
		var sim := _sim("knight", m + 1, 1, "quay")
		var f: Fighter = sim.fighters[0]
		f.spawn(0, 0)
		f.x = sim.stage.blast_left + (90 + 20 * m) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = -1
		sim.fighters[1].x = sim.stage.floor_right - 20 * SUB
		f._start_special(Moves.NAMES.size() + 1)
		for n in 90:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
		assert_eq(f.lives, 1, "from %d px" % (90 + 20 * m))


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
	for name: String in ["nspecial", "falcon_call", "sspecial", "lance", "uspecial", "moon_cut", "dspecial", "dspecial_air"]:
		assert_gt(used.get(name, 0), 0, name)
