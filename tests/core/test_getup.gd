extends GutTest
## MVP §6.6 "Lying": Ultimate's getup options, for the owner's "the nocked out resting thing when you get hit hard is
## kind aclunky and your rested for to long". Once the 25-frame bound is over a lying fighter picks, in Ultimate's
## order: the getup attack (Attack, Special or Smash), a getup roll (the stick sideways), the neutral getup (the stick
## up), or the forced getup when the down timer ends (test_hits.gd). Shield, Jump and Grab do nothing (research: vanilla
## Ultimate has no shield getup; a mod adds one). The fixture moves.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB

var sim: Sim


## `n` fighters (fighter 0 alone by default), the fixture moves, Lives 9; fighter 0 lying at `px` facing `facing`,
## its next step showing KNOCKDOWN's `state_frame` `at` with the down timer where a landing would have put it.
func _lying(at: int, facing: int = 1, n: int = 1, px: int = 240) -> Fighter:
	sim = Sim.new(n, 1, 9, Tuning.new(), Fixture.moves())
	for i in range(1, n):
		_place(i, 60 + 360 * (i % 2), -1)  # out of reach
	var f := _place(0, px, facing)
	f.state = S.KNOCKDOWN
	f.state_frame = at - 1
	f.stun = sim.tuning.down_frames - maxi(at - 1 - Fighter.DOWN_BOUND, 0)  # the timer runs after the bound
	f.locks = 0
	return f


func _place(i: int, px: int, facing: int) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


func _in(buttons: int = 0, sx: int = 0, sy: int = 0, c: int = InputFrame.C_NONE) -> int:
	return InputFrame.pack(buttons, sx, sy, c)


## One step: `input` for fighter 0, neutral for the rest.
func _step(input: int = N) -> void:
	var row := PackedInt32Array([input])
	for i in range(1, sim.fighters.size()):
		row.append(N)
	sim.step(row)


func _hits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == "hit":
			out.append(e)
	return out


func _move_name(f: Fighter) -> String:
	return Moves.NAMES[f.move] if f.move >= 0 else ""


# --- the bound ---

func test_the_bound_takes_no_option() -> void:
	var taps := {"attack": InputFrame.ATTACK, "special": InputFrame.SPECIAL, "shield": InputFrame.SHIELD}
	var holds := {"forward": _in(0, 127), "back": _in(0, -127), "up": _in(0, 0, -127),
		"smash": _in(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)}
	for what: String in taps.keys() + holds.keys():
		var f := _lying(1)
		var wrong: Array = []
		for k in range(1, Fighter.DOWN_BOUND):
			var input: int = holds[what] if holds.has(what) else (_in(taps[what]) if k % 2 == 1 else N)
			_step(input)
			if [f.state, f.state_frame] != [S.KNOCKDOWN, k]:
				wrong.append([k, f.state, f.state_frame])
		assert_eq(wrong, [], what + ": the bound (state_frame 0 to 24) has no actions")


func test_a_press_in_the_bounds_last_frames_comes_out_on_its_end() -> void:
	var b: int = Tuning.new().buffer
	for late: bool in [true, false]:
		var f := _lying(1)
		var at: int = Fighter.DOWN_BOUND - b + (1 if late else 0)  # the press's age on state_frame 25: b - 1, or b
		for k in range(1, Fighter.DOWN_BOUND + 1):
			_step(_in(InputFrame.ATTACK) if k == at else N)
		if late:
			assert_eq([f.state, _move_name(f), f.state_frame], [S.ATTACK, "getup_attack", 0],
					"pressed on state_frame %d: waits in the buffer, the getup attack on 25" % at)
		else:
			assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, Fighter.DOWN_BOUND], "pressed on %d: run out by 25" % at)


func test_a_stick_held_through_the_bound_rolls_on_its_end() -> void:
	var f := _lying(1)
	for k in range(1, Fighter.DOWN_BOUND + 1):
		_step(_in(0, 127))
	assert_eq([f.state, f.state_frame], [S.GETUP_ROLL_F, 0], "a held push is read on the first free frame")


func test_attack_or_special_held_through_the_bound_is_the_getup_attack_on_its_end() -> void:
	for button: int in [InputFrame.ATTACK, InputFrame.SPECIAL]:
		var f := _lying(1)
		for k in range(1, Fighter.DOWN_BOUND + 1):
			_step(_in(button))
		assert_eq([f.state, _move_name(f), f.state_frame], [S.ATTACK, "getup_attack", 0],
				"button %d held from the landing: the hold rule keeps it for state_frame 25 (MVP §4.5)" % button)


# --- the options ---

func test_attack_special_or_smash_while_lying_is_the_getup_attack() -> void:
	var presses := [_in(InputFrame.ATTACK), _in(InputFrame.SPECIAL), _in(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT)]
	for facing: int in [1, -1]:
		for p in presses.size():
			var f := _lying(30, facing)
			_step(presses[p])
			if p == 2:
				_step()  # a Smash press waits from the step after it (MVP §4.5)
			var at := "press %d, facing %d" % [p, facing]
			assert_eq([f.state, _move_name(f), f.state_frame, f.facing], [S.ATTACK, "getup_attack", 0, facing], at)
			var wrong: Array = []
			for k in range(1, 45):
				_step()
				if [f.state, f.state_frame, f.intangible()] != [S.ATTACK, k, k < Fighter.GETUP_ATTACK_INVULN]:
					wrong.append([k, f.state, f.state_frame, f.intangible()])
			assert_eq(wrong, [], at + ": 45 frames, intangible on 0 to 24")
			_step()
			assert_eq([f.state, f.facing], [S.IDLE, facing], at + ": standing on frame 45, facing kept")


func test_the_getup_attack_hits_behind_then_in_front() -> void:
	for facing: int in [1, -1]:
		var f := _lying(30, facing, 3)
		var back := _place(1, 240 - 24 * facing, facing)  # behind him, facing him
		var front := _place(2, 240 + 24 * facing, -facing)  # in front of him, facing him
		_step(_in(InputFrame.ATTACK))
		var seen: Array = []
		var at_hit := {}
		for k in 120:
			_step()
			for h in _hits():
				seen.append([f.state_frame, h.target, h.n])
				at_hit[h.target] = sim.fighters[h.target].x
			if f.state != S.ATTACK:
				break
		assert_eq(seen, [[18, 1, 0], [23, 2, 1]], "facing %d: behind on Ultimate's frame 19, in front on 24" % facing)
		for k in 10:
			_step()
		if seen.size() == 2:
			assert_eq(signi(back.x - at_hit[1]), -facing, "facing %d: the one behind flies away from him" % facing)
			assert_eq(signi(front.x - at_hit[2]), facing, "facing %d: the one in front flies away from him" % facing)


func test_a_sideways_push_while_lying_is_a_getup_roll() -> void:
	var d: int = Tuning.new().roll_distance * SUB
	for facing: int in [1, -1]:
		for dir: int in [1, -1]:
			var f := _lying(30, facing)
			var x0: int = f.x
			_step(_in(0, 127 * dir))
			var forward: bool = dir == facing
			var at := "facing %d, push %d" % [facing, dir]
			assert_eq([f.state, f.state_frame, f.facing], [S.GETUP_ROLL_F if forward else S.GETUP_ROLL_B, 0, facing], at)
			var safe: int = Fighter.GETUP_ROLL_F_INVULN if forward else Fighter.GETUP_ROLL_B_INVULN
			var wrong: Array = []
			for k in range(1, Fighter.GETUP_ROLL_FRAMES):
				_step()
				if [f.state_frame, f.intangible(), f.ground] != [k, k < safe, 0]:
					wrong.append([k, f.state, f.state_frame, f.intangible(), f.ground])
			assert_eq(wrong, [], at + ": 35 frames on the ground, intangible on 0 to %d" % (safe - 1))
			assert_eq(f.x, x0 + dir * d, at + ": roll_distance toward the push")
			_step()
			assert_eq([f.state, f.facing, f.x], [S.IDLE, facing, x0 + dir * d], at + ": standing on frame 35, facing kept")


func test_up_while_lying_is_the_neutral_getup() -> void:
	for input: int in [_in(0, 0, -127), _in(InputFrame.SHIELD, 0, -127), _in(0, 20, -127)]:
		var f := _lying(30)
		_step(input)
		assert_eq([f.state, f.state_frame], [S.GETUP, 0], "input %x" % input)
		for k in range(1, 29):
			_step()
		assert_eq([f.state, f.state_frame, f.intangible()], [S.GETUP, 28, false], "input %x: the getup's last frame" % input)
		_step()
		assert_eq(f.state, S.IDLE)


func test_small_pushes_down_shield_and_jump_leave_him_lying() -> void:
	var small: int = Fighter.GETUP_STICK - 1
	for input: int in [_in(0, small), _in(0, -small), _in(0, 0, -small), _in(0, 0, 127), _in(InputFrame.SHIELD),
			_in(InputFrame.JUMP), _in(InputFrame.GRAB), _in(InputFrame.TAUNT)]:
		var f := _lying(30)
		for k in 10:
			_step(input if k % 2 == 0 else N)
		assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, 39], "input %x: still lying" % input)


func test_a_push_of_exactly_getup_stick_acts() -> void:
	var f := _lying(30)
	_step(_in(0, Fighter.GETUP_STICK))
	assert_eq(f.state, S.GETUP_ROLL_F, "sideways")
	f = _lying(30)
	_step(_in(0, 0, -Fighter.GETUP_STICK))
	assert_eq(f.state, S.GETUP, "up")


func test_a_getup_roll_spends_its_flick() -> void:
	for sy: int in [0, 127]:  # sideways, or down and forward (keyboard 1's S and D with Space)
		var f := _lying(30)
		var held := _in(InputFrame.SHIELD, 127, sy)
		_step(held)
		assert_eq(f.state, S.GETUP_ROLL_F, "sy %d: Shield does nothing while lying; the push rolls" % sy)
		for k in Fighter.GETUP_ROLL_FRAMES + 4:
			if f.state != S.GETUP_ROLL_F:
				break
			_step(held)
		assert_eq(f.state, S.SHIELD, "sy %d: the roll ends in a shield, not a second roll or a spot dodge (MVP §4.5)" % sy)


## Keyboard 1's RMB with A or D on one step (MVP §6.6 rule 1): the Smash press waits a step for its direction (§4.5),
## and its push must not roll first. Held on, the used press makes no smash after the getup attack.
func test_a_smash_press_with_a_push_is_the_getup_attack_a_step_later() -> void:
	for sx: int in [127, -127]:
		var f := _lying(30)
		var held := _in(InputFrame.SMASH, sx, 0, InputFrame.C_RIGHT if sx > 0 else InputFrame.C_LEFT)
		_step(held)
		assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, 30], "push %d: still lying on the press's step" % sx)
		_step(held)
		assert_eq([f.state, _move_name(f), f.facing], [S.ATTACK, "getup_attack", 1], "push %d: then the getup attack" % sx)
		var more: Array = []
		for k in 60:
			_step(held)
			if f.state == S.ATTACK and _move_name(f) != "getup_attack":
				more.append(_move_name(f))
		assert_eq(more, [], "push %d: held on, no smash after it" % sx)


## Our rule (MVP §6.6 rule 1; the owner: "Do what you think"): RMB a step or two after A or D rolls, and the getup
## roll uses that Smash press up, so a held RMB gives no forward smash as the roll ends. Three steps after, it waits as
## any press does (§4.5) and comes out then.
func test_a_smash_press_in_a_getup_rolls_first_steps_is_used_up() -> void:
	for lead: int in [1, 2, 3]:
		var f := _lying(30)
		for k in lead:
			_step(_in(0, 127))
		assert_eq(f.state, S.GETUP_ROLL_F, "D %d step(s) first: he rolls" % lead)
		var held := _in(InputFrame.SMASH, 127, 0, InputFrame.C_RIGHT)
		var attacks: Array = []
		for k in Fighter.GETUP_ROLL_FRAMES + 10:
			_step(held)
			if f.state == S.ATTACK and not _move_name(f) in attacks:
				attacks.append(_move_name(f))
		assert_eq(attacks, [] if lead <= 2 else ["fsmash"], "D %d step(s) before RMB, RMB held" % lead)


func test_an_option_on_the_timers_last_frame_beats_the_forced_getup() -> void:
	var at: int = Fighter.DOWN_BOUND + Tuning.new().down_frames  # 245: the step where the timer runs out
	var f := _lying(at)
	_step(_in(0, 127))
	assert_eq([f.state, f.state_frame], [S.GETUP_ROLL_F, 0], "a push on that step still rolls")
	f = _lying(at)
	_step()
	assert_eq([f.state, f.state_frame], [S.GETUP, 0], "nothing pressed: the forced getup")
	for sx: int in [0, 127]:  # a new Smash press, alone or with a push (keyboard 1's RMB, with D)
		f = _lying(at)
		var smash := _in(InputFrame.SMASH, sx, 0, InputFrame.C_RIGHT)
		_step(smash)
		assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, at], "push %d: still lying on that step (rule 1)" % sx)
		_step(smash)
		assert_eq([f.state, _move_name(f)], [S.ATTACK, "getup_attack"], "push %d: then the getup attack, not GETUP" % sx)


func test_with_no_moves_attack_special_and_smash_do_nothing() -> void:
	for input: int in [_in(InputFrame.ATTACK), _in(InputFrame.SPECIAL), _in(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT)]:
		sim = Sim.new(1, 1, 9)  # no moves: an attack press does nothing at all (MVP §8.2)
		var f := _place(0, 240, 1)
		f.state = S.KNOCKDOWN
		f.state_frame = 29
		f.stun = sim.tuning.down_frames - 4
		f.locks = 0
		for k in 3:
			_step(input if k == 0 else N)
		assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, 32], "input %x: still lying" % input)


func test_the_options_go_in_ultimates_order() -> void:
	var cases := [
		[_in(InputFrame.ATTACK, 127), S.ATTACK, "Attack beats a push"],
		[_in(InputFrame.SPECIAL, -127, -127), S.ATTACK, "Special beats a push"],
		[_in(0, 127, -127), S.GETUP_ROLL_F, "a push sideways beats up"],
		[_in(0, -127, -127), S.GETUP_ROLL_B, "a push back beats up"],
	]
	for c: Array in cases:
		var f := _lying(30)
		_step(c[0])
		assert_eq(f.state, c[1], c[2])


func test_a_lock_leaves_every_option_open() -> void:
	var f := _lying(30)
	f.state = S.DOWN_DAMAGE
	f.state_frame = sim.tuning.lock_frames - 1
	f.locks = 1
	_step()
	assert_eq([f.state, f.state_frame], [S.KNOCKDOWN, Fighter.DOWN_BOUND], "the lock ends lying, past the bound")
	_step(_in(0, -127))
	assert_eq([f.state, f.state_frame], [S.GETUP_ROLL_B, 0], "a push rolls at once")


## A review case (the full audit's DEFENCE-5): the step a lock ends on is already lying past the bound, so it reads
## the getup options itself (MVP §4.1: he leaves and acts on that same step). A waiting Attack press or a held stick
## does not cost one more frame on the floor.
func test_a_lock_ends_into_a_getup_option_on_the_same_step() -> void:
	# [the input on the step the lock ends, his state after it]
	for c: Array in [[_in(InputFrame.ATTACK), S.ATTACK], [_in(0, 127), S.GETUP_ROLL_F], [_in(0, -127), S.GETUP_ROLL_B],
			[_in(0, 0, -127), S.GETUP]]:
		var f := _lying(30)
		f.state = S.DOWN_DAMAGE
		f.state_frame = sim.tuning.lock_frames - 1
		f.locks = 1
		_step(c[0])
		assert_eq([f.state, f.state_frame], [c[1], 0], "the option on the step the lock ends")


## The same step with a new Smash press and a push (keyboard 1's RMB with D): the press waits its one step for its
## direction, as on any lying step, and the getup attack follows. The push gives no roll first.
func test_a_smash_press_on_the_step_a_lock_ends_is_the_getup_attack_a_step_later() -> void:
	for sx: int in [0, 127]:
		var f := _lying(30)
		f.state = S.DOWN_DAMAGE
		f.state_frame = sim.tuning.lock_frames - 1
		f.locks = 1
		var smash := _in(InputFrame.SMASH, sx, 0, InputFrame.C_RIGHT)
		_step(smash)
		assert_eq(f.state, S.KNOCKDOWN, "push %d: still lying on the step the lock ends" % sx)
		_step(smash)
		assert_eq([f.state, _move_name(f)], [S.ATTACK, "getup_attack"], "push %d: then the getup attack" % sx)


func test_a_getup_roll_stops_at_the_edge() -> void:
	var f := _lying(30)
	var end: int = sim.stage.surface_end(0, 1)
	f.x = end - 10 * SUB
	_step(_in(0, 127))
	assert_eq(f.state, S.GETUP_ROLL_F)
	var wrong: Array = []
	for k in range(1, Fighter.GETUP_ROLL_FRAMES):
		_step()
		if f.ground != 0 or f.x > end or f.state != S.GETUP_ROLL_F:
			wrong.append([k, f.state, f.ground, f.x - end])
	assert_eq(wrong, [], "he stays on the stage, stopped at its end")
	assert_eq(f.x, end)


# --- Smash gaps 1.4: a sideways flick ends the tumble ---

## Fighter 0 tumbling 60 px over the floor, its launch spent, `stun` frames of hitstun left.
func _tumbling_high(stun: int) -> Fighter:
	sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	var f := _place(0, 240, 1)
	f.y -= 60 * SUB
	f.ground = -1
	f.state = S.TUMBLE
	f.state_frame = 30
	f.stun = stun
	return f


## Steps with the stick at rest until he is on the floor; the state he met it in.
func _falls_to() -> int:
	var f: Fighter = sim.fighters[0]
	for k in 200:
		if f.ground >= 0:
			break
		_step()
	return f.state


func test_a_sideways_flick_ends_the_tumble_and_he_lands_on_his_feet() -> void:
	for dir: int in [1, -1]:
		var f := _tumbling_high(0)
		_step()
		_step(_in(0, 127 * dir, 0))
		assert_eq([f.state, f.facing], [S.AIR, 1], "a flick %d: he falls as ever, facing as he did" % dir)
		assert_eq(_falls_to(), S.LANDING)
	_tumbling_high(0)
	assert_eq(_falls_to(), S.KNOCKDOWN, "no flick: he lies down")
	var f := _tumbling_high(0)
	_step(_in(0, 60, 0))
	assert_eq(f.state, S.TUMBLE, "a slow push is drift, not a flick")


func test_a_flick_during_the_hitstun_does_not_end_the_tumble() -> void:
	var f := _tumbling_high(12)
	_step(_in(0, 127, 0))
	assert_eq([f.state, f.stun], [S.TUMBLE, 11])
	assert_eq(_falls_to(), S.KNOCKDOWN, "the flick was spent long before the stun ended")
