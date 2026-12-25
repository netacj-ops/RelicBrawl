extends GutTest
## Overhaul stream 12: view/frame_player.gd's strip cache, strips wrapped into rows, the sim-clock tremble, the pixel
## rounding and the slash's own colours; view/doll_player.gd's tremble.


func test_a_second_player_of_a_fighter_loads_no_file() -> void:
	FramePlayer._cache.erase("huscarl")
	var before := FramePlayer.loads
	add_child_autofree(FramePlayer.new("huscarl"))
	assert_gt(FramePlayer.loads, before, "the first one reads his manifest and strips")
	before = FramePlayer.loads
	var second := FramePlayer.new("huscarl")
	add_child_autofree(second)
	assert_eq(FramePlayer.loads, before, "the second reads nothing")
	assert_true(second.play("fsmash", 0))


func test_the_charge_tremble_follows_the_sim_clock() -> void:
	var p := FramePlayer.new("knight")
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
	var p := FramePlayer.new("knight")
	add_child_autofree(p)
	p.position = Vector2(10.6, 20.6)
	p.play("idle", 0)
	assert_eq(p.position, Vector2(11, 21))
	p.position = Vector2(10.4, 20.4)
	p.play("idle", 0)
	assert_eq(p.position, Vector2(10, 20))


## A mirror match's second player is tinted and blinks while invincible; his slash keeps the weapon's colours.
func test_the_slash_keeps_its_colours_under_the_tint_and_blink() -> void:
	var p := FramePlayer.new("huscarl")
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
	var title := FramePlayer.new("huscarl")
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
