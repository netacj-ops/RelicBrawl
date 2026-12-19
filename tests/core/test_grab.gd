extends GutTest
## The grab, research [04]. The owner: "add perfect shield blocks and the grab to both players". The fixture moves
## have no "grab" section, so these use the defaults (Marth's): the standing grab's box is out on state_frame 5 and 6,
## reaching 23 px; pummel 1.3 %; his four throws. A is player 0 at 220 px facing right, T player 1 at 240 facing left.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const G := InputFrame.NEUTRAL | InputFrame.GRAB
const SH := InputFrame.NEUTRAL | InputFrame.SHIELD

var sim: Sim


func _setup(players := 2, t_px := 240) -> Fighter:
	sim = Sim.new(players, 1, 9, Tuning.new(), Fixture.moves())
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.spawn([220, t_px, 400][i], 200)
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
		f.facing = 1 if i != 1 else -1
	return sim.fighters[1]


func _step(inputs: Array = []) -> void:
	var row := PackedInt32Array()
	for i in sim.fighters.size():
		row.append(inputs[i] if i < inputs.size() else N)
	sim.step(row)


func _events(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == type:
			out.append(e)
	return out


## A grabs T with a standing grab; returns the step (1-based) it caught on, 0 if never.
func _grab(t_input: int = N) -> int:
	_step([G, t_input])
	for k in range(2, 20):
		_step([N, t_input])
		if not _events("grab").is_empty():
			return k
	return 0


func test_a_standing_grab_catches_and_holds() -> void:
	var t := _setup()
	t.percent = 50000
	var a: Fighter = sim.fighters[0]
	assert_eq(_grab(), 6, "out on state_frame 5: the 6th step (Ultimate's frame 6)")
	assert_eq([a.state, a.partner, t.state, t.partner], [S.GRAB_HOLD, 2, S.HELD, 1])
	assert_eq(t.hold, Fighter.HOLD_BASE + 50000 * 17 / 10, "90 + 1.7 x 50 % = 175 frames")
	assert_eq([t.x, t.facing], [a.x + Fighter.HOLD_X * Fighter.SUB, -1], "held in front, facing him")


func test_shields_do_not_stop_a_grab() -> void:
	var t := _setup()
	assert_gt(_grab(SH), 0)
	assert_eq(t.state, S.HELD, "grabbed out of his shield")


func test_a_miss_ends_at_its_length() -> void:
	_setup(2, 300)
	var a: Fighter = sim.fighters[0]
	assert_eq(_grab(), 0, "60 px away: no catch")
	_step()
	for k in 40:
		if a.state != S.GRAB:
			break
		_step()
	assert_eq(a.state, S.IDLE)


func test_shield_and_attack_together_grab_and_attack_in_the_shield_grabs() -> void:
	_setup(2, 300)
	var a: Fighter = sim.fighters[0]
	_step([InputFrame.NEUTRAL | InputFrame.SHIELD | InputFrame.ATTACK])
	assert_eq(a.state, S.GRAB, "Shield + Attack on one frame: a grab")
	_setup(2, 300)
	a = sim.fighters[0]
	for k in 5:
		_step([SH])
	_step([SH | InputFrame.ATTACK])
	assert_eq([a.state, a.grab_kind], [S.GRAB, 0], "Attack in the shield: the shield grab")


func test_no_shield_grab_in_the_4_frames_after_shieldstun() -> void:
	var t := _setup()
	_step([N, SH])
	var a: Fighter = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("ftilt")
	a.state_frame = -1
	a.hit_mask = 0
	for k in 30:
		_step([N, SH])
		if t.state == S.SHIELD_STUN:
			break
	while t.state == S.SHIELD_STUN:
		_step([N, SH])
	assert_eq(t.state, S.SHIELD, "the stun is over")
	var saved := sim.save_state()
	for press in Fighter.SHIELD_GRAB_WAIT + 2:  # a press on each frame, from a fresh copy each time (attack audit #44)
		for button: int in [InputFrame.ATTACK, InputFrame.GRAB]:
			sim.load_state(saved)
			var came := -1
			for k in Fighter.SHIELD_GRAB_WAIT + 4:
				_step([N, SH | (button if k == press else 0)])
				if t.state == S.GRAB:
					came = k
					break
			assert_eq(came, maxi(press, Fighter.SHIELD_GRAB_WAIT - 1),
				"pressed %d frames after: it waits out the lock (%d frames, the stun's last one counted), then comes (audit #51)"
				% [press, Fighter.SHIELD_GRAB_WAIT])


func test_the_attacker_cannot_grab_the_shield_he_just_hit() -> void:
	var t := _setup()
	_step([N, SH])
	var a: Fighter = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("ftilt")
	a.state_frame = -1
	a.hit_mask = 0
	for k in 30:
		_step([N, SH])
		if not _events("shield_hit").is_empty():
			break
	assert_eq(t.no_grab_from, 1)
	assert_eq(t.no_grab_wait, Fighter.NO_GRAB_RATE * (t.stun + Fighter.SHIELD_DROP_FRAMES) / 10, "0.8 x (stun + 11)")
	assert_false(sim._grabbable(t, 0), "not by him")
	assert_true(sim._grabbable(t, 2), "anyone else may")


func test_pummel_hits_and_freezes_both() -> void:
	var t := _setup()
	_grab()
	var a: Fighter = sim.fighters[0]
	_step([InputFrame.NEUTRAL | InputFrame.ATTACK])
	var e: Array[Dictionary] = _events("pummel")
	assert_eq(e.size(), 1)
	var lag: int = Combat.hitlag(1300, 210, false, 2, false, true, sim.tuning)
	assert_eq([t.percent, a.hitlag, t.hitlag], [1300 * 12 / 10, lag, lag], "1.3 % x1.2 in 1v1, hitlag x2.1 on both")
	for k in lag + 2:
		_step()
	assert_eq(_events("pummel").size(), 0, "one hit per pummel")


func test_throws_launch_by_their_angle_and_the_thrower_is_invincible() -> void:
	for dir in 4:
		var t := _setup()
		t.percent = 80000
		_grab()
		var a: Fighter = sim.fighters[0]
		var stick: Vector2i = [Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, -127), Vector2i(0, 127)][dir]
		_step([InputFrame.pack(0, stick.x, stick.y)])
		assert_eq([a.state, a.grab_kind], [S.THROW, dir])
		assert_true(a.invincible(), "the thrower is invincible until the release")
		var w: PackedInt32Array = a._moves.grab.throws[dir]
		var e: Array[Dictionary] = []
		for k in w[0] + 2:
			_step()
			e = _events("throw")
			if not e.is_empty():
				break
		assert_eq(e.size(), 1, "dir %d lets go" % dir)
		assert_eq(a.state_frame, w[0], "on its release frame")
		assert_false(a.invincible())
		assert_true(t.state == S.TUMBLE or t.state == S.HITSTUN, "launched")
		assert_eq(t.grab_immune, Fighter.GRAB_IMMUNE)
		var up: bool = Fixed.isin(t.kb_angle) > 0  # world angles: 0 to 180 point up
		assert_true(up or dir == 3 or t.state == S.HITSTUN, "dir %d goes up" % dir)
		if dir == 1:
			assert_lt(Fixed.icos(t.kb_angle), 0, "the back throw sends him behind A (to the left)")
		if dir == 0:
			assert_gt(Fixed.icos(t.kb_angle), 0, "the forward throw sends him away in front")


func test_the_gladiators_back_throw_kills_and_the_ronins_up_throw_combos() -> void:
	var glad := Moves.from_file(Sim.MOVES_DIR + "short_sword.json")
	var ronin := Moves.from_file(Sim.MOVES_DIR + "katana.json")
	assert_true(glad.errors.is_empty() and ronin.errors.is_empty(), str(glad.errors, ronin.errors))
	var t := Tuning.new()
	var kb := func(w: PackedInt32Array) -> int:
		return Combat.knockback(100000 + w[2] * 100, Combat.kb_damage(w[2] * 100, 100000), w[5], w[4], false, 1000, t)
	var g: Array = glad.grab.throws
	assert_gt(kb.call(g[1]), kb.call(g[0]), "the Gladiator's back throw is his strongest")
	assert_gt(kb.call(g[1]), kb.call(g[2]))
	assert_gt(kb.call(g[1]), kb.call(g[3]))
	var r: Array = ronin.grab.throws
	assert_eq(r[2][3], 88, "the Ronin's up throw goes near straight up")
	assert_lt(kb.call(r[2]), kb.call(g[2]), "and weaker than the Gladiator's: it combos")


func test_mashing_shortens_the_hold_then_both_are_let_go() -> void:
	var t := _setup()
	t.percent = 100000
	_grab()
	var a: Fighter = sim.fighters[0]
	var start: int = t.hold
	var held := 0
	while t.state == S.HELD and held < 400:
		_step([N, InputFrame.NEUTRAL | (InputFrame.ATTACK if held % 2 == 0 else 0)])
		held += 1
	assert_lt(held, start / 1000, "mashing frees him sooner than 260 frames")
	assert_gte(held, Fighter.HOLD_MIN)
	assert_eq([a.state, t.state], [S.GRAB_RELEASE, S.GRAB_RELEASE], "both stuck")
	assert_eq([a.stun, t.stun, t.grab_immune], [Fighter.RELEASE_FRAMES, Fighter.RELEASE_FRAMES, Fighter.GRAB_IMMUNE])
	assert_false(sim._grabbable(t, 0), "60 frames nobody can grab him")


func test_two_grabs_that_meet_clash() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	_step([G, G])
	for k in 10:
		_step()
		if not _events("grab_clash").is_empty():
			break
	assert_eq(_events("grab_clash").size(), 1)
	assert_eq([a.state, t.state, a.stun], [S.GRAB_RELEASE, S.GRAB_RELEASE, Fighter.GRAB_CLASH_FRAMES])
	assert_eq([a.percent, t.percent], [1200, 1200], "1 % each, x1.2 in 1v1")


func test_a_held_fighter_takes_10_percent_before_a_hit_frees_him() -> void:
	var t := _setup(3, 240)
	var c: Fighter = sim.fighters[2]
	_grab()
	c.x = t.x + 20 * Fighter.SUB
	c.facing = -1
	c.state = S.ATTACK
	c.move = Moves.id_of("jab1")
	c.state_frame = -1
	c.hit_mask = 0
	for k in 12:
		_step()
	assert_eq(t.state, S.HELD, "a jab: armoured")
	assert_gt(t.hold_armour, 0)
	t.hold_armour = Fighter.HOLD_ARMOUR - 1
	c.state = S.ATTACK
	c.move = Moves.id_of("jab1")
	c.state_frame = -1
	c.hit_mask = 0
	var p0: int = t.percent
	for k in 12:
		_step()
		if t.state != S.HELD:
			break
	assert_ne(t.state, S.HELD, "over 10 %: launched")
	assert_gt(t.percent - p0, Fighter.GRAB_BREAK_DAMAGE, "with the hold's 3 %")
	for k in 2:
		_step()
	assert_eq(sim.fighters[0].state, S.GRAB_RELEASE, "his grabber lets go")


func test_a_grabber_hit_as_he_grabs_loses_the_grab() -> void:
	var t := _setup(3, 240)
	var a: Fighter = sim.fighters[0]
	var c: Fighter = sim.fighters[2]
	c.x = a.x - 20 * Fighter.SUB
	c.facing = 1
	_step([G])
	for k in 4:
		_step()
	c.state = S.ATTACK
	c.move = Moves.id_of("jab1")
	c.state_frame = c._moves.get_move(c.move).hitboxes[0].first - 1  # its first hitbox comes out on the grab box's frame
	c.hit_mask = 0
	var grabbed := false
	var hit_on := -1
	for k in 3:
		_step()
		grabbed = grabbed or not _events("grab").is_empty()
		if hit_on < 0 and not _events("hit").is_empty():
			hit_on = k
	assert_false(grabbed, "the hit landed on the grab's frame and beat it (attack audit #42)")
	assert_eq(a.state, S.HITSTUN)
	assert_eq(t.percent, Fighter.GRAB_BREAK_DAMAGE, "the one he reached takes 3 %")


## Attack audit #11: A catches T on the frame T catches C. T was caught, not hit: C takes nothing.
func test_a_chain_of_grabs_on_one_frame_costs_the_last_one_nothing() -> void:
	var t := _setup(3, 240)
	var c: Fighter = sim.fighters[2]
	t.facing = 1
	c.x = t.x + 20 * Fighter.SUB
	c.facing = -1
	_step([G, G, N])
	for k in 8:
		_step()
	assert_eq(t.state, S.HELD)
	assert_eq(c.percent, 0, "no 3 % from nobody")
	assert_true(_events("damage").is_empty())


func test_jab_continues_with_grab_and_dash_and_pivot_grabs_come_out() -> void:
	var t := _setup(2, 300)
	var a: Fighter = sim.fighters[0]
	a.state = S.DASH
	a.state_frame = 3
	_step([G])
	assert_eq([a.state, a.grab_kind], [S.GRAB, 1], "a grab in a dash: the dash grab")
	_setup(2, 300)
	a = sim.fighters[0]
	a.state = S.RUN_TURN
	a.state_frame = 1
	_step([G])
	assert_eq([a.state, a.grab_kind], [S.GRAB, 2], "in a run turnaround's first 4 frames: the pivot grab")
	_setup(2, 300)
	a = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("dash_attack")
	a.state_frame = 0
	_step([G])
	assert_eq([a.state, a.grab_kind], [S.GRAB, 1], "in a dash attack's first 3 frames: the boost grab")
	_setup(2, 300)
	a = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("jab1")
	a.state_frame = 0
	var jab: Moves.Move = a._moves.get_move(a.move)
	while a.state_frame < jab.next_from_whiff:
		_step()
	_step([G])
	assert_eq([a.state, a.move], [S.ATTACK, jab.next], "Grab continues a jab (attack audit #44)")


func test_save_and_load_carry_a_hold() -> void:
	var t := _setup()
	_grab()
	_step([N, InputFrame.NEUTRAL | InputFrame.ATTACK])
	var saved := sim.save_state()
	var after: Array = []
	for k in 30:
		_step([N, InputFrame.NEUTRAL | (InputFrame.JUMP if k % 3 == 0 else 0)])
	after = [t.state, t.hold, t.x, sim.checksum()]
	sim.load_state(saved)
	for k in 30:
		_step([N, InputFrame.NEUTRAL | (InputFrame.JUMP if k % 3 == 0 else 0)])
	assert_eq([t.state, t.hold, t.x, sim.checksum()], after, "a rollback re-runs the hold the same")


## Attack audit #1: a fighter caught in the air gets what a landing gives back; nobody is grabbed from under the floor;
## one held past the floor's end is held in the air and drops when let go, never snapped onto the stage.
func test_an_airborne_catch_lands_him_and_the_edge_hold_stays_in_the_air() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	t.state = S.AIR
	t.ground = -1
	t.y -= 6 * Fighter.SUB
	t.jumps_left = 0
	t.dodged = 1
	t.ledge_grabs = 2
	sim._catch(0, 1)
	assert_eq([t.jumps_left, t.dodged, t.ledge_grabs], [t._t.air_jumps, 0, 0], "a landing's reset")
	assert_eq(t.ground, a.ground, "held on his grabber's floor")
	_setup()
	a = sim.fighters[0]
	t = sim.fighters[1]
	t.state = S.AIR
	t.ground = -1
	t.y += 15 * Fighter.SUB
	a.state = S.GRAB
	a.state_frame = 5
	assert_eq(sim._find_grabs()[0], -1, "15 px under the floor: out of reach")
	_setup()
	a = sim.fighters[0]
	t = sim.fighters[1]
	a.x = sim.stage.floor_left + 4 * Fighter.SUB
	a.facing = -1
	t.state = S.AIR
	t.ground = -1
	t.x = a.x - 14 * Fighter.SUB
	sim._catch(0, 1)
	assert_eq(t.ground, -1, "past the floor's end he is held in the air")
	var x0: int = t.x
	while t.state == S.HELD:
		_step()
	assert_eq(t.state, S.GRAB_RELEASE)
	for k in 10:
		_step()
	assert_lte(t.x, x0, "no snap back onto the stage: the release only pushes him away")
	assert_gt(t.y, a.y, "he drops")


## Attack audit #13: a throw that tumbles him is DI'd from his stick: held up, the launch angle turns.
func test_a_throw_is_DId() -> void:
	var angles := []
	for sy: int in [0, -127]:
		var t := _setup()
		t.percent = 120000
		_grab()
		_step([InputFrame.pack(0, 127, 0), InputFrame.pack(0, 0, sy)])
		while _events("throw").is_empty() and t.state == S.HELD:
			_step([N, InputFrame.pack(0, 0, sy)])
		assert_eq(t.state, S.TUMBLE)
		angles.append(t.kb_angle)
	assert_ne(angles[0], angles[1], "the stick turned the throw's launch")


## Attack audit #15, #16, #49 and #50: Shield + Attack pressed in landing lag grabs when the lag ends; Grab grabs in a
## skid and air-dodges in the air; Grab is an action at a move's iasa; the next pummel is not buffered in a freeze.
func test_grab_presses_buffer_and_work_everywhere() -> void:
	_setup(2, 300)
	var a: Fighter = sim.fighters[0]
	a.state = S.LANDING
	a.land_lag = 4
	_step([SH | InputFrame.ATTACK])
	for k in 6:
		_step([SH])
		if a.state != S.LANDING:
			break
	assert_eq(a.state, S.GRAB, "buffered Shield + Attack: a grab")
	_setup(2, 300)
	a = sim.fighters[0]
	a.state = S.SKID
	a.state_frame = a._t.skid_act_frame
	_step([G])
	assert_eq(a.state, S.GRAB, "Grab in a skid")
	_setup(2, 300)
	a = sim.fighters[0]
	a.ground = -1
	a.state = S.AIR
	a.y -= 60 * Fighter.SUB
	_step([G])
	assert_eq(a.state, S.AIR_DODGE, "Grab in the air: an air dodge")
	_setup(2, 300)
	a = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("ftilt")
	a.state_frame = 20
	var ft: Moves.Move = a._moves.get_move(a.move)
	_step([G])
	while a.state == S.ATTACK:
		_step()
	assert_eq(a.state, S.GRAB, "Grab waits for iasa")
	assert_lt(a.state_frame + ft.iasa, ft.len, "and comes out there, before the move's end")
	var t := _setup()
	_grab()
	a = sim.fighters[0]
	_step([N | InputFrame.ATTACK])
	assert_eq(a.state, S.GRAB_PUMMEL)
	_step([N | InputFrame.ATTACK])  # pressed in the pummel's freeze
	var pummels := 0
	for k in 40:
		_step()
		pummels += _events("pummel").size()
	assert_eq(pummels, 0, "a press in the freeze is dropped, not the next pummel")
	assert_eq(t.state, S.HELD)


## Attack audit #4 and #10: a parry cut short leaves nothing for the next block; a fighter in older hitstun is grabbable.
func test_a_cut_parry_is_forgotten_and_old_hitstun_is_grabbable() -> void:
	var t := _setup()
	t.parry(5, 0)
	t.break_shield()
	t.block(5, 0)
	assert_eq(t.parried, 0)
	t = _setup()
	t.state = S.HITSTUN
	t.state_frame = 10
	t.stun = 20
	assert_eq(_grab(), 6, "his hitstun is from an earlier frame: caught")



## Decision 83: a stick held into the hold does not throw on its first frame; still held on the next, it throws. A
## stick pushed fresh on the first frame throws at once (the throw tests above).
func test_a_held_stick_does_not_throw_on_the_first_hold_frame() -> void:
	_setup()
	var a: Fighter = sim.fighters[0]
	var fwd := InputFrame.pack(0, 127, 0, InputFrame.C_NONE, false)
	_step([InputFrame.pack(InputFrame.GRAB, 127, 0, InputFrame.C_NONE, false)])
	for k in 20:
		_step([fwd])
		if a.state == S.GRAB_HOLD:
			break
	assert_eq(a.state, S.GRAB_HOLD, "caught with the stick forward")
	_step([fwd])
	assert_eq([a.state, a.state_frame], [S.GRAB_HOLD, 1], "the first hold frame: no throw")
	_step([fwd])
	assert_eq([a.state, a.grab_kind], [S.THROW, 0], "the next: the forward throw")


## Fable combat review 2b #2: after a pummel a stick held through it throws at once, also while mashing Attack: the
## first-frame rule above is the catch's only.
func test_a_stick_held_through_a_pummel_throws_while_mashing() -> void:
	_setup()
	_grab()
	_step()
	var a: Fighter = sim.fighters[0]
	var pummels := 0
	for k in 80:
		_step([InputFrame.pack(InputFrame.ATTACK if k % 2 == 0 else 0, 0 if k == 0 else 127, 0)])
		pummels += _events("pummel").size()
		if a.state == S.THROW:
			break
	assert_eq([pummels, a.state], [1, S.THROW], "one pummel, then the held stick's throw")


## Decision 84: the hold runs down through the pummel's freeze, a frame a frame, mashing or not.
func test_the_hold_runs_down_in_a_pummels_freeze() -> void:
	var t := _setup()
	_grab()
	var a: Fighter = sim.fighters[0]
	_step([N | InputFrame.ATTACK])
	assert_eq(_events("pummel").size(), 1)
	var lag: int = t.hitlag
	assert_gt(lag, 0)
	var start: int = t.hold
	for k in lag:
		_step()
	assert_eq([a.hitlag, t.hitlag], [0, 0])
	assert_eq(t.hold, start - lag * 1000, "one frame of hold per frozen frame")


## Decision 85: Shield held plus Attack grabs even when the Shield press was spent (here on the shield, before a
## landing), where it used to jab.
func test_shield_held_plus_attack_always_grabs() -> void:
	_setup(2, 300)
	var a: Fighter = sim.fighters[0]
	for k in 5:
		_step([SH])
	assert_eq(a.state, S.SHIELD, "the Shield press is spent")
	a.state = S.LANDING
	a.state_frame = 0
	a.land_lag = 4
	_step([SH | InputFrame.ATTACK])
	for k in 6:
		_step([SH])
		if a.state != S.LANDING:
			break
	assert_eq([a.state, a.grab_kind], [S.GRAB, 0], "a grab, not a jab")
