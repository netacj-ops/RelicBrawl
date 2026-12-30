extends GutTest
## The swarm's repairs in core/ (22 Dec): a freeze no weak hit cuts short, the respawn's facing, the dodge flick a
## landing drops, the tech on the floor (Fighter.TECH_WINDOW, TECH_LOCK), and the optional ledge attack
## (Moves.LEDGE_ATTACK). The fixture moves.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
const SHIELD := InputFrame.SHIELD

var sim: Sim


func _setup(n: int) -> void:
	sim = Sim.new(n, 1, 9, Tuning.new(), Fixture.moves())


## Standing on the floor at `px`.
func _place(i: int, px: int, facing: int) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


## One step: `input` for fighter 0, neutral for the rest.
func _step(input: int = N) -> void:
	var row := PackedInt32Array([input])
	for i in range(1, sim.fighters.size()):
		row.append(N)
	sim.step(row)


# --- the freeze ---

## Three players: A's smash froze B for 20 frames; C's jab touches B inside that freeze. B's freeze runs on.
func test_a_weak_hit_inside_a_freeze_does_not_cut_it_short() -> void:
	_setup(3)
	var c := _place(0, 222, 1)
	var b := _place(1, 240, -1)
	_place(2, 120, 1)  # A, out of reach
	b.hitlag = 20
	c._start_attack(Moves.id_of("jab1"), 1)
	var hit_on := -1
	var left := 0
	for k in 8:
		_step()
		for e in sim.events:
			if e.type == "hit" and e.target == 1 and hit_on < 0:
				hit_on = k
				left = b.hitlag
	assert_gt(hit_on, -1, "the jab touches the frozen fighter")
	assert_eq(left, 20 - hit_on - 1, "his freeze runs on: the jab's few frames do not replace it")


# --- the respawn ---

func test_a_respawn_faces_the_middle_of_the_stage() -> void:
	_setup(2)
	for i in 2:  # each off his own far side, his back to the stage
		var f := _place(i, 240, -1 if i == 0 else 1)
		f.ground = -1
		f.state = S.AIR
		f.x = sim.stage.blast_left - SUB if i == 0 else sim.stage.blast_right + SUB
	_step()
	assert_eq([sim.fighters[0].state, sim.fighters[1].state], [S.RESPAWN, S.RESPAWN])
	assert_eq([sim.fighters[0].facing, sim.fighters[1].facing], [1, -1], "player 1 on the left plate looks right, player 2 left")


# --- the landing and the dodge flick ---

func test_a_direction_held_through_a_landing_then_shield_is_a_shield() -> void:
	_setup(1)
	var f := _place(0, 240, 1)
	f.ground = -1
	f.state = S.AIR
	f.y -= 30 * SUB
	var right: int = InputFrame.pack(0, 127, 0)
	for k in 120:
		if f.state == S.LANDING:
			break
		_step(right)
	assert_eq(f.state, S.LANDING, "he fell holding right and landed")
	assert_eq((f.flicks >> (Fighter.FLICK_RIGHT * 4)) & Fighter.NO_PRESS, Fighter.NO_PRESS, "the flick only holding kept is dropped")
	for k in 4:
		_step(right)
	_step(InputFrame.pack(SHIELD, 127, 0))
	assert_eq(f.state, S.SHIELD, "Shield on the same push shields: no roll through the foe")
	var g := Fighter.new()
	g.flicks = (Fighter.FLICKS_EMPTY & ~(Fighter.NO_PRESS << (Fighter.FLICK_RIGHT * 4))) | (3 << (Fighter.FLICK_RIGHT * 4))
	g._drop_held_flicks()
	assert_eq((g.flicks >> (Fighter.FLICK_RIGHT * 4)) & Fighter.NO_PRESS, 3, "a fresh flick waits on: the roll buffered into the landing")


# --- the tech ---

## Fighter 0 in a tumble 1 px above the floor at centre stage (as test_hits.gd's _tumbling): the next step lands him.
func _tumbling(kb_speed: int = 400) -> Fighter:
	_setup(1)
	var v: Fighter = sim.fighters[0]
	v.spawn(240, 200)
	v.y -= SUB
	v.facing = 1
	v.state = S.TUMBLE
	v.state_frame = 5
	v.stun = 20
	v.kb_speed = kb_speed
	v.kb_angle = 31000
	v.fly_f = 0
	return v


func test_shield_just_before_the_floor_techs_in_place() -> void:
	for speed: int in [400, 1000]:  # a plain landing, and one that would have bounced
		var v := _tumbling(speed)
		_step(InputFrame.pack(SHIELD, 0, 0))
		assert_eq([v.state, v.ground, v.kb_speed, v.stun], [S.GETUP, 0, 0, 0], "launch speed %d" % speed)
		assert_true(v.intangible(), "with the tech's intangible frames")
		assert_false(v._waiting(SHIELD), "the press was the tech: no shield after it")
		assert_eq(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "land").size(), 1, "with the landing's dust")


func test_a_tech_with_the_stick_rolls_that_way() -> void:
	for dir: int in [1, -1]:
		var v := _tumbling()
		_step(InputFrame.pack(SHIELD, 127 * dir, 0))
		assert_eq(v.state, S.GETUP_ROLL_F if dir == 1 else S.GETUP_ROLL_B, "stick %d, facing right" % dir)
		assert_eq(v.invuln, Fighter.TECH_FLOOR_INTANGIBLE)


func test_no_tech_without_a_press_or_from_a_held_shield() -> void:
	var v := _tumbling()
	_step()
	assert_eq(v.state, S.KNOCKDOWN, "no press")
	v = _tumbling()
	v.prev_input = InputFrame.pack(SHIELD, 0, 0)
	_step(InputFrame.pack(SHIELD, 0, 0))
	assert_eq(v.state, S.KNOCKDOWN, "Shield held from before is no press")


## tech_wait counts TECH_LOCK down from the press that counts: the tech needs it inside the last TECH_WINDOW frames,
## and a press while it still runs does not count again, so mashing Shield techs nothing.
func test_the_tech_window_and_the_lock_after_a_press() -> void:
	var edge: int = Fighter.TECH_LOCK - Fighter.TECH_WINDOW
	var v := _tumbling()
	v.tech_wait = edge + 1  # the press was 10 frames ago: this step is the 11th after it, the window's last
	_step()
	assert_eq(v.state, S.GETUP, "the window's last frame")
	v = _tumbling()
	v.tech_wait = edge
	_step()
	assert_eq(v.state, S.KNOCKDOWN, "a frame too early")
	v = _tumbling()
	v.tech_wait = edge
	_step(InputFrame.pack(SHIELD, 0, 0))
	assert_eq([v.state, v.tech_wait], [S.KNOCKDOWN, edge - 1], "a second press inside the lock does not count")
	v = _tumbling()
	v.hitlag = 3
	_step(InputFrame.pack(SHIELD, 0, 0))
	assert_eq([v.state, v.tech_wait], [S.TUMBLE, Fighter.TECH_LOCK], "a press in the hit's freeze counts and starts the lock")


# --- the ledge attack ---

func test_attack_on_the_ledge_starts_the_ledge_attack_of_a_fighter_who_has_one() -> void:
	var data: Dictionary = Fixture.DATA.duplicate(true)
	data["specials"] = {"ledge_attack": {"kind": "special", "len": 46, "iasa": 44, "hitboxes": [
		{"id": 0, "from": 23, "to": 24, "x": 10, "y": -26, "x2": 22, "y2": -26, "r": 10, "damage": 80, "angle": 361, "bkb": 45, "kbg": 62, "hitlag": 120, "flip": "F", "tags": []}]}}
	assert_false(Moves.from_dict(data).errors.is_empty(), "a ledge attack without a climb is refused")
	data["specials"]["ledge_attack"]["climb"] = 18
	var mine := Moves.from_dict(data)
	assert_true(mine.errors.is_empty(), str(mine.errors))
	assert_eq(mine.ledge_attack, Moves.NAMES.size() + Moves.SPECIALS.size(), "the first id after the four specials")
	assert_eq(Fixture.moves().ledge_attack, -1)
	for given: bool in [true, false]:
		sim = Sim.new(1, 1, 9, Tuning.new(), mine if given else Fixture.moves())
		var f: Fighter = sim.fighters[0]
		f.spawn(80, 205)  # just off the left edge, below the ledge
		for k in 30:
			if f.state == S.LEDGE_HANG:
				break
			_step()
		assert_eq(f.state, S.LEDGE_HANG, "grabbed the left ledge")
		for k in Fighter.LEDGE_WAIT:
			_step()
		_step(InputFrame.pack(InputFrame.ATTACK, 0, 0))
		if not given:
			assert_eq(f.state, S.LEDGE_HANG, "no ledge attack in his file: Attack does nothing")
			continue
		assert_eq([f.state, f.move, f.ledge], [S.SPECIAL, mine.ledge_attack, -1])
		for k in 18:
			_step()
		assert_eq([f.ground, f.x, f.y], [0, sim.stage.floor_left + Fighter.LINE_INSIDE, sim.stage.floor_y], "on the stage on its climb frame")
		assert_eq(f.state, S.SPECIAL, "the blow comes from there")


func test_the_tech_lock_is_ultimates() -> void:
	assert_eq(Fighter.TECH_LOCK, 28)
	var v := _tumbling()
	v.tech_wait = 2  # the last press that counted was 26 frames ago: this step is the 27th after it
	_step(InputFrame.pack(SHIELD, 0, 0))
	assert_eq(v.state, S.KNOCKDOWN, "still locked")
	v = _tumbling()
	v.tech_wait = 1  # the 28th
	_step(InputFrame.pack(SHIELD, 0, 0))
	assert_eq(v.state, S.GETUP, "free again: he techs")


func test_a_floor_tech_has_its_own_length_and_safe_frames() -> void:
	for dir: int in [0, 1, -1]:
		var v := _tumbling()
		_step(InputFrame.pack(SHIELD, 127 * dir, 0))
		var tech: int = v.state
		var frames := 0
		var safe := 0
		while v.state == tech and frames < 60:
			frames += 1
			if v.intangible():
				assert_eq(safe, frames - 1, "safe from the first frame on, without a gap")
				safe += 1
			_step()
		assert_eq([frames, safe], [Fighter.TECH_ROLL_FRAMES if dir != 0 else Fighter.TECH_FRAMES, 20], "stick %d" % dir)


## Out of a tumble whose stun is over he dodges at every height: [state on landing, the dodge's frame then, from 0].
func _dodge_down(from: int, up_px: int, hold: bool) -> Array:
	var v := _tumbling(0)
	v.state = from
	v.stun = 0
	v.y -= up_px * SUB
	v.vy = 600
	var n := 0
	_step(InputFrame.pack(SHIELD, 0, 0))
	while v.ground < 0 and n < 60:
		n += 1
		_step(InputFrame.pack(SHIELD, 0, 0) if hold else InputFrame.NEUTRAL)
	return [v.state, n]


func test_an_air_dodge_out_of_a_tumble_close_to_the_floor_techs() -> void:
	for hold: bool in [false, true]:
		var last := 14 if hold else 11  # the first 15 frames; a press alone is fresh for 12
		var both := 0
		for up in range(0, 70, 2):
			var r: Array = _dodge_down(S.TUMBLE, up, hold)
			both |= 1 if r[1] <= last else 2
			assert_eq(r[0], S.GETUP if r[1] <= last else S.LANDING, "%d px up, frame %d, held %s" % [up, r[1], hold])
			assert_eq(_dodge_down(S.AIR, up, hold)[0], S.LANDING, "not out of a plain fall")
		assert_eq(both, 3, "landings on both sides of the limit")
