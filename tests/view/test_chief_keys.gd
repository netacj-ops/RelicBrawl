extends GutTest
## The Warchief's own effects online and in a crowd (view/effects.gd _again(), _crowded()): a rollback's re-steps show them
## once, and his move dust takes no place from sparks or from the dash and landing dust everyone has.

const S := Fighter.State
const SUB := Fighter.SUB

class Ear extends Sfx:
	var heard: Array = []

	func play(slot: String, _who: int, _frame: int, _x: float, _db := 0.0, _pitch := 1.0) -> void:
		heard.append(slot)

var fx: Effects
var ear: Ear
var f: Fighter
var none: Array[Dictionary] = []


func before_each() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["chief", "gladiator"]), "colosseum")
	fx = Effects.new()
	fx.names = PackedStringArray(["chief", "gladiator"])
	fx.stage = sim.stage
	add_child_autofree(fx)
	ear = Ear.new()
	fx.sound.queue_free()
	fx.sound = ear
	fx.add_child(ear)
	f = sim.fighters[0]
	f.x = 200 * SUB
	f.y = sim.stage.floor_y
	f.ground = 0
	f.state = S.IDLE
	fx.step(none, [f], 100)


func _kinds() -> Array:
	return fx._fx.map(func(e: Dictionary) -> String: return e.kind)


func _do(move: String, at: int) -> void:
	f.move = f._moves.names.find(move)
	f.state = S.ATTACK if f.move < Moves.NAMES.size() else S.SPECIAL
	f.state_frame = at


func test_the_hooks_bite_the_axes_whirr_and_the_mist_come_once_after_a_rollback() -> void:
	_do("haul", 0)
	f.ground = -1
	for line in [1, 0, 1]:  # bitten, taken back, bitten again two frames on
		f.line = line
		fx.step(none, [f], 110 + line)
	assert_eq([ear.heard, _kinds()], [["metal_tick", "clank"], ["rebound", "edge_slip"]])
	f.line = 0
	fx.step(none, [f], 140)
	f.line = 1
	fx.step(none, [f], 141)
	assert_eq(ear.heard.count("metal_tick"), 2, "a later bite is a new one")
	ear.heard.clear()
	f.line = 0
	f.state = S.IDLE
	f.shot = 1
	f.shot_left = 20
	for age in [1, 2, 3, 1, 2, 16, 18, 16, 17]:  # back over its start and over its second turn
		f.shot_age = age
		fx.step(none, [f], 200 + age)
	assert_eq(ear.heard, ["whiff_light", "whiff_light"], "one whirr a turn, also when the turn's first frame was jumped over")
	f.shot = 0
	f.ground = 0
	fx._fx.clear()
	for frame in [300, 303, 330]:
		fx.mist(0, f, frame)
	assert_eq(_kinds(), ["mist_pale", "mist_pale"], "303 is the same mist")


func test_move_dust_comes_once_and_not_lost_when_its_frame_is_jumped_over() -> void:
	_do("fsmash", 13)
	fx.step(none, [f], 110)
	fx._fx.clear()
	for row: Array in [[16, 113], [12, 113], [15, 114], [16, 115]]:  # the dust is on 15; back to 12; over it again
		f.state_frame = row[0]
		fx.step(none, [f], row[1])
	assert_eq(_kinds(), ["land_dust"])
	f.state = S.JUMPSQUAT
	fx.step(none, [f], 150)
	f.state = S.IDLE
	fx.step(none, [f], 150)
	f.state = S.JUMPSQUAT
	fx.step(none, [f], 152)
	assert_eq(_kinds().count("footstool_puff"), 1)


func test_move_dust_takes_no_place_from_sparks_dash_or_landing_dust() -> void:
	for k in Effects.MAX_FX:
		fx._sheet(["dash_dust", "land_dust", "hit_strong"][k % 3], Vector2.ZERO)
	var before: Array = fx._fx.duplicate()
	fx._puff(0, f, 0.0, "dash_dust")
	fx.mist(0, f)
	assert_eq(fx._fx, before, "no room: his is left out")
	fx._fx.pop_back()
	fx._puff(0, f, 0.0, "dash_dust")
	assert_true(fx._fx[-1].has("dust"))
	fx._sheet("dash_dust", Vector2.ZERO)
	assert_eq([fx._fx.size(), fx._fx.any(func(e: Dictionary) -> bool: return e.has("dust"))], [Effects.MAX_FX, false], "and his goes first")


## Held back, the first blow's trail fades out and none stands in the air; the second's comes with the second blow.
func test_the_trail_of_a_held_forward_smash() -> void:
	var main := preload("res://view/main.gd")
	_do("fsmash", 18)
	assert_eq(main.trail_frame(f), -1)
	f.state_frame = 19
	var seen: Array = []
	for d in 6:
		f.delay = d
		seen.append(main.trail_frame(f))
	assert_eq(seen, [-1, 20, 21, -2, -2, -2])
	f.state_frame = 21
	assert_eq(main.trail_frame(f), -2, "let go: not the old one again")
	f.state_frame = 22
	assert_eq(main.trail_frame(f), -1)
	var who: FramePlayer = autofree(FramePlayer.new("chief"))
	who.play("fsmash", 19, false, true, 0, 21)
	assert_true(who.slash.visible)
	var cell := who.slash.region_rect
	who.play("fsmash", 21, false, true, 0)
	assert_eq(who.slash.region_rect, cell)
	who.play("fsmash", 19, false, false, 0, -2)
	assert_false(who.slash.visible)


func test_his_jump_hook_touch_and_ledge_attack_have_trails() -> void:
	var who: FramePlayer = autofree(FramePlayer.new("chief"))
	for row: Array in [["ledge_attack", 22], ["double_jump", 8], ["uspecial_air", 6], ["uspecial", 8], ["touch", 5], ["touch_air", 5]]:
		who.play(row[0], row[1], false, false)
		assert_true(who.slash.visible, row[0])
