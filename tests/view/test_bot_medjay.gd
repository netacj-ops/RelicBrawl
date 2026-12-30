extends GutTest
## The CPU (view/bot.gd) as the Medjay, on the real content/: his scarab brings him home, his kick never costs him a life, he
## gathers the sun only while nobody is near, and he uses all his specials. As tests/view/test_bot_shinobi.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "gladiator", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["medjay", foe]), stage)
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


func _id(f: Fighter, move: String) -> int:
	return f._moves.names.find(move)


## The CPU plays him until he is home (true) or has lost a life or 400 frames (false).
func _home(sim: Sim, level: int) -> bool:
	var f: Fighter = sim.fighters[0]
	var lives: int = f.lives
	for n in 400:
		sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, level), N]))
		if f.lives < lives:
			return false
		if f.ground >= 0 or f.state == S.LEDGE_HANG:
			return true
	return false


func test_the_scarab_brings_him_home() -> void:
	for level: int in [1, 5, 9]:
		var tries := 0
		var lost := []
		for stage: String in ["", "causeway"]:
			for side in 2:
				for out: int in [30, 60, 90]:
					for down: int in [-30, 20, 60]:
						for jumps in 2:
							var sim := _sim("gladiator", 7, 3, stage)
							var f: Fighter = sim.fighters[0]
							f.spawn(0, 0)
							f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
							f.y = sim.stage.floor_y + down * SUB
							f.jumps_left = jumps
							tries += 1
							if not _home(sim, level):
								lost.append([stage, side, out, down, jumps])
		assert_lte(lost.size() * 10, tries * 2, "level %d, of %d: %s" % [level, tries, lost])


## Wherever the CPU may throw the kick off the stage (Bot._kick_back), he is home again after it, his air jump spent or not.
func test_he_gets_back_from_every_kick_he_may_throw() -> void:
	var lost := []
	var tries := 0
	for side in 2:
		for out: int in [5, 20, 40]:
			for up: int in [10, 25, 40, 60]:
				for jumps in 2:
					var sim := _sim()
					var f: Fighter = sim.fighters[0]
					f.spawn(0, 0)
					f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
					f.y = sim.stage.floor_y - up * SUB
					f.jumps_left = jumps
					var kick: Moves.Move = Bot._kick(f)
					assert_not_null(kick, "he has his kick")
					if kick == null or not Bot._kick_back(f, sim.stage, kick):
						continue
					tries += 1
					f._start_special(kick.id)
					if not _home(sim, 9):
						lost.append([side, out, up, jumps])
	assert_gt(tries, 0, "from somewhere he may")
	assert_eq(lost, [], "of %d" % tries)


func test_he_kicks_down_at_one_off_the_stage_but_not_too_deep() -> void:
	var sim := _sim()
	_stand(sim, 200, 60)
	var f: Fighter = sim.fighters[0]
	var t: Fighter = sim.fighters[1]
	f.ground = -1
	f.state = S.AIR
	f.x = sim.stage.floor_right + 15 * SUB
	f.y = sim.stage.floor_y - 30 * SUB
	t.ground = -1
	t.state = S.AIR
	t.x = f.x
	t.y = f.y + 40 * SUB
	assert_ne(Bot._kick_out(f, t, sim.stage, true), -1, "at one under him")
	f.air_used |= 1 << 2
	assert_eq(Bot._kick_out(f, t, sim.stage, true), -1, "not with the scarab spent")
	f.air_used = 0
	f.x = sim.stage.floor_right + (Bot.KICK_OUT + 10) * SUB
	t.x = f.x
	assert_eq(Bot._kick_out(f, t, sim.stage, true), -1, "not so far out")


func test_he_gathers_the_sun_only_while_nobody_is_near() -> void:
	var began := 0
	for seed_value in range(1, 9):
		var sim := _sim("gladiator", seed_value)
		_stand(sim, 110, 240)
		var f: Fighter = sim.fighters[0]
		for n in 40:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), N]))
		if f.state != S.SPECIAL or f.move != _id(f, "nspecial"):
			continue
		began += 1
		assert_gt(f.sun_bar(), 0, "the bar fills")
		sim.fighters[1].x = f.x + 90 * SUB
		assert_eq(InputFrame.buttons(Bot.think(sim, 0, FIGHT)) & InputFrame.SPECIAL, 0, "he lets go, one is near")
		for n in 30:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), N]))
		assert_false(f.state == S.SPECIAL and f.move == _id(f, "nspecial"), "and is free again")
	assert_gt(began, 0, "he gathers with the other one far off")


func test_he_sets_the_full_bar_off_and_then_goes_in() -> void:
	var sim := _sim()
	_stand(sim, 180, 80)
	var f: Fighter = sim.fighters[0]
	f.sleeve_blow = Fighter.SUN_FULL
	assert_eq(f.sun_bar(), Fighter.SUN_FULL)
	var shields := 0
	var lit := 0
	var before: int = sim.fighters[1].percent
	for n in 420:
		sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), N]))
		lit += int(f.powered())
		shields += int(f.powered() and f.shielding())
	assert_gt(lit, 200, "the power came on")
	assert_eq(shields, 0, "no shield while nothing moves him")
	assert_gt(sim.fighters[1].percent + (3 - sim.fighters[1].lives) * 1000000, before, "he strikes")


func test_he_waits_for_the_rain_to_cool() -> void:
	var sim := _sim()
	_stand(sim, 200, 50)
	var f: Fighter = sim.fighters[0]
	var t: Fighter = sim.fighters[1]
	t.state = S.KNOCKDOWN
	assert_true(Bot._rains(f, t, sim.stage, 0), "on one lying before him")
	f._start_special(_id(f, "dspecial"))
	for n in 100:
		sim.step(PackedInt32Array([N, N]))
	assert_gt(f.cooling(), 0)
	t.state = S.KNOCKDOWN
	assert_false(Bot._rains(f, t, sim.stage, 0), "not before it is cool")
	assert_null(Bot._kick(f), "nor the kick, which shares it")


func test_he_never_throws_himself_off_and_uses_his_specials() -> void:
	var used := {}
	var falls := PackedStringArray()
	var wins := 0
	for m in 20:
		var foe: String = ["gladiator", "knight", "ronin", "chief", "huscarl", "monk", "shinobi"][m % 7]
		var sim := _sim(foe, m + 1, 1, ["", "fjord", "causeway", "oldstones"][m % 4])
		var f: Fighter = sim.fighters[0]
		var hit := false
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
				var who: String = f._moves.names[f.move]
				used[who] = used.get(who, 0) + 1
		wins += int(sim.winner() == 0)
		if f.lives == 0 and not hit:
			falls.append("match %d" % m)
	gut.p("won %d of 20; %s" % [wins, used])
	assert_eq(", ".join(falls), "", "KO'd with no hit")
	for who: String in ["nspecial", "sspecial", "uspecial", "dspecial", "dspecial_air"]:
		assert_gt(used.get(who, 0), 0, who)


func test_he_does_not_press_for_a_fist_that_rests() -> void:
	var pressed := [0, 0]  # with the fist ready, and resting
	for rests in 2:
		for frame in 400:
			var sim := _sim()
			_stand(sim, 200, 65)
			sim.frame = frame
			sim.fighters[0].resting = 30 * rests
			var input: int = Bot.think(sim, 0, FIGHT)
			pressed[rests] += int(InputFrame.held(input, InputFrame.SPECIAL) and absi(InputFrame.stick_x(input)) > 60)
	assert_gt(pressed[0], 0, "ready: he throws it now and then")
	assert_eq(pressed[1], 0)
