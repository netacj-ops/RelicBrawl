extends GutTest
## view/transition.gd, the cloud transitions: which one plays between which screens, that a press hurries one, that
## its shaders are made once in a run, the reduced-motion path, and that a fight runs the same with one playing.

const Main := preload("res://view/main.gd")
const DT := 1.0 / 60.0

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_transition_%d.json" % OS.get_process_id()


func after_each() -> void:
	Transition.reduced = false
	InputReader.seats.fill(-1)
	InputReader._left.clear()


func after_all() -> void:
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()


func _press() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ENTER
	e.pressed = true
	return e


## How many frames it draws before it frees itself.
func _frames(t: Transition) -> int:
	var n := 0
	while is_instance_valid(t) and not t.is_queued_for_deletion() and n < 200:
		t._process(DT)
		n += 1
	return n


## A frame that stood still (a sheet was read) costs one drawing of the cloud, not all of it.
func test_a_stopped_frame_does_not_eat_the_cloud() -> void:
	var t: Transition = Transition.play(self, Transition.Kind.DRIFT)
	t._process(0.5)
	assert_true(is_instance_valid(t) and not t.is_queued_for_deletion(), "still playing")
	assert_eq(t._drawn, 1, "one drawing on")
	assert_eq(_frames(t), Tempest.Motion.DRIFT - Tempest.Motion.TICKS, "and the rest in full")


## The tempest stays shut while the fight behind it is still being read, turning on, and opens when it is ready.
func test_the_tempest_stays_shut_until_the_fight_is_ready() -> void:
	var done := [false]
	Transition.wait = func() -> bool: return not done[0]
	var t: Transition = Transition.play(self, Transition.Kind.COVER)
	for k in 100:
		t._process(DT)
	assert_true(is_instance_valid(t) and not t.is_queued_for_deletion(), "not over")
	assert_eq(t._drawn, Transition.WOUND + Transition.CALM_BEAT - 1, "shut, at the end of its calm beat")
	assert_gt(t._extra, 20, "and still turning")
	t._input(_press())
	t._process(DT)
	assert_eq(t._drawn, Transition.WOUND + Transition.CALM_BEAT - 1, "a press does not open it")
	done[0] = true
	assert_between(_frames(t), 1, 22, "ready: it opens as ever")
	var slow: Transition = Transition.play(self, Transition.Kind.COVER)
	slow._held = Transition.HOLD_MOST - 10.0
	Transition.wait = func() -> bool: return true
	assert_lt(_frames(slow), 200, "and never shut for good")
	Transition.wait = Callable()
	assert_eq(_frames(Transition.play(self, Transition.Kind.COVER)), Tempest.Motion.COVER, "nothing to wait for: its 44 frames")


## Large sheets go to the graphics card one a frame, small pictures all at once.
func test_one_large_sheet_a_frame_is_drawn_for_the_first_time() -> void:
	var sheets: Array[Texture2D] = []
	for size: int in [2048, 16, 2048, 16, 1024]:
		sheets.append(ImageTexture.create_from_image(Image.create(size, 8, false, Image.FORMAT_RGBA8)))
	Transition.fresh = sheets.duplicate()
	assert_eq(Transition.Toucher.take(), [sheets[0], sheets[1], sheets[3]] as Array[Texture2D])
	assert_eq(Transition.Toucher.take(), [sheets[2]] as Array[Texture2D])
	assert_eq(Transition.Toucher.take(), [sheets[4]] as Array[Texture2D])
	assert_eq(Transition.fresh.size(), 0)


func test_each_screen_change_has_its_transition() -> void:
	var K := Transition.Kind
	assert_eq(Transition.between("", "menu"), [], "the first screen of a run: none")
	assert_eq(Transition.between("title", "menu"), [], "the menu glides in by itself (view/menu_scene.gd)")
	assert_eq(Transition.between("menu", "title"), [K.PUFF, -1])
	assert_eq(Transition.between("menu", "fighters"), [K.PUFF, 1])
	assert_eq(Transition.between("stages", "fighters"), [K.PUFF, -1], "back: the other way")
	assert_eq(Transition.between("stages", "fight"), [K.COVER, 1], "into a fight: the tempest")
	assert_eq(Transition.between("stages", "versus"), [K.DRIFT, 1], "the versus splash: the breeze")
	assert_eq(Transition.between("versus", "fight"), [K.COVER, 1], "and from it the tempest")
	assert_eq(Transition.between("results", "fight"), [K.COVER, 1], "and a rematch")
	assert_eq(Transition.between("fight", "results"), [K.DRIFT, 1])
	assert_eq(Transition.between("fight", "menu"), [K.PUFF, -1])


func test_it_ends_on_its_frame_and_a_press_plays_the_rest_at_three_times() -> void:
	var whole := Transition.play(self, Transition.Kind.COVER)
	assert_eq(_frames(whole), Tempest.Motion.COVER)
	var hurried := Transition.play(self, Transition.Kind.COVER)
	for k in 6:
		hurried._process(DT)
	hurried._input(_press())
	assert_eq(6 + _frames(hurried), 6 + ceili((Tempest.Motion.COVER - 6) / Transition.HURRY))
	var moved := Transition.play(self, Transition.Kind.DRIFT)
	moved._input(InputEventMouseMotion.new())
	var stick := InputEventJoypadMotion.new()
	stick.axis_value = 1.0
	moved._input(stick)
	assert_eq(_frames(moved), Tempest.Motion.DRIFT, "the mouse or a stick moving is no press")


func test_the_puff_between_menu_screens_is_short() -> void:
	var t := Transition.play(self, Transition.Kind.PUFF)
	assert_false(t._old.visible, "nothing of the old screen over the new one")
	assert_eq(_frames(t), 10)


func test_a_new_one_takes_over_from_the_one_in_flight() -> void:
	var first := Transition.play(self, Transition.Kind.DRIFT)
	var second := Transition.play(self, Transition.Kind.COVER)
	assert_false(is_instance_valid(first))
	assert_eq(Transition.current, second)
	_frames(second)
	assert_null(Transition.current)


func test_no_shader_is_made_for_a_transition_after_the_first() -> void:
	var kinds := [Transition.Kind.DRIFT, Transition.Kind.COVER, Transition.Kind.DITHER]
	for kind: Transition.Kind in kinds:
		_frames(Transition.play(self, kind))
	add_child_autofree(Transition.Calm.new())
	var made: int = Transition.compiled
	var storms := {}
	for round in 3:
		for kind: Transition.Kind in kinds:
			var t := Transition.play(self, kind)
			if kind != Transition.Kind.DITHER:
				storms[(t._storm.material as ShaderMaterial).shader] = true
			_frames(t)
		add_child_autofree(Transition.Calm.new())
	assert_eq(Transition.compiled, made, "none made again")
	assert_eq(storms.size(), 1, "the breeze and the tempest are one shader")


## The warm-up draws one pixel of each behind the title, so no transition, pause or gilt heading makes or compiles one.
func test_the_start_of_a_run_warms_every_shader() -> void:
	Transition._shaders.clear()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_not_null(game.title, "the title is up")
	var warm: CanvasLayer = game.get_node("TransitionWarmUp")
	assert_lt(warm.layer, 0, "behind everything")
	var drawn := {}
	for dot: TextureRect in warm.get_children():
		assert_eq(dot.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)
		if dot.material is CanvasItemMaterial:
			continue  # the plain one that adds light
		assert_eq(dot.size, Vector2.ONE)
		drawn[(dot.material as ShaderMaterial).shader] = true
	assert_true(drawn.has(StageView._sharp_add()), "the swamp's adding light too")
	for made: Shader in [FramePlayer.LIGHT, FramePlayer.SHARP, MoveFx.GRID, Aura.EDGE, Stripes.SPEND, game.BUBBLE, preload("res://art/shaders/liquid.gdshader"), preload("res://art/shaders/puddles.gdshader"), ImpiProps.GHOST, Decisive.SHADER]:
		assert_true(drawn.has(made), "and the fight's: %s" % made.resource_path)
	assert_true(game.get_node("MeshWarmUp").get_children().any(func(n: Node) -> bool: return n is Hud.Lens and n.visible), "and what is cut to a shape: the lens of who is out of the view")
	RenderingServer.frame_post_draw.emit()  # headless draws nothing, so never says so
	await wait_process_frames(3)
	assert_false(is_instance_valid(warm), "gone once drawn")
	var made: int = Transition.compiled
	for kind: Transition.Kind in [Transition.Kind.DRIFT, Transition.Kind.COVER, Transition.Kind.DITHER]:
		var t := Transition.play(self, kind)
		for part: CanvasItem in t.get_children():
			if part.material != null:
				assert_true(drawn.has((part.material as ShaderMaterial).shader), "warmed")
		_frames(t)
	game._open_pause(0)
	assert_eq(Transition.compiled, made, "none made after it")


func test_reduced_motion_dithers_every_change_and_calms_at_once() -> void:
	Transition.reduced = true
	assert_eq(Transition.between("stages", "fight"), [Transition.Kind.DITHER, 1])
	assert_eq(Transition.between("menu", "fighters"), [Transition.Kind.DITHER, 1])
	var t := Transition.change(self, "stages", "fight")
	assert_eq(t.kind, Transition.Kind.DITHER)
	assert_false(is_instance_valid(t._storm), "no cloud")
	assert_eq(_frames(t), Tempest.Motion.DITHER)
	var calm: ColorRect = add_child_autofree(Transition.Calm.new())
	assert_eq((calm.material as ShaderMaterial).get_shader_parameter("amount"), 1.0)
	Transition.reduced = false
	var stepped: ColorRect = add_child_autofree(Transition.Calm.new())
	assert_lt(float((stepped.material as ShaderMaterial).get_shader_parameter("amount")), 1.0, "else it steps in")


## The same fight, once with the tempest playing over its start and once with it taken away: the sim must not differ.
func _fight(with: bool) -> int:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.seed_value = 7
	game.menu.local.emit()
	game._process(DT)
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game._process(DT)
	game.picker.chosen.emit("swamp")
	game._process(DT)
	assert_eq(Transition.current.kind, Transition.Kind.COVER, "into the fight")
	if not with:
		Transition.current.free()
	for k in 400:
		game._physics_process(DT)
		game._process(DT)
		if k == 5 and with:
			Transition.current._input(_press())  # and a hurried one
		if is_instance_valid(Transition.current):
			Transition.current._process(DT)
	assert_gt(game.sim.frame, 300, "the fight ran")
	return game.sim.checksum()


func test_a_fight_is_the_same_with_and_without_its_transition() -> void:
	assert_eq(_fight(true), _fight(false))


## The start count stands still while the tempest hides it, then runs; a screen with no old frame holds nothing.
func test_the_count_waits_for_the_tempest() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	var t := Transition.play(self, Transition.Kind.COVER)
	game._physics_process(DT)
	assert_eq(game.sim.start_left, Sim.START_COUNT - 1, "headless: nothing is hidden, no wait")
	t.shot = PlaceholderTexture2D.new()
	game._physics_process(DT)
	assert_eq(game.sim.start_left, Sim.START_COUNT - 1, "held")
	_frames(t)
	game._physics_process(DT)
	assert_eq(game.sim.start_left, Sim.START_COUNT - 2, "cleared: it runs")


## Past the middle the old screen has no part left: a region of no width would draw all of it.
func test_the_old_screen_is_gone_once_the_breeze_has_passed_it() -> void:
	for way: int in [1, -1]:
		var t := Transition.play(self, Transition.Kind.DRIFT, way)
		t.shot = PlaceholderTexture2D.new()
		t._show(3)
		assert_true(t._old.visible)
		t._show(Tempest.Motion.DRIFT / Tempest.Motion.TICKS - 1)
		assert_false(t._old.visible)


func test_coming_back_to_the_pause_has_no_tempest_and_keeps_the_fights_music() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	game._process(DT)
	game._open_pause(0)
	game.pause.controls.emit()
	game._process(DT)
	assert_eq(game._music_screen(), "fight", "paused behind the controls")
	if is_instance_valid(Transition.current):
		Transition.current.free()
	game.controls.back.emit()
	game._process(DT)
	assert_not_null(game.pause)
	assert_false(is_instance_valid(Transition.current), "nothing over the panel")
	game.pause.menu.emit()
	assert_eq(game._music_screen(), "menu", "the fight is left")


func test_the_lobby_has_the_menus_music() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_eq([game._top_screen(), game._music_screen()], ["fight", "menu"])


## A slow frame runs the physics before _process has made the cloud: the count must not begin, or sound, first.
func test_the_count_does_not_begin_before_its_cloud() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	game._top = "versus"
	Main.holds_start = true
	Sfx.last_ui = ""
	game._physics_process(DT)
	assert_eq([game.sim.frame, Sfx.last_ui], [0, ""], "held, and silent")
	game._process(DT)
	game._physics_process(DT)
	Main.holds_start = false
	assert_eq([game.sim.frame, game.hud._count_heard], [1, "3"])


## After a Decisive Victory the breeze to the win screen is blood; the next one is a cloud again.
func test_only_the_breeze_after_a_decisive_victory_is_blood() -> void:
	Transition.bloody = true
	for red: bool in [true, false]:
		var t := Transition.play(self, Transition.Kind.DRIFT)
		assert_eq((t._storm.material as ShaderMaterial).get_shader_parameter("blood"), float(red))
	Transition.bloody = true
	assert_false(Transition.play(self, Transition.Kind.COVER).blood, "never the tempest into a fight")
	assert_false(Transition.bloody)
