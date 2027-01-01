extends GutTest
## The fight's camera (view/fight_camera.gd, MVP §11 Track D): Ultimate's framing of every fighter, eased, inside
## the widest view; the stage's layers by their parallax; the HUD's arrows and the KO bursts from its view; even
## pixels when it zooms; and a sim that never knows it is there.

const S := Fighter.State
const FRAME := FightCamera.FRAME
const SCREEN := Rect2(0, 0, 960, 540)


## Fighters standing at these points (world px), set directly.
func _sim(points: Array) -> Sim:
	var sim := Sim.new(points.size(), 1, 3, Tuning.new())
	for i in points.size():
		_put(sim.fighters[i], points[i])
	return sim


func _put(f: Fighter, feet: Vector2) -> void:
	f.x = int(feet.x) * Fighter.SUB
	f.y = int(feet.y) * Fighter.SUB
	f.state = S.IDLE


## What a framing must show of a fighter standing at `feet`: ROOM round his centre, inside the screen.
func _room(feet: Vector2) -> Rect2:
	var centre := feet - Vector2(0, Fighter.HEIGHT_PX / 2)
	return Rect2(centre + FightCamera.ROOM.position, FightCamera.ROOM.size).intersection(FRAME)


## What never leaves the view once in it: his BODY, his centre held inside the screen.
func _body(f: Fighter) -> Rect2:
	var centre := (Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB)).clamp(FRAME.position, FRAME.end)
	return Rect2(centre + FightCamera.BODY.position, FightCamera.BODY.size).intersection(FRAME)


## The largest move of any of the view's edges from a to b.
static func _moved(a: Rect2, b: Rect2) -> float:
	var d: Vector2 = (a.position - b.position).abs().max((a.end - b.end).abs())
	return maxf(d.x, d.y)


func test_two_close_fighters_are_framed_nearer_than_two_far_ones() -> void:
	var cam := FightCamera.new()
	var close := [Vector2(220, 200), Vector2(260, 200)]
	var far := [Vector2(90, 200), Vector2(390, 200)]
	var near_view: Rect2 = cam.framing(_sim(close))
	var far_view: Rect2 = cam.framing(_sim(far))
	assert_almost_eq(near_view.size.x, FRAME.size.x / FightCamera.MAX_ZOOM, 0.001, "close: as near as it goes")
	assert_gt(far_view.size.x, near_view.size.x + 50.0, "far: wider")
	assert_lt(far_view.size.x, FRAME.size.x, "yet nearer than the whole screen")
	for pair: Array in [[near_view, close], [far_view, far]]:
		var view: Rect2 = pair[0]
		assert_almost_eq(view.size.x / view.size.y, 16.0 / 9.0, 0.0001, "the screen's shape")
		assert_true(FRAME.grow(0.001).encloses(view), "inside today's screen")
		for feet: Vector2 in pair[1]:
			assert_true(view.grow(0.001).encloses(_room(feet)), "%s framed with room round him" % feet)


func test_fighters_far_apart_get_the_widest_view() -> void:
	var cam := FightCamera.new()
	for points: Array in [[Vector2(0, 200), Vector2(480, 200)], [Vector2(240, 30), Vector2(240, 262)]]:
		cam.reset(_sim(points))
		assert_true(cam.view.is_equal_approx(FRAME), "%s: %s" % [points, cam.view])
		var k: float = SCREEN.size.x / FRAME.size.x
		assert_true(cam.transform().is_equal_approx(Transform2D(0.0, Vector2(k, k), 0.0, -FRAME.position * k)), "it fills the screen")


func test_a_fighter_past_the_blast_line_or_high_above_does_not_pull_the_view_out() -> void:
	var cam := FightCamera.new()
	var sim := _sim([Vector2(240, 200), Vector2(300, 200)])
	var flier: Fighter = sim.fighters[1]
	cam.reset(sim)
	# past the left and the right blast line, far above the top one, past a corner, below the bottom one
	for feet: Vector2 in [Vector2(-200, 150), Vector2(700, 100), Vector2(250, -400), Vector2(-300, -300), Vector2(300, 500)]:
		_put(flier, feet)
		var inside := true
		for k in 90:
			cam.follow(sim)
			inside = inside and FRAME.grow(0.001).encloses(cam.view)
		assert_true(inside, "%s: every frame inside today's screen" % feet)
		var centre := (feet - Vector2(0, Fighter.HEIGHT_PX / 2)).clamp(FRAME.position, FRAME.end)
		var at_edge := centre + Vector2(0, Fighter.HEIGHT_PX / 2)  # his feet, were he at the screen's edge nearest him
		var edge := _sim([Vector2(240, 200), at_edge])
		assert_true(cam.framing(sim).is_equal_approx(cam.framing(edge)), "%s: framed as if at the edge" % feet)
		var shown := _room(Vector2(240, 200)).merge(_room(at_edge))  # their rooms' parts on the screen
		var need := maxf(FRAME.size.x / FightCamera.MAX_ZOOM, maxf(shown.size.x, shown.size.y * 16.0 / 9.0))
		assert_almost_eq(cam.framing(sim).size.x, need, 0.001, "%s: as wide as the rooms' parts on the screen need" % feet)


func test_it_eases_yet_keeps_every_fighter_in_view() -> void:
	var cam := FightCamera.new()
	var sim := _sim([Vector2(40, 200), Vector2(440, 200)])
	cam.reset(sim)
	_put(sim.fighters[0], Vector2(220, 200))  # a cut: they stand close together at once
	_put(sim.fighters[1], Vector2(260, 200))
	var goal := cam.framing(sim)
	var before := cam.view
	for k in FightCamera.CLOSE_WAIT:
		cam.follow(sim)
	assert_almost_eq(cam.view.size.x, before.size.x, 0.01, "it waits before it closes")
	var narrowest: float = cam.view.size.x
	for k in 240:
		cam.follow(sim)
		narrowest = minf(narrowest, cam.view.size.x)
	assert_lte(_moved(cam.view, goal), FightCamera.QUIET.x + 0.5, "then it is there, but for the quiet zone")
	assert_almost_eq(cam.view.size.x, goal.size.x, 0.5, "as near as it should be")
	assert_gte(narrowest, goal.size.x - 0.01, "and never went past")
	# a launch: fighter 2 flies 10 px a frame right and 6 up, past the screen's corner, faster than the ease
	var always := true
	var most := 0.0
	for k in 40:
		before = cam.view
		_put(sim.fighters[1], Vector2(260 + 10 * (k + 1), 200 - 6 * (k + 1)))
		cam.follow(sim)
		most = maxf(most, _moved(before, cam.view))
		for f: Fighter in sim.fighters:
			always = always and cam.view.grow(0.001).encloses(_body(f))
	assert_true(always, "both fighters in view every frame")
	assert_lt(most, 25.0, "the view moves with him, never in a jump (most %.1f px a frame)" % most)


## The owner, 2026-12-30: "the screen is a little too jumpy ... a little too active".
func test_small_moves_leave_the_picture_alone() -> void:
	var cam := FightCamera.new()
	var sim := _sim([Vector2(220, 200), Vector2(260, 200)])
	cam.reset(sim)
	var before := cam.view
	_put(sim.fighters[0], Vector2(230, 192))
	_put(sim.fighters[1], Vector2(270, 192))
	for k in 60:
		cam.follow(sim)
	assert_lt(_moved(before, cam.view), 0.01, "10 px aside and 8 up: it does not pan")
	_put(sim.fighters[0], Vector2(260, 200))
	_put(sim.fighters[1], Vector2(300, 200))
	cam.follow(sim)
	assert_between(_moved(before, cam.view), 0.01, 1.0, "further: it sets off softly")


func test_a_launch_too_fast_to_follow_widens_without_a_cut() -> void:
	var cam := FightCamera.new()
	var sim := _sim([Vector2(190, 200), Vector2(250, 200)])
	cam.reset(sim)  # near: they stand close together
	var most := 0.0
	for k in 8:  # fighter 2 flies up 56 px a frame, as a strong launch did in a CPU fight (3 CPUs, seed 1, frame 2484)
		var before := cam.view
		_put(sim.fighters[1], Vector2(250, 200 - 56 * (k + 1)))
		cam.follow(sim)
		most = maxf(most, _moved(before, cam.view))
	assert_lt(most, FightCamera.CATCH_UP + 9.0, "the view widens fast but moves, never a cut (most %.1f px a frame)" % most)
	assert_true(FRAME.grow(0.001).encloses(cam.view), "inside today's screen")
	assert_gt(cam.view.size.x, FRAME.size.x / FightCamera.MAX_ZOOM + 40.0, "it has widened toward him")


## The owner, 2026-12-29: the camera "as intelligent and dynamic" as Ultimate's.
func test_a_launch_opens_the_view_before_he_is_there() -> void:
	var sim := _sim([Vector2(200, 200), Vector2(250, 200)])
	var cam := FightCamera.new()
	cam.reset(sim)
	var f: Fighter = sim.fighters[1]
	var calm: Rect2 = cam.framing(sim)
	f.state = S.TUMBLE
	f.stun = 40
	f.kb_speed = 14 * Fighter.SUB
	f.kb_angle = 3000  # up and to the right
	f.hitlag = 12
	assert_true(cam.framing(sim).is_equal_approx(calm), "in his freeze it holds")
	cam.follow(sim)
	assert_lt(cam.view.size.x, calm.size.x, "and draws a hair nearer")
	assert_lt(_moved(calm, cam.view), FightCamera.MOST, "a hair")
	f.hitlag = 0
	var goal: Rect2 = cam.framing(sim)
	assert_gt(goal.end.x, calm.end.x + 20.0, "then it heads where he will fly, though he has not moved")
	assert_true(goal.is_equal_approx(cam.framing(sim)), "read from the sim alone")
	sim.fighters[1].stun = 0
	assert_true(cam.framing(sim).is_equal_approx(calm), "a rollback that takes the blow back takes it back too")


func test_a_run_shows_more_ahead_and_a_quick_turn_does_not_sway() -> void:
	var sim := _sim([Vector2(240, 200)])
	var f: Fighter = sim.fighters[0]
	f.ground = 0
	var cam := FightCamera.new()
	cam.reset(sim)
	var middle: float = cam.framing(sim).get_center().x
	f.vx = 4 * Fighter.SUB
	for k in 60:
		cam.follow(sim)
	assert_gt(cam.framing(sim).get_center().x, middle + 25.0, "room ahead of a runner")
	cam.reset(sim)
	var most := 0.0
	for k in 60:  # a dash dance on the spot
		f.vx = 4 * Fighter.SUB * (1 if k / 6 % 2 == 0 else -1)
		cam.follow(sim)
		most = maxf(most, absf(cam.view.get_center().x - middle))
	assert_lt(most, 12.0, "there and back again: the picture hardly moves")


func test_a_crowd_is_wider_and_a_man_coming_back_has_his_ledge_in_view() -> void:
	var cam := FightCamera.new()
	var close: Array = [Vector2(220, 200), Vector2(240, 200), Vector2(260, 200), Vector2(280, 200)]
	assert_gt(cam.framing(_sim(close)).size.x, cam.framing(_sim(close.slice(0, 2))).size.x, "four, close together, are framed wider than two")
	var sim := _sim([Vector2(0, 240)])
	var left: int = sim.stage.floor_left
	sim.fighters[0].x = left - 60 * Fighter.SUB
	var goal: Rect2 = cam.framing(sim)
	assert_true(goal.has_point(Vector2(left, sim.stage.floor_y) / Fighter.SUB + Vector2(20, -20)), "the ledge and who would guard it")


func test_the_countdown_moves_in_from_the_whole_map() -> void:
	var sim := _sim([Vector2(220, 200), Vector2(260, 200)])
	var there: Rect2 = FightCamera.new().framing(sim)
	sim.start_left = Sim.START_COUNT
	var cam := FightCamera.new()
	cam.reset(sim)
	assert_true(cam.view.is_equal_approx(FRAME), "the whole map first")
	var most := 0.0
	var only_nearer := true
	while sim.start_left > Sim.GO_FRAMES:
		var before := cam.view
		sim.start_left -= 1
		cam.follow(sim)
		most = maxf(most, _moved(before, cam.view))
		only_nearer = only_nearer and cam.view.size.x <= before.size.x + 0.001
	assert_true(only_nearer, "only nearer")
	assert_lt(most, 3.0, "slowly (most %.1f px a frame)" % most)
	assert_true(cam.view.is_equal_approx(there), "there before GO")
	Transition.reduced = true
	sim.start_left = Sim.START_COUNT
	cam.reset(sim)
	var still: Rect2 = cam.view
	Transition.reduced = false
	assert_true(still.is_equal_approx(there), "reduced motion: there at once")


func test_after_a_ko_the_view_waits_a_beat_then_shows_who_stays_and_the_platform() -> void:
	var sim := _sim([Vector2(100, 200), Vector2(420, 200)])
	var cam := FightCamera.new()
	cam.reset(sim)
	var before := cam.view
	var back: Fighter = sim.fighters[1]
	back.ko(sim.stage.respawns_px[1])
	for k in FightCamera.KO_BEAT - 1:
		back.state_frame = k
		cam.follow(sim)
	assert_lt(_moved(before, cam.view), 0.5, "a beat on the place")
	back.state_frame = FightCamera.KO_BEAT
	var goal: Rect2 = cam.framing(sim)
	assert_true(goal.grow(0.001).encloses(_room(Vector2(100, 200))), "then the one still there")
	assert_true(goal.has_point(Vector2(sim.stage.respawns_px[1])), "and the platform's place, before it shows")


func test_a_great_move_gets_a_close_up_one_on_one_only() -> void:
	var widths := {}
	for what: String in ["great", "half charged", "four", "guessed", "reduced"]:
		var points: Array = [Vector2(220, 200), Vector2(255, 200), Vector2(200, 200), Vector2(280, 200)]
		var n: int = 4 if what == "four" else 2
		var sim := Sim.new(n, 1, 3, null, null, PackedStringArray(["ronin", "ronin", "ronin", "ronin"]).slice(0, n))  # his great move is the forward smash
		for i in n:
			_put(sim.fighters[i], points[i])
		var cam := FightCamera.new()
		cam.reset(sim)
		var start: float = cam.view.size.x
		var by: Fighter = sim.fighters[0]
		by.state = S.ATTACK
		by.move = Moves.NAMES.find("fsmash")
		assert_not_null(by._now(), "he swings")
		by.charge = by._t.charge_max if what != "half charged" else by._t.charge_max / 2
		by.hitlag = 20
		var f: Fighter = sim.fighters[1]
		f.state = S.TUMBLE
		f.stun = 60
		f.kb_speed = (5 if what == "great" else 14) * Fighter.SUB  # unhurt, he flies slower than a heavy blow's
		f.kb_from = 1
		f.hit_frame = 100
		f.hitlag = 20
		cam.confirmed = 99 if what == "guessed" else FightCamera.OFFLINE
		Transition.reduced = what == "reduced"
		for k in 20 - FightCamera.FLIGHT_EARLY:
			cam.follow(sim)
			assert_true(cam.view.encloses(_body(by)) and cam.view.encloses(_body(f)), "%s: both in the picture" % what)
			f.hitlag -= 1
		Transition.reduced = false
		widths[what] = cam.view.size.x / start
	assert_between(widths.great, 1.0 - FightCamera.GREAT_NEAR - 0.01, 0.8, "a clear close-up")
	assert_gt(FRAME.size.x / FightCamera.MAX_ZOOM * widths.great, FRAME.size.x / FightCamera.FINISH_ZOOM + 20.0, "the finishing blow's stays the nearer one")
	for what: String in ["half charged", "four", "guessed"]:
		assert_between(widths[what], 1.0 - FightCamera.HEAVY_NEAR - 0.001, 0.999, "%s: a heavy blow like any other" % what)
	assert_eq(widths.reduced, 1.0, "reduced motion: none")


func test_a_respawning_fighters_platform_is_framed() -> void:
	var cam := FightCamera.new()
	var sim := _sim([Vector2(150, 200), Vector2(330, 200)])
	var alone := cam.framing(_sim([Vector2(150, 200)]))
	var back: Fighter = sim.fighters[1]
	back.ko(sim.stage.respawns_px[1])  # KO'd: RESPAWN on his respawn point, his platform's spot
	assert_eq(back.state, S.RESPAWN)
	assert_true(cam.framing(sim).is_equal_approx(alone), "gone after the KO: the other alone is framed")
	back.state_frame = Fighter.RESPAWN_GONE  # the platform shows, coming down to the spot
	var spot := Vector2(sim.stage.respawns_px[1])
	var goal := cam.framing(sim)
	assert_true(goal.grow(0.001).encloses(_room(spot)), "his platform's spot with room round it")
	cam.view = alone
	cam.follow(sim)
	assert_lte(_moved(alone, cam.view), FightCamera.MOST + 0.01, "it moves toward him, never a jump")
	for k in Fighter.RESPAWN_WAIT - Fighter.RESPAWN_GONE:  # the platform's descent
		cam.follow(sim)
	assert_true(cam.view.grow(FightCamera.QUIET.x + 1.0).encloses(_room(spot)), "framed by the time it lands")
	back.state_frame = 0  # just KO'd, and now the other loses his last life: the fight stops
	sim.fighters[0].lives = 1
	sim.fighters[0].ko(sim.stage.respawns_px[0])
	assert_eq(sim.winner(), 1)
	assert_true(cam.framing(sim).is_equal_approx(cam.framing(_sim([spot]))), "the winner, shown at his point, is framed")


func test_the_arrows_point_from_the_cameras_view() -> void:
	var hud: Hud = autofree(Hud.new())
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	hud.colours = colours
	hud.sim = _sim([Vector2(100, 200), Vector2(380, 200)])
	assert_eq([hud.arrow(0).size(), hud.arrow(1).size()], [0, 0], "the fixed screen shows both")
	var cam := FightCamera.new()
	cam.view = Rect2(160, 90, 320, 180)  # zoomed in on the right
	hud.world = cam.transform()
	var tri: PackedVector2Array = hud.arrow(0)
	assert_eq(tri.size(), 3, "fighter 1 is off the camera's view, though on the fixed screen")
	if tri.size() == 3:
		assert_lt(tri[0].x, tri[1].x, "pointing left, at him")
		assert_lt(tri[0].x, 14.0, "at the view's left edge")
		assert_almost_eq(tri[0].y, (180.0 - 90.0) * 3.0, 0.01, "level with his centre on screen")
	assert_eq(hud.arrow(1).size(), 0, "fighter 2 is in view")
	hud.sim.fighters[0].ko(hud.sim.stage.respawns_px[0])  # respawning, his spot out of view
	assert_eq(hud.arrow(0).size(), 0, "none for a fighter who is gone or on his platform")


func test_the_layers_follow_by_their_parallax_and_never_show_an_edge() -> void:
	var cam := FightCamera.new()
	for id in StageView.IDS:
		var stage: StageView = autofree(StageView.new())
		stage.show_stage(id)
		var span: Rect2 = StageView.span(id)
		cam.span = span
		var most: Vector2 = FRAME.size * cam.widest() / FRAME.size.x
		var views: Array[Rect2] = []
		for size: Vector2 in [most, FRAME.size / FightCamera.MAX_ZOOM, most / 1.2, FRAME.size / FightCamera.FINISH_ZOOM]:
			for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE, Vector2(0.5, 0.5)]:
				views.append(Rect2(span.position + (span.size - size) * corner, size))
		for view in views:
			cam.view = view
			var t: Transform2D = cam.transform()
			var world := Transform2D(0.0, t.get_scale() / 2.0, 0.0, t.origin)  # main.gd's node: art px to view px
			stage.look(Rect2(view.position * 2.0, view.size * 2.0))
			for layer: StageView.Layer in stage.get_children():
				if layer.follow >= 0 or layer.wrap > 0.0:
					continue
				if id == "citadel" and layer.tex.resource_path.get_file().begins_with("weather"):
					continue  # a few still sparks, empty at the picture's edges: nothing to see end
				var raw := Rect2(layer.at, layer.cell_size())
				var drawn := raw
				if layer.move != Vector2.ZERO:  # three tiles, the middle one at most half a tile off: what they always cover
					drawn = raw.grow_individual(raw.size.x / 2.0 if layer.move.x != 0.0 else 0.0, raw.size.y / 2.0 if layer.move.y != 0.0 else 0.0,
						raw.size.x / 2.0 if layer.move.x != 0.0 else 0.0, raw.size.y / 2.0 if layer.move.y != 0.0 else 0.0)
				else:
					for piece: Array in layer.pieces():
						drawn = drawn.merge(piece[0])
				var shown: Rect2 = (world * layer.transform) * drawn
				var why := "%s %s at %s: %s" % [id, layer.tex.resource_path.get_file(), view, shown]
				# a side of its map's painting it covers, it covers in every view, and with the shake's 12 px
				var all := StageView.painted(id)
				if raw.position.x <= all.position.x and raw.end.x >= all.end.x:
					assert_true(shown.position.x <= -12.0 and shown.end.x >= SCREEN.end.x + 12.0, why)
				if raw.position.y <= all.position.y and raw.end.y >= all.end.y:
					assert_true(shown.position.y <= -12.0 and shown.end.y >= SCREEN.end.y + 12.0, why)
	# the contract: a layer takes its parallax share of the camera's move and of its zoom
	var swamp: StageView = autofree(StageView.new())
	swamp.show_stage("swamp")
	cam.view = Rect2(FRAME.end - FRAME.size / FightCamera.MAX_ZOOM, FRAME.size / FightCamera.MAX_ZOOM)  # near, bottom right
	var t: Transform2D = cam.transform()
	var zoom: float = t.get_scale().x / 2.0
	swamp.look(Rect2(cam.view.position * 2.0, cam.view.size * 2.0))
	var centre: Vector2 = cam.view.get_center() * 2.0  # in art px
	for layer: StageView.Layer in swamp.get_children():
		var p: float = layer.parallax
		var z: float = 1.0 + (zoom - 1.0) * p
		var follows := SCREEN.size / 2.0 + (centre - SCREEN.size / 2.0) * p
		var want := Transform2D(0.0, Vector2(z, z), 0.0, SCREEN.size / 2.0 - follows * z)
		var got: Transform2D = Transform2D(0.0, t.get_scale() / 2.0, 0.0, t.origin) * layer.transform
		assert_true(got.is_equal_approx(want), "parallax %.1f: %s, not %s" % [p, got, want])


## The far plates stretched to the widest view: every piece begins where the one before it ends, on screen and in the
## picture, and the band with the deck in it is drawn as painted.
func test_a_stretched_plate_has_no_gap_and_leaves_the_deck_as_it_is() -> void:
	for id in StageView.IDS:
		var stage: StageView = autofree(StageView.new())
		stage.show_stage(id)
		var plate: StageView.Layer = stage.get_child(0)
		var area := 0.0
		var whole: Rect2 = plate.pieces()[0][0]
		for p: Array in plate.pieces():
			area += (p[0] as Rect2).get_area()
			whole = whole.merge(p[0])
			for q: Array in plate.pieces():
				assert_true(p == q or not (p[0] as Rect2).grow(-0.01).intersects(q[0]), "%s: two pieces overlap" % id)
		assert_almost_eq(area, whole.get_area(), 1.0, "%s: no gap" % id)
		for y: float in [stage.stage.floor_y * 2.0 / Stage.SUB, 540.0]:
			assert_eq(StageView.Layer._drawn(y, plate.knots[1]), y, "%s: row %d stays" % [id, y])
		for x: int in [stage.stage.floor_left, stage.stage.floor_right]:
			assert_eq(StageView.Layer._drawn(x * 2.0 / Stage.SUB, plate.knots[0]), x * 2.0 / Stage.SUB, "%s: the ledges stay" % id)


func test_a_ko_bursts_on_the_edge_of_the_cameras_view() -> void:
	var fx: Effects = autofree(Effects.new())
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	fx.view = Rect2(160, 90, 320, 180)
	var events: Array[Dictionary] = [{"type": "ko", "player": 0, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 2}]
	fx.step(events)
	assert_eq([fx._fx[0].kind, fx._fx[0].at], ["ko_edge", Vector2(160, 135)], "on the view's left edge, level with him")
	assert_almost_eq(float(fx._fx[0].angle), 0.0, 0.001, "pointing straight in")
	fx.view = Rect2(200, 100, 240, 135)  # the camera moves in, as it does after a KO: the burst keeps to its edge
	assert_eq(fx._fx[0].at, Vector2(200, 135), "still on the view's left edge, level with him")
	assert_almost_eq(float(fx._fx[0].angle), 0.0, 0.001, "still pointing straight in")
	fx.view = Rect2(-150, 0, 480, 270)  # and out past where he was: never off the edge
	assert_eq(fx._fx[0].at, Vector2(-150, 135), "still on the edge")


func test_the_stage_and_the_fighters_keep_even_pixels_when_zoomed() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	var shader: Shader = load("res://view/sharp_pixels.gdshader")
	for drawn: FramePlayer in game.frames:  # fable-refine's light shader, which also samples sharp bilinear
		assert_eq([(drawn.body.material as ShaderMaterial).shader, drawn.body.texture_filter], [FramePlayer.LIGHT, CanvasItem.TEXTURE_FILTER_LINEAR])
		if drawn.slash != null and drawn.slash.material != null:  # a drawn fighter's slash is on his own sheet, in his light
			assert_eq([(drawn.slash.material as ShaderMaterial).shader, drawn.slash.texture_filter], [shader, CanvasItem.TEXTURE_FILTER_LINEAR])
	var stage_shader: Shader = (game.stage.material as ShaderMaterial).shader  # with Lighting on Full the stage's own, which samples the same way and adds the map's mood (view/lighting.gd)
	assert_true(stage_shader in [shader, Lighting.GRADE], "the stage through sharp pixels, or through its lit copy")
	assert_string_contains(stage_shader.code, "seam + clamp((uv - seam) / max(fw, vec2(1e-5)), -0.5, 0.5)", "either way texels stay even squares")
	assert_eq(game.stage.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)
	for layer: CanvasItem in game.stage.get_children():
		var light := layer.material as ShaderMaterial
		assert_true(layer.use_parent_material or (light != null and ("blend_add" in light.shader.code or "living.gdshaderinc" in light.shader.code) and "fwidth" in light.shader.code),
			"every layer through the shader; an additive light through its additive copy (attack audit #63), living ground through its own")
	var preview: StageView = autofree(StageView.new())  # the stage select's: no material, drawn as before
	preview.show_stage("swamp")
	assert_null(preview.material)


func test_the_sim_is_the_same_with_and_without_the_camera() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)  # on the menu: the engine's frames step nothing
	game.count = 2
	game.lives_arg = 3
	game.seed_value = 28
	game._set_stage("swamp")  # the usual layout, as before the painted-lip floors
	game._restart()
	var bare := Sim.new(2, 28, 3, game.tuning, game.moves, game.sim.fighter_names, game.stage_id)  # the game's stage and its floor
	bare.start_left = Sim.START_COUNT  # as the game's match start
	for sim: Sim in [bare, game.sim]:  # hurt already: a KO comes in time
		for f: Fighter in sim.fighters:
			f.percent = 100000
	var same := true
	var kos := 0
	var nearest := FRAME.size.x
	for k in 3000:  # long enough for a KO with the slower whiff endings (hitbox pick 4)
		var inputs := PackedInt32Array([Bot.think(bare, 0, Bot.Mode.FIGHT), Bot.think(bare, 1, Bot.Mode.FIGHT)])
		bare.step(inputs)
		game.sim.step(inputs)
		game._after_step()  # the effects and the camera
		game._physics_process(1.0 / 60.0)  # the drawing and the HUD
		if game.sim.checksum() != bare.checksum():
			same = false
			fail_test("frame %d: the sims differ" % bare.frame)
			break
		kos += bare.events.filter(func(e: Dictionary) -> bool: return e.type == "ko").size()
		nearest = minf(nearest, game.camera.view.size.x)
	assert_true(same, "the same sim, frame by frame")
	assert_eq(game.sim.save_state(), bare.save_state(), "and the same saved state at the end")
	assert_gt(kos, 0, "a KO and a respawn on the way")
	assert_lt(nearest, FRAME.size.x, "the camera zoomed in on the way")


func test_the_game_shows_the_cameras_view() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.cpu_mode = Bot.Mode.OFF  # nobody moves but as set here
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	var cam: FightCamera = game.camera
	assert_true(cam.view.is_equal_approx(cam.framing(game.sim)), "a new match starts on its framing")
	game.sim.start_left = 0  # past the countdown and its slow move in
	cam.reset(game.sim)
	var flier: Fighter = game.sim.fighters[1]
	flier.x = 440 * Fighter.SUB
	var before: Rect2 = cam.view
	game._physics_process(1.0 / 60.0)
	assert_gt(cam.view.end.x, before.end.x + 1.0, "a step moves it toward him")
	_assert_shown(game, "after a step")
	game._set_stage("temple")  # a host's pick: his lobby keeps the fight on screen, on the new stage
	_assert_shown(game, "a new stage")
	flier.hit_by = 1  # P1's KO: a fall nobody caused has no KO shake (look review #5)
	flier.hit_frame = game.sim.frame
	flier.x = game.sim.stage.blast_left - 10 * Fighter.SUB  # past the left blast line: KO'd on the next step, and the view leaves him
	for k in 4:
		game._physics_process(1.0 / 60.0)
		var burst: Array = game.effects._fx.filter(func(fx: Dictionary) -> bool: return fx.kind == "ko_edge")
		assert_eq(burst.size(), 1, "frame %d: the KO burst" % k)
		if burst.size() == 1:
			assert_almost_eq(float(burst[0].at.x), cam.view.position.x, 0.001, "frame %d: on the moving view's left edge" % k)
	assert_gt((game.position - cam.transform().origin).length(), 3.0, "the KO's shake on top of the camera's place")
	cam.view = FRAME
	game._restart()  # a rematch
	assert_true(cam.view.is_equal_approx(cam.framing(game.sim)), "a rematch starts on its framing again")
	game.cpu_mode = Bot.Mode.FIGHT  # static: it would stay OFF for the tests after this one


## The world node, the HUD's arrows, the KO bursts and the stage's layers all show the camera's view.
func _assert_shown(game: Node2D, when: String) -> void:
	var cam: FightCamera = game.camera
	var t: Transform2D = cam.transform()
	assert_true(game.scale.is_equal_approx(t.get_scale() / 2.0), "%s: the world zoomed by it" % when)
	assert_true(game.position.is_equal_approx(t.origin), "%s: and moved by it" % when)
	assert_true(game.hud.world.is_equal_approx(t), "%s: the arrows from its view" % when)
	assert_true(game.effects.view.is_equal_approx(cam.view), "%s: the KO bursts on its edges" % when)
	var placed: StageView = autofree(StageView.new())
	placed.living = game.stage.living  # the same layers as the fight's
	placed.material = game.stage.material
	placed.show_stage(game.stage_id, game.stage.platforms)
	placed.look(Rect2(cam.view.position * 2.0, cam.view.size * 2.0))
	assert_eq(game.stage.get_child_count(), placed.get_child_count(), "%s: every layer" % when)
	for n in placed.get_child_count():
		assert_true((game.stage.get_child(n) as Node2D).transform.is_equal_approx((placed.get_child(n) as Node2D).transform),
			"%s: layer %d by its parallax" % [when, n])


func test_the_layers_glide_as_the_view_pans() -> void:
	assert_false(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"),
		"no snapping to whole px: in the zoomed world it rounds each layer's place in world units, so they judder")
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	var size: Vector2 = FRAME.size / FightCamera.MAX_ZOOM
	var was: Array[float] = []
	var back := 0
	for k in 40:  # a slow pan right at the nearest zoom, as when the camera settles
		game.camera.view = Rect2(Vector2(60.0 + 0.37 * k, 20.0), size)
		game._look()
		for n in game.stage.get_child_count():
			var x: float = (game.stage.get_child(n) as CanvasItem).get_global_transform_with_canvas().origin.x
			if k > 0 and x > was[n] + 0.0001:
				back += 1
			if k == 0:
				was.append(x)
			was[n] = x
	assert_eq(back, 0, "no layer ever steps back against the pan")


## The causeway is painted to the edge of the widest view, 112 world px past each side, so the camera may go there,
## and a fighter at either end of the floor is framed with room, not half off the screen. Other stages keep FRAME.
func test_the_causeway_camera_reaches_its_wider_art() -> void:
	assert_eq(StageView.span("causeway"), Rect2(-112, -56, 704, 360))
	assert_eq(StageView.span("colosseum"), StageView.UNPAINTED if not StageView.info("colosseum").has("wide") else FRAME)
	var sim := Sim.new(2, 1, 3)
	for i in 2:
		sim.fighters[i].spawn([0, 40][i], 200)
	var cam := FightCamera.new()
	cam.span = StageView.span("causeway")
	cam.reset(sim)
	assert_lt(cam.view.position.x, -20.0, "the view goes past x 0 to frame him")
	assert_lte(cam.view.size.x, FRAME.size.x, "never wider than the screen")
	for i in 2:
		sim.fighters[i].spawn([440, 480][i], 200)
	cam.reset(sim)
	assert_gt(cam.view.end.x, 500.0, "and past x 480 on the right")


## Attack audit #62: the name tags and arrows shake with the world, and the plate reaches SHAKE_PAD past its map's painted
## edges, so the shake shows no notch. The Summit's deck ends inside its painting: no strip of it upside down under it.
func test_the_shake_moves_the_tags_and_shows_no_layer_edge() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game._set_stage("causeway")
	game._look(Vector2(7, -5))
	assert_eq(game.hud.world.origin, game.camera.transform().origin + Vector2(7, -5))
	var plate: StageView.Layer = null
	for c in game.stage.get_children():
		var layer := c as StageView.Layer
		if layer.plate:
			plate = layer
	assert_not_null(plate)
	var drawn := Rect2(plate.at, plate.cell_size())
	assert_eq(plate.pieces().map(func(p: Array) -> Rect2: return p[0]).reduce(func(a: Rect2, b: Rect2) -> Rect2: return a.merge(b)),
		drawn.grow(StageView.SHAKE_PAD), "on all four sides")
	for id: String in ["pyramid", "quay"]:
		game.stage.show_stage(id)
		for c in game.stage.get_children():
			var layer := c as StageView.Layer
			if layer.tex.resource_path.ends_with("main.png"):
				assert_eq(layer.pieces().filter(func(p: Array) -> bool: return p[1].size.y < 0.0), [], id + ": nothing upside down")


## The visual audit: a respawning fighter and his tag are framed where he is drawn, the platform up high, with the
## margin over the tag inside the camera's goal.
func test_the_camera_frames_the_respawn_platform_and_his_tag() -> void:
	var sim := _sim([Vector2(240, 200), Vector2(300, 200)])
	var f: Fighter = sim.fighters[0]
	f.ko(Vector2(160, 120))
	f.state_frame = Fighter.RESPAWN_GONE
	var lift: float = Hud.respawn_lift(f)
	assert_gt(lift, 0.0, "still high up")
	var head_y: float = 120.0 - lift - Fighter.HEIGHT_PX
	var cam := FightCamera.new()
	var goal: Rect2 = cam.framing(sim)
	assert_lte(goal.position.y, head_y - Hud.RESPAWN_HEADROOM + 0.01, "his head, tag and margin in the goal")


## A finishing blow as the sim leaves it (core/sim.gd _judge): fighter 1, on his last life at the right ledge, launched
## to his death and frozen for 12 frames, the sim holding. `lives` 2: an ordinary kill.
func _finish(lives := 1, players := 2) -> Sim:
	var points := [Vector2(240, 200), Vector2(380, 200), Vector2(150, 200)].slice(0, players)
	var sim := _sim(points)
	for f in sim.fighters:
		f.lives = lives
	sim.fighters[1].take_hit(400000, 4500, 1, -1, 12)
	sim.fighters[1].hitlag = 12
	sim._struck(1)
	sim._judge()
	return sim


## Decision 26: the close-up is read from the sim's saved state (finish_left, finish_hold, finish_target, his hitlag),
## 2.0x on the victim while the sim holds and he is frozen, and over when his launch starts.
func test_the_finishing_blow_is_closed_on_while_the_sim_holds_and_he_is_frozen() -> void:
	var sim := _finish()
	assert_eq([sim.finish_hold, sim.finish_target], [Sim.FINISH_FREEZE, 1], "the sim calls it a finishing blow")
	var cam := FightCamera.new()
	cam.reset(sim)
	var before := sim.checksum()
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	var v: Fighter = sim.fighters[1]
	for k in Sim.FINISH_FREEZE + 12:
		assert_true(FightCamera.finishing(sim), "frame %d of the hold and his freeze" % k)
		cam.follow(sim)
		if k == 0:
			assert_eq(sim.checksum(), before, "the camera only reads")
		if k >= 10:
			assert_almost_eq(cam.view.size.x, FRAME.size.x / FightCamera.FINISH_ZOOM, 1.0, "frame %d: close in" % k)
			assert_true(cam.view.has_point(Vector2(v.x, v.y - Fighter.HEIGHT / 2) / Fighter.SUB), "on him")
		sim.step(none)
	assert_eq([sim.finish_hold, v.hitlag], [0, 0])
	assert_gt(sim.finish_left, 0, "the look's tail is still on, for the dim")
	assert_false(FightCamera.finishing(sim), "the launch has begun: the close-up is over")
	var first: float = cam.view.size.x
	var goal: float = cam.framing(sim).size.x
	for k in FightCamera.FINISH_BACK:
		var was: float = cam.view.size.x
		cam.follow(sim)  # the sim stands still: only the easing is seen
		assert_gt(cam.view.size.x, was, "frame %d: out" % k)
		assert_lt(cam.view.size.x - was, (goal - first) * 0.16, "frame %d: no jump" % k)
	assert_almost_eq(cam.view.size.x, goal, 0.01, "there after the last, and not past it")


## Decision 27: no close-up on an ordinary kill, however surely it kills.
func test_an_ordinary_kill_gets_no_close_up() -> void:
	var sim := _finish(2)
	assert_eq(sim.fighters[1].doomed, 1, "it kills")
	var cam := FightCamera.new()
	cam.reset(sim)
	var framed := cam.view
	assert_false(FightCamera.finishing(sim))
	cam.follow(sim)
	assert_gt(cam.view.size.x, framed.size.x * (1.0 - FightCamera.HEAVY_NEAR) - 1.0, "a heavy blow's lean, no close-up")


func test_no_close_up_with_three_alive() -> void:
	var sim := _finish(1, 3)
	assert_false(FightCamera.finishing(sim))
	assert_eq(sim.finish_left, 0)


## The close-up is state, not an event: a rollback that takes the finishing blow back takes it back with it, and a
## new match starts at the normal framing.
func test_a_finish_taken_back_or_a_new_match_ends_the_close_up() -> void:
	var sim := _finish()
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	var cam := FightCamera.new()
	cam.reset(sim)
	for k in FightCamera.FINISH_IN:  # its 8 eased frames
		cam.follow(sim)
		sim.step(none)
	assert_lt(cam.view.size.x, FRAME.size.x / FightCamera.FINISH_ZOOM + 8.0, "closing in")
	var before := _sim([Vector2(240, 200), Vector2(380, 200)])
	sim.load_state(before.save_state())  # the rollback: the hit never was
	assert_false(FightCamera.finishing(sim))
	cam.follow(sim)
	assert_gt(cam.view.size.x, FRAME.size.x / FightCamera.FINISH_ZOOM + 8.0, "easing back out at once")
	var fresh := _sim([Vector2(200, 200), Vector2(280, 200)])
	cam.reset(fresh)
	cam.follow(fresh)
	assert_true(cam.view.is_equal_approx(cam.framing(fresh)), "the normal framing, not the old hit")


func test_the_close_up_ends_with_the_match() -> void:
	var sim := _finish()
	assert_true(FightCamera.finishing(sim))
	sim.fighters[1].lives = 0  # the view may see the win a frame before the sim's next step clears the look
	assert_false(FightCamera.finishing(sim))



## A finishing blow of knockback `kb` (1/1000) on `angle` (centidegrees) from the stage's middle, for the tail tests.
func _finish_at(kb: int, angle: int) -> Sim:
	var sim := _sim([Vector2(200, 200), Vector2(240, 200)])
	for f in sim.fighters:
		f.lives = 1
	sim.fighters[1].take_hit(kb, angle, 1, -1, 12)
	sim.fighters[1].hitlag = 12
	sim._struck(1)
	sim._judge()
	return sim


## Decision 26: the close-up comes in over 8 frames, eased (slow, then fast, then slow), and is whole on the 8th.
func test_the_close_up_eases_in_over_8_frames() -> void:
	var sim := _finish()
	var cam := FightCamera.new()
	cam.reset(sim)
	var start := cam.view.size.x
	var goal := FRAME.size.x / FightCamera.FINISH_ZOOM
	cam.follow(sim)
	assert_gt(cam.view.size.x, start - (start - goal) * 0.1, "frame 1: barely moving yet")
	for k in 6:
		cam.follow(sim)
	assert_gt(cam.view.size.x, goal + 0.01, "frame 7: not there yet")
	cam.follow(sim)
	assert_almost_eq(cam.view.size.x, goal, 0.001, "frame 8: 2.0x")


## Decision 26: the stage dims to 30% over 4 frames while the finish's look lasts, then clears over 10; none on an
## ordinary kill.
func test_the_stage_dims_for_the_finish_only() -> void:
	var sim := _finish()
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	var cam := FightCamera.new()
	cam.reset(sim)
	for k in 4:
		cam.follow(sim)
		assert_almost_eq(cam.dim, FightCamera.FINISH_DIM * (k + 1) / 4.0, 0.001, "frame %d: coming in" % k)
	while sim.finish_left > 0 and sim.winner() == -1:  # the win ends the look
		cam.follow(sim)
		assert_almost_eq(cam.dim, FightCamera.FINISH_DIM, 0.0001, "held while the look lasts")
		sim.step(none)
	for k in 9:
		cam.follow(sim)
	assert_gt(cam.dim, 0.0, "9 frames out: still going")
	cam.follow(sim)
	assert_eq(cam.dim, 0.0, "10 frames: gone")
	var plain := _finish(2)
	cam.reset(plain)
	cam.follow(plain)
	assert_eq(cam.dim, 0.0, "an ordinary kill: no dim")


## Decision 26 online: nothing of the finish shows until the hit's frame is confirmed (session.confirmed()), so a
## guessed finish that a rollback takes back has shown only frozen frames.
func test_online_the_finish_waits_for_its_frame_to_be_confirmed() -> void:
	var sim := _finish()
	var cam := FightCamera.new()
	cam.reset(sim)
	var framed := cam.view
	cam.confirmed = sim.finish_frame - 1
	for k in 4:
		cam.follow(sim)
	assert_false(FightCamera.finishing(sim, cam.confirmed))
	assert_eq(cam.dim, 0.0, "no dim yet")
	assert_gt(cam.view.size.x, framed.size.x * (1.0 - FightCamera.HEAVY_NEAR) - 1.0, "a heavy blow's lean, no close-up yet")
	cam.confirmed = sim.finish_frame
	assert_true(FightCamera.finishing(sim, cam.confirmed))
	cam.follow(sim)
	assert_gt(cam.dim, 0.0, "confirmed: it starts")
	assert_lt(cam.view.size.x, framed.size.x - 0.01, "and closes in")


## Decision 26: after the freeze, while the look lasts, the view keeps the launched fighter's BODY in on every frame,
## with no catch-up cap (VFX_KO_SPEC_v2 Â§4.2), for a kb 250 launch at 45 and at 90 degrees.
func test_after_the_finish_freeze_his_body_stays_in_view_or_the_view_goes_after_him_as_fast_as_it_may() -> void:
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	for angle: int in [4500, 9000]:
		var sim := _finish_at(250000, angle)
		assert_gt(sim.finish_left, 0, "%d: the sim calls it a finishing blow" % angle)
		var cam := FightCamera.new()
		cam.reset(sim)
		var v: Fighter = sim.fighters[1]
		var tail := 0
		while sim.finish_left > 0 and sim.winner() == -1:
			sim.step(none)
			var was: Rect2 = cam.view
			cam.follow(sim)
			if sim.finish_left > 0 and not FightCamera.finishing(sim) and FightCamera._shown(sim, 1):  # over the line he is gone
				tail += 1
				assert_true(cam.view.grow(0.01).encloses(_body(v)) or _moved(was, cam.view) > FightCamera.FINISH_MOST - 0.1, "%d: frame %d of the tail, %s" % [angle, tail, cam.view])
		assert_gt(tail, 0, "%d: there was a tail" % angle)


## His flight out of the top, his KO and the frames after it: the view never leaps to the world's corner nor back again.
func test_after_the_finish_freeze_the_view_never_leaps() -> void:
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	for kb: int in [220000, 260000, 300000]:
		for angle: int in [4500, 8800, 9200]:
			var sim := _finish_at(kb, angle)
			var cam := FightCamera.new()
			cam.reset(sim)
			var over := 0
			while over < 20:
				sim.step(none)
				over += int(sim.winner() != -1)
				var was: Rect2 = cam.view
				cam.follow(sim)
				if not FightCamera.finishing(sim):
					assert_lt(_moved(was, cam.view), FightCamera.FINISH_MOST + 0.1, "kb %d at %d, %d frames after the blow, %s to %s" % [kb, angle, sim.frame - sim.finish_frame, was, cam.view])


class Burst extends Finisher:
	var at := Vector2.ZERO
	func middle() -> Vector2: return at
	func close(_sim: Sim) -> bool: return true
	func has(i: int) -> bool: return i == 1
	func dark(_sim: Sim) -> float: return 0.0


## He bursts as the freeze ends and the winner stands outside the close-up: the view goes out to them, it does not jump.
func test_the_close_up_goes_out_to_the_winner_without_a_jump() -> void:
	var sim := _finish_at(250000, 9000)
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	var cam := FightCamera.new()
	cam.reset(sim)
	for _n in 100:
		sim.step(none)
		if not FightCamera.finishing(sim):
			break
		cam.follow(sim)
	assert_gt(sim.finish_left, 0)
	sim.fighters[0].x = int(cam.view.position.x - 10.0) * Fighter.SUB
	cam.show = autofree(Burst.new())
	cam.show.at = cam.view.get_center()
	for k in 30:
		var was: Rect2 = cam.view
		cam.follow(sim)
		assert_lt(_moved(was, cam.view), FightCamera.CATCH_UP + 0.1, "frame %d" % k)
	assert_gt(cam.view.size.x, FRAME.size.x / FightCamera.FINISH_ZOOM + 20.0, "out")


# --- the pause panel's Camera row (smash/PLAN.md 5.5) ---

## Pans stay inside the span, zooms go by x1.1 between the widest view and the finish's close-up, and the fight's next
## step puts the camera back where it was.
func test_the_pause_camera_wanders_and_the_fight_puts_it_back() -> void:
	var sim := _sim([Vector2(200, 230), Vector2(280, 230)])
	var cam := FightCamera.new()
	cam.reset(sim)
	var was := cam.view
	cam.wander(Vector2(4, 0))
	assert_eq(cam.view, Rect2(was.position + Vector2(4, 0), was.size), "4 px a frame")
	assert_eq(cam.home, was, "where it came from is kept")
	for k in 200:
		cam.wander(Vector2(-4, -4))
	assert_eq(cam.view.position, FRAME.position, "never past the span")
	cam.wander(Vector2.ZERO, 1.0 / 1.1)
	assert_almost_eq(cam.view.size.x, minf(was.size.x * 1.1, FRAME.size.x), 0.01, "a step out")
	for k in 20:
		cam.wander(Vector2.ZERO, 1.0 / 1.1)
	assert_almost_eq(cam.view.size.x, FRAME.size.x, 0.01, "no wider than the widest view")
	for k in 20:
		cam.wander(Vector2.ZERO, 1.1)
	assert_almost_eq(cam.view.size.x, FRAME.size.x / FightCamera.FINISH_ZOOM, 0.01, "no nearer than the finish's close-up")
	assert_almost_eq(cam.view.size.aspect(), 16.0 / 9.0, 0.001)
	assert_true(FRAME.grow(0.01).encloses(cam.view))
	cam.span = Rect2(-64, 0, 608, 270)
	for k in 200:
		cam.wander(Vector2(-4, 0))
	assert_eq(cam.view.position.x, -64.0, "a wide stage's span")
	cam.span = FRAME
	var fresh := FightCamera.new()
	fresh.reset(sim)
	fresh.follow(sim)
	cam.follow(sim)
	assert_eq(cam.view, fresh.view, "resumed: as if it had never wandered")
	assert_false(cam.home.has_area())
	cam.wander(Vector2(9, 0))
	cam.reset(sim)
	assert_false(cam.home.has_area(), "a restart forgets it too")


func _press(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


## Whether an event sent through the engine is taken before the game's own _unhandled_input.
func _taken(event: InputEvent) -> bool:
	var ear := Ear.new()
	add_child(ear)
	get_viewport().push_input(event)
	await wait_process_frames(1)
	var heard: bool = ear.heard
	ear.free()
	return not heard


class Ear extends Node:
	var heard := false

	func _unhandled_input(_event: InputEvent) -> void:
		heard = true


## The row hides the panel and the cards, shows its hint, zooms on Q / E, and Esc brings the panel back with the view
## left where it is and the focus on the row again.
func test_the_camera_row_hides_the_panel_until_back() -> void:
	var sim := _sim([Vector2(200, 230), Vector2(280, 230)])
	var cam := FightCamera.new()
	cam.reset(sim)
	var hud: Hud = add_child_autofree(Hud.new())
	hud.sim = sim
	hud.visible = false  # nothing to paint here
	var panel: CanvasLayer = add_child_autofree(CanvasLayer.new())
	var row := Button.new()
	panel.add_child(row)
	row.grab_focus()
	var shown := [0]
	var look := FightCamera.Look.new(cam, hud, func() -> void: shown[0] += 1)
	panel.add_child(look)
	assert_false(panel.visible, "the panel is out of the way")
	assert_ne(hud.look, "", "the HUD drops its cards and shows the hint")
	var wide: float = cam.view.size.x
	look._input(_press(KEY_E))
	assert_almost_eq(cam.view.size.x, maxf(wide / 1.1, FRAME.size.x / FightCamera.FINISH_ZOOM), 0.01, "E: nearer")
	look._input(_press(KEY_Q))
	assert_almost_eq(cam.view.size.x, wide, 0.01, "Q: back out")
	look._physics_process(0.0)
	assert_eq(shown[0], 1, "the world takes the view every frame")
	var at := cam.view
	# held mouse buttons are cleared by main.gd when it hears their release, and F11 works on every screen
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	for step: Array in [[click, false, "a mouse release goes on to the game"], [_press(KEY_F11), false, "F11 too"], [_press(KEY_W), true, "a key stays here"]]:
		assert_eq(await _taken(step[0]), step[1], step[2])
	click = click.duplicate()
	click.pressed = true
	assert_true(await _taken(click), "a click stays here: it would count for the fight")
	look._input(_press(KEY_ESCAPE))
	await wait_frames(2)
	assert_false(is_instance_valid(look))
	assert_true(panel.visible, "Esc: the panel again")
	assert_eq(hud.look, "")
	assert_eq(cam.view, at, "the view stays until the fight resumes")
	assert_true(row.has_focus(), "and the focus is on the row")
