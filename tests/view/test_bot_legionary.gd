extends GutTest
## The CPU (view/bot.gd) as the Legionary, on the real content/: he gets home, gathers his javelin, stops a thrown axe, uses his specials and
## never throws himself off. As tests/view/test_bot_ronin.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "knight", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["legionary", foe]), stage)
	sim.start_left = 0
	return sim


func test_the_rules_are_his_alone() -> void:
	for who in Array(Sim.fighter_list()).filter(func(id: String) -> bool: return id != "legionary"):
		assert_false(Bot._walled(Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray([who, who])).fighters[0]), who)
	var f: Fighter = _sim().fighters[0]
	assert_true(Bot._walled(f))
	assert_false(Bot._stabs_back(f) or Bot._aims(f) or Bot._chains(f) or Bot._suns(f) or Bot._crewed(f) or Bot._slides(f), "and nobody else's are his")


## The javelin gathered in full at one who stands far off, and his comrades' shields up before a thrown axe.
func test_he_gathers_his_javelin_and_stops_an_axe() -> void:
	var full := 0
	var stopped := 0
	for m in 12:
		for far: bool in [true, false]:
			var sim := _sim("chief", m + 1)
			var f: Fighter = sim.fighters[0]
			f.x = 160 * SUB
			f.facing = 1
			sim.fighters[1].x = (330 if far else 290) * SUB
			sim.fighters[1].facing = -1
			if far:
				f._start_special(Moves.NAMES.size())
			var seen := PackedStringArray()
			for n in 110:
				sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), InputFrame.pack(InputFrame.SPECIAL, 0, 0) if n == 2 and not far else N]))
				if far and f.shot != 0 and f._moves.names[f.shot] == "pilum_on":
					full += 1
					break
				var now: String = "%s %s" % [S.keys()[f.state], f._moves.names[f.move] if f.state == S.SPECIAL else ""]
				if seen.is_empty() or not seen[-1].ends_with(now):
					seen.append("%d %s" % [n, now])
				for e: Dictionary in sim.events:
					if e.type in ["hit", "wall", "shot"]:
						seen.append("[%d %s by %s]" % [n, e.type, e.get("attacker", e.get("player", ""))])
				stopped += int(not far and sim.events.any(func(e: Dictionary) -> bool: return e.type == "wall"))
			if not far:
				gut.p(", ".join(seen))
	gut.p("full javelins that struck: %d of 12, axes stopped: %d of 12" % [full, stopped])
	assert_gt(full, 6)
	assert_gt(stopped, 0)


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
	var thrown := 0
	var trodden := 0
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
			thrown += int(sim.events.any(func(e: Dictionary) -> bool: return e.type == "caltrops"))
			trodden += int(sim.events.any(func(e: Dictionary) -> bool: return e.type == "caltrops_hit"))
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
	gut.p("caltrops thrown: %d, trodden on: %d" % [thrown, trodden])
	assert_gt(trodden, 0)
	for name: String in ["nspecial", "uspecial", "uspecial_air", "dspecial"]:
		assert_gt(used.get(name, 0), 0, name)
