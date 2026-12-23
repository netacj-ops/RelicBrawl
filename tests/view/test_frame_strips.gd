extends GutTest
## Overhaul stream 12: view/frame_player.gd's strip cache, strips wrapped into rows, the sim-clock tremble, the pixel
## rounding and the slash's own colours; view/doll_player.gd's tremble.


func test_a_second_player_of_a_fighter_loads_no_file() -> void:
	FramePlayer._cache.erase("ronin")
	var before := FramePlayer.loads
	add_child_autofree(FramePlayer.new("ronin"))
	assert_gt(FramePlayer.loads, before, "the first one reads his manifest and strips")
	before = FramePlayer.loads
	var second := FramePlayer.new("ronin")
	add_child_autofree(second)
	assert_eq(FramePlayer.loads, before, "the second reads nothing")
	assert_true(second.play("fsmash", 0))


## strips.py wraps a strip into rows of "cols" cells: drawing i is at column i % cols, row i / cols.
func test_a_wrapped_strip_shows_each_drawing_from_its_row() -> void:
	for who: String in ["gladiator"]:  # the last fighter with strips
		var p := FramePlayer.new(who)
		add_child_autofree(p)
		var cols: int = p._cols
		assert_eq(cols, 16, who + ": 16 cells of 256 px a row")
		for anim: String in p.anims:
			var e: Dictionary = p.anims[anim]
			var n := int(e.frames)
			p.play(anim, int(e.len) - 1)
			var last := FramePlayer.frame_at(e, int(e.len) - 1)
			assert_eq(p.region_rect, Rect2(last % cols * 256, last / cols * 160, 256, 160), "%s %s" % [who, anim])
			assert_true(p.texture.get_width() <= 4096 and p.texture.get_height() <= 4096, "%s %s fits 4096" % [who, anim])
			assert_eq(p.texture.get_height(), ceili(n / 16.0) * 160, "%s %s: one row per 16 drawings" % [who, anim])
	var r := FramePlayer.new("gladiator")
	add_child_autofree(r)
	var fs: Dictionary = r.anims.fsmash
	assert_gt(int(fs.frames), 16, "his fsmash has a second row")
	var t := 0
	while FramePlayer.frame_at(fs, t) < 16:
		t += 1
	r.play("fsmash", t)
	assert_eq(r.region_rect, Rect2(0, 160, 256, 160), "drawing 16 is the second row's first cell")


func test_a_broken_strip_names_itself() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/gladiator/gladiator.json"))
	man.anims.idle.png = "no_such_strip.png"
	man.anims.fsmash.frames = int(man.anims.fsmash.frames) + 16
	var got := FramePlayer.load_strips("res://art/frames/gladiator", man)
	assert_false(got.strips.has("idle"))
	assert_false(got.strips.has("fsmash"))
	assert_true(got.strips.has("run"), "the good strips still load")
	assert_eq(got.errors.size(), 2)
	assert_string_contains(got.errors[0], "res://art/frames/gladiator/no_such_strip.png")
	assert_string_contains(got.errors[0], "missing")
	assert_string_contains(got.errors[1], "fsmash")


func test_the_charge_tremble_follows_the_sim_clock() -> void:
	var p := FramePlayer.new("gladiator")
	add_child_autofree(p)
	var seen: Array[float] = []
	for clock: int in [0, 1, 2, 3, 4, 4, 4]:
		p.position = Vector2(100, 50)
		p.play("fsmash", 5, true, true, clock)
		seen.append(p.position.x - 100.0)
	assert_eq(seen, [1.0, 1.0, -1.0, -1.0, 1.0, 1.0, 1.0], "the same frame gives the same offset; no change while it holds")
	p.position = Vector2(100, 50)
	p.play("fsmash", 5, false, true, 2)
	assert_eq(p.position, Vector2(100, 50), "no tremble when not charging")
	p.position = Vector2(100, 50)
	assert_true(p.play("fsmash", 5, true), "the clock is optional (main.gd as it is)")


func test_play_rounds_x_and_y_the_same_way() -> void:
	var p := FramePlayer.new("gladiator")
	add_child_autofree(p)
	p.position = Vector2(10.6, 20.6)
	p.play("idle", 0)
	assert_eq(p.position, Vector2(11, 21))
	p.position = Vector2(10.4, 20.4)
	p.play("idle", 0)
	assert_eq(p.position, Vector2(10, 20))


## A mirror match's second player is tinted and blinks while invincible; his slash keeps the weapon's colours.
func test_the_slash_keeps_its_colours_under_the_tint_and_blink() -> void:
	var p := FramePlayer.new("ronin")
	add_child_autofree(p)
	assert_not_null(p.slash)
	if p.slash == null:
		return
	p.slash_untinted = true  # as main.gd sets it
	p.modulate = Color(0.75, 0.6, 0.9, 0.5)  # main.gd alt_tint() for player 2, half see-through on a blink frame
	p._process(0.0)
	var seen: Color = p.modulate * p.slash.modulate
	for k in 4:
		assert_almost_eq(seen[k], 1.0, 0.0001, "channel %d is white" % k)
	p.modulate = Color.WHITE
	p._process(0.0)
	assert_eq(p.slash.modulate, Color.WHITE)
	var title := FramePlayer.new("ronin")
	add_child_autofree(title)
	title.modulate = Color(0.86, 0.8, 0.88, 0.5)
	title._process(0.0)
	assert_eq(title.slash.modulate, Color.WHITE, "off the fight his grade and fade stay on the slash")


func test_the_doll_trembles_on_the_sim_clock() -> void:
	var player := DollPlayer.new("gladiator")
	add_child_autofree(player.doll)
	for i in DollPlayer.BLEND + 1:
		player.show("no_such_animation", 0.0)
	var pelvis := player.doll.joints["pelvis"] as Node2D
	var xs: Array[float] = []
	for clock: int in [0, 2, 2, 2, 4]:
		player.show("no_such_animation", 0.0, true, clock)
		xs.append(pelvis.position.x)
	assert_almost_eq(xs[0] - xs[1], 2.0, 0.001, "1 px right on clock 0, 1 px left on clock 2: %s" % [xs])
	assert_eq([xs[2], xs[3], xs[4]], [xs[1], xs[1], xs[0]], "same clock, same offset: %s" % [xs])
