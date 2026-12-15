extends GutTest
## view/hud.gd's drawing, written down instead of painted: what lies over what, and that the key hint keeps to the
## 960 px screen (the full audit's VIEW-5).

## The longest pad line main.gd's _pad_hint() makes with four real pads: 1236 px at the hint's size 12.
const FOUR_PADS := "Gamepads: P1 Nintendo Switch Pro Controller,  P2 Nintendo Switch Pro Controller,  P3 Nintendo Switch Pro Controller,  P4 Nintendo Switch Pro Controller   (another joins with any button; Start restarts after a win)"


## A HUD that writes its drawing calls down instead of making them.
class Recorder extends Hud:
	var calls: Array = []

	func _arrow(i: int) -> void:
		calls.append(["arrow", i])

	func _meter(i: int) -> void:
		calls.append(["meter", i])

	func _band(_r: Rect2, _alpha := 0.5) -> void:
		pass

	func _text(at: Vector2, s: String, size: int, _colour: Color, _outline := Color.BLACK, _font: Font = null) -> void:
		calls.append(["text", at, s, size])


func _hud(fighters: int) -> Recorder:
	var hud := Recorder.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(fighters, 1, 3)
	return hud


## With 3 or 4 fighters the meters stand where a fighter falling beside a ledge has his arrow (the bottom edge, view x
## 104 to 280 and 680 to 856 with 4). Each arrow was drawn before its own meter, so the meter covered it.
func test_the_arrows_are_drawn_over_the_meters() -> void:
	var hud := _hud(4)
	hud._paint()
	var order := PackedStringArray()
	for c: Array in hud.calls:
		order.append(c[0])
	assert_eq(" ".join(order), "meter meter meter meter arrow arrow arrow arrow")


## Every line of the key hint ends inside the screen's 10 px margin: the pad line with four long pad names too, smaller
## if it must be. A line that fits keeps the hint's size, 12.
func test_every_hint_line_fits_the_screen() -> void:
	var hud := _hud(4)
	hud.hint = true
	hud.pad_hint = FOUR_PADS
	var font: Font = hud._font
	for case: Array in [[false, true], [true, true], [false, false]]:  # [online, F1 on]: without F1, the pad line alone
		var online: bool = case[0]
		hud.online = online
		hud.debug = case[1]
		hud.calls.clear()
		hud._paint()
		var lines := 0
		for c: Array in hud.calls:
			if c[0] != "text":
				continue
			lines += 1
			var right: float = c[1].x + font.get_string_size(c[2], HORIZONTAL_ALIGNMENT_LEFT, -1, c[3]).x
			assert_lte(right, Hud.VIEW.x - 10.0, "size %d ends at %.0f px: %s" % [c[3], right, c[2]])
			if c[2] != FOUR_PADS:
				assert_eq(c[3], 12, "it fits at 12: %s" % c[2])
		assert_eq(lines, 3 if hud.debug else 2, "keyboard 1's keys and the pads (MVP 2.5); with F1 the dev keys too")


## The name tags go under the meters, which a fighter low on the screen has his tag behind (asked: not over the cards).
class TagRecorder extends Recorder:
	func _tag(i: int) -> void:
		calls.append(["tag", i])


func test_the_tags_are_drawn_under_the_meters() -> void:
	var hud := TagRecorder.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(4, 1, 3)
	hud._paint()
	var order := PackedStringArray()
	for c: Array in hud.calls:
		order.append(c[0])
	assert_eq(" ".join(order), "tag tag tag tag meter meter meter meter arrow arrow arrow arrow")


## A respawning fighter is hidden for RESPAWN_GONE frames, then drawn on his platform coming down (main.gd _place()):
## his tag was shown all along at the point he lands on, up to 240 px under him.
func test_a_respawning_fighters_tag_rides_his_platform() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[0]
	f.x = 240 * Fighter.SUB
	f.y = 220 * Fighter.SUB
	assert_eq(hud.tag_tip(0), Vector2(480, (220 - 40) * 2 - Hud.TAG_LIFT), "standing: just over his head")
	f.state = Fighter.State.RESPAWN
	f.state_frame = Fighter.RESPAWN_GONE - 1
	assert_false(hud.tag_tip(0).is_finite(), "not drawn yet: no tag")
	f.state_frame = Fighter.RESPAWN_GONE
	assert_eq(hud.tag_tip(0).y, (220 - 40 - Hud.respawn_lift(f)) * 2 - Hud.TAG_LIFT, "on the platform, over his head")
	f.state = Fighter.State.OUT
	assert_false(hud.tag_tip(0).is_finite(), "out: no tag")


## Under the camera (main.gd sets `world`) the tag stays over his head: the merge of names and the camera put it where
## the fixed screen would have had him.
func test_a_tag_follows_the_cameras_view() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[0]
	f.x = 240 * Fighter.SUB
	f.y = 220 * Fighter.SUB
	hud.world = Transform2D(0.0, Vector2(3, 3), 0.0, Vector2(-240, -258))  # zoom 1.5 on the middle, as FightCamera gives
	var head: Vector2 = hud.world * Vector2(240, 220 - 40)
	assert_eq(hud.tag_tip(0), Vector2(head.x, head.y - Hud.TAG_LIFT), "over his head in the zoomed view")
	f.x = 60 * Fighter.SUB  # off the zoomed view's left edge: the arrow's turn, no tag
	assert_false(hud.tag_tip(0).is_finite())


## His tag shows exactly while he has no arrow: once any part of his body box leaves the view, the arrow (the visual
## audit: half off the edge with no marker).
func test_a_tag_shows_exactly_while_his_body_is_in_view() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[1]
	f.x = 100 * Fighter.SUB
	f.y = 60 * Fighter.SUB  # the body box's top 8 px down the screen
	assert_true(hud.tag_tip(1).is_finite())
	assert_eq(hud.arrow(1).size(), 0)
	f.y = 30 * Fighter.SUB  # his middle on screen, the top of his box above it
	assert_false(hud.tag_tip(1).is_finite())
	assert_eq(hud.arrow(1).size(), 3, "the arrow as soon as part of him is off")
	f.y = 60 * Fighter.SUB
	f.x = 470 * Fighter.SUB  # half off the right edge
	assert_eq(hud.arrow(1).size(), 3)


## The owner: hide the tags during the victory poses.
func test_no_tags_once_someone_has_won() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[0]
	f.x = 240 * Fighter.SUB
	f.y = 220 * Fighter.SUB
	assert_true(hud.tag_tip(0).is_finite())
	hud.sim.fighters[1].lives = 0
	hud.sim.fighters[1].state = Fighter.State.OUT
	assert_eq(hud.sim.winner(), 0)
	assert_false(hud.tag_tip(0).is_finite(), "the winner's pose shows clear")


## The hint is for each fight's first 10 s (MVP 2.5): nothing after, unless F1 is on.
func test_the_hint_is_gone_after_the_first_seconds_unless_f1_is_on() -> void:
	var hud := _hud(2)
	for case: Array in [[false, false, 0], [false, true, 3], [true, false, 2]]:  # [hint, F1, text lines]
		hud.hint = case[0]
		hud.debug = case[1]
		hud.calls.clear()
		hud._paint()
		assert_eq(hud.calls.filter(func(c: Array) -> bool: return c[0] == "text").size(), case[2], str(case))


## The owner's screenshot: "CPU" and "P1" overlapped with the fighters together. A later tag that would overlap an
## earlier one goes up past it.
func test_tags_of_fighters_together_do_not_overlap() -> void:
	var hud: Hud = autofree(Hud.new())
	add_child(hud)
	hud.sim = Sim.new(3, 1, 3)
	for i in 3:
		var f: Fighter = hud.sim.fighters[i]
		f.spawn(240 + i * 4, 220)
		f.state = Fighter.State.IDLE
	hud.world = Transform2D(0.0, Vector2(2, 2), 0.0, Vector2.ZERO)
	hud.tags = PackedStringArray(["P1", "CPU", "P3"])
	for i in 3:
		for j in i:
			assert_false(hud.tag_plate(i).intersects(hud.tag_plate(j)), "tags %d and %d" % [j, i])
	assert_lt(hud.tag_plate(2).position.y, hud.tag_plate(1).position.y, "stacked upward")
	remove_child(hud)


## Attack audit #36 and the visual audit: the respawn platform comes down inside the screen, with room for his tag
## and a margin. From a spawn point 56 px down, his head never rises within RESPAWN_HEADROOM of the top, and he still
## comes down onto his point.
func test_the_respawn_platform_comes_down_on_screen() -> void:
	var f := Fighter.new()
	f.y = 56 * Fighter.SUB
	f.state = Fighter.State.RESPAWN
	for sf in range(Fighter.RESPAWN_GONE, Fighter.RESPAWN_WAIT + 1):
		f.state_frame = sf
		assert_gte(56.0 - Hud.respawn_lift(f) - Fighter.HEIGHT_PX, 0.0, "frame %d: his head on screen" % sf)
	f.y = 120 * Fighter.SUB
	for sf in range(Fighter.RESPAWN_GONE, Fighter.RESPAWN_WAIT + 1):
		f.state_frame = sf
		assert_gte(120.0 - Hud.respawn_lift(f) - Fighter.HEIGHT_PX, Hud.RESPAWN_HEADROOM, "frame %d: room for the tag" % sf)
	assert_eq(Hud.respawn_lift(f), 0.0, "down on his point")
	f.state_frame = Fighter.RESPAWN_WAIT - 3
	assert_gt(Hud.respawn_lift(f), 0.0, "still coming down just before")


## The visual audit: the win banner said "PLAYER 2 WINS" while the results said "RONIN WINS". Both name him one way.
func test_the_win_banner_names_the_winner_as_the_results_do() -> void:
	var names := PackedStringArray(["gladiator", "ronin"])
	var tags := PackedStringArray(["P1", "CPU"])
	assert_eq(ResultsScreen.fighter_name(names, tags, 1), "Ronin")
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["ronin", "ronin"]), tags, 1), "CPU Ronin", "a mirror match")
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(), tags, 1), "Player 2", "no fighters named: as before")
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["", ""]), tags, 0), "Player 1")


## The meter name is drawn in the gap before the portrait. A ten-letter name after the fighter does not fit.
func test_a_long_meter_name_stops_before_the_portrait() -> void:
	var hud := _hud(2)
	assert_eq(hud._fit("Jump"), 12, "the hint still picks a size")
	var room := Hud.METER.x - 70.0
	assert_eq(hud._clip("Gladiator  CPU", 13, room), "Gladiator  CPU", "a short card name is left whole")
	var wide := "Gladiator  WWWWWWWWWW"
	var cut := hud._clip(wide, 13, room)
	assert_ne(cut, wide)
	assert_true(cut.ends_with(".."), cut)
	assert_lte(hud._font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, room, "the cut name stops before the bust")
	assert_gt(hud._font.get_string_size(wide, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, room, "the full name would run under it")

