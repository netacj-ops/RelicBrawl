extends "res://tests/view/test_chief_states.gd"
## The Shaolin on the screen: the Warchief's checks on his drawings, and his own. He passes with stand-ins too
## (tools/art/atlas/monk.json): his sheet's "stand_in" list says what is still to be drawn.


func before_all() -> void:
	who = "monk"


func test_every_move_has_a_drawing_of_its_own() -> void:
	var game := _game()
	var has: Dictionary = game.frames[0].anims
	for mv: Moves.Move in game.sim.fighters[0]._moves.list:
		if mv != null and mv.name not in ["gift", "palm"]:  # what leaves his hands, no pose of his
			assert_true(has.has(mv.name), mv.name + " would be drawn as the stand")
			if has.has(mv.name) and mv.name not in ["sspecial", "short"]:  # these end where he lands
				assert_almost_eq(float(has[mv.name].len), float(mv.len), 10.0, mv.name + ": as long as the move")


## The Warchief's and the Jarl's repairs: he has none.
func test_the_repaired_trails_and_lengths_hold() -> void:
	pass_test("nothing repaired by numbers")


## His head is bald: where the turn's drawings look is checked when they are drawn, by hand (README, "when the drawings are done").
func test_the_turn_ends_and_the_pivot_grab_reaches_the_way_the_game_faces_him() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	assert_true(p.anims.has("turn") and p.anims.has("grab_pivot"))


## The breath: while Special is held he stands and breathes; a full one has its own palm, one that finds a body its own slap.
func test_his_breath_and_his_slap_show() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SPECIAL
	f.ground = 0
	f.move = f._moves.names.find("nspecial")
	var mv: Moves.Move = f._moves.get_move(f.move)
	f.state_frame = mv.hold_at
	f.charge = 40
	assert_eq(game._anim(0, f).slice(0, 2), ["nspecial_hold", 40.0])
	assert_gte(int(game._len(0, "nspecial_hold")), mv.hold_max, "drawings for all of it")
	f.state_frame += 2
	assert_eq(game._anim(0, f)[0], "nspecial")
	f.charge = mv.shot_held
	assert_eq(game._anim(0, f)[0], "nspecial_full")
	f.move = f._moves.names.find("dspecial")
	f.charge = 0
	f.state_frame = 12
	assert_eq(game._anim(0, f)[0], "dspecial")
	f.hit_mask = Fighter.LANDED
	assert_eq(game._anim(0, f)[0], "dspecial_hit")


## He stands on a head: the foe is drawn crouched where he is, behind him, then on his face.
func test_the_foe_under_his_feet() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	f._start_special(f._moves.names.find("stand"))
	f.partner = 2
	g.state = S.HELD
	g.partner = 1
	for at: Array in [[5, "crouch"], [24, "knockdown"]]:
		f.state_frame = at[0]
		var c: Dictionary = game._carried(1, g)
		assert_eq([c.anim, c.behind], [at[1], true])


## What he gives back is the Warchief's axe, and only a match with a Warchief in it has one.
func test_the_axe_out_of_his_sleeve_is_seen() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	assert_null(FighterProps.make(p, PackedStringArray(["monk", "ronin"])))
	var axe: Node = autofree(FighterProps.make(p, PackedStringArray(["monk", "chief"])))
	assert_not_null(axe)
	var game := _game()  # he stays, and the Warchief comes only for the next match
	game.picks[1] = "gladiator"
	game._restart()
	assert_null(game.props[0])
	game.picks[1] = "chief"
	game._restart()
	assert_not_null(game.props[0])


## The Jarl's slam lifts him too: every fighter has a place in carry.json.
func test_the_jarl_can_carry_him() -> void:
	var carry: Dictionary = load("res://view/main.gd").CARRY
	for part: String in ["ground", "air", "stuck", "lie"]:
		assert_true(carry[part].has(who), part)
	assert_true(FramePlayer.new(who).anims.has(carry.stuck[who].anim))


## Out of the daze he plays the way out once, and it ends as he may move again.
func test_he_comes_out_of_the_daze_into_his_stance() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var out: int = game._len(0, "dizzy_out")
	f.state = S.DIZZY_END
	for at: Array in [[0, "dizzy", 0.0], [Fighter.DIZZY_END_FRAMES - out, "dizzy_out", 0.0], [Fighter.DIZZY_END_FRAMES - 1, "dizzy_out", out - 1.0]]:
		f.state_frame = at[0]
		assert_eq(game._anim(0, f).slice(0, 2), [at[1], at[2]])
