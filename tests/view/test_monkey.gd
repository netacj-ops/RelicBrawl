extends GutTest
## Blackbeard's monkey (view/monkey_props.gd): which of its strips shows, and that every drawing of his says where it sits.


func test_away_from_him_it_flies_clings_falls_runs_and_climbs() -> void:
	assert_eq(MonkeyProps.away("monkey", 7, -1, false, false), ["pet_fly", 7])
	assert_eq(MonkeyProps.away("monkey_on", 10, -1, true, true), ["pet_on", 10])
	assert_eq(MonkeyProps.away("monkey_home", 5, 46, true, true), ["pet_home", 5])
	assert_eq(MonkeyProps.away("monkey_home", 5, 46, false, false), ["pet_miss", 5], "it struck nobody")
	assert_eq(MonkeyProps.away("monkey_home", 50, 46, false, true), ["pet_run", 4])
	assert_eq(MonkeyProps.away("monkey_home", 50, 46, true, true), ["pet_climb", 4])


func test_every_strip_is_there_and_every_drawing_has_its_seat() -> void:
	var who := FramePlayer.new("pirate")
	autofree(who)
	for strip: String in MonkeyProps.STRIPS.values() + ["pet_sit", "pet_hug", "pet_home", "pet_miss", "pet_run", "pet_climb"]:
		assert_true(who.anims.has(strip), strip)
	for anim: String in who.anims:
		if not anim.begins_with("pet_"):
			assert_eq(who.anims[anim].get("seat", []).size(), int(who.anims[anim].frames), anim)
	var props := FighterProps.make(who)
	autofree(props)
	assert_true(props is MonkeyProps)
