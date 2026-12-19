extends GutTest
## Fable review fixes (reviews_w2/va.md 1, 2, 4, 7; boxes-input.md 1): the KO credit lives apart from the launch, so a
## directional air dodge keeps it, and grabs and pummels set it (decision 34); nothing held through the countdown acts on
## GO, while a press in its last `buffer` frames waits for GO like any press (decision 45); Jump and a tap up together
## are one jump (decision 94).

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK
const GRAB := InputFrame.NEUTRAL | InputFrame.GRAB
const LOCKED := Sim.START_COUNT - Sim.GO_FRAMES

var sim: Sim
var f: Fighter


## A is player 0 at 220 px facing right, T player 1 at 240 facing left, both standing.
func _setup() -> Fighter:
	sim = Sim.new(2, 1, 3, Tuning.new(), Fixture.moves())
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn([220, 240][i], 200)
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
		f.facing = 1 if i == 0 else -1
	return sim.fighters[1]


func _events(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == type:
			out.append(e)
	return out


## Steps until an event of `type`; false if none in 40 steps.
func _until(type: String, a_input: int = N) -> bool:
	for k in 40:
		sim.step(PackedInt32Array([a_input if k == 0 else N, N]))
		if not _events(type).is_empty():
			return true
	return false


## T, no longer held or hit, is put past the right blast line; returns the KO event's attacker.
func _ko_attacker(t: Fighter) -> int:
	t.state = S.AIR
	t.partner = 0
	t.ground = -1
	t.hitlag = 0
	t.stun = 0
	t.x = sim.stage.blast_right + 50 * Fighter.SUB
	sim.step(PackedInt32Array([N, N]))
	var ko: Array[Dictionary] = _events("ko")
	assert_eq(ko.size(), 1)
	return int(ko[0].attacker) if not ko.is_empty() else -9


func test_a_directional_air_dodge_keeps_the_ko_credit() -> void:
	var t := _setup()
	assert_true(_until("hit", ATTACK), "A's jab hits T")
	t.state = S.AIR
	t.ground = -1
	t.y -= 60 * Fighter.SUB
	t.hitlag = 0
	t.stun = 0
	t.dodged = 0
	sim.fighters[0].hitlag = 0
	sim.step(PackedInt32Array([N, InputFrame.pack(InputFrame.SHIELD, 127, 0)]))
	assert_eq([t.state, t.dodged, t.kb_from], [S.AIR_DODGE, 2, 0], "the slide clears the launch's kb_from")
	assert_eq(_ko_attacker(t), 0, "the air dodge does not take A's KO away")


func test_a_grab_scores_the_ko() -> void:
	var t := _setup()
	assert_true(_until("grab", GRAB))
	assert_eq(_ko_attacker(t), 0, "grabbed, then off the side: A's KO, as in Ultimate")


func test_a_pummel_renews_the_ko_credit() -> void:
	var t := _setup()
	assert_true(_until("grab", GRAB))
	sim.frame += Sim.KO_CREDIT + 10  # the catch's credit has run out
	assert_true(_until("pummel", ATTACK))
	assert_eq(t.hit_frame, sim.frame - 1, "the pummel's frame")
	assert_eq(_ko_attacker(t), 0)


## Fable combat review 2b #3: the hit that breaks a shield scores the KO of its push.
func test_a_shield_break_scores_the_ko() -> void:
	var t := _setup()
	sim.step(PackedInt32Array([N, N | InputFrame.SHIELD]))
	sim.fighters[0].state = S.ATTACK
	sim.fighters[0].move = Moves.id_of("fsmash")
	sim.fighters[0].state_frame = -1
	for k in 40:
		t.shield_hp = 1000 + sim.tuning.shield_drain
		sim.step(PackedInt32Array([N, N | InputFrame.SHIELD]))
		if not _events("shield_break").is_empty():
			break
	assert_eq(_events("shield_break").size(), 1)
	assert_eq(_ko_attacker(t), 0)


func _count() -> void:
	sim = Sim.new(2, 1, 2, Tuning.new(), Fixture.moves())
	sim.start_left = Sim.START_COUNT


func test_a_stick_held_through_the_count_does_nothing_on_go() -> void:
	var cases := [[InputFrame.pack(InputFrame.SHIELD, -127, 0), "Shield and left: no roll"],
		[InputFrame.pack(InputFrame.SHIELD, 0, 127), "Shield and down: no spot dodge"],
		[InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true), "up with stick jump: no jump"],
		[InputFrame.pack(InputFrame.SHIELD, 127, 0), "Shield and right: no roll"]]
	for c: Array in cases:
		_count()
		var f: Fighter = sim.fighters[0]
		for k in LOCKED + 4:
			sim.step(PackedInt32Array([c[0], N]))
			assert_false(f.state in [S.ROLL_F, S.ROLL_B, S.SPOT_DODGE, S.JUMPSQUAT, S.AIR], "%s (step %d)" % [c[1], k])
	_count()
	var x0: int = sim.fighters[0].x
	for k in LOCKED + 2:
		sim.step(PackedInt32Array([InputFrame.pack(0, 127, 0), N]))
	assert_gt(sim.fighters[0].x, x0, "held sideways alone, he still moves off on GO")


## Pressed on step p of the count (0 = its first), held for `held` steps: does he attack on the GO step?
func _attacks_on_go(p: int, held: int) -> bool:
	_count()
	for k in LOCKED:
		sim.step(PackedInt32Array([ATTACK if k >= p and k < p + held else N, N]))
		if sim.fighters[0].state == S.ATTACK:
			return false  # never in the count
	sim.step(PackedInt32Array([ATTACK if LOCKED < p + held else N, N]))
	return sim.fighters[0].state == S.ATTACK


func test_a_press_just_before_go_waits_for_go() -> void:
	assert_true(_attacks_on_go(LOCKED - 1, 1), "tapped on the last locked frame")
	assert_true(_attacks_on_go(LOCKED - 3, 5), "pressed 3 frames before GO, held past it")
	assert_true(_attacks_on_go(LOCKED - 8, 1), "tapped 8 frames before GO: still in the 9-frame buffer")
	assert_false(_attacks_on_go(LOCKED - 9, 1), "tapped 9 frames before: run out, as anywhere else")
	assert_true(_attacks_on_go(LOCKED - 9, 20), "pressed 9 frames before and held: the hold rule keeps it")
	assert_false(_attacks_on_go(LOCKED - 30, 40), "pressed long before GO and held: nothing")


func _stand() -> void:
	sim = Sim.new(1, 1, 9, Tuning.new(), null)
	f = sim.fighters[0]
	f.spawn(240, 200)
	f.facing = 1
	for k in 10:
		sim.step(PackedInt32Array([N]))


## Steps `inputs` (Jump, stick up or both, all with stick jump on), then holds Jump and up until he is 6 steps into the
## air; returns his air jumps left.
func _jumps_after(inputs: Array) -> int:
	var both := InputFrame.pack(InputFrame.JUMP, 0, -127, InputFrame.C_NONE, true)
	for i: int in inputs:
		sim.step(PackedInt32Array([i]))
	var air := 0
	for k in 30:
		sim.step(PackedInt32Array([both]))
		air += 1 if f.ground < 0 else 0
		if air >= 6:
			break
	assert_eq(air, 6, "he left the ground")
	return f.jumps_left


func test_jump_and_a_tap_up_together_are_one_jump() -> void:
	var up := InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true)
	var jump := InputFrame.pack(InputFrame.JUMP, 0, 0, InputFrame.C_NONE, true)
	var both := InputFrame.pack(InputFrame.JUMP, 0, -127, InputFrame.C_NONE, true)
	for c: Array in [[[both], "on one frame"], [[jump, jump], "up 2 frames after Jump"], [[up], "Jump 1 frame after up"]]:
		_stand()
		assert_eq(_jumps_after(c[0]), Fighter.AIR_JUMPS, "%s: the air jump is kept" % c[1])
	_stand()
	_jumps_after([both])
	sim.step(PackedInt32Array([N]))
	sim.step(PackedInt32Array([up]))
	assert_eq(f.jumps_left, Fighter.AIR_JUMPS - 1, "a fresh tap up in the air is the air jump")
