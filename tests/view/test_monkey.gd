extends GutTest
## Blackbeard's monkey (view/monkey_props.gd): which of its strips shows, and that every drawing of his says how it holds on.

const Main := preload("res://view/main.gd")


func test_away_from_him_it_flies_clings_falls_and_runs() -> void:
	assert_eq(MonkeyProps.away("monkey", 7, -1, "pet_miss"), ["pet_fly", 7])
	assert_eq(MonkeyProps.away("monkey_on", 10, -1, "pet_home"), ["pet_on", 10])
	assert_eq(MonkeyProps.away("monkey_home", 5, 46, "pet_home"), ["pet_home", 5])
	assert_eq(MonkeyProps.away("monkey_off", 5, -1, "pet_land"), ["pet_off", 5])
	assert_eq(MonkeyProps.away("monkey_down", 5, -1, "pet_miss"), ["pet_head", 5])
	assert_eq(MonkeyProps.away("monkey_home", 5, 46, "pet_miss"), ["pet_miss", 5], "it struck nobody")
	assert_eq(MonkeyProps.away("monkey_home", 50, 46, "pet_home"), ["pet_run", 4])


func test_on_his_hand_it_grows_wild() -> void:
	var who: FramePlayer = autofree(FramePlayer.new("pirate"))
	var turns := []
	for from: int in [0, 18, 40, 60]:
		var n := 0
		for t in range(from + 1, from + 18):
			var one: Array = MonkeyProps.wild(t)
			n += int(one != MonkeyProps.wild(t - 1))
			assert_true(one[0] == "" or int(who.anims[one[0]].frames) > one[1], "%s" % [one])
		turns.append(n)
	assert_eq(MonkeyProps.wild(60), ["pet_punch", 5], "full: it bares its teeth")
	assert_gt(turns[2], turns[0])


func test_between_two_holds_it_goes_by_its_own_drawings() -> void:
	assert_eq(MonkeyProps.link("stand", "ride"), "", "the same arm")
	assert_eq(MonkeyProps.link("stand", "neck"), "pet_to_neck")
	assert_eq(MonkeyProps.link("flat", "cling"), "pet_to_arm")
	assert_eq(MonkeyProps.link("neck", "coat"), "pet_in")
	assert_eq(MonkeyProps.link("coat", "neck"), "pet_out")
	assert_eq(MonkeyProps.link("", "ride"), "pet_caught", "home, and he does not stand still")
	assert_eq(MonkeyProps.link("stand", "throw"), "")


func test_every_strip_is_there_and_every_drawing_has_its_hold() -> void:
	var who := FramePlayer.new("pirate")
	autofree(who)
	var strips: Array = MonkeyProps.STRIPS.values() + ["idle_away", "pet_home", "pet_miss", "pet_land", "pet_punch", "pet_kick", "pet_run", "pet_leap", "pet_over_idle", "pet_over_nspecial", "pet_over_nspecial_air"]
	for how: String in ["quick", "in", "out", "to_neck", "to_arm", "caught", "climb", "throw", "stand", "ride", "cling", "sit", "lean_f", "hang", "neck", "flat"]:
		strips += ["pet_" + how, "pet_" + how + "_b"]
	for strip: String in strips:
		assert_true(who.anims.has(strip), strip)
	for anim: String in who.anims:
		if not anim.begins_with("pet_"):
			assert_eq(who.anims[anim].get("seat", []).size(), int(who.anims[anim].frames), anim)
			for seat: Array in who.anims[anim].get("seat", []):
				assert_true(seat[0] in ["throw", "coat"] or who.anims.has("pet_" + String(seat[0])), "%s: %s" % [anim, seat[0]])
	var props := FighterProps.make(who)
	autofree(props)
	assert_true(props is MonkeyProps)
	assert_lte(int(who.anims.pet_climb.len) + MonkeyProps.COMES, 20, "the climb may last 20 ticks")
	assert_lte(int(who.anims.pet_quick.len), 10, "the catch 10")


func test_on_a_head_it_sits_where_the_head_is_drawn() -> void:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["pirate", "knight"]), "")
	var g: Fighter = sim.fighters[1]
	var stands: Vector2 = MonkeyProps.top_of(g)
	assert_between(g.y / 128.0 - stands.y, 60.0, 110.0, "over his feet, view px")
	g.state = Fighter.State.CROUCH
	g.state_frame = 20
	assert_gt(MonkeyProps.top_of(g).y, stands.y, "lower when he crouches")


func test_it_holds_the_ledge_as_long_as_the_pull_lasts() -> void:
	var f: Fighter = Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["pirate", "knight"]), "").fighters[0]
	var pull: Moves.Move = f._moves.get_move(f._moves.names.find("monkey_pull"))
	var who: FramePlayer = autofree(FramePlayer.new("pirate"))
	var anims: Dictionary = who.anims
	assert_eq(int(anims.pet_haul.len), pull.len)
	assert_eq(int(anims.monkey_pull.len), pull.len)


func test_outside_a_fight_he_holds_up_no_empty_fist() -> void:
	var who: FramePlayer = autofree(FramePlayer.new("pirate"))
	assert_eq(Poses.stand(who), "idle_away")
	assert_eq(Poses.stand(autofree(FramePlayer.new("knight"))), "idle")


func test_his_effects_are_read_ahead() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	fx.moving.keep(PackedStringArray(["pirate"]))
	var used: Array = []
	for s: Dictionary in fx.moving.sheets.values():
		if s.who == "pirate":
			assert_not_null(s.tex, s.path)
			if not used.has(s.path):
				used.append(s.path)
	assert_eq(Main.OWN_FX.pirate, used)
