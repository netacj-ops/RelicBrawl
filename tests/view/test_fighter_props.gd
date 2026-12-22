extends GutTest
## What the game draws beside a fighter (view/fighter_props.gd): the thrown axe, the line and its hook, the ancestor.

const S := Fighter.State

var _who: FramePlayer
var _props: FighterProps
var _sim: Sim


func before_each() -> void:
	_who = autofree(FramePlayer.new("chief"))
	_props = FighterProps.make(_who)
	add_child_autofree(_props)
	_sim = Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["chief", "gladiator"]), "colosseum")


func _show(anim: String, frame: int) -> void:
	_props.show_for(_sim.fighters[0], Vector2(400, 300), anim, _sim.fighters[0].state_frame, _who.anims[anim], frame)


func _move(name: String) -> int:
	return _sim.fighters[0]._moves.names.find(name)


func test_only_a_fighter_with_the_pieces_has_props() -> void:
	assert_not_null(_props)
	assert_null(FighterProps.make(autofree(FramePlayer.new("gladiator"))))


func test_the_axe_flies_where_the_sim_has_it() -> void:
	var f: Fighter = _sim.fighters[0]
	_show("idle", 1)
	assert_false(_props._loose.visible, "none thrown")
	f.shot = 1
	f.shot_left = 10
	f.shot_x = 100 * Fighter.SUB
	f.shot_y = 50 * Fighter.SUB
	f.shot_dir = -1
	_show("idle", 2)
	assert_true(_props._loose.visible)
	assert_eq(_props._loose.position, Vector2(200, 100), "the view is twice the sim's px")
	assert_eq(_props._loose.scale.x, -1.0)


func test_the_ancestor_comes_with_a_coup_smash_only_and_leaves_after_it() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.ATTACK
	f.move = _move("fsmash")
	f.state_frame = 25
	_show("fsmash", 10)
	assert_false(_props.back.visible, "no coup, no ancestor")
	f.ghost = 1
	_show("fsmash", 11)
	assert_true(_props.back.visible)
	assert_true(_props.mist, "mist as he comes")
	_show("fsmash", 12)
	assert_false(_props.mist, "once")
	assert_lt(_props.back.modulate.a, 0.8, "never solid")
	f.state = S.IDLE
	f.ghost = 0
	_show("idle", 13)
	assert_true(_props.back.visible, "he goes in steps")
	for n in FighterProps.STEP_OUT:
		_show("idle", 14 + n)
	assert_false(_props.back.visible)


func test_a_pause_holds_the_ancestor_still() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.ATTACK
	f.move = _move("fsmash")
	f.state_frame = 25
	f.ghost = 1
	_show("fsmash", 10)
	_show("fsmash", 11)
	var a: float = _props.back.modulate.a
	for n in 20:
		_show("fsmash", 11)
	assert_eq(_props.back.modulate.a, a)


func test_the_line_runs_from_his_hand_to_the_hook() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.SPECIAL
	f.move = _move("uspecial")
	var mv: Moves.Move = f._moves.get_move(f.move)
	f.state_frame = mv.line_at + 1
	f.hook_x = 260 * Fighter.SUB
	f.hook_y = 90 * Fighter.SUB
	_show("uspecial", 5)
	assert_true(_props._hook.visible)
	assert_eq(_props._rope[-1], Vector2(520, 180), "the hook's place")
	_show("idle", 6)
	assert_false(_props._hook.visible)
	assert_eq(_props._rope.size(), 0)


## Every drawing of a strip that holds the line has its hand in the table, or the rope would hang from an old one.
func test_every_line_drawing_has_its_hand() -> void:
	for anim: String in FighterProps.HANDS:
		assert_eq(FighterProps.HANDS[anim].size(), int(_who.anims[anim].frames), anim)


## The down smash strikes in front, then behind: the ancestor repeats the blow that landed, on its side.
func test_the_ancestor_turns_to_the_side_the_down_smash_hit() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.ATTACK
	f.move = _move("dsmash")
	f.ghost = 1
	f.state_frame = 9
	f.hitlag = 12
	f.hit_mask = Fighter.LANDED | 2
	_show("dsmash", 5)
	assert_true(_props.back.visible)
	assert_eq(_props.back.scale.x, float(-f.facing), "his drawing strikes behind")
	f.state_frame = 2
	f.hitlag = 0
	_show("dsmash", 6)
	f.state_frame = 20
	_show("dsmash", 7)
	assert_eq(_props.back.scale.x, float(f.facing))


## The reviewers' four: the hook at his fist, the tossed axe in every frame his hand is empty, no third axe, streaks at the axes.
func test_the_pieces_stay_at_his_hands_and_axes() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.SPECIAL
	f.move = _move("uspecial")
	for k in 11:
		f.state_frame = k
		_show("uspecial", 10 + k)
		assert_eq(_props._hook.visible, k >= 7, "ground, frame %d" % k)
	f.state = S.AIR_ATTACK
	f.move = _move("uair")
	for k in range(6, 19):
		f.state_frame = k
		_show("uair", 30 + k)
		assert_eq(_props._loose.visible, k > 7 and k < 17, "up air, frame %d" % k)
	f.shot = 1
	f.shot_left = -6
	_show("nspecial", 60)
	assert_true(_props._arm.visible, "his ancestor hands it over in the throw")
	_show("idle", 61)
	assert_false(_props._arm.visible, "not to a man with both axes")
	f.state_frame = 5
	f.facing = -1
	_show("sspecial", 62)
	assert_eq(_props._lines, [Vector2(453, 243), Vector2(453, 264)] as Array[Vector2])
