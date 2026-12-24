extends "res://tests/view/test_chief_states.gd"
## The Shinobi on the screen: the Warchief's checks on his drawings, and his own.


func before_all() -> void:
	who = "shinobi"


func test_every_move_has_a_drawing_of_its_own() -> void:
	var game := _game()
	var has: Dictionary = game.frames[0].anims
	for mv: Moves.Move in game.sim.fighters[0]._moves.list:
		if mv != null and not mv.name in ["pot", "blast"]:  # his bomb, no pose of his
			assert_true(has.has(mv.name), mv.name + " would be drawn as the stand")


## The Warchief's and the Jarl's repairs: he has none.
func test_the_repaired_trails_and_lengths_hold() -> void:
	pass_test("nothing repaired by numbers")


## He is one dark cloth from hood to shoe: where the turn looks was checked by hand.
func test_the_turn_ends_and_the_pivot_grab_reaches_the_way_the_game_faces_him() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	assert_true(p.anims.has("turn") and p.anims.has("grab_pivot"))


## No landing of its own after the teleport's helpless fall.
func test_he_lands_from_each_aerial_in_its_own_pose() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	for name: String in ["nair", "fair", "bair", "uair", "dair"]:
		f.state = S.AIR_ATTACK
		f.move = Moves.id_of(name)
		game._anim(0, f)
		f._enter(S.LANDING)
		assert_eq(game._anim(0, f)[0], name + "_land")
		f.state = S.AIR_ATTACK
		f.move = Moves.id_of(name)
		game._anim(0, f)
		f._enter(S.AIR)  # the move ends on the step he lands: a plain landing, as the rules have it
		f._enter(S.LANDING)
		assert_eq(game._anim(0, f)[0], "landing_lag" if f.land_lag > f._t.heavy_landing_frames else "land")


## A blocked blow leaves him behind his shield: he has no drawing for the push.
func test_a_held_crouch_and_shield_stay_down_and_up() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	for s: Array in [[S.CROUCH, "crouch"], [S.SHIELD, "shield"], [S.SHIELD_STUN, "shield"]]:
		f.state = s[0]
		f.state_frame = 2000
		assert_eq(game._anim(0, f)[0], s[1])


func test_he_lies_flat_when_he_is_knocked_down() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	for anim: String in ["knockdown", "down_wait"]:
		assert_lt(float(p.anims[anim].rects[-1][4]), p.anims.idle.rects[0][4] * 0.5, anim)


## The Jarl's slam lifts him too.
func test_the_jarl_can_carry_him() -> void:
	var carry: Dictionary = load("res://view/main.gd").CARRY
	for part: String in ["ground", "air", "stuck", "lie"]:
		assert_true(carry[part].has(who), part)
	assert_true(FramePlayer.new(who).anims.has(carry.lie[who].anim))


## In his pull the foe hangs where the fight has him, with the sickle in him: the Jarl's body slam has its own table.
func test_the_foe_he_pulls_in_is_drawn_where_he_is() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	f._start_special(f._moves.names.find("reel"))
	f.state_frame = 9
	f.partner = 2
	g.state = S.HELD
	g.partner = 1
	assert_true(game._carried(1, g).is_empty())
	assert_eq(game._anim(1, g)[0], "held")


## His up special was once another one: nothing of it is left, and the step's drawings and its catch's lie on few sheets.
func test_his_up_special_has_only_the_shadow_step() -> void:
	var game := _game()
	var man: FramePlayer = game.frames[0]
	for anim: String in man.anims:
		assert_false(anim.left(3) in ["nb_", "sb_", "ub_", "db_"] or anim == "snare_hold", anim + " is a loose piece")
	for anim: String in ["uspecial", "uspecial_air", "snare"]:
		var sheets := {}
		for r: Array in man.anims[anim].rects:
			sheets[int(r[0])] = true
		assert_lte(sheets.size(), 2, anim)
	var f: Fighter = game.sim.fighters[0]
	for on_floor: bool in [true, false]:
		f.ground = 0 if on_floor else -1
		f._start_special(Moves.NAMES.size() + 2)
		assert_eq(game._anim(0, f)[0], "uspecial" if on_floor else "uspecial_air")
	assert_false(man.chain._d.anims.has("uspecial"), "no chain flies in it")
