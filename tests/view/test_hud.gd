extends GutTest
## view/hud.gd's drawing, written down instead of painted: what lies over what, and that the key hint keeps to the
## 960 px screen (the full audit's VIEW-5).

## The longest pad line main.gd's _pad_hint() makes with four real pads: wider than the screen at the hint's size 12.
const FOUR_PADS := "Gamepads: P1 Nintendo Switch Pro Controller,  P2 Nintendo Switch Pro Controller,  P3 Nintendo Switch Pro Controller,  P4 Nintendo Switch Pro Controller   (another joins with any button; Start skips to the results after a win)"


## A HUD that writes its drawing calls down instead of making them.
class Recorder extends Hud:
	var calls: Array = []

	func _arrow(i: int) -> void:
		calls.append(["arrow", i])

	func _signs_hint() -> void:
		pass

	func _meter(i: int) -> void:
		calls.append(["meter", i])

	func _band(_r: Rect2, _alpha := 0.5) -> void:
		pass

	func _text(at: Vector2, s: String, size: int, _colour: Color, _outline := Color.BLACK, _font: Font = null) -> void:
		calls.append(["text", at, s, size])

	func _pop(_at: Vector2, s: String, size: int, _colour: Color, age: int) -> void:
		calls.append(["pop", s, size, age])

	func _figures(_at: Vector2, _s: String, _big: bool, _colour: Color) -> void:
		pass

	func _fx(_fx_name: String, _at: Vector2, _age: int, _zoom := 1.0) -> void:
		pass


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


## The pause camera (FightCamera.Look) sets `look`: the cards, the arrows and the key hint go, its own line stands at the foot.
func test_the_pause_camera_hides_the_cards_and_the_key_hint() -> void:
	var hud := _hud(2)
	hud.hint = true
	hud.look = FightCamera.Look.PAD_HINT
	hud._paint()
	var kinds := PackedStringArray()
	for c: Array in hud.calls:
		kinds.append(c[0])
	assert_eq(" ".join(kinds), "text", "no meters, no arrows or lenses, one line of text")
	assert_eq(hud.calls[-1][2], "Move: stick   Zoom: shoulders   Back: Special")
	assert_gt(hud.calls[-1][1].y, 500.0, "at the foot")


## Every line of the key hint ends inside the screen's 10 px margin: the pad line with four long pad names too, smaller
## if it must be. A line that fits keeps the hint's size, 12.
func test_every_hint_line_fits_the_screen() -> void:
	var hud := _hud(4)
	hud.hint = true
	hud.pad_hint = FOUR_PADS
	var font: Font = hud._font
	for case: Array in [[false, true], [true, true]]:  # [online, F1 on]; without F1 it is signs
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
		assert_eq(lines, 3, "keyboard 1's keys, the dev keys and the pads")
	assert_eq(Hud.signs(0).size(), 7, "every action of keyboard 1 has its sign and room for it")


func test_the_key_signs_of_a_pad_and_of_changed_keys() -> void:
	Bindings.reset(0)
	Bindings.device(0, "keys").binds.left = ["key:%d" % KEY_KP_4, "key:%d" % KEY_LEFT]
	Bindings.device(0, "keys").binds.right = ["key:%d" % KEY_KP_6]
	assert_eq(MovesList.keys(0, "move", 2), PackedStringArray(["Num 4", "Num 6"]), "the first of each side, whole")
	InputReader.seats[0] = 0
	assert_eq(MovesList.keys(0, "smash", 2), PackedStringArray(["R stick"]), "the right stick smashes")
	assert_eq(MovesList.keys(0, "shield", 2), PackedStringArray(["LT", "RT"]))
	assert_eq(Hud.signs(0).size(), 7, "all of a pad's have room")
	Bindings.device(0, "pad").right_stick = "tilt"
	assert_eq(MovesList.keys(0, "smash", 2).size(), 0)
	InputReader.seats[0] = -1
	Bindings.reset(0)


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


## Review bot-net #11: online, a fighter eased after a rollback is drawn off his sim position for a few frames; his
## name plate goes with the drawn body (main.gd hands its _shown_pos over as `shown`), not with the sim.
func test_a_tag_follows_where_the_fighter_is_drawn() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[0]
	f.x = 240 * Fighter.SUB
	f.y = 220 * Fighter.SUB
	hud.shown = func(i: int) -> Vector2: return Vector2(hud.sim.fighters[i].x, hud.sim.fighters[i].y) / float(Fighter.SUB) + Vector2(20, 0)
	assert_eq(hud.tag_tip(0), Vector2(520, (220 - 40) * 2 - Hud.TAG_LIFT))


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
	f.x = 476 * Fighter.SUB  # part off the right edge
	assert_eq(hud.arrow(1).size(), 3)
	f.x = 470 * Fighter.SUB  # touching it, all of his 14 px body in view: no arrow over him (wave1 review #2)
	assert_eq(hud.arrow(1).size(), 0)
	assert_true(hud.tag_tip(1).is_finite())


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
	for case: Array in [[false, false, 0], [false, true, 3], [true, false, 0]]:  # [hint, F1, text lines; the hint alone is signs]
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
	var bots: Array[bool] = [false, true]
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["ronin", "ronin"]), tags, 1, bots), "CPU Ronin", "a mirror match")
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(), tags, 1), "Player 2", "no fighters named: as before")
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["", ""]), tags, 0), "Player 1")


## The fight display's pictures: whoever can be picked has his head and his sign, three cells each, and the figures
## the display draws hold every letter its numbers, places and scores need.
func test_every_fighter_has_his_head_his_sign_and_the_figures_he_needs() -> void:
	for id: String in Sim.fighter_list():
		assert_eq((load(Hud.BUST % id) as Texture2D).get_size(), Hud.BUST_SIZE * Vector2(3, 1), id)
		assert_eq((load(Hud.STOCK % id) as Texture2D).get_size(), Vector2(Hud.SIGN * 3.0, Hud.SIGN), id)
	for words: String in Array(ResultsScreen.PLACES) + ["OUT", "HP", "+-×0123456789", ".%"]:
		for ch in words.to_upper():
			assert_true(ch in Hud.FIGURES, ch)
	for steps in Hud.FIGURE_STEPS:
		assert_eq(steps.size(), Hud.FIGURES.length())
	assert_eq(Hud.FIGURE_ART.get_width(), Hud.FIGURES.length() * 48)
	var hud := _hud(4)
	assert_lt(69.0 + hud._span("999", true) + 1.0 + hud._span(".0%", false), 192.0, "the widest number ends before the next card")


## The meter name is drawn in the gap before the portrait. A ten-letter name after the fighter does not fit.
func test_a_long_meter_name_stops_before_the_portrait() -> void:
	var hud := _hud(2)
	assert_eq(hud._fit("Jump"), 12, "the hint still picks a size")
	var room := Hud.METER.x - 70.0
	assert_eq(hud._clip("Gladiator  CPU", 13, room), "Gladiator  CPU", "a short card name is left whole")
	var wide := "Gladiator  WWWWWWWWWW"
	var cut := hud._clip(wide, 13, room)
	assert_ne(cut, wide)
	assert_true(cut.ends_with("…"), cut)
	assert_lte(hud._font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, room, "the cut name stops before the bust")
	assert_gt(hud._font.get_string_size(wide, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, room, "the full name would run under it")


## Eight in a crowd: each tag was worked out again for every one above it, 65 to 85 ms a frame.
func test_a_crowd_of_eight_works_each_tag_out_once() -> void:
	var hud := _hud(8)
	hud.tags = PackedStringArray(["P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8"])
	for i in 8:
		hud.sim.fighters[i].spawn(240 + i * 2, 220)
		hud.sim.fighters[i].state = Fighter.State.IDLE
	var asked: Array[int] = []
	hud.shown = func(i: int) -> Vector2:
		asked.append(i)
		return Vector2(240 + i * 2, 220)
	var top: Rect2 = hud.tag_plate(7)
	assert_eq(asked, [0, 1, 2, 3, 4, 5, 6, 7] as Array[int])
	for j in 7:
		assert_false(top.intersects(hud.tag_plate(j)), "tags %d and 7" % j)


## The review: a fighter whose box pokes off while his middle is 14+ px inside got a zero-area arrow, so no marker.
## Eight in a crowd: each tag was worked out again for every one above it, 65 to 85 ms a frame.
func test_a_crowd_of_eight_works_each_tag_out_once() -> void:
	var hud := _hud(8)
	hud.tags = PackedStringArray(["P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8"])
	for i in 8:
		hud.sim.fighters[i].spawn(240 + i * 2, 220)
		hud.sim.fighters[i].state = Fighter.State.IDLE
	var asked: Array[int] = []
	hud.shown = func(i: int) -> Vector2:
		asked.append(i)
		return Vector2(240 + i * 2, 220)
	var top: Rect2 = hud.tag_plate(7)
	assert_eq(asked, [0, 1, 2, 3, 4, 5, 6, 7] as Array[int])
	for j in 7:
		assert_false(top.intersects(hud.tag_plate(j)), "tags %d and 7" % j)


func test_a_fighter_half_off_the_screen_gets_an_arrow_with_area() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[1]
	for spot: Vector2i in [Vector2i(476, 60), Vector2i(100, 30), Vector2i(5, 200)]:  # right, top, left: middle in view
		f.x = spot.x * Fighter.SUB
		f.y = spot.y * Fighter.SUB
		var tri: PackedVector2Array = hud.arrow(1)
		assert_eq(tri.size(), 3, str(spot))
		if tri.size() == 3:
			var area: float = absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) / 2.0
			assert_gt(area, 0.0, "%s: a triangle that shows" % spot)


## The review: a tag stacked over a tag near the top went off the screen (y -12). It stacks downward there instead.
func test_a_stacked_tag_stays_on_screen() -> void:
	var hud := _hud(3)
	hud.tags = PackedStringArray(["P1", "CPU", "P3"])
	for i in 3:
		var f: Fighter = hud.sim.fighters[i]
		f.spawn(240 + i * 4, 60)
		f.state = Fighter.State.IDLE
	for i in 3:
		assert_gte(hud.tag_plate(i).position.y, 2.0, "tag %d on screen" % i)
		for j in i:
			assert_false(hud.tag_plate(i).intersects(hud.tag_plate(j)), "tags %d and %d" % [j, i])


## The meter's jiggle is a hash of the frame and the player: the same on every client and in replays, no randf.
func test_the_percent_shake_is_the_same_every_time() -> void:
	var hud := _hud(2)
	hud.tick()
	hud.sim.fighters[0].percent += 12000
	hud.tick()
	var a: Vector2 = hud.jiggle(0)
	assert_ne(a, Vector2.ZERO, "a hit shakes the meter")
	assert_lte(maxf(absf(a.x), absf(a.y)), 5.0, "up to 5 px, sized by the hit (decision 120)")
	assert_eq(hud.jiggle(0), a, "the same offset twice")
	var source: String = FileAccess.get_file_as_string("res://view/hud.gd")
	assert_false(source.contains("randf"), "no randf in the HUD")


## The shake plays out on frames the sim stepped: under the pause panel (tick() runs, the sim does not) it holds.
func test_the_percent_shake_does_not_fade_while_paused() -> void:
	var hud := _hud(2)
	hud.tick()
	hud.sim.fighters[0].percent += 12000
	hud.tick()
	assert_eq(hud.shake_left(0), Hud.SHAKE_FRAMES)
	for k in 30:
		hud.tick()
	assert_eq(hud.shake_left(0), Hud.SHAKE_FRAMES, "paused: held")
	hud.sim.frame += 1
	hud.tick()
	assert_eq(hud.shake_left(0), Hud.SHAKE_FRAMES - 1, "a stepped frame plays one")


## Online, a mispredicted hit is rolled back and the percent drops below the value that started the shake: it stops.
func test_a_rollback_that_takes_the_hit_back_stops_the_shake() -> void:
	var hud := _hud(2)
	hud.sim.fighters[0].percent = 20000
	hud.tick()
	hud.sim.fighters[0].percent = 32000
	hud.tick()
	assert_gt(hud.shake_left(0), 0)
	hud.sim.frame += 1
	hud.sim.fighters[0].percent = 20000
	hud.tick()
	assert_eq(hud.shake_left(0), 0, "taken back: no shake")
	assert_eq(hud.jiggle(0), Vector2.ZERO)


## The edge arrows are the anchor that finds a launched fighter: the screen shake main.gd puts in `world` leaves them.
func test_the_edge_arrows_hold_still_under_the_screen_shake() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[1]
	f.x = 520 * Fighter.SUB
	f.y = 200 * Fighter.SUB
	var still: PackedVector2Array = hud.arrow(1)
	assert_eq(still.size(), 3)
	hud.shake = Vector2(7, -5)
	hud.world.origin += hud.shake
	assert_eq(hud.arrow(1), still, "arrow position equal with and without a shake")


## The meter's text: tenths cut, capped at 999.0.
func test_the_meter_text() -> void:
	assert_eq(Hud.percent_text(0), "0.0%")
	assert_eq(Hud.percent_text(78960), "78.9%")
	assert_eq(Hud.percent_text(999000), "999.0%")
	assert_eq(Hud.percent_text(1200000), "999.0%", "the cap")


## Decision 35: a lost stock starts its animation on the lives drop, plays on stepped frames only, and the card nudges.
func test_a_lost_stock_animates_from_the_lives_drop() -> void:
	var hud := _hud(2)
	hud.tick()
	assert_gt(hud.lost_age(0), Hud.LOST_FRAMES, "nothing lost yet")
	hud.sim.fighters[0].lives -= 1
	hud.tick()
	assert_eq(hud.lost_age(0), 0, "starts on the drop")
	for k in 5:
		hud.tick()
	assert_eq(hud.lost_age(0), 0, "paused: held")
	hud.sim.frame += 3
	hud.tick()
	assert_eq(hud.lost_age(0), 3)
	assert_gt(hud.lost_age(1), Hud.LOST_FRAMES, "only his")


## Online, a mispredicted KO is rolled back and his lives go back up: the falling stock stops.
func test_a_rollback_that_gives_the_stock_back_cancels_it() -> void:
	var hud := _hud(2)
	hud.tick()
	hud.sim.fighters[0].lives -= 1
	hud.tick()
	assert_eq(hud.lost_age(0), 0)
	hud.sim.frame += 1
	hud.sim.fighters[0].lives += 1
	hud.tick()
	assert_gt(hud.lost_age(0), Hud.LOST_FRAMES, "given back: no falling stock")


## Decision 34: the glint goes to the ko event's `attacker` and plays on stepped frames.
func test_the_ko_glint_goes_to_the_scorer() -> void:
	var hud := _hud(2)
	hud.tick()
	hud.heard([{"type": "ko", "player": 0, "attacker": 1}] as Array[Dictionary])
	assert_eq(hud.glint_age(1), 0, "the scorer's card glints")
	assert_gt(hud.glint_age(0), Hud.FX_FRAMES * 4, "not the KO'd one's")
	hud.tick()
	assert_eq(hud.glint_age(1), 0, "paused: held")
	hud.sim.frame += 2
	assert_eq(hud.glint_age(1), 2)


## Before the sim sends `attacker`, or with -1 (nobody hit him), nobody glints.
func test_the_ko_glint_needs_an_attacker() -> void:
	for e: Dictionary in [{"type": "ko", "player": 0}, {"type": "ko", "player": 0, "attacker": -1}]:
		var hud := _hud(2)
		hud.tick()
		hud.sim.fighters[0].lives -= 1
		hud.heard([e] as Array[Dictionary])
		hud.tick()
		for i in 2:
			assert_gt(hud.glint_age(i), Hud.FX_FRAMES * 4, "%s: no credit" % e)


## Decision 119: a card fades while a fighter stands over it, and comes back once he leaves.
func test_a_card_fades_with_a_fighter_behind_it() -> void:
	var hud := _hud(2)
	var f: Fighter = hud.sim.fighters[1]
	f.spawn(300, 200)
	f.state = Fighter.State.IDLE
	hud.tick()
	var c: Vector2 = hud.card(0).get_center() / Hud.WORLD_SCALE  # world px under card 0
	assert_eq(hud.card_alpha(0), 1.0)
	f.x = int(c.x) * Fighter.SUB
	f.y = int(c.y + 20) * Fighter.SUB
	assert_eq(hud.card_alpha(0), Hud.FADED)
	assert_eq(hud.card_alpha(1), 1.0, "the other card stays")
	f.y = int((hud.card(0).position.y - 10.0) / Hud.WORLD_SCALE) * Fighter.SUB  # standing 10 view px above it
	assert_eq(hud.card_alpha(0), 1.0, "nobody is behind it: no fade (look review #4)")
	f.y = int(c.y + 20) * Fighter.SUB
	for k in 20:
		hud.tick()
	assert_almost_eq(hud._fade[0], Hud.FADED, 0.001, "eased down")
	f.x = 300 * Fighter.SUB
	f.y = 200 * Fighter.SUB
	for k in 20:
		hud.tick()
	assert_eq(hud._fade[0], 1.0, "and back")


class StockRecorder extends Recorder:
	var stocks: Array = []

	func _stock(k: int, _at: Vector2, _colour: Color, _face: Texture2D, lost := -1.0) -> Vector2:
		stocks.append([k, lost >= 0.0])
		return Vector2.ZERO


## Look review #6 (decision 35): the lost stock breaks at any count: beside the single sign from 6 up, right of
## the five going 6 to 5.
func test_a_lost_stock_animates_at_six_lives_and_more() -> void:
	var hud := StockRecorder.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	for c: Array in [[6, [[0, false], [1, true]]], [5, [[0, false], [1, false], [2, false], [3, false], [4, false], [5, true]]]]:
		hud.stocks.clear()
		hud._lives(c[0], Vector2(100, 100), Color.RED, null, 3)
		assert_eq(hud.stocks, c[1], "%d lives left" % c[0])


## The real cards draw through a lost stock, its glint and a fade (the tests above stub the drawing out).
func test_the_cards_draw_through_a_ko() -> void:
	var hud: Hud = Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = [Color("d94040"), Color("4070d9")] as Array[Color]
	hud.sim.fighter_names = PackedStringArray(["gladiator", "ronin"])
	hud.tick()
	hud.sim.fighters[0].lives -= 1
	hud.heard([{"type": "ko", "player": 0, "attacker": 1}] as Array[Dictionary])
	for k in Hud.LOST_FRAMES + 2:
		hud.sim.frame += 1
		hud.tick()
		await get_tree().process_frame
	assert_eq(hud._sheets.get("glint", []).size(), 3, "the glint sheet loaded and drew")
	assert_eq(hud._sheets.get("burst", []).size(), 3, "the burst sheet too")


## Decision 45: 3, 2, 1 at 60 sim frames each, then GO, all read from the sim's start_left. GO shows on the frame the
## first step that acts comes (core/sim.gd locks inputs while start_left is above GO_FRAMES).
func test_the_countdown_reads_the_sims_start_left() -> void:
	for c: Array in [[220, "3", 0], [161, "3", 59], [160, "2", 0], [101, "2", 59], [100, "1", 0], [41, "1", 59], [40, "GO", 0], [1, "GO", 39], [0, "", 0]]:
		assert_eq(Hud.countdown(c[0]), [c[1], c[2]], "start_left %d" % c[0])
	var sim := Sim.new(2, 1, 3)
	sim.start_left = Sim.START_COUNT
	var n: int = InputFrame.NEUTRAL
	for k in Sim.START_COUNT - Sim.GO_FRAMES:
		sim.step(PackedInt32Array([n, n]))
	assert_eq(Hud.countdown(sim.start_left), ["GO", 0], "GO as the first free step comes")


func test_the_countdown_is_drawn_until_go_ends() -> void:
	var hud := _hud(2)
	hud.sim.start_left = Sim.START_COUNT
	hud._paint()
	assert_has(hud.calls, ["pop", "3", 72, 0], "a numeral pops in")
	hud.sim.start_left = 0
	hud.calls.clear()
	hud._paint()
	for c: Array in hud.calls:
		assert_ne(c[0], "pop", "nothing once GO is over")


## Decision 46: "GAME" 12 frames after the final KO (its burst plays first), the winner's name 30 frames after that;
## nothing before main.gd hands over the age (online: a win not yet decided). A draw says DRAW.
func test_game_shows_after_the_final_ko_and_the_name_after_it() -> void:
	var hud := _hud(2)
	hud.colours = [Color.RED, Color.BLUE] as Array[Color]
	hud.sim.fighter_names = PackedStringArray(["gladiator", "ronin"])
	hud.sim.fighters[1].lives = 0
	hud.sim.fighters[1].state = Fighter.State.OUT
	for c: Array in [[-1, false, false], [11, false, false], [12, true, false], [41, true, false], [42, true, true]]:
		hud.game_age = c[0]
		hud.calls.clear()
		hud._paint()
		var game := false
		var name := false
		for call: Array in hud.calls:
			game = game or (call[0] == "pop" and call[1] == "GAME")
			name = name or (call[0] == "text" and call[2] == "GLADIATOR WINS")
		assert_eq([game, name], [c[1], c[2]], "%d frames after the KO" % c[0])
	hud.sim.fighters[0].lives = 0
	hud.calls.clear()
	hud._paint()
	assert_has(hud.calls, ["pop", "DRAW", 64, 30], "a draw")


## Fable flow-view #8: the GAME beat fades out over BEAT_OUT ticks as the results fade in, not cut in one frame.
func test_the_game_beat_fades_out_under_the_results() -> void:
	var hud := _hud(2)
	hud.sim.fighters[1].lives = 0
	hud.sim.fighters[1].state = Fighter.State.OUT
	hud.colours = [Color.RED, Color.BLUE] as Array[Color]
	hud.game_age = Hud.NAME_AT
	hud.results = true
	var game := func() -> bool:
		hud.calls.clear()
		hud._paint()
		return hud.calls.any(func(c: Array) -> bool: return c[0] == "pop" and c[1] == "GAME")
	hud.tick()
	assert_true(game.call(), "the results' first tick: still there, fading")
	for k in Hud.BEAT_OUT:
		hud.tick()
	assert_false(game.call(), "gone once the fade is done")
	hud.results = false
	hud.tick()
	assert_true(game.call(), "a new win: back")


## The coordinator, 2026-12-23: a "2ND OUT" card showed through the win screen as it faded in.
func test_the_cards_are_gone_before_the_results_come() -> void:
	assert_eq(Hud.RESULTS_AT, preload("res://view/main.gd").RESULTS_AT)
	var hud := _hud(2)
	for c: Array in [[-1, 1.0], [Hud.RESULTS_AT - Hud.BEAT_OUT, 1.0], [Hud.RESULTS_AT - 6, 0.5], [Hud.RESULTS_AT, 0.0]]:
		hud.game_age = c[0]
		assert_eq(hud.cards_left(), c[1], "%d frames after the KO" % c[0])
	hud.banner = "SUDDEN DEATH"
	assert_eq(hud.cards_left(), 1.0, "a decider: the fight goes on")
	hud.banner = ""
	hud.game_age = 60
	hud.results = true
	assert_eq(hud.cards_left(), 0.0, "skipped to the results")


## Decision 120: the pop and the shake grow with the hit; they still play out on stepped frames.
func test_a_bigger_hit_pops_and_shakes_the_meter_more() -> void:
	var hud := _hud(2)
	hud.tick()
	hud.sim.fighters[0].percent += 2000
	hud.sim.fighters[1].percent += 20000
	hud.tick()
	assert_almost_eq(hud.shake_size(0), 2.4, 0.001, "a 2 % tap")
	assert_almost_eq(hud.shake_size(1), 5.0, 0.001, "a 20 % hit, at the cap")
	assert_almost_eq(hud.percent_scale(0), 1.05, 0.001)
	assert_almost_eq(hud.percent_scale(1), 1.2, 0.001)
	hud.sim.frame += 4
	hud.tick()
	assert_eq(hud.percent_scale(1), 1.0, "the pop is over in 4 frames")


func test_the_meter_ramp_is_warm() -> void:
	assert_eq(Hud.percent_colour(0), Color.WHITE)
	assert_eq(Hud.percent_colour(60000), Hud.RAMP[1], "gold")
	assert_eq(Hud.percent_colour(110000), Hud.RAMP[2], "ember")
	assert_eq(Hud.percent_colour(160000), Hud.RED)
	assert_eq(Hud.percent_colour(300000), Hud.MAROON)
	assert_eq(Hud.percent_colour(999000), Hud.MAROON)
	for p in range(0, 300000, 5000):
		var c: Color = Hud.percent_colour(p)
		assert_true(c.r >= c.g and c.r >= c.b, "red leads, warm, at %d" % p)


func test_the_tenths_and_the_percent_sign_are_split_off() -> void:
	assert_eq(Hud.percent_parts(78960), PackedStringArray(["78", ".9%"]))
	assert_eq(Hud.percent_parts(0), PackedStringArray(["0", ".0%"]))
	assert_eq(Hud.percent_parts(1200000), PackedStringArray(["999", ".0%"]))


## Decision 123: an OUT card shows the place he went out in, as the results will.
func test_an_out_card_shows_his_place() -> void:
	var hud := _hud(4)
	for c: Array in [[2, 100], [3, 200]]:
		hud.sim.fighters[c[0]].lives = 0
		hud.sim.fighters[c[0]].state = Fighter.State.OUT
		hud.sim.fighters[c[0]].out_frame = c[1]
	assert_eq(hud.placing(2), "4th", "out first")
	assert_eq(hud.placing(3), "3rd")


## Decision 124: the last stock pulses, from the sim's frame; not with more stocks, and not in a one-stock match.
func test_the_last_stock_pulses() -> void:
	var hud := _hud(2)
	hud.sim.frame = Hud.PULSE_FRAMES / 2
	assert_eq(hud.last_pulse(0), 0.0, "3 stocks")
	hud.sim.fighters[0].lives = 1
	assert_almost_eq(hud.last_pulse(0), 1.0, 0.001, "the last one, at the pulse's peak")
	hud.sim.frame = 0
	assert_almost_eq(hud.last_pulse(0), 0.0, 0.001, "and its low")
	var one := Hud.new()
	add_child_autofree(one)
	one.sim = Sim.new(2, 1, 1)
	one.sim.frame = Hud.PULSE_FRAMES / 2
	assert_eq(one.last_pulse(0), 0.0, "a one-stock match")


## Decision 123: two CPUs are told apart in the win line and the results by their tags.
func test_two_cpus_are_named_by_their_tags() -> void:
	var names := PackedStringArray(["ronin", "ronin", "ronin"])
	var tags := PackedStringArray(["P1", "CPU 2", "CPU 3"])
	var bots: Array[bool] = [false, true, true]
	assert_eq(ResultsScreen.fighter_name(names, tags, 2, bots), "CPU 3 Ronin")


## Fable flow-view #7: a person who typed a name starting with "CPU" was named as a CPU in a mirror match.
func test_a_person_called_cpu_something_is_named_by_his_port() -> void:
	var names := PackedStringArray(["ronin", "ronin"])
	var bots: Array[bool] = [false, false]
	assert_eq(ResultsScreen.fighter_name(names, PackedStringArray(["Neta", "CPUfan"]), 1, bots), "P2 Ronin")
	bots[1] = true
	assert_eq(ResultsScreen.fighter_name(names, PackedStringArray(["Neta", "CPU"]), 1, bots), "CPU Ronin", "a real CPU keeps his tag")


## The countdown, the GAME beat and the new meter drawn for real, through the frames.
func test_the_match_flow_draws() -> void:
	var hud: Hud = Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = [Color("d94040"), Color("4070d9")] as Array[Color]
	hud.sim.fighter_names = PackedStringArray(["gladiator", "ronin"])
	hud.sim.start_left = Sim.START_COUNT
	hud.tick()
	hud.sim.fighters[0].percent += 15000
	hud.sim.fighters[0].lives = 1
	hud.sim.frame += 1
	hud.tick()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(hud._sheets.get("ember", []).size(), 3, "the ember sheet loaded and drew")
	hud.sim.start_left = 0
	hud.sim.fighters[1].lives = 0
	hud.sim.fighters[1].state = Fighter.State.OUT
	hud.game_age = 50
	hud.tick()
	await get_tree().process_frame
	assert_eq(hud.sim.winner(), 0)


## Style audit #26: a cut name ended in two full stops; it ends in one ellipsis, which the font has.
func test_a_cut_name_ends_in_an_ellipsis() -> void:
	var hud := _hud(2)
	var cut: String = hud._clip("GLADIATOR LONGNAME", 13, 60.0)
	assert_true(cut.ends_with("\u2026") and not cut.ends_with(".."), cut)
	assert_true(Tempest.BODY.has_char(0x2026), "Alegreya draws it")


## The engine audit #2: painting is the dear part, and a slow picture takes two game steps.
func test_the_hud_is_painted_once_a_picture_not_once_a_step() -> void:
	var hud := _hud(4)
	await wait_process_frames(2)
	var painted := [0]
	hud._canvas.draw.connect(func() -> void: painted[0] += 1)
	hud.set_process(false)
	for k in 2:
		hud.tick()
		await get_tree().process_frame
	assert_eq(painted[0], 0, "a step alone paints nothing")
	hud._process(0.0)
	hud._process(0.0)
	await wait_process_frames(2)
	assert_eq(painted[0], 1)


## Swarm, menus #6: the online card's first row is in Cinzel 26 with no fit, and the longest errors ran off both edges
## of the screen. A heading too wide gives its second clause to a row of its own, and what is left shrinks to the plate.
func test_the_online_cards_heading_keeps_to_the_plate() -> void:
	var hud := _hud(2)
	var rows: PackedStringArray = hud.card_rows(PackedStringArray(["Lost the room server: join again with the same code", "Enter or Start: the menu"]))
	assert_eq(rows, PackedStringArray(["Lost the room server", "join again with the same code", "Enter or Start: the menu"]))
	assert_eq(hud.card_rows(PackedStringArray(["Room ABCD: ready"])), PackedStringArray(["Room ABCD: ready"]), "one that fits stays whole")
	var long := "YOU LOST THE CONNECTION TO THE OTHER PLAYERS"
	var size: int = hud._head_size(long)
	assert_between(size, 16, Hud.CARD_HEAD - 1, "a long heading of one clause is drawn smaller")
	assert_lte(hud._head.get_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, Hud.CARD_ROOM, "and fits")
	assert_eq(hud._head_size("GAME OVER"), Hud.CARD_HEAD, "a short one keeps its size")
