extends GutTest
## The flying end of the Shinobi's chain (view/chain_view.gd, art/frames/shinobi/chain.json).

var man: FramePlayer


func before_each() -> void:
	man = FramePlayer.new("shinobi")
	add_child_autofree(man)


func test_every_move_with_a_flying_ball_has_a_row_a_frame() -> void:
	var m := Moves.from_file("res://content/moves/kusarigama.json")
	for move: String in ["ftilt", "fsmash", "usmash", "dsmash", "sspecial", "throw_air", "reel", "reel_air"]:
		assert_eq(man.chain._d.anims[move].size(), m.get_move(m.names.find(move)).len, move)
		assert_eq(int(man.anims[move].len), m.get_move(m.names.find(move)).len, move)


func test_it_shows_with_his_moves_only() -> void:
	man.play("fsmash", 19)
	assert_true(man.chain.visible)
	man.play("idle", 0)
	assert_false(man.chain.visible, "the ball is drawn with him there")


## However long he held it, the ball goes on from where it is, and strikes at the same place. 230 texels: let go at the far
## side, it has half a turn (some 500) to make in the few frames before the blow.
func test_let_go_the_ball_never_jumps() -> void:
	for move: String in ["fsmash", "usmash", "dsmash"]:
		var r: Dictionary = man.chain._d.release[move]
		var from := int(r.from)
		for held in range(1, 181):
			var was := man.chain.ball(move + "_charge", held, held)
			for k in int(r.over) + 2:
				var now := man.chain.ball(move, from + k, held)
				assert_lt(was.distance_to(now), 230.0, "%s held %d, frame %d" % [move, held, from + k])
				was = now
			assert_eq(was, man.chain.ball(move, from + int(r.over) + 1, 0), move)


## The ball strikes where it is drawn: its hitbox on a frame ends on the ball of that frame.
func test_the_blow_is_where_the_ball_is() -> void:
	var m := Moves.from_file("res://content/moves/kusarigama.json")
	for c: Array in [["ftilt", 11], ["ftilt", 12], ["fsmash", 19], ["fsmash", 21], ["usmash", 14], ["usmash", 16], ["dsmash", 11], ["dsmash", 19],
			["nspecial", 16], ["nspecial", 40], ["nspecial", 81], ["nspecial_air", 30], ["nspecial_air", 57]]:
		var at := man.chain.ball(c[0], c[1], 0) * float(man.body.scale.x) / 2.0
		var near := 99.0
		for h: Moves.Hitbox in m.get_move(m.names.find(c[0])).hitboxes:
			if h.first <= int(c[1]) and h.last >= int(c[1]):
				near = minf(near, at.distance_to(Vector2(h.x2, h.y2)))
		assert_lt(near, 1.5, "%s frame %d" % c)
