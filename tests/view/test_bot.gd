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
