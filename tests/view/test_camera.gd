extends GutTest
## The fight's camera (view/fight_camera.gd, MVP §11 Track D): Ultimate's framing of every fighter, eased, inside
## today's fixed screen; the stage's layers by their parallax; the HUD's arrows and the KO bursts from its view; even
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
	var far := [Vector2(110, 200), Vector2(370, 200)]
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


func test_fighters_far_apart_get_todays_whole_screen() -> void:
	var cam := FightCamera.new()
	for points: Array in [[Vector2(30, 200), Vector2(450, 200)], [Vector2(240, 30), Vector2(240, 262)]]:
		cam.reset(_sim(points))
		assert_true(cam.view.is_equal_approx(FRAME), "%s: today's framing, %s" % [points, cam.view])
		assert_true(cam.transform().is_equal_approx(Transform2D(0.0, Vector2(2, 2), 0.0, Vector2.ZERO)),
			"a world px is 2 view px, as on the fixed screen")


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
	cam.follow(sim)
	var step := Rect2(before.position.lerp(goal.position, FightCamera.FOLLOW), before.size.lerp(goal.size, FightCamera.FOLLOW))
	assert_true(cam.view.is_equal_approx(step), "one FOLLOW share of the way, not a jump")
	assert_almost_eq(_moved(before, cam.view), FightCamera.FOLLOW * _moved(before, goal), 0.01, "each edge a FOLLOW share")
	for k in 150:
		cam.follow(sim)
	assert_lt(_moved(cam.view, goal), 0.01, "there in 150 frames")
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
	assert_lt(most, FightCamera.CATCH_UP + 8.0, "the view widens fast but moves, never a cut (most %.1f px a frame)" % most)
	assert_true(FRAME.grow(0.001).encloses(cam.view), "inside today's screen")
	assert_gt(cam.view.size.x, FRAME.size.x / FightCamera.MAX_ZOOM + 40.0, "it has widened toward him")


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
	var step := Rect2(alone.position.lerp(goal.position, FightCamera.FOLLOW), alone.size.lerp(goal.size, FightCamera.FOLLOW))
	var a: Vector2 = (cam.view.position - step.position).abs().max((cam.view.end - step.end).abs())
	var moved: float = maxf(a.x, a.y)
	assert_lte(moved, FightCamera.CATCH_UP + 0.01, "eased toward, then widened at most CATCH_UP for his platform and tag: never a jump")
	for k in Fighter.RESPAWN_WAIT - Fighter.RESPAWN_GONE:  # the platform's descent
		cam.follow(sim)
	assert_true(cam.view.grow(1.0).encloses(_room(spot)), "framed by the time it lands")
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
	var views: Array[Rect2] = [FRAME]
	for size: Vector2 in [FRAME.size / FightCamera.MAX_ZOOM, FRAME.size / 1.2]:
		for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE, Vector2(0.5, 0.5)]:
			views.append(Rect2((FRAME.size - size) * corner, size))
	for id in StageView.IDS:
		var stage: StageView = autofree(StageView.new())
		stage.show_stage(id)
		for view in views:
			cam.view = view
			var t: Transform2D = cam.transform()
			var world := Transform2D(0.0, t.get_scale() / 2.0, 0.0, t.origin)  # main.gd's node: art px to view px
			stage.look(Rect2(view.position * 2.0, view.size * 2.0))
			for layer: StageView.Layer in stage.get_children():
				var drawn := Rect2(layer.at, layer.tex.get_size())
				if layer.plate:
					drawn = Rect2(layer.at - SCREEN.size * (StageView.OVERSCAN - 1.0) / 2.0, SCREEN.size * StageView.OVERSCAN)
				if drawn.encloses(SCREEN):  # it covers the fixed screen: it must cover every view
					var shown: Rect2 = (world * layer.transform) * drawn
					assert_true(shown.grow(0.01).encloses(SCREEN), "%s %s at %s: %s" % [id, layer.tex.resource_path.get_file(), view, shown])
	# the contract: a layer takes its parallax share of the camera's move and of its zoom
	var swamp: StageView = autofree(StageView.new())
	swamp.show_stage("swamp")
	cam.view = Rect2(FRAME.size - FRAME.size / FightCamera.MAX_ZOOM, FRAME.size / FightCamera.MAX_ZOOM)  # near, bottom right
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


func test_a_ko_bursts_on_the_edge_of_the_cameras_view() -> void:
	var fx: Effects = autofree(Effects.new())
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	fx.view = Rect2(160, 90, 320, 180)
	var events: Array[Dictionary] = [{"type": "ko", "player": 0, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 2}]
	fx.step(events)
	assert_eq([fx._fx[0].kind, fx._fx[0].at], ["ko_burst", Vector2(160, 135)], "on the view's left edge, level with him")
	assert_almost_eq(float(fx._fx[0].angle), (Vector2(320, 180) - Vector2(160, 135)).angle(), 0.001, "pointing into the view")
	fx.view = Rect2(200, 100, 240, 135)  # the camera moves in, as it does after a KO: the burst keeps to its edge
	assert_eq(fx._fx[0].at, Vector2(200, 135), "still on the view's left edge, level with him")
	assert_almost_eq(float(fx._fx[0].angle), (Vector2(320, 167.5) - Vector2(200, 135)).angle(), 0.001, "still pointing into it")


func test_the_stage_and_the_fighters_keep_even_pixels_when_zoomed() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	var shader: Shader = load("res://view/sharp_pixels.gdshader")
	for drawn: FramePlayer in game.frames:  # fable-refine's light shader, which also samples sharp bilinear
		assert_eq([(drawn.material as ShaderMaterial).shader, drawn.texture_filter], [FramePlayer.LIGHT, CanvasItem.TEXTURE_FILTER_LINEAR])
		if drawn.slash != null:
			assert_eq([(drawn.slash.material as ShaderMaterial).shader, drawn.slash.texture_filter], [shader, CanvasItem.TEXTURE_FILTER_LINEAR])
	assert_eq([(game.stage.material as ShaderMaterial).shader, game.stage.texture_filter], [shader, CanvasItem.TEXTURE_FILTER_LINEAR])
	for layer: CanvasItem in game.stage.get_children():
		var light := layer.material as ShaderMaterial
		assert_true(layer.use_parent_material or (light != null and "blend_add" in light.shader.code and "fwidth" in light.shader.code),
			"every layer through the shader; an additive light through its additive copy (attack audit #63)")
	var preview: StageView = autofree(StageView.new())  # the stage select's: no material, drawn as before
	preview.show_stage("swamp")
	assert_null(preview.material)


func test_the_sim_is_the_same_with_and_without_the_camera() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)  # on the menu: the engine's frames step nothing
	game.count = 2
	game.lives_arg = 3
	game.seed_value = 7
	game._restart()
	var bare := Sim.new(2, 7, 3, game.tuning, game.moves)
	for f: Fighter in bare.fighters:
		f.start_wait = Fighter.START_WAIT  # as the game's match start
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
	var flier: Fighter = game.sim.fighters[1]
	flier.x = 440 * Fighter.SUB
	var before: Rect2 = cam.view
	game._physics_process(1.0 / 60.0)
	assert_gt(cam.view.end.x, before.end.x + 1.0, "a step moves it toward him")
	_assert_shown(game, "after a step")
	game._set_stage("temple")  # a host's pick: his lobby keeps the fight on screen, on the new stage
	_assert_shown(game, "a new stage")
	flier.x = -100 * Fighter.SUB  # past the left blast line: KO'd on the next step, and the view leaves him
	for k in 4:
		game._physics_process(1.0 / 60.0)
		var burst: Array = game.effects._fx.filter(func(fx: Dictionary) -> bool: return fx.kind == "ko_burst")
		assert_eq(burst.size(), 1, "frame %d: the KO burst" % k)
		if burst.size() == 1:
			assert_almost_eq(float(burst[0].at.x), cam.view.position.x, 0.001, "frame %d: on the moving view's left edge" % k)
	assert_gt((game.position - cam.transform().origin).length(), 6.0, "the KO's shake on top of the camera's place")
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
	placed.show_stage(game.stage_id)
	placed.look(Rect2(cam.view.position * 2.0, cam.view.size * 2.0))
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


## The owner's option B for the causeway: its art reaches 64 world px past each side, so the camera may go there,
## and a fighter at either end of the floor is framed with room, not half off the screen. Other stages keep FRAME.
func test_the_causeway_camera_reaches_its_wider_art() -> void:
	assert_eq(StageView.span("causeway"), Rect2(-64, 0, 608, 270))
	assert_eq(StageView.span("colosseum"), FRAME)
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


## Attack audit #62: the name tags and arrows shake with the world, and the causeway's bridge, which ends at the
## picture's edges, reaches SHAKE_PAD past them, so the shake shows no notch.
func test_the_shake_moves_the_tags_and_shows_no_layer_edge() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game._set_stage("causeway")
	game._look(Vector2(7, -5))
	assert_eq(game.hud.world.origin, game.camera.transform().origin + Vector2(7, -5))
	var main_layer: StageView.Layer = null
	for c in game.stage.get_children():
		var layer := c as StageView.Layer
		if layer.tex.resource_path.ends_with("main.png"):
			main_layer = layer
	assert_not_null(main_layer)
	var sides := []
	for pad: Array in main_layer.pads():
		sides.append((pad[0] as Rect2).size)
	assert_eq(sides.size(), 3, "left, right and bottom: the bridge's picture reaches all three")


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


func test_a_killing_blow_is_closed_on_for_its_freeze_and_the_sim_is_untouched() -> void:
	var sim := _sim([Vector2(380, 200), Vector2(400, 200)])
	var cam := FightCamera.new()
	cam.reset(sim)
	sim.fighters[1].take_hit(30000, 4500, 1, 1, 12)
	assert_false(FightCamera.kills(sim, 1), "a light launch: he lives")
	sim.fighters[1].take_hit(400000, 4500, 1, 1, 12)
	sim.fighters[1].hitlag = 12  # as the sim sets it with the hit
	var before := sim.checksum()
	var events: Array[Dictionary] = [{"type": "hit", "target": 1, "x": 400 * Fighter.SUB, "y": 180 * Fighter.SUB,
		"hitlag": 12, "tumble": true}]
	sim.events = events
	cam.on_hit(sim, events[0])
	assert_eq([sim.checksum(), sim.events], [before, events], "the look ahead puts the fight back as it was")
	assert_eq(cam.kill_left, 12, "a KO: the close-up lasts the hit's freeze")
	for k in 12:
		cam.follow(sim)
	assert_almost_eq(cam.view.size.x, FRAME.size.x / FightCamera.KILL_ZOOM, 1.0, "close in")
	assert_true(cam.view.has_point(Vector2(400, 180)), "on the hit")
	cam.follow(sim)
	assert_gt(cam.view.size.x, FRAME.size.x / FightCamera.KILL_ZOOM + 1.0, "then it eases back out")


## A hit on fighter 1 standing at `feet`, as the sim leaves it: launched, frozen for 12 frames.
func _hit(feet: Vector2, kb: int, angle: int) -> Sim:
	var sim := _sim([Vector2(240, 200), feet])
	sim.fighters[1].take_hit(kb, angle, 1, -1, 12)
	sim.fighters[1].hitlag = 12
	return sim


func test_the_kill_look_stops_at_hitstun_and_on_landing() -> void:
	var sim := _hit(Vector2(240, 200), 100000, 1000)  # kb 100, low, mid-stage: he lands
	var f: Fighter = sim.fighters[1]
	assert_eq(f.state, S.TUMBLE)
	var cap: int = f.hitlag + f.stun
	assert_false(FightCamera.kills(sim, 1), "a kb 100 launch that lands is not a kill")
	assert_lt(FightCamera.looked, cap, "it stopped when he landed, under hitlag + hitstun (%d)" % cap)
	sim = _hit(Vector2(380, 200), 400000, 4500)
	f = sim.fighters[1]
	cap = f.hitlag + f.stun
	assert_true(FightCamera.kills(sim, 1), "a strong launch from the edge still kills")
	assert_lte(FightCamera.looked, cap, "within hitlag + hitstun (%d), never 240" % cap)


func test_a_launch_he_recovers_from_offstage_gets_no_close_up() -> void:
	var sim := _hit(Vector2(420, 200), 90000, 9000)  # straight up past the ledge, hitstun over well inside the lines
	assert_eq(sim.fighters[1].state, S.TUMBLE)
	var cam := FightCamera.new()
	cam.reset(sim)
	var framed := cam.view
	cam.on_hit(sim, {"type": "hit", "target": 1, "x": 420 * Fighter.SUB, "y": 180 * Fighter.SUB, "hitlag": 12, "tumble": true})
	assert_eq(cam.kill_left, 0, "no close-up: with his hitstun over he can recover")
	cam.follow(sim)
	assert_gt(cam.view.size.x, framed.size.x - 1.0, "no zoom in")


func test_a_new_match_starts_at_the_normal_framing() -> void:
	var sim := _hit(Vector2(380, 200), 400000, 4500)
	var cam := FightCamera.new()
	cam.on_hit(sim, {"type": "hit", "target": 1, "x": 380 * Fighter.SUB, "y": 180 * Fighter.SUB, "hitlag": 12, "tumble": true})
	assert_gt(cam.kill_left, 0, "a close-up under way, then a new match")
	var fresh := _sim([Vector2(200, 200), Vector2(280, 200)])
	cam.reset(fresh)
	assert_eq(cam.kill_left, 0)
	cam.follow(fresh)
	assert_true(cam.view.is_equal_approx(cam.framing(fresh)), "the normal framing, not the old hit")


func test_a_late_hit_event_gives_a_shorter_close_up() -> void:
	var lengths: Array[int] = []
	for late: int in [0, 6]:
		var sim := _hit(Vector2(380, 200), 400000, 4500)
		var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
		for k in late:  # online: the hit came out of a rollback's re-steps, the sim already past it
			sim.step(none)
		var cam := FightCamera.new()
		cam.reset(sim)
		cam.on_hit(sim, {"type": "hit", "target": 1, "x": 380 * Fighter.SUB, "y": 180 * Fighter.SUB, "hitlag": 12, "tumble": true})
		var n := 0
		while cam.kill_left > 0 and n < 60:
			n += 1
			cam.follow(sim)
			sim.step(none)
		lengths.append(n)
	assert_eq(lengths, [12, 6], "6 frames late: 6 frames shorter, ending with his freeze")

## Online, a re-stepped hit from before the newest frame gets no close-up: kills() would judge the newest sim, not
## the hit's frame. One from the newest frame does.
func test_an_online_hit_from_an_older_frame_gets_no_close_up() -> void:
	for late: int in [0, 3]:
		var sim := _hit(Vector2(380, 200), 400000, 4500)
		sim.frame = 50
		var cam := FightCamera.new()
		cam.reset(sim)
		cam.on_hit(sim, {"type": "hit", "target": 1, "x": 380 * Fighter.SUB, "y": 180 * Fighter.SUB, "hitlag": 12,
			"tumble": true, "f": sim.frame - 1 - late, "key": "k"})
		assert_eq(cam.kill_left > 0, late == 0, "%d frames older than the newest" % late)


## A rollback that takes the killing hit back (net/rollback.gd take_withdrawn) takes its close-up back; another
## event's key leaves it.
func test_a_withdrawn_hit_ends_its_close_up() -> void:
	var sim := _hit(Vector2(380, 200), 400000, 4500)
	var cam := FightCamera.new()
	cam.reset(sim)
	cam.on_hit(sim, {"type": "hit", "target": 1, "x": 380 * Fighter.SUB, "y": 180 * Fighter.SUB, "hitlag": 12,
		"tumble": true, "f": sim.frame - 1, "key": "40 hit 0 1 3 0"})
	assert_eq(cam.kill_left, 12)
	cam.withdraw(PackedStringArray(["41 hit 1 0 3 0"]))
	assert_eq(cam.kill_left, 12, "another hit's key")
	cam.withdraw(PackedStringArray(["40 hit 0 1 3 0"]))
	assert_eq(cam.kill_left, 0, "its own key: the close-up ends")


## A killing throw has no freeze (core/sim.gd _throw_release): its close-up lasts THROW_KILL frames, not hitlag's 0.
func test_a_killing_throw_is_closed_on() -> void:
	var sim := _hit(Vector2(380, 200), 400000, 4500)
	sim.fighters[1].hitlag = 0
	var cam := FightCamera.new()
	cam.reset(sim)
	cam.on_hit(sim, {"type": "throw", "attacker": 0, "target": 1, "x": 380 * Fighter.SUB, "y": 180 * Fighter.SUB,
		"tumble": true})
	assert_eq(cam.kill_left, FightCamera.THROW_KILL)
	cam.follow(sim)
	assert_eq(cam.kill_left, FightCamera.THROW_KILL - 1, "no freeze to end it early")
	assert_lt(cam.view.size.x, FRAME.size.x, "closing in")
