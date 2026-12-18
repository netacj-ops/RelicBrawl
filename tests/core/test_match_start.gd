extends GutTest
## The match start (core/fighter.gd START_WAIT): for the fight's veil nobody acts, and a button held through it, as
## from the results' Again, is no fresh press after it. Sim state, so a rollback or a replay holds the same frames.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK


func _sim() -> Sim:
	var sim := Sim.new(2, 1, 2, Tuning.new(), Fixture.moves())
	for f: Fighter in sim.fighters:
		f.start_wait = Fighter.START_WAIT
	return sim


static func _attacking(f: Fighter) -> bool:
	return f.state == S.ATTACK or f.state == S.AIR_ATTACK


func test_a_button_held_from_the_start_does_nothing_under_the_veil_or_after_it() -> void:
	var sim := _sim()
	for k in Fighter.START_WAIT + 20:
		sim.step(PackedInt32Array([ATTACK, InputFrame.NEUTRAL]))
		assert_false(_attacking(sim.fighters[0]), "frame %d: a held Attack is no press" % sim.frame)
	assert_eq(sim.fighters[0].start_wait, 0)


func test_a_press_after_the_wait_acts_and_one_under_it_does_not() -> void:
	var sim := _sim()
	sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	sim.step(PackedInt32Array([ATTACK, InputFrame.NEUTRAL]))
	assert_false(_attacking(sim.fighters[0]), "a fresh press under the veil")
	while sim.frame < Fighter.START_WAIT:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	sim.step(PackedInt32Array([ATTACK, InputFrame.NEUTRAL]))
	assert_true(_attacking(sim.fighters[0]), "the first frame after it: the press acts")


func test_the_wait_is_saved_and_loaded_with_the_rest() -> void:
	var sim := _sim()
	for k in 5:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	var saved := sim.save_state()
	for k in 30:
		sim.step(PackedInt32Array([ATTACK, InputFrame.NEUTRAL]))
	sim.load_state(saved)
	assert_eq(sim.fighters[0].start_wait, Fighter.START_WAIT - 5)
