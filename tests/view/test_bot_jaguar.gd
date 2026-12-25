extends GutTest
## The CPU (view/bot.gd) as the Jaguar, on the real content/: his monkey chain brings him home, nothing he does by himself takes
## him off the stage, and he uses all his specials. As tests/view/test_bot_medjay.gd.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(foe := "gladiator", seed_value := 1, lives := 3, stage := "") -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.from_file(), null, PackedStringArray(["jaguar", foe]), stage)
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


func test_the_chain_brings_him_home() -> void:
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


## His feet on the floor `x` px in from the edge and facing it, the other one far off: jabs, the bounds and the hop end on the floor.
func test_no_move_of_his_takes_him_over_the_edge() -> void:
	for move: String in ["jab3", "dash_attack", "fsmash", "nspecial", "sspecial"]:
		for way: int in [-1, 1]:
			var sim := _sim()
			_stand(sim, 200, 60)
			var f: Fighter = sim.fighters[0]
			f.x = sim.stage.floor_right - 6 * SUB
			f.facing = way
			sim.fighters[1].x = sim.stage.floor_left + 20 * SUB
			if move.ends_with("special"):
				f._start_special(_id(f, move))
			else:
				f._enter(S.ATTACK)
				f.move = _id(f, move)
			for n in 150:
				sim.step(PackedInt32Array([N, N]))
				if f.state != S.SPECIAL and f.state != S.ATTACK:
					break
			assert_true(f.ground >= 0, "%s, facing %d" % [move, way])


func test_the_bounds_catch_one_in_front_of_him_through_a_shield_too() -> void:
	for up in 2:
		var sim := _sim()
		_stand(sim, 170, 80)
		var f: Fighter = sim.fighters[0]
		f._start_special(_id(f, "nspecial"))
		var caught := false
		for n in 110:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), InputFrame.pack(InputFrame.SHIELD if up == 1 else 0, 0, 0)]))
			caught = caught or sim.fighters[1].state == S.HELD
		assert_true(caught, "shield %d" % up)


func test_he_holds_the_crouch_while_nobody_is_there_to_catch() -> void:
	var sim := _sim()
	_stand(sim, 110, 220)
	var f: Fighter = sim.fighters[0]
	f._start_special(_id(f, "nspecial"))
	for n in 25:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 0), N]))
	assert_ne(InputFrame.buttons(Bot.think(sim, 0, FIGHT)) & InputFrame.SPECIAL, 0, "too far off: he waits")
	sim.fighters[1].x = f.x + 90 * SUB
	assert_eq(InputFrame.buttons(Bot.think(sim, 0, FIGHT)) & InputFrame.SPECIAL, 0, "in reach: he goes")


func test_the_chain_is_not_thrown_from_the_edge_of_the_floor() -> void:
	var sim := _sim()
	_stand(sim, 200, 40)
	var f: Fighter = sim.fighters[0]
	var t: Fighter = sim.fighters[1]
	t.ground = -1
	t.state = S.AIR
	var at: PackedInt32Array = Bot._special(f, 2).seize_box
	var gap: int = (at[0] + at[2]) / 2 * SUB
	t.x = f.x + gap
	t.y = f.y + (at[1] + at[3]) / 2 * SUB + Fighter.HEIGHT / 2
	assert_true(Bot._chain_meets(f, t, sim.stage), "over the middle of the stage")
	f.x = sim.stage.floor_right - 20 * SUB
	t.x = f.x - gap
	assert_false(Bot._chain_meets(f, t, sim.stage), "not here: after it he is helpless")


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
	for who: String in ["nspecial", "sspecial", "uspecial", "dspecial"]:
		assert_gt(used.get(who, 0) + used.get(who + "_air", 0), 0, who)  # on the floor or in the air
