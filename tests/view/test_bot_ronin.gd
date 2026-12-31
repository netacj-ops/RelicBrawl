extends GutTest
## The CPU (view/bot.gd) as the Ronin, on the real content/: his dashes bring him home, he plunges only over the floor, lets the
## draw cut go in time, and uses all his specials. As tests/view/test_bot_medjay.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "gladiator", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["ronin", foe]), stage)
	sim.start_left = 0
	return sim


## Both on their feet, him at `x` and the other one `gap` px to his right.
func _stand(sim: Sim, x: int, gap: int) -> void:
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(x + gap * i, sim.stage.floor_y / SUB)
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.state == S.SPECIAL else ""


## The Shinobi's up special goes any way too.
func test_the_rules_are_his_alone() -> void:
	for who in Sim.fighter_list():
		var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray([who, who]))
		assert_eq(Bot._aims(sim.fighters[0]), who == "ronin", who)


func test_his_dashes_bring_him_home() -> void:
	for level: int in [1, 5, 9]:
		var tries := 0
		var lost := []
		for stage: String in ["", "causeway"]:
			for side in 2:
				for out: int in [-15, 2, 15, 40, 70, 100]:  # the first is in under the deck
					for down: int in [-50, -10, 30, 60]:
						for jumps in 2:
							for from: int in [0, 48]:  # other dice
								if out < 0 and down < 0:
									continue
								var sim := _sim("gladiator", 7, 3, stage)
								var f: Fighter = sim.fighters[0]
								sim.frame = from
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
									lost.append([stage, side, out, down, jumps, from])
		gut.p("level %d: %d of %d lost" % [level, lost.size(), tries])
		assert_lte(lost.size() * 20, tries, "level %d, of %d: %s" % [level, tries, lost])


func test_he_plunges_only_over_the_floor() -> void:
	var dives := [0, 0]
	for off in 2:
		for frame in 800:
			var sim := _sim()
			_stand(sim, 240, 0)
			sim.frame = frame
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.ground = -1
				f.state = S.AIR
				f.x = sim.stage.floor_right + 20 * SUB if off == 1 else 240 * SUB
				f.y = sim.stage.floor_y - (110 - 60 * i) * SUB
			var input: int = Bot.think(sim, 0, FIGHT)
			dives[off] += int(InputFrame.held(input, InputFrame.SPECIAL) and InputFrame.stick_y(input) > 100)
	assert_gt(dives[0], 0, "at one under him")
	assert_eq(dives[1], 0, "never into the void")


## The quay's floor runs on past its left line.
func test_his_many_cuts_never_end_past_a_line() -> void:
	var sim := _sim("gladiator", 1, 3, "quay")
	var way := func(x: int) -> Vector2i:
		_stand(sim, x, -80)
		sim.fighters[1].y -= 40 * SUB
		sim.fighters[1].ground = -1
		sim.fighters[1].state = S.HITSTUN
		return Bot._cuts_way(sim.fighters[0], sim.fighters[1], sim.stage, 0)
	assert_gt(sim.stage.blast_left, sim.stage.floor_left)
	assert_eq(way.call(-110), Vector2i.ZERO, "it would end past the line")
	assert_eq(way.call(200), Vector2i(-80, -40), "the same one farther in")


func test_he_lets_the_draw_cut_go_before_he_is_reached() -> void:
	var far := _sim()
	_stand(far, 130, 180)
	var near := _sim()
	_stand(near, 130, 180)
	for sim: Sim in [far, near]:
		sim.fighters[0]._start_special(Moves.NAMES.size())
		for n in 20:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 0), N]))
	assert_true(InputFrame.held(Bot.think(far, 0, FIGHT), InputFrame.SPECIAL), "nobody near: he gathers")
	near.fighters[1].x = near.fighters[0].x + 70 * SUB
	near.fighters[1].vx = -4 * SUB
	assert_false(InputFrame.held(Bot.think(near, 0, FIGHT), InputFrame.SPECIAL), "one comes running")
	far.fighters[1].x = far.fighters[0].x + 105 * SUB
	assert_true(InputFrame.held(Bot.think(far, 0, FIGHT), InputFrame.SPECIAL), "too early for the beam")
	for n in 25:
		far.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 0), N]))
	assert_false(InputFrame.held(Bot.think(far, 0, FIGHT), InputFrame.SPECIAL), "the beam reaches him")
	var hurt := 0
	for n in 40:
		far.step(PackedInt32Array([N, N]))
	hurt = far.fighters[1].percent
	assert_gt(hurt, 0, "and it struck")


## Which full charges the CPU comes to by its own presses, over 24 rolls of its dice.
func _charge(gap: int, set_up: Callable) -> Dictionary:
	var done := {}
	for from in 24:
		var sim := _sim()
		sim.frame = from * 16
		_stand(sim, 150, gap)
		set_up.call(sim)
		for n in 110:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), N]))
			if _doing(sim.fighters[0]).ends_with("_full"):
				done[_doing(sim.fighters[0])] = true
				break
	return done


func test_he_holds_a_charge_to_its_end_when_there_is_time() -> void:
	var broken := func(sim: Sim) -> void:
		sim.fighters[1].state = S.DIZZY
		sim.fighters[1].stun = 4000
	assert_true(_charge(100, broken).has("sspecial_full"), "a broken shield, floor enough ahead")
	assert_eq(_charge(30, broken), {}, "never close by")
	var coming := func(sim: Sim) -> void:
		var t: Fighter = sim.fighters[1]
		sim.fighters[0].x = sim.stage.floor_right - 110 * SUB
		t.x = sim.stage.floor_right + 70 * SUB
		t.y = sim.stage.floor_y - 200 * SUB
		t.ground = -1
		t.state = S.AIR
	assert_true(_charge(100, coming).has("nspecial_full"), "one on his way back")


func test_he_never_throws_himself_off_and_uses_his_specials() -> void:
	var used := {}
	var falls := PackedStringArray()
	var wins := 0
	for m in 20:
		var foe: String = ["gladiator", "knight", "medjay", "chief", "huscarl", "monk", "shinobi"][m % 7]
		var sim := _sim(foe, m + 1, 1, ["", "fjord", "causeway", "oldstones"][m % 4])
		var f: Fighter = sim.fighters[0]
		var hit := false
		var last := ""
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
			if f.state == S.SPECIAL and f.state_frame == 1:
				last = _doing(f)
				used[last] = used.get(last, 0) + 1
		wins += int(sim.winner() == 0)
		if f.lives == 0 and not hit:
			falls.append("match %d, %s" % [m, last])
	gut.p("won %d of 20; %s" % [wins, used])
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for who: String in ["nspecial", "sspecial", "uspecial", "uspecial_chain", "dspecial", "dspecial_air", "dspecial_bounce"]:
		assert_gt(used.get(who, 0), 0, who)
	assert_gt(used.get("nspecial_full", 0) + used.get("sspecial_full", 0), 0, "a charge held to its end")
