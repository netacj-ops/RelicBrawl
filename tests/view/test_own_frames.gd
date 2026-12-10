extends GutTest
## Every state draws the fighter's own frames, never the paper doll (which is the Gladiator's). The owner, on the live
## game: "also the samuri edge wobble and when he gets poped for the daze he turns into the gladiator". A state whose
## drawing is missing shows his own nearest one (main.gd STAND_FOR).

const S := Fighter.State


func test_every_state_draws_the_fighters_own_frames() -> void:
	var states: Array = main_states()
	for name: String in ["gladiator", "ronin"]:
		var game: Node2D = load("res://view/main.tscn").instantiate()
		add_child_autofree(game)
		game.count = 2
		game.picks = PackedStringArray([name, name, name, name])
		game._restart()
		var f: Fighter = game.sim.fighters[0]
		for s: int in states:
			f.state = s
			f.state_frame = 5
			game._place(0)
			var what: String = "%s in %s" % [name, S.keys()[s]]
			assert_true(game.frames[0].visible, what + ": his drawn frames")
			assert_false(game.dolls[0].doll.visible, what + ": not the doll")
			assert_eq(game.frames[0].warrior, name, what)


## Every state main.gd draws by name, plus the shield break (the "pop" before the daze) and the edge wobble.
func main_states() -> Array:
	var out: Array = (load("res://view/main.gd") as GDScript).get_script_constant_map().ANIMS.keys()
	for s: int in [S.SHIELD_BREAK, S.TEETER, S.DIZZY, S.IDLE]:
		if not s in out:
			out.append(s)
	return out
