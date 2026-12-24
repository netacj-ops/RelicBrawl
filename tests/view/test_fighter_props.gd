extends GutTest
## What the game draws beside a fighter (view/fighter_props.gd): the thrown axe, the vulture, the ancestor.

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
	_props.hide_all()  # as main.gd does before every picture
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


## The owner, 23 Dec 2026: larger, out before the Warchief so that he is seen whole, he takes shape and then strikes.
func test_the_ancestor_of_the_counter_takes_shape_ahead_and_strikes_on_the_hits_frame() -> void:
	var f: Fighter = _sim.fighters[0]
	var man: Dictionary = _props.back.anims.anc_answer
	var first: int = f._moves.get_move(_move("answer")).hitboxes[0].first
	assert_eq(first, 10, "no later than before he was made larger")
	f.state = S.SPECIAL
	f.move = _move("answer")
	var shown := []
	for n in 5 + first + 1:  # a jab's freeze, then the answer
		f.state_frame = maxi(n - 5, 0)
		_show("answer", 100 + n)
		shown.append(_props.back.shown[1])
		assert_eq(_props.back.position, Vector2(400 + FighterProps.AHEAD * f.facing, 300))
	var sorted_ones := shown.duplicate()
	sorted_ones.sort()
	assert_eq(shown, sorted_ones, "never back")
	assert_eq(shown[4 + first], 5, "the club is on its way down")
	assert_eq(shown[5 + first], 6, "and down on the frame it hits")
	assert_gt(shown.count(2), 3, "he stands there whole before he swings, even after a jab")
	assert_true(_props._arc.visible, "with the wind of his club")
	assert_true(_props._fine[2].visible, "and the sparks of its landing")
	f.state_frame = FighterProps.PARTS
	_show("answer", 126)
	assert_eq(_props._fine[1].shown, ["anc_wisps", 0], "the wisps leave him as he tears apart")
	f.state_frame = first + int(_props.back.anims.anc_sparks.len)
	_show("answer", 127)
	assert_false(_props._fine[2].visible, "the sparks are over")
	var tall: float = -float(man.rects[2][6]) / -float(_who.anims.answer.rects[0][6])
	assert_between(tall, 1.35, 1.8, "larger than the Warchief: 1.4 times to his hair, his feathers and club above it")


func test_the_thrown_axe_trails_wind_behind_every_fighter() -> void:
	var f: Fighter = _sim.fighters[0]
	f.shot = 1
	f.shot_left = 10
	f.shot_dir = -1
	_show("idle", 2)
	assert_true(_props._trail.visible)
	assert_eq(_props._trail.position, _props._loose.position)
	assert_eq(_props._trail.scale.x, -1.0)
	assert_eq(_props._trail.get_parent(), _props, "not among what lies over the fighters")
	assert_eq(_props._fine[0].position, _props._loose.position, "and its fine flecks")
	f.shot_left = -Fighter.SHOT_REST
	_show("idle", 3)
	assert_false(_props._trail.visible, "it struck")


## The owner: with one axe in the air he must not hold two.
func test_he_shows_one_axe_while_the_other_is_out() -> void:
	var f: Fighter = _sim.fighters[0]
	assert_eq(_props.in_hand(f, "walk", 5), ["walk", 5])
	f.shot = 1
	for left in [10, -Fighter.SHOT_REST, -1]:  # in flight, stuck, on its way back
		f.shot_left = left
		for own: String in FighterProps.ONE_AXE:
			assert_eq(_props.in_hand(f, own, 5), [FighterProps.ONE_AXE[own], 5])
	for own: String in ["idle", "walk", "run", "jump", "fall", "land"]:
		var a: Dictionary = _who.anims[own]
		var b: Dictionary = _who.anims[own + "_one"]
		assert_eq(b.at, a.at.slice(0, b.frames), own + ": the same drawings at the same times")
	assert_eq(_props.in_hand(f, "fsmash", 5), ["fsmash", 5], "his blows keep their own")
	assert_eq(_props.in_hand(f, "nspecial_air", 45)[1], FighterProps.AIR_THROW - 1)


func test_the_smaller_ancestors_have_fine_marks_too() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.ATTACK
	f.move = _move("fsmash")
	f.ghost = 1
	var sparks := []
	for t in range(19, 45):
		f.state_frame = t
		_show("fsmash", 100 + t)
		if _props._fine[2].visible:
			sparks.append(t)
		if t == 20:
			assert_eq(_props._fine[1].shown, ["anc_wisps_small", 0])
	assert_eq(sparks[0], f._moves.get_move(f.move).hitboxes[-1].first, "sparks as his club strikes")
	f.state = S.IDLE
	f.ghost = 0
	_show("idle", 145)
	assert_true(_props._fine[1].visible, "and wisps as he goes")
	for n in 40:
		_show("idle", 146 + n)
	assert_false(_props._fine[1].visible or _props._fine[2].visible)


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


func _hangs(frame: int, sim_frame: int, anim := "uspecial") -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.SPECIAL if anim == "uspecial" else S.HITSTUN
	f.move = _move("uspecial")
	f.state_frame = frame
	_show(anim, sim_frame)


## The vulture dives in, holds his hands, lets go and breaks up, as in the clip (redesigns/chief/up_b_vulture).
func test_the_vulture_comes_holds_him_and_goes() -> void:
	_hangs(1, 1)
	assert_false(_props._bird.visible)
	_hangs(2, 2)
	assert_true(_props._bird.visible)
	assert_lt(_props._bird.position.x, 300.0, "from behind and above")
	var claws := Vector2(400, 300) + FighterProps.FISTS + Vector2(0, 2)
	for k in range(13, 49):
		_hangs(k, k)
		assert_almost_eq(_props._bird.position + FighterProps.CLAWS, claws, Vector2.ONE)
		assert_true(_props._claws.visible and _props._claws.position == _props._bird.position, "frame %d" % k)
		assert_almost_eq(_props._bird.modulate.a, 0.78, 0.001)
	_hangs(49, 49)
	assert_true(_props._bird.visible and not _props._claws.visible, "let go")
	for k in range(50, 74):
		_hangs(k, k)
	assert_false(_props._bird.visible, "gone before he is helpless")


## Hit in its claws he loses it at once: the last feathers, five frames. Hit or on the ledge after the throw, it goes its own way.
func test_a_hit_scatters_the_vulture() -> void:
	for k in range(40, 46):
		_hangs(k, k)
	var at: Vector2 = _props._bird.position
	_hangs(1, 46, "hit")
	assert_true(_props._bird.visible and not _props._claws.visible)
	assert_almost_eq(_props._bird.position, at, Vector2.ONE)
	assert_eq(_props._bird.body.region_rect.position, Vector2(_who.anims.vulture.rects[-1][1], _who.anims.vulture.rects[-1][2]))
	_hangs(1, 46, "hit")
	assert_true(_props._bird.visible, "a pause holds it")
	_hangs(6, 51, "hit")
	assert_false(_props._bird.visible)
	for k in range(40, 56):
		_hangs(k, 100 + k)
	_hangs(1, 156, "hit")
	assert_eq(_props._bird_t, 54, "it had let him go already")


## The box over his head is on the drawn bird in every frame it strikes.
func test_the_wings_strike_where_they_are_drawn() -> void:
	var mv: Moves.Move = _sim.fighters[0]._moves.get_move(_move("uspecial"))
	var e: Dictionary = _who.anims.vulture
	var h: Moves.Hitbox = mv.hitboxes[0]
	for k in range(h.first, h.last + 1):
		var r: Array = e.rects[FramePlayer.frame_at(e, k - FighterProps.BIRD[0])]
		var png := Image.load_from_file(ProjectSettings.globalize_path("res://art/frames/chief/sheet_%d.png" % int(r[0])))
		for p: Vector2 in [Vector2(h.x, h.y), Vector2(h.x2, h.y2)]:
			var c: Vector2 = (p * 2.0 - FighterProps.FISTS - Vector2(0, 2) + FighterProps.CLAWS) / _who._zoom - Vector2(r[5], r[6])
			assert_true(Rect2(Vector2.ZERO, Vector2(r[3], r[4])).has_point(c) and png.get_pixelv(Vector2i(c) + Vector2i(int(r[1]), int(r[2]))).a > 0.0, "frame %d, %s" % [k, p])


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


## His areas are out on both sides of the down smash, so he is drawn on both, and he goes from both.
func test_the_ancestor_is_on_both_sides_of_the_down_smash() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.ATTACK
	f.move = _move("dsmash")
	f.ghost = 1
	var ghosts: Array = f._moves.get_move(f.move).hitboxes.filter(func(h: Moves.Hitbox) -> bool: return h.ghost)
	for k in range(1, ghosts[0].first + 1):
		f.state_frame = k
		_show("dsmash", k)
		assert_true(_props.back.visible and _props._twin.visible)
		assert_eq(_props._twin.scale.x, -_props.back.scale.x)
	assert_eq(_props.back.shown, _props._twin.shown, "both strike with the areas")
	assert_eq(_props._twin_clock, FighterProps.SMACKS.anc_dsmash[0], "the club is down")
	f.state = S.IDLE
	f.ghost = 0
	_show("idle", ghosts[0].first + 1)
	assert_true(_props._twin.visible, "he goes")
	_show("idle", ghosts[0].first + 5)
	_show("idle", ghosts[0].first + 9)
	_show("idle", ghosts[0].first + 13)
	assert_false(_props._twin.visible, "gone")
	f.state = S.ATTACK
	f.move = _move("fsmash")
	f.ghost = 1
	f.state_frame = 1
	_show("fsmash", ghosts[0].first + 14)
	assert_false(_props._twin.visible, "one is enough for the others")


## The tossed axe in every frame his hand is empty, no third axe.
func test_the_pieces_stay_at_his_hands() -> void:
	var f: Fighter = _sim.fighters[0]
	f.state = S.AIR_ATTACK
	f.move = _move("uair")
	for k in range(6, 19):
		f.state_frame = k
		_show("uair", 30 + k)
		assert_eq(_props._loose.visible, k > 7 and k < 17, "up air, frame %d" % k)
		assert_false(_props._trail.visible or _props._fine[0].visible or (_props._loose.visible and _props._loose.slash.visible), "no wind round it, frame %d" % k)
	f.shot = 1
	f.shot_left = -6
	_show("nspecial", 60)
	assert_true(_props._arm.visible, "his ancestor hands it over in the throw")
	_show("idle", 61)
	assert_true(_props._arm.visible, "and as he stands with one axe")
	_show("walk", 62)
	assert_false(_props._arm.visible, "on the move he just has it again")


## The wind and the bird go with the ball, the bounce has its ring on the floor, and all but the ring ends when he is hit.
func test_the_wind_ball_has_its_drawings() -> void:
	var f: Fighter = _sim.fighters[0]
	f.ground = 0
	f.state = S.SPECIAL
	f.move = _move("sspecial")
	for k in 40:
		f.state_frame = k
		_show("sspecial", 1 + k)
		assert_eq(_props._roll.map(func(n: FramePlayer) -> bool: return n.visible), [k >= 5 and k < 32, true, true], "frame %d: the gust and the streaks, the wrap, the bird" % k)
	assert_eq([int(_who.anims.roll_wrap.len), int(_who.anims.roll_bird.len)], [f._now().len, f._now().len])
	f.move = _move("bounce")
	f.ground = -1
	f.vy = -f._now().bounce
	f.hitlag = 3
	f.state_frame = 8
	_show("bounce", 60)
	for landed in f._now().bounce_turn:  # whatever drawing he lands in, he opens at the same time and no drawing jumps
		f.charge = landed
		f.state_frame = 0
		assert_almost_eq(fmod(FighterProps.bounce_tick(f, f._now()), f._now().bounce_turn), float(landed), 0.01)
		f.state_frame = f._now().bounce_open
		assert_almost_eq(FighterProps.bounce_tick(f, f._now()), f._now().bounce_turn * 2.0, 0.01)
	f.state_frame = 8
	_show("bounce", 60)
	assert_true(_props._ring.visible)
	assert_eq(_props._roll.map(func(n: FramePlayer) -> bool: return n.visible), [false, true, true], "no streaks: he goes up")
	var at: Vector2 = _props._ring.position
	f.hitlag = 0
	f.vy = 0
	f.x += 20 * Fighter.SUB
	_show("bounce", 64)
	assert_eq(_props._ring.position, at, "it stays where he struck the floor")
	f.state = S.HITSTUN
	_show("hit", 65)
	assert_true(_props._ring.visible and not _props._roll.any(func(n: FramePlayer) -> bool: return n.visible))
	_show("hit", 69)
	_show("hit", 73)
	assert_false(_props._ring.visible)
	f.state = S.SPECIAL
	f.move = _move("sspecial")
	f.state_frame = 39
	_show("sspecial", 80)
	assert_false(_props._roll[2].visible, "it has gone from one who only falls")
