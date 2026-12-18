extends GutTest
## The parry (perfect shield), research [03] 1.6. The owner: "add perfect shield blocks and the grab to both players".
## Letting go of the shield makes an 11-frame drop; a hit in its first 5 frames is parried: no shield damage, the
## defender intangible, the block's shieldstun, a push x0.15, hitlag +14 for the attacker and +11 for the defender,
## and when the shieldstun ends he acts at once (no drop). No parry from a drop that starts within 3 frames of a
## normal block's shieldstun ending. A is player 0 (ftilt), T is player 1, facing each other, the fixture moves.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SH := InputFrame.NEUTRAL | InputFrame.SHIELD

var sim: Sim


func _setup() -> Fighter:
	sim = Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(220 + 20 * i, 200)
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
		f.facing = 1 - 2 * i
	return sim.fighters[1]


func _step(a: int, t: int) -> void:
	sim.step(PackedInt32Array([a, t]))


func _event() -> Dictionary:
	for e in sim.events:
		if e.type in ["parry", "shield_hit", "shield_break", "hit"]:
			return e
	return {}


func _start_ftilt() -> void:
	var a: Fighter = sim.fighters[0]
	a.state = S.ATTACK
	a.move = Moves.id_of("ftilt")
	a.state_frame = -1
	a.charge = 0
	a.hit_mask = 0


## T raises the shield, A's ftilt starts, T lets go on step `release` (0 = keeps holding). Returns the step the ftilt
## connected on (1-based) and its event.
func _ftilt_on(release: int) -> Array:
	_setup()
	_step(N, SH)
	_start_ftilt()
	for k in range(1, 40):
		_step(N, N if release > 0 and k >= release else SH)
		var e := _event()
		if not e.is_empty():
			return [k, e]
	return [0, {}]


## The step the ftilt lands on with the shield held throughout.
func _land_step() -> int:
	var r: Array = _ftilt_on(0)
	assert_eq(r[1].get("type"), "shield_hit", "held: a block")
	return r[0]


func test_a_hit_in_the_first_5_frames_of_the_drop_is_parried() -> void:
	var land := _land_step()
	for k in sim.tuning.parry_frames + 1:  # the drop's state_frame when the ftilt lands
		var r: Array = _ftilt_on(land - k)
		var e: Dictionary = r[1]
		var t: Fighter = sim.fighters[1]
		var a: Fighter = sim.fighters[0]
		if k == sim.tuning.parry_frames:
			assert_eq(e.get("type"), "hit", "drop frame %d: past the window, a hit on the body" % k)
			continue
		assert_eq([r[0], e.get("type")], [land, "parry"], "drop frame %d: parried" % k)
		var lag: int = Combat.hitlag(9450, Fixture.DATA.moves.ftilt.hitboxes[0].hitlag, true, 2, false, true, sim.tuning)
		assert_eq([t.hitlag, a.hitlag], [lag + Fighter.PARRY_LAG_DEFENDER, lag + Fighter.PARRY_LAG_ATTACKER], "the parry's hitlag")
		assert_eq([t.percent, t.shield_hp > sim.tuning.shield_max - 5000], [0, true], "no damage, no shield damage")
		assert_eq([t.state, t.stun, t.parried], [S.SHIELD_STUN, Combat.shieldstun(9450, Moves.Kind.TILT, sim.tuning), 1])
		assert_eq(t.vx, Combat.shield_push(9450, Moves.Kind.TILT, sim.tuning) * Fighter.PARRY_PUSH / 100, "pushed x0.15, away")


func test_after_a_parry_he_acts_at_once() -> void:
	var land := _land_step()
	_ftilt_on(land - 2)
	var t: Fighter = sim.fighters[1]
	var frozen: int = t.hitlag
	var stun: int = t.stun
	for k in frozen + stun + 1:  # the stun ends on the step after it reaches 0
		_step(N, N)
	assert_eq(t.state, S.IDLE, "no 11-frame drop after a parry: he can act")
	assert_eq(t.parried, 0)
	_ftilt_on(land - 2)
	t = sim.fighters[1]
	for k in t.hitlag + t.stun:
		_step(N, N)
	_step(N, InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_eq(t.state, S.JUMPSQUAT, "a jump comes out on the step the stun ends")


func test_no_parry_right_after_a_block() -> void:
	var land := _land_step()
	var t: Fighter = sim.fighters[1]
	for gap in [0, 1, 2, 3]:  # frames of shield held after the shieldstun ends, before letting go
		_ftilt_on(0)
		t = sim.fighters[1]
		var steps: int = t.hitlag + t.stun
		for k in steps - 1:
			_step(N, SH)
		for k in gap + 1:  # the stun ends on the first of these
			_step(N, SH)
		_step(N, N)
		assert_eq(t.state, S.SHIELD_DROP, "gap %d: dropping" % gap)
		assert_eq(t.parrying(), gap >= Fighter.PARRY_LOCK, "gap %d: a parry only 3 frames after the stun ends" % gap)
	assert_gt(land, 0)


func test_the_parry_is_full_size_and_carries_through_save_and_load() -> void:
	var t := _setup()
	t.shield_hp = 1000
	t.state = S.SHIELD_DROP
	t.state_frame = 0
	assert_true(t.parrying())
	assert_eq(t.shield_circle().z, sim.tuning.shield_size * Fighter.SUB, "the parry bubble is always full size")
	t.parried = 1
	t.parry_lock = 2
	var saved := sim.save_state()
	t.parried = 0
	t.parry_lock = 0
	sim.load_state(saved)
	assert_eq([t.parried, t.parry_lock], [1, 2], "both new fields are in the saved state (rollback)")


## The owner: "the perfect parry window needs to be the same as smash ult", then "just make it harder to get". A
## shield tapped for one frame stays up SHIELD_MIN frames, then drops; the hit on drop frame d (1 = the drop's
## first step) parries for d up to parry_frames and is a plain hit after. With Ultimate's 5, frames 1-5 parry and 6
## does not; with the default 3, frames 1-3 and not 4.
func test_a_tapped_shield_parries_only_inside_the_window() -> void:
	var land := _land_step()
	for window: int in [5, 3]:
		for d in range(1, window + 2):
			_setup()
			sim.tuning.parry_frames = window
			_step(N, N)  # as _ftilt_on, the shield not up yet
			_start_ftilt()
			var tap: int = land - Fighter.SHIELD_MIN - (d - 1)  # the shield goes up on this step, drops SHIELD_MIN later
			var e := {}
			for k in range(1, 40):
				_step(N, SH if k == tap else N)
				e = _event()
				if not e.is_empty():
					break
			var want: String = "parry" if d <= window else "hit"
			assert_eq(e.get("type"), want, "window %d, drop frame %d" % [window, d])



## Decision 86: the parrying fighter is intangible through his own freeze, so a third player cannot poke him in it;
## he is hittable again from his first free step.
func test_the_parry_is_intangible_through_its_freeze() -> void:
	var land := _land_step()
	var r: Array = _ftilt_on(land - 2)
	assert_eq(r[1].get("type"), "parry")
	var t: Fighter = sim.fighters[1]
	var frozen: int = t.hitlag
	assert_gt(frozen, 0)
	assert_true(t.intangible(), "on the parry's frame")
	for k in frozen:
		_step(N, N)
		assert_true(t.intangible(), "frozen step %d" % (k + 1))
	_step(N, N)
	assert_false(t.intangible(), "his first free step")
