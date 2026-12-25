extends GutTest
## The Highlander on the screen: his trails and ghosts end with their drawings, each flame bursts where he steps on it, and the
## one he pins lies on his back.

const Main := preload("res://view/main.gd")
const S := Fighter.State
const WHO := "celtic_champion"


func test_nothing_outlasts_its_drawing() -> void:
	var p := FramePlayer.new(WHO)
	add_child_autofree(p)
	assert_gt(p._slashes.size(), 30)
	for key: String in p._slashes:
		var s: Dictionary = p._slashes[key]
		var anim := key.trim_suffix("_back")
		assert_true(ResourceLoader.exists("res://art/fx/%s/%s" % [WHO, s.file]), key)
		assert_true(p.anims.has(anim), key)
		if not s.has("loop") and p.anims.has(anim):
			assert_lte(int(s.start) + int(s.frames) * int(s.ticks), int(p.anims[anim].len), key)


func test_each_flame_bursts_where_he_steps_on_it() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([WHO, "knight"]))
	var fx := Effects.new()
	fx.names = PackedStringArray([WHO, "knight"])
	fx.stage = sim.stage
	add_child_autofree(fx)
	assert_eq(Main.OWN_FX[WHO], [fx.moving.sheets.hl_ghost1.path], "read ahead")
	var f: Fighter = sim.fighters[0]
	f.state = S.SPECIAL
	f.move = f._moves.names.find("uspecial")
	var burst := {}
	for t in 40:
		f.state_frame = t
		f.y -= Fighter.SUB
		fx.moving.follow(sim.fighters)
		for b: Dictionary in fx.moving._bursts:
			if String(b.rule.sheet).begins_with("hl_ghost") and not burst.has(b.rule.sheet):
				burst[b.rule.sheet] = [t, b.at.y == float(f.y) / Fighter.SUB]
	assert_eq(burst, {"hl_ghost1": [8, true], "hl_ghost2": [21, true], "hl_ghost3": [34, true]})


func test_the_pinned_one_lies_on_his_back() -> void:
	for foe: String in ["knight", "monk"]:
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game.count = 2
		game.picks[0] = WHO
		game.picks[1] = foe
		game._restart()
		var f: Fighter = game.sim.fighters[0]
		var t: Fighter = game.sim.fighters[1]
		f.state = S.SPECIAL
		f.move = f._moves.names.find("pin")
		t.state = S.HELD
		t.partner = 1
		f.state_frame = 4
		assert_eq(game._anim(1, t)[0], "held")
		f.state_frame = 12
		assert_eq(game._anim(1, t)[0], "lying" if foe == "monk" else "down_wait")
