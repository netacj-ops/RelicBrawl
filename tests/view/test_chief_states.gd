extends GutTest
## The Warchief on the screen: every state and every move of his shows a drawing made for it, never the calm stand, and
## the poses that are held, mirrored or stretched do what the sim does.

const S := Fighter.State

var who := "chief"  # test_jarl_states.gd runs the same on the Jarl


func _game() -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = who
	game.picks[1] = who
	game._restart()
	game.sim.start_left = 0
	return game


func test_every_state_has_a_drawing_of_its_own() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	var has: Dictionary = game.frames[0].anims
	var bad := {}
	for s: int in S.values():
		if s in [S.OUT, S.IDLE, S.ATTACK, S.AIR_ATTACK, S.SPECIAL]:  # gone, the stand itself, and the moves: the next test
			continue
		for t in [0, 3, 12, 30, 200]:
			for kind in 4:  # the grab's and the throw's kinds
				f.state = s
				f.state_frame = t
				f.grab_kind = kind if s == S.THROW else mini(kind, 2)
				f.vy = 100 if kind % 2 == 0 else -100  # falls, rises
				f.ground = -1 if s in [S.AIR, S.TUMBLE, S.HELPLESS] else 0
				f.partner = 2 if s == S.HELD else 0
				g.state = S.THROW if kind == 1 else (S.GRAB_PUMMEL if kind == 2 else S.GRAB_HOLD)
				g.hit_mask = 1 if kind == 2 else 0
				var anim: String = game._anim(0, f)[0]
				if s == S.SHIELD_DROP and not f.parrying():
					continue  # the end of a drop is a stand, for everybody
				if anim == "idle" or not has.has(anim):
					bad["%s: %s" % [S.keys()[s], anim]] = true
	assert_eq(bad.keys(), [])


func test_every_move_has_a_drawing_of_its_own() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var has: Dictionary = game.frames[0].anims
	for mv: Moves.Move in f._moves.list:
		if mv != null and mv.name != "axe":  # his axe in flight, no pose of his
			assert_true(has.has(mv.name), mv.name + " would be drawn as the stand")


func test_he_lands_from_each_aerial_in_its_own_pose() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var got: Array = []
	for name: String in ["nair", "fair", "bair", "uair", "dair"]:
		f.state = S.AIR_ATTACK
		f.move = Moves.id_of(name)
		game._anim(0, f)
		f.state = S.LANDING
		f.state_frame = 0
		got.append(game._anim(0, f)[0])
	f.state = S.HELPLESS
	game._anim(0, f)
	f.state = S.LANDING
	got.append(game._anim(0, f)[0])
	assert_eq(got, ["nair_land", "fair_land", "bair_land", "uair_land", "dair_land", "special_land"])


## Drawing k of an animation, cut from its sheet.
func _cell(p: FramePlayer, anim: String, k: int) -> Image:
	var r: Array = p.anims[anim].rects[k]
	var sheet: Image = p._sheet(p._sheets[int(r[0])]).get_image()
	if sheet.is_compressed():
		sheet.decompress()
	return sheet.get_region(Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4])))


## Where the cream feathers of his bonnet are, from his face: under 0 behind it, so he looks forward.
func _bonnet(p: FramePlayer, anim: String, k: int) -> float:
	var im := _cell(p, anim, k)
	var cream := Vector2.ZERO  # sum of x, count
	var skin := Vector2.ZERO
	for y in im.get_height() / 3:  # the head
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.9 and c.b > 0.55 and c.r > c.b:
				cream += Vector2(x, 1)
			elif c.a > 0.9 and c.r > 0.55 and c.s > 0.5 and c.h < 0.07:
				skin += Vector2(x, 1)
	return cream.x / maxf(cream.y, 1.0) - skin.x / maxf(skin.y, 1.0)


func test_the_turn_ends_and_the_pivot_grab_reaches_the_way_the_game_faces_him() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	assert_lt(_bonnet(p, "idle", 0), 0.0, "the stand looks forward")
	assert_gt(_bonnet(p, "turn", 0), 0.0, "the turn starts on the old side: the sim has turned him already")
	assert_lt(_bonnet(p, "turn", int(p.anims.turn.frames) - 1), 0.0, "and ends on the new one")
	assert_lt(_bonnet(p, "grab_pivot", 6), 0.0, "drawn with the facing turned round, so forward is behind him")
	var trail: Image = (load("res://art/fx/chief/grab_pivot.png") as Texture2D).get_image()
	if trail.is_compressed():
		trail.decompress()
	var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/chief/slash.json")).slash.grab_pivot  # the trail's own cell and anchor: its sheet is cropped (wrap_slash.py)
	assert_gt(trail.get_region(Rect2i(0, 0, int(e.cell[0]), int(e.cell[1]))).get_used_rect().position.x, int(e.anchor[0]), "and his axes' trail is on that side too")


func test_a_held_crouch_and_shield_stay_down_and_up() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var p: FramePlayer = game.frames[0]
	for s: Array in [[S.CROUCH, "crouch"], [S.SHIELD, "shield"], [S.SHIELD_STUN, "shield_stun"]]:
		f.state = s[0]
		f.state_frame = 2000
		assert_eq(game._anim(0, f)[0], s[1])
	var low: float = p.anims.crouch.rects[-1][6]  # the drawing's top, from the ground
	assert_almost_eq(low, float(p.anims.crouch.rects[mini(4, p.anims.crouch.rects.size() - 1)][6]), 12.0, "still down")
	assert_eq(p.anims.shield.rects[-1], p.anims.shield_stun.rects[-1], "a blocked hit goes back to the held shield")
	f.state = S.SHIELD
	f.state_frame = Fighter.SHIELD_MIN
	assert_eq(game._anim(0, f)[0], "shield_stun", "his arms are up already")


func test_the_rolls_move_as_long_as_the_sim_rolls() -> void:
	var has: Dictionary = (autofree(FramePlayer.new(who)) as FramePlayer).anims
	for roll: Array in [["getup_roll_f", Fighter.GETUP_ROLL_FRAMES], ["getup_roll_b", Fighter.GETUP_ROLL_FRAMES], ["ledge_roll", Fighter.ROLL_FRAMES]]:
		var e: Dictionary = has[roll[0]]
		assert_eq(int(e.len), int(roll[1]), roll[0])
		assert_gt(float(e.at[-1]), float(e.len) * 0.6, roll[0] + ": no drawing stands for most of it")


## He pulls a caught foe in once: a pummel does not play the pull again.
func test_a_pummel_leaves_the_foe_held() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.GRAB_HOLD
	f.state_frame = 0
	assert_eq(game._anim(0, f)[0], "grab_pull")
	f.state = S.GRAB_PUMMEL
	assert_eq(game._anim(0, f)[0], "grab_pummel")
	f.state = S.GRAB_HOLD
	assert_eq(game._anim(0, f)[0], "grab_hold")


## A jump off the ground against his facing shows his backward jump, and drifting forward on the way up does not swap it.
func test_a_backward_jump_has_drawings_of_its_own() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.jumps_left = 1
	f.state = S.JUMPSQUAT
	game._anim(0, f)
	f.state = S.AIR
	f.vy = -100
	f.vx = -50 * f.facing
	assert_eq(game._anim(0, f)[0], "jump_back")
	f.vx = 50 * f.facing
	assert_eq(game._anim(0, f)[0], "jump_back", "picked as he leaves the ground")
	f.vy = 100
	assert_eq(game._anim(0, f)[0], "fall")
	f.vy = -100
	f.vx = -50 * f.facing
	assert_eq(game._anim(0, f)[0], "jump", "pushed up again while he falls: not a new backward jump")
	f.vx = 50 * f.facing
	f.state = S.JUMPSQUAT
	game._anim(0, f)
	f.state = S.AIR
	f.vy = -100
	assert_eq(game._anim(0, f)[0], "jump", "forward: the jump he always had")


## The swarm's repairs that are only numbers in his manifest and trail list (tools/art/atlas/<who>.json, axe_trails.py,
## jarl_trails.py): a trail ends with its blow, and a changed animation is as long as the sim's move.
func test_the_repaired_trails_and_lengths_hold() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	var trails: Dictionary = {"chief": {"dair": 13}, "huscarl": {"double_jump": 7}}[who]
	for move: String in trails:
		assert_eq(int(p._slashes[move].frames), trails[move], move + ": no arc drawn again after the blow")
	if who == "chief":
		assert_eq(int(p.anims.ledge_jump.len), 26)
		assert_gt(int(p.anims.ledge_jump.rects[0][3]), 150, "the ledge jump starts on a full-sized drawing")
	else:
		assert_eq(int(p.anims.taunt.len), 105, "content/moves/dane_axe.json's taunt")
		assert_eq(p.anims.taunt.rects[0], p.anims.draw.rects[0], "the taunt starts by drawing the sword")
		assert_eq(p.anims.hurt_low.rects, p.anims.hurt_back.rects, "hit low on the ground he bends, he does not dive")
		assert_eq(int(p.anims.double_jump.frames), 7, "without the one drawing with the axe over his head")
		assert_eq(int(p.anims.double_jump.len), 29)


## Blown off the ground he is never drawn back on his feet in mid-air: the tumble takes over from hurt_heavy before that.
func test_a_hard_blow_goes_into_the_tumble_before_he_stands_again() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.TUMBLE
	f.ground = -1
	f.stun = 40
	var blown: int = game.BLOWN[who]
	assert_has(game.frames[0].anims.hurt_heavy.at, float(blown), "a drawing starts there: none is cut short")
	f.state_frame = blown - 1
	assert_eq(game._anim(0, f)[0], "hurt_heavy")
	f.state_frame = blown
	assert_eq(game._anim(0, f).slice(0, 2), ["tumble", 0.0], "and starts at its first drawing")
