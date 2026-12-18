extends GutTest
## The CPU (view/bot.gd, MVP §9 and §10 Track D) and the merged devices (view/input_reader.gd, MVP §2.1).
## Tuning.new() and the fixture moveset, so the owner's tweaks cannot break these.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const OFF := Bot.Mode.OFF
const STAND := Bot.Mode.STAND
const FIGHT := Bot.Mode.FIGHT


func _sim(lives := 3) -> Sim:
	return Sim.new(2, 1, lives, Tuning.new(), Fixture.moves())


## One step, each fighter driven by the CPU in its mode (OFF = a fighter who stands still).
func _step(sim: Sim, mode0: int, mode1: int) -> void:
	sim.step(PackedInt32Array([Bot.think(sim, 0, mode0), Bot.think(sim, 1, mode1)]))


## Both fighters land and stand: fighter 1 at x 150, fighter 2 at x 330.
func _settled() -> Sim:
	var sim := _sim()
	for n in 30:
		_step(sim, OFF, OFF)
	return sim


func test_the_same_state_gives_the_same_input() -> void:
	var a := _sim()
	for n in 300:
		_step(a, FIGHT, FIGHT)
	var b := _sim()
	b.load_state(a.save_state())
	var differ := 0
	var changed := 0
	for n in 120:
		for i in 2:
			var before := a.checksum()
			if Bot.think(a, i, FIGHT) != Bot.think(b, i, FIGHT):
				differ += 1
			if a.checksum() != before:
				changed += 1
		_step(a, FIGHT, FIGHT)
		_step(b, FIGHT, FIGHT)
	assert_eq(differ, 0, "the same state gives the same input")
	assert_eq(changed, 0, "think() changes nothing in the sim")


func test_stand_mode_does_nothing_on_stage() -> void:
	var sim := _settled()
	var moved := 0
	for n in 600:
		_step(sim, OFF, STAND)
		if sim.fighters[1].state != S.IDLE:
			moved += 1
	assert_eq(moved, 0, "frames fighter 2 was not in IDLE")


func test_fight_mode_hits_a_standing_dummy() -> void:
	var sim := _sim()
	for n in 900:
		_step(sim, OFF, FIGHT)
		if sim.fighters[0].percent > 0:
			break
	assert_gt(sim.fighters[0].percent, 0, "the dummy's % after up to 900 frames")


func test_the_bot_does_not_walk_off_the_stage() -> void:
	var sim := _sim()
	for n in 3600:
		_step(sim, OFF, FIGHT)
	assert_eq(sim.fighters[1].lives, 3, "the CPU lost no Life")


## MVP §9 rule 14, directly (the Fable audit's M3): on the ground within 16 px of an edge, with the target off the
## stage past it, the CPU waits: a neutral input. Each edge, standing, walking and running toward it.
func test_rule_14_waits_at_the_edge_while_the_target_is_off_stage() -> void:
	for side in [1, -1]:
		for state: int in [S.IDLE, S.WALK, S.RUN]:
			var sim := _sim()
			var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
			_on_floor(sim.fighters[1], edge - side * 10, side).state = state
			sim.fighters[0].spawn(edge + side * 80, 100)
			assert_eq(Bot.think(sim, 1, FIGHT), N, "side %d, state %d" % [side, state])


## Rule 14 with the movement (the audit's M3): 10 px from the edge, moving toward it at a walk or a run, at several
## walk and run speeds, with the target 160 px away off the stage (rule 17 would run at him), the CPU stops at the
## edge and stays on the stage. Not tied to today's tuning.
func test_rule_14_keeps_the_cpu_on_the_stage_at_any_speed() -> void:
	# [state, walk_speed, run_speed]
	for c: Array in [[S.WALK, 256, 943], [S.WALK, 618, 943], [S.WALK, 1000, 943], [S.RUN, 618, 943], [S.RUN, 618, 1500]]:
		for side in [1, -1]:
			var tuning := Tuning.new()
			tuning.walk_speed = c[1]
			tuning.run_speed = c[2]
			var sim := Sim.new(2, 1, 3, tuning, Fixture.moves())
			var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
			var me := _on_floor(sim.fighters[1], edge - side * 10, side)
			me.state = c[0]
			me.vx = side * (c[1] if c[0] == S.WALK else c[2])
			sim.fighters[0].spawn(edge + side * 150, 100)
			var at := "%s at %d, side %d" % ["walk" if c[0] == S.WALK else "run", absi(me.vx), side]
			var off := 0
			for n in 60:
				_step(sim, OFF, FIGHT)
				off += 1 if me.ground < 0 else 0
			assert_eq([off, me.lives], [0, 3], at)


## MVP §9 rule 16, directly (the audit's M3): a short-hop fair from 40 to 80 px only with 64 px or more to the edge
## on the target's side; nearer the edge it walks (rule 17). On a frame whose dice is 75 or more, and a press.
func test_rule_16_jumps_in_only_with_room_to_land() -> void:
	var sim := _sim()
	var k := 0
	while Bot._dice(k, 1, Bot._salt(sim)) < 75 or k % 2 != 0:
		k += 1
	sim.frame = k
	for side in [1, -1]:
		var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
		_on_floor(sim.fighters[1], edge - side * 100, side)
		_on_floor(sim.fighters[0], edge - side * 40, -side)
		assert_eq(Bot.think(sim, 1, FIGHT), InputFrame.pack(InputFrame.JUMP | InputFrame.ATTACK, 127 * side, 0),
			"100 px of room, side %d" % side)
		_on_floor(sim.fighters[1], edge - side * 60, side)
		_on_floor(sim.fighters[0], edge - side * 20, -side)
		assert_eq(Bot.think(sim, 1, FIGHT), InputFrame.pack(0, 80 * side, 0), "60 px: it walks, side %d" % side)


## Fighter f standing on the main platform at px, facing `facing` ("set directly", MVP §10).
func _on_floor(f: Fighter, px: int, facing: int) -> Fighter:
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


func test_the_bot_comes_back_from_off_stage() -> void:
	# Off the left edge; 5 px inside the side blast zone at ledge height; 100 px out and 40 px under the ledge.
	for start: Vector2i in [Vector2i(60, 150), Vector2i(-55, 200), Vector2i(-10, 240)]:
		var sim := _sim()
		var f: Fighter = sim.fighters[1]
		f.spawn(start.x, start.y)
		var frames := -1
		for n in 240:
			_step(sim, OFF, FIGHT)
			if f.lives == 3 and (f.ground >= 0 or f.state == S.LEDGE_HANG):
				frames = n + 1
				break
		assert_between(frames, 1, 240, "back on the stage or the ledge from %s px" % start)


## The causeway (MVP §1.3): a walk-off with no ledge, where a walk is no longer stopped at an end. Against a standing
## dummy for a minute it loses no Life; 10 px from either end, walking or running toward a target off the stage, it
## stops on the floor (rule 14), at the same walk and run speeds as test_rule_14_keeps_the_cpu_on_the_stage_at_any_speed.
func test_on_the_causeway_the_bot_stays_on_the_floor() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves(), PackedStringArray(), "causeway")
	for n in 3600:
		_step(sim, OFF, FIGHT)
	assert_eq(sim.fighters[1].lives, 3, "the CPU lost no Life")
	for c: Array in [[S.WALK, 256, 943], [S.WALK, 618, 943], [S.WALK, 1000, 943], [S.RUN, 618, 943], [S.RUN, 618, 1500]]:
		for side in [1, -1]:
			var tuning := Tuning.new()
			tuning.walk_speed = c[1]
			tuning.run_speed = c[2]
			sim = Sim.new(2, 1, 3, tuning, Fixture.moves(), PackedStringArray(), "causeway")
			var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
			var me := _on_floor(sim.fighters[1], edge - side * 10, side)
			me.state = c[0]
			me.vx = side * (c[1] if c[0] == S.WALK else c[2])
			sim.fighters[0].spawn(edge + side * 150, 100)
			var off := 0
			for n in 60:
				_step(sim, OFF, FIGHT)
				off += 1 if me.ground < 0 else 0
			assert_eq([off, me.lives], [0, 3], "%s at %d, side %d" % ["walk" if c[0] == S.WALK else "run", absi(me.vx), side])


## Knocked off either end of the causeway it comes back onto the floor's top, never hanging (there is no ledge): from
## above the floor beside an end, from 120 px out at the floor's height (with no ledge to catch it, its air jump and
## drift reach about 135 px there, MVP §1.3), and from 100 px out and 40 px under the floor's top.
func test_on_the_causeway_the_bot_comes_back_onto_the_floor() -> void:
	for side in [1, -1]:
		for out: Vector2i in [Vector2i(30, 150), Vector2i(120, 200), Vector2i(100, 240)]:
			var sim := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves(), PackedStringArray(), "causeway")
			var f: Fighter = sim.fighters[1]
			f.spawn(240 + side * (240 + out.x), out.y)
			var frames := -1
			var hung := 0
			for n in 240:
				_step(sim, OFF, FIGHT)
				hung += 1 if f.state == S.LEDGE_HANG else 0
				if f.lives == 3 and f.ground == 0:
					frames = n + 1
					break
			assert_between(frames, 1, 240, "back on the floor from %d px out, at %d, side %d" % [out.x, out.y, side])
			assert_eq(hung, 0)


func test_a_bot_match_ends_with_a_winner() -> void:
	var sim := _sim(1)
	for n in 3 * 60 * 60:
		if sim.winner() != -1:
			break
		_step(sim, FIGHT, FIGHT)
	assert_ne(sim.winner(), -1, "a winner (or a draw) within 3 minutes")


func test_the_bot_is_neutral_while_frozen_stunned_or_dizzy() -> void:
	for what in ["hitlag", "hitstun", "tumble", "dizzy"]:
		var sim := _settled()
		var me: Fighter = sim.fighters[1]
		me.x = sim.fighters[0].x + 20 * SUB  # next to the standing target, facing it
		me.facing = -1
		var acts := 0
		for frame in 64:  # four dice windows
			sim.frame = frame
			if Bot.think(sim, 1, FIGHT) != N:
				acts += 1
		assert_gt(acts, 0, "free, it does something next to a target")
		match what:
			"hitlag":
				me.hitlag = 5
			"hitstun":
				me.state = S.HITSTUN
				me.stun = 10
			"tumble":
				me.state = S.TUMBLE
				me.stun = 10
			"dizzy":
				me.state = S.DIZZY
				me.stun = 1000
		var inputs := 0
		for frame in 64:
			sim.frame = frame
			if Bot.think(sim, 1, FIGHT) != N:
				inputs += 1
		assert_eq(inputs, 0, "neutral in " + what)


func test_the_bot_smashes_with_the_right_stick() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	target.x = me.x + 20 * SUB
	target.y = me.y
	target.state = S.DIZZY
	target.stun = 1000
	sim.frame = 100
	var input := Bot.think(sim, 1, FIGHT)
	assert_true(InputFrame.held(input, InputFrame.SMASH), "Smash")
	assert_eq(InputFrame.c_dir(input), InputFrame.C_RIGHT, "the right stick toward the target")
	assert_eq(Vector2i(InputFrame.stick_x(input), InputFrame.stick_y(input)), Vector2i.ZERO, "the left stick neutral")


func test_the_larger_left_stick_wins_and_the_buttons_add_up() -> void:
	var keys := InputFrame.pack(InputFrame.ATTACK | InputFrame.SMASH, 127, 0, InputFrame.C_UP)
	var pad := InputFrame.pack(InputFrame.JUMP, 40, 0, InputFrame.C_NONE, true)
	var m := InputReader.merge(keys, pad)
	assert_eq(InputFrame.stick_x(m), 127, "the keyboard pushed further")
	assert_false(InputFrame.held(m, InputFrame.TAP_JUMP), "stick jump comes with the winning stick")
	assert_eq(InputFrame.buttons(m), InputFrame.ATTACK | InputFrame.SMASH | InputFrame.JUMP)
	assert_eq(InputFrame.c_dir(m), InputFrame.C_UP, "the Smash key while the pad's right stick is free")
	var tie := InputReader.merge(InputFrame.NEUTRAL, InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true))
	assert_true(InputFrame.held(tie, InputFrame.TAP_JUMP), "a tie goes to the gamepad")
	var both := InputReader.merge(keys, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN))
	assert_eq(InputFrame.c_dir(both), InputFrame.C_DOWN, "the pad's right stick first")


## §9 rules 13 and 16: an aerial carries the CPU about 60 px, so it starts none toward an edge nearer than 64 px.
func test_the_bot_starts_no_aerial_toward_a_near_edge() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	sim.frame = 100
	for at: int in [240, 102]:  # centre stage, then 12 px from the left edge
		me.spawn(at, 180)
		target.x = (at - 10) * SUB
		var input := Bot.think(sim, 1, FIGHT)
		assert_eq(InputFrame.held(input, InputFrame.ATTACK), at == 240, "an aerial toward the target from x %d px" % at)


## Rule 8a (MVP §9): lying, it waits a moment after the bound, then takes one of the getup options: the getup attack
## only with its target near; a roll away from a near target or toward the centre from a far one, the other way when
## under GETUP_ROOM px of stage is on that side; never the forced getup at the end of the down timer.
func test_a_lying_cpu_gets_up_with_an_option() -> void:
	var used := {}
	var rolls := {}
	for start in 8:
		for where: String in ["near", "far", "edge"]:
			var near: bool = where != "far"
			var sim := _settled()
			var me: Fighter = sim.fighters[1]
			var t: Fighter = sim.fighters[0]
			if where == "edge":
				t.x = sim.stage.floor_right - 60 * SUB  # it lies 30 px from the right edge, its target 30 px to its left
			me.x = t.x + (30 if near else 150) * SUB
			me.facing = -1
			me.state = S.KNOCKDOWN
			me.state_frame = 0
			me.stun = sim.tuning.down_frames
			me.locks = 0
			sim.frame = start * 16
			var took := -1
			for n in 60:
				_step(sim, OFF, FIGHT)
				if me.state != S.KNOCKDOWN:
					took = n + 1
					break
			var how: String = "attack" if me.state == S.ATTACK else ("roll" if me.state in [S.GETUP_ROLL_F, S.GETUP_ROLL_B]
					else ("getup" if me.state == S.GETUP else "none"))
			var at := "dice window %d, %s" % [start, where]
			assert_between(took, Fighter.DOWN_BOUND + 1, Fighter.DOWN_BOUND + 18, at + ": up soon after the bound")
			assert_ne(how, "none", at)
			if how == "attack":
				assert_true(near, at + ": the getup attack only with the target near")
				assert_eq(Moves.NAMES[me.move], "getup_attack", at)
			if how == "roll":
				var dir: int = me.facing * (1 if me.state == S.GETUP_ROLL_F else -1)
				assert_eq(dir, {"near": 1, "far": -1, "edge": -1}[where],
						at + ": away from a near target, home from afar, and not off a short side")
				rolls[where] = true
			used[how] = true
	assert_eq(used.size(), 3, "it uses all three kinds of option: %s" % [used.keys()])
	assert_eq(rolls.size(), 3, "it rolled near, far and by the edge: %s" % [rolls.keys()])
	var sim := _settled()
	sim.fighters[1].state = S.DOWN_DAMAGE
	sim.fighters[1].state_frame = 3
	assert_eq(Bot.think(sim, 1, FIGHT), N, "locked (DOWN_DAMAGE), it presses nothing")


## An odd frame from which fighter `me`'s dice stays under 35 (rule 10's band) for `frames` frames. Odd, so the CPU
## presses nothing itself on the frame the attack starts.
func _shield_frame(sim: Sim, me: int, frames: int) -> int:
	var k := 1
	while true:
		var ok := true
		for j in range(k, k + frames):
			ok = ok and Bot._dice(j, me, Bot._salt(sim)) < 35
		if ok:
			return k
		k += 2
	return -1


## MVP §9 rule 10 and the mode table ("shields about a third of the attacks it sees"), the full audit's BOT-1: on a
## dice under 35 the CPU raises its shield against an attack started in range and keeps it up until the attack has
## come, so it blocks it. Before, it let go the next frame and was hit in the shield's 11 open frames.
func test_rule_10_blocks_the_attack_it_shields() -> void:
	# [move, the attacker's one-frame input, px between them]. 40 px is outside rule 12, so the CPU walks in.
	for c: Array in [["jab1", InputFrame.pack(InputFrame.ATTACK, 0, 0), 24], ["ftilt", InputFrame.pack(InputFrame.ATTACK, 60, 0), 24],
			["dtilt", InputFrame.pack(InputFrame.ATTACK, 0, 80), 24],
			["fsmash", InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), 40]]:
		var sim := _settled()
		var me: Fighter = sim.fighters[1]
		me.x = sim.fighters[0].x + c[2] * SUB
		me.facing = -1
		sim.frame = _shield_frame(sim, 1, 48)
		var raised := false
		var blocked := 0
		for n in 36:
			sim.step(PackedInt32Array([c[1] if n == 0 else N, Bot.think(sim, 1, FIGHT)]))
			raised = raised or me.state == S.SHIELD
			for e in sim.events:
				if (e.type == "shield_hit" or e.type == "parry") and e.target == 1:  # a parry blocks it too
					blocked += 1
		assert_true(raised, c[0] + ": the CPU raised its shield")
		assert_gt(blocked, 0, c[0] + ": the shield blocked it")
		assert_eq(me.percent, 0, c[0] + ": the CPU took no damage")


## Rule 10, directly: already in SHIELD, with the target's attack still out in range and not yet on the shield, the
## CPU keeps holding Shield, on an odd and an even frame. Once the move has touched the shield it lets go.
func test_rule_10_keeps_the_shield_up_while_the_attack_is_out() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 24 * SUB
	me.facing = -1
	me.state = S.SHIELD
	me.state_frame = 1
	target.state = S.ATTACK
	target.move = Moves.NAMES.find("ftilt")
	target.state_frame = 2
	var k := _shield_frame(sim, 1, 16)
	for frame: int in [k, k + 1]:
		sim.frame = frame
		target.hit_mask = 0
		assert_true(InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.SHIELD), "Shield held on frame %d" % frame)
		target.hit_mask = 2  # his move has touched fighter 2 (the shield)
		assert_false(InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.SHIELD), "let go once it has come, frame %d" % frame)


## MVP §9 rule 13a (the full audit's BOT-2): "never chases off stage" holds in the air too. In the air over the stage,
## under 64 px from an edge, with the target off the stage past that edge, the stick goes toward centre stage and no
## button is pressed, on every frame of the 8-frame cycle, whether rule 17 would walk or run at him.
func test_in_the_air_the_bot_does_not_follow_a_target_off_the_stage() -> void:
	for side in [1, -1]:
		var sim := _sim()
		var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
		sim.fighters[1].spawn(edge - side * 20, 170)
		for out: int in [10, 70, 140]:
			sim.fighters[0].spawn(edge + side * out, 180)
			var wrong := 0
			for k in 8:
				sim.frame = k
				var input := Bot.think(sim, 1, FIGHT)
				if signi(InputFrame.stick_x(input)) != -side or InputFrame.buttons(input) != 0:
					wrong += 1
			assert_eq(wrong, 0, "frames of 8 not steering home: side %d, target %d px past the edge" % [side, out])


## Rule 13a with the movement: in the air 12 px inside an edge, a full hop up, with its target far off the stage past
## that edge and coming back (STAND), the CPU stays over the stage (before, it drifted out and spent its double jump).
func test_in_the_air_the_bot_stays_over_the_stage_while_its_target_is_off_it() -> void:
	for side in [1, -1]:
		var sim := _sim()
		var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
		var me: Fighter = sim.fighters[1]
		me.spawn(edge - side * 12, 130)
		sim.fighters[0].spawn(edge + side * 140, 100)
		var off := 0
		for n in 150:
			_step(sim, STAND, FIGHT)
			off += 1 if me.x < sim.stage.floor_left or me.x > sim.stage.floor_right else 0
		assert_eq([off, me.lives], [0, 3], "frames outside the stage's width and Lives, side %d" % side)


## MVP §9 rule 13 (the full audit's BOT-2): the 64 px of room also count on the side the CPU is moving to. Drifting
## out toward an edge 7 px away, with the target 4 px behind it on the stage, it starts no aerial (the aerial locks
## out its jump until it ends, under the stage). Drifting back in from the same spot, it may.
func test_the_bot_starts_no_aerial_while_drifting_out_over_a_near_edge() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	sim.frame = 100
	for side in [1, -1]:
		var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
		_on_floor(sim.fighters[0], edge - side * 11, side)
		for out in [true, false]:
			me.spawn(edge - side * 7, 175)
			me.vx = side * 400 if out else -side * 400
			var input := Bot.think(sim, 1, FIGHT)
			assert_eq(InputFrame.held(input, InputFrame.ATTACK), not out,
				"an aerial, side %d, drifting %s" % [side, "out" if out else "in"])


## The full audit's BOT-4: nothing can hurt a fighter on the respawn platform or in the invincible frames after it,
## so the CPU starts no attack and no jump at him; it waits. Vulnerable again, he is attacked.
func test_the_bot_starts_nothing_at_a_fighter_nothing_can_hurt() -> void:
	var sim := _settled()
	var target: Fighter = sim.fighters[0]
	_on_floor(sim.fighters[1], target.x / SUB + 24, -1)
	var starts := InputFrame.ATTACK | InputFrame.SMASH | InputFrame.SPECIAL | InputFrame.JUMP
	for safe: bool in [true, false]:
		target.invincibility = 100 if safe else 0
		var pressed := 0
		for k in 64:
			sim.frame = k
			pressed += int(InputFrame.buttons(Bot.think(sim, 1, FIGHT)) & starts != 0)
		if safe:
			assert_eq(pressed, 0, "frames of 64 with a button pressed at an invincible fighter")
		else:
			assert_gt(pressed, 0, "he can be hit again: it attacks")


## BOT-4, with 3 fighters: a fighter on the respawn platform is not the target while another can be fought, however
## near he is; alone, he is (the CPU walks to him and waits).
func test_the_bot_does_not_pick_a_respawning_fighter_over_one_it_can_hit() -> void:
	var sim := Sim.new(3, 1, 3, Tuning.new(), Fixture.moves())
	for n in 30:
		sim.step(PackedInt32Array([N, N, N]))
	assert_eq(Bot._target(sim, 0), 2, "the nearest: fighter 3, 60 px away")
	sim.fighters[2].state = S.RESPAWN
	assert_eq(Bot._target(sim, 0), 1, "he is on the respawn platform: fighter 2")
	sim.fighters[1].state = S.OUT
	assert_eq(Bot._target(sim, 0), 2, "nobody else is left")


## The full audit's BOT-5: jabs, the side tilt and the side smash pass over a lying fighter (MVP §12.1). At one the
## CPU uses the down tilt, or from 80 % on the dice of its smash the down smash, and it lands.
func test_the_bot_hits_a_lying_fighter_with_moves_that_reach_him() -> void:
	var sim := _settled()
	var target: Fighter = sim.fighters[0]
	_on_floor(sim.fighters[1], target.x / SUB + 24, -1)
	target.state = S.KNOCKDOWN
	target.state_frame = Fighter.DOWN_BOUND + 10
	var dtilt := InputFrame.pack(InputFrame.ATTACK, 0, 80)
	var dsmash := InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
	for percent: int in [0, 100000]:
		target.percent = percent
		var wrong := PackedStringArray()
		for k in range(0, 640, 2):  # the press frames
			sim.frame = k
			var dice: int = Bot._dice(k, 1, Bot._salt(sim))
			var want: int = N if dice >= 85 else (dsmash if dice >= 65 and percent >= 80000 else dtilt)
			if Bot.think(sim, 1, FIGHT) != want:
				wrong.append("frame %d, dice %d" % [k, dice])
		assert_eq(", ".join(wrong), "", "at %d %%" % (percent / 1000))
	target.percent = 0
	sim.frame = 0
	var hits := 0
	for n in 120:
		_step(sim, OFF, FIGHT)
		for e in sim.events:
			hits += int(e.type == "hit" and e.target == 0)
	assert_gt(hits, 0, "and a lying fighter who does nothing is hit")


## The owner: the CPU learns "to parry sometimes". Shield up past its 3 frames, the target's first hitbox 1 to 3
## frames away: on a low roll it lets go (the hit then lands in the drop), on a high roll it keeps holding.
func test_the_cpu_sometimes_lets_go_to_parry() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 24 * SUB
	me.facing = -1
	me.state = S.SHIELD
	me.state_frame = 5
	target.state = S.ATTACK
	target.move = Moves.NAMES.find("ftilt")
	target.hit_mask = 0
	target.state_frame = 0
	target.state_frame = Bot._hit_in(target) - 2  # 2 frames before its first hitbox
	assert_eq(Bot._hit_in(target), 2)
	var low := -1
	var high := -1
	for k in range(1, 4000, 2):
		var d: int = Bot._dice(k, 1, Bot._salt(sim))
		if d < 6 and low < 0:
			low = k
		if d >= 6 and d < 35 and high < 0:
			high = k
	sim.frame = low
	assert_false(InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.SHIELD), "a low roll lets go: a parry")
	sim.frame = high
	assert_true(InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.SHIELD), "a high roll keeps the shield up")


## The owner: the CPU learns "to grab shields". Fighter 1 shields (Bot SHIELD mode) 20 px from the CPU, which faces
## him: within a few dice rolls the CPU grabs him, holds, and throws or pummels; held itself, it mashes.
func test_the_cpu_grabs_a_shield_and_throws() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 20 * SUB
	me.facing = -1
	var grabbed := false
	var thrown := false
	for n in 600:
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.SHIELD), Bot.think(sim, 1, FIGHT)]))
		for e in sim.events:
			grabbed = grabbed or (e.type == "grab" and e.attacker == 1)
			thrown = thrown or (e.type == "throw" and e.attacker == 1)
		if thrown:
			break
	assert_true(grabbed, "the CPU grabbed the shield")
	assert_true(thrown, "and threw him")


func test_a_held_cpu_mashes() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	me.state = S.HELD
	me.partner = 1
	var presses := 0
	for k in 8:
		sim.frame = k
		if InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.ATTACK):
			presses += 1
	assert_eq(presses, 4, "a press every other frame")
	for mode: int in [STAND, Bot.Mode.SHIELD]:  # the practice dummies don't mash (attack audit #28)
		for k in 8:
			sim.frame = k
			assert_false(InputFrame.held(Bot.think(sim, 1, mode), InputFrame.ATTACK), "mode %d" % mode)


## Attack audit #27: the CPU's shield is not held through a whole smash charge (it would break).
func test_the_cpu_does_not_shield_through_a_smash_charge() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 24 * SUB
	me.facing = -1
	me.state = S.SHIELD
	me.state_frame = 1
	target.state = S.ATTACK
	target.move = Moves.NAMES.find("fsmash")
	target.state_frame = 6  # held at its charge frame
	target.charge = 30
	assert_true(target.charging())
	var held := 0
	for k in 8:
		sim.frame = k
		held += 1 if InputFrame.held(Bot.think(sim, 1, FIGHT), InputFrame.SHIELD) else 0
	assert_lt(held, 8, "the shield is let go at times while he charges")


## Attack audit #58: from 30 px the CPU walks in on a shield and grabs it (it used to stop at 34 px, out of reach).
func test_the_cpu_walks_in_to_grab_a_shield() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 30 * SUB
	me.facing = -1
	var grabs := 0
	for n in 600:
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.SHIELD), Bot.think(sim, 1, FIGHT)]))
		for e in sim.events:
			grabs += 1 if e.type == "grab" and e.attacker == 1 else 0
	assert_gt(grabs, 2, "it grabs the shield again and again")



## The fighter select's CPU level: 9 is the full bot; level 1 sits out 8 of every 9 eight-frame windows.
func test_a_low_level_cpu_sits_out_most_windows() -> void:
	var sim := _sim()
	var acted := 0
	for k in 18:
		sim.frame = k * 8
		if Bot.think(sim, 1, Bot.Mode.FIGHT, 1) != InputFrame.NEUTRAL:
			acted += 1
	assert_lt(acted, 4, "level 1: about 2 windows in 18")
	var full := 0
	for k in 18:
		sim.frame = k * 8
		if Bot.think(sim, 1, Bot.Mode.FIGHT) == Bot.think(sim, 1, Bot.Mode.FIGHT, 9):
			full += 1
	assert_eq(full, 18, "level 9: the full bot")


## Stream 18: in SHIELD or SHIELD_STUN an Attack press is a grab, so near a target who is not shielding the CPU grabs
## only in reach (22 px, facing him); at 30 px it presses no grab and no Attack, it drops the shield.
func test_in_shield_the_cpu_grabs_only_in_reach() -> void:
	for state: int in [S.SHIELD, S.SHIELD_STUN]:
		for c: Array in [[30, 0], [20, 1]]:  # [px, whether a grab is wanted]
			var sim := _settled()
			var me := _on_floor(sim.fighters[1], sim.fighters[0].x / SUB + c[0], -1)
			me.state = state
			var grabs := 0
			for k in 64:
				sim.frame = k
				var b: int = InputFrame.buttons(Bot.think(sim, 1, FIGHT))
				grabs += int(b & (InputFrame.GRAB | InputFrame.ATTACK) != 0)
			if c[1] == 0:
				assert_eq(grabs, 0, "state %d at %d px: no grab pressed" % [state, c[0]])
			else:
				assert_gt(grabs, 0, "state %d at %d px: it grabs" % [state, c[0]])


## Stream 18: a slow CPU's sit-out does not drop a held shield (nor a jump squat or a grab hold).
func test_a_sit_out_keeps_a_held_shield() -> void:
	var sim := _settled()
	var me: Fighter = sim.fighters[1]
	var target: Fighter = sim.fighters[0]
	me.x = target.x + 24 * SUB
	me.facing = -1
	me.state = S.SHIELD
	me.state_frame = 1
	target.state = S.ATTACK
	target.move = Moves.NAMES.find("ftilt")
	target.state_frame = 2
	target.hit_mask = 0
	var sat := 0
	for k in 72:
		sim.frame = k
		if (k / 8 + 4) % 9 >= 1:  # a level 1 sit-out frame
			sat += 1
			assert_true(InputFrame.held(Bot.think(sim, 1, FIGHT, 1), InputFrame.SHIELD), "frame %d" % k)
	assert_gt(sat, 0)


## Stream 18: the dice mix in the match seed (and the percents and stocks): two seeds play two different CPU matches,
## one seed plays the same match twice.
func test_the_match_seed_changes_the_cpu_choices() -> void:
	var runs: Array = []
	for seed_value: int in [1, 2, 1]:
		var sim := Sim.new(2, seed_value, 3, Tuning.new(), Fixture.moves())
		var trace := PackedInt32Array()
		for n in 600:
			_step(sim, FIGHT, FIGHT)
			for f in sim.fighters:
				trace.append_array([f.x, f.percent])
		runs.append(trace)
	assert_ne(runs[0], runs[1], "seeds 1 and 2 play differently")
	assert_eq(runs[0], runs[2], "seed 1 plays the same twice")


## Stream 18: knocked 60 px off either side at ledge height and 0 %, with its air jump or without it (then it air
## dodges at the ledge), a level 9 CPU is back on the stage or the ledge in 20 of 20 seeds.
func test_the_cpu_recovers_from_60_px_out_in_every_seed() -> void:
	var fails := PackedStringArray()
	for seed_value in range(1, 21):
		for side in [1, -1]:
			for jumps: int in [1, 0]:
				var sim := Sim.new(2, seed_value, 3, Tuning.new(), Fixture.moves())
				var f: Fighter = sim.fighters[1]
				var edge: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
				f.spawn(edge + side * 60, 200)
				f.jumps_left = mini(jumps, f.jumps_left)
				var back := false
				for n in 240:
					_step(sim, OFF, FIGHT)
					if f.lives == 3 and (f.ground >= 0 or f.state == S.LEDGE_HANG):
						back = true
						break
				if not back:
					fails.append("seed %d side %d jumps %d" % [seed_value, side, jumps])
	assert_eq(", ".join(fails), "", "every seed comes back")


## Stream 18: with 3 fighters the CPU goes for the nearer one counting height too (a fighter 20 px across but 150 px
## up is farther than one 50 px away on the floor), and shields an attack from a fighter who is not its target.
func test_with_3_fighters_the_cpu_turns_to_the_nearer_one() -> void:
	var sim := Sim.new(3, 1, 3, Tuning.new(), Fixture.moves())
	for n in 30:
		sim.step(PackedInt32Array([N, N, N]))
	for f in sim.fighters:
		f.invincibility = 0
	_on_floor(sim.fighters[0], 240, 1)
	_on_floor(sim.fighters[1], 190, 1)
	sim.fighters[2].spawn(260, 50)
	assert_eq(Bot._target(sim, 0), 1, "the one on the floor")
	var walks := 0
	for k in 64:
		sim.frame = k
		if Bot._dice(k, 0, Bot._salt(sim)) < 75:
			walks += 1
			assert_lt(InputFrame.stick_x(Bot.think(sim, 0, FIGHT)), 0, "frame %d: toward fighter 2, on the left" % k)
	assert_gt(walks, 0)
	var c: Fighter = _on_floor(sim.fighters[2], 295, -1)  # 55 px right: not the target (50 px left)
	c.state = S.ATTACK
	c.move = Moves.NAMES.find("ftilt")
	c.hit_mask = 0
	assert_eq(Bot._target(sim, 0), 1)
	var shields := 0
	for k in 64:
		sim.frame = k
		if Bot._dice(k, 0, Bot._salt(sim)) < 35:
			shields += 1
			assert_true(InputFrame.held(Bot.think(sim, 0, FIGHT), InputFrame.SHIELD), "frame %d: shields fighter 3" % k)
	assert_gt(shields, 0)
