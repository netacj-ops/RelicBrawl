extends GutTest
## The CPU (view/bot.gd) as the Shaolin, on the real content/, as tests/view/test_bot_jarl.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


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
							var sim := _sim(["monk", "gladiator"], 7, 3, stage)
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


func test_he_never_throws_himself_off_and_uses_his_moves() -> void:
	var used := {}
	var falls := PackedStringArray()
	var wins := 0
	for m in 20:
		var foe: String = ["gladiator", "knight", "ronin", "chief", "huscarl"][m % 5]
		var sim := _sim(["monk", foe], m + 1, 1, ["", "fjord", "causeway"][m % 3])
		var f: Fighter = sim.fighters[0]
		var hit := false
		for n in 5400:
			if sim.winner() != -1:
				break
			var before: int = f.hit_frame
			var hung: bool = f.ground >= 0 or f.state == S.LEDGE_HANG
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), Bot.think(sim, 1, FIGHT, 9)]))
			hit = f.hit_frame != before or (hit and not hung)
			if f.state == S.SPECIAL and f.state_frame == 1:
				var who: String = f._moves.names[f.move]
				used[who] = used.get(who, 0) + 1
		wins += int(sim.winner() == 0)
		if f.lives == 0 and not hit:
			falls.append("match %d" % m)
	gut.p("won %d of 20; %s" % [wins, used])
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for who: String in ["nspecial", "sspecial", "uspecial", "dspecial", "slide_kick"]:
		assert_gt(used.get(who, 0), 0, who)
	assert_gt(used.get("ftilt2", 0) + used.get("dtilt2", 0) + used.get("utilt2", 0), 0, "a tilt's other end")
