extends GutTest
## The match start's countdown (core/sim.gd start_left, decision 45): 3, 2, 1 for a second each with every input
## locked, then GO. A button held through the count, as from the results' Again, is no fresh press on GO. Sim state,
## so a rollback or a replay holds the same frames; a sim nobody gave a count (tests, tools) has none.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK
const LOCKED := Sim.START_COUNT - Sim.GO_FRAMES


func _sim(rules: MatchRules = null) -> Sim:
	var sim := Sim.new(2, 1, 2, Tuning.new(), Fixture.moves(), PackedStringArray(), "", 0, rules)
	sim.start_left = Sim.START_COUNT
	return sim


## Handicap (MatchRules.start): a fighter's damage at the start and again after every fall. Off unless the rules name it.
func test_a_handicap_is_his_damage_at_the_start_and_after_each_fall() -> void:
	assert_eq(_sim().fighters[1].percent, 0, "none without rules")
	var sim := _sim(MatchRules.from_dict({"start": [0, 80]}))
	assert_eq([sim.fighters[0].percent, sim.fighters[1].percent], [0, 80000], "80 % for player 2")
	for k in LOCKED + 2:
		sim.step(PackedInt32Array([N, N]))
	assert_eq(sim.fighters[1].percent, 80000, "through the count")
	var f: Fighter = sim.fighters[1]
	f.y = sim.stage.blast_bottom + Fighter.SUB
	f.ground = -1
	f.state = S.AIR
	sim.step(PackedInt32Array([N, N]))
	assert_eq([f.lives, f.state, f.percent], [1, S.RESPAWN, 80000], "back with his handicap")
	var short := _sim(MatchRules.from_dict({"start": [300]}))
	assert_eq([short.fighters[0].percent, short.fighters[1].percent], [300000, 0], "a seat the list does not name starts at 0")
	var stamina := _sim(MatchRules.from_dict({"start": [0, 80], "mode": MatchRules.Mode.STAMINA}))
	assert_eq(stamina.fighters[1].percent, 0, "a stamina match has none")


static func _attacking(f: Fighter) -> bool:
	return f.state == S.ATTACK or f.state == S.AIR_ATTACK


func test_the_count_is_three_seconds_then_go() -> void:
	assert_eq([LOCKED, Sim.GO_FRAMES], [180, 40], "3, 2, 1 at 60 frames each, then GO")
	assert_eq(Sim.new(2).start_left, 0, "no count unless the match sets one")
	var sim := _sim()
	for k in Sim.START_COUNT + 5:
		assert_eq(sim.start_left, maxi(Sim.START_COUNT - k, 0))
		sim.step(PackedInt32Array([N, N]))


func test_a_button_held_through_the_count_does_nothing_in_it_or_on_go() -> void:
	var sim := _sim()
	for k in Sim.START_COUNT + 20:
		sim.step(PackedInt32Array([ATTACK, N]))
		assert_false(_attacking(sim.fighters[0]), "frame %d: a held Attack is no press" % sim.frame)


func test_no_input_acts_before_go_and_a_press_on_go_does() -> void:
	var sim := _sim()
	var walk := InputFrame.pack(InputFrame.JUMP, 127, 0)
	var at := [sim.fighters[1].x, sim.fighters[1].y]
	for k in LOCKED:
		sim.step(PackedInt32Array([ATTACK if k % 7 == 3 else N, walk if k % 5 < 3 else N]))
		assert_false(_attacking(sim.fighters[0]), "frame %d: a press in the count" % k)
		assert_eq([sim.fighters[1].x, sim.fighters[1].y, sim.fighters[1].ground], [at[0], at[1], 0], "frame %d: nobody moves" % k)
	sim.step(PackedInt32Array([N, N]))  # the first GO frame, with nothing held
	sim.step(PackedInt32Array([ATTACK, N]))
	assert_true(_attacking(sim.fighters[0]), "GO: the press acts")


func test_a_press_on_the_very_frame_of_go_acts() -> void:
	var sim := _sim()
	for k in LOCKED:
		sim.step(PackedInt32Array([N, N]))
	assert_eq(sim.start_left, Sim.GO_FRAMES)
	sim.step(PackedInt32Array([ATTACK, N]))
	assert_true(_attacking(sim.fighters[0]))


func test_the_count_is_saved_and_loaded_with_the_rest() -> void:
	var sim := _sim()
	for k in 5:
		sim.step(PackedInt32Array([N, N]))
	var saved := sim.save_state()
	for k in 30:
		sim.step(PackedInt32Array([ATTACK, N]))
	sim.load_state(saved)
	assert_eq(sim.start_left, Sim.START_COUNT - 5)
	var other := Sim.new(2, 1, 2, Tuning.new(), Fixture.moves())
	other.load_state(saved)
	assert_eq(other.checksum(), sim.checksum(), "a fresh sim takes the count from the state")
