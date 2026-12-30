extends GutTest
## The versus splash (view/versus_screen.gd) between the stage select and the fight, and online over the count.

const Main = preload("res://view/main.gd")


func before_each() -> void:
	Main.human_seats.clear()  # static, and cpu_mode: another file may have left them changed
	Main.cpu_mode = Bot.Mode.FIGHT
	Main.splash = true  # off when headless: the other tests go straight to the fight
	InputReader.seats.assign([-1, -1, -1, -1])


func after_each() -> void:
	Main.splash = false
	InputReader.seats.assign([-1, -1, -1, -1])
	await wait_process_frames(1)


func _splash(want := 2) -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	for n in range(2, want):
		game.chooser.add_cpu()
		game.chooser._refresh()  # the seat is there from the next tick
	FighterSelect.alts.fill(-1)  # no chip was dropped: the colours are dealt out in the fight
	game.chooser.chosen.emit(PackedStringArray(["knight", "huscarl", "knight", "huscarl"]).slice(0, want))
	game.picker.chosen.emit("colosseum")
	return game


func _press(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	return key


func test_the_fight_waits_under_it_and_any_press_skips_it() -> void:
	var game := _splash()
	assert_not_null(game.versus, "picked a stage: the splash")
	assert_eq(game._top_screen(), "versus")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 0, "the fight waits")
	game.versus._input(_press(KEY_F11))
	assert_not_null(game.versus, "F11 is full screen, not a skip")
	game.versus._input(_press(KEY_ESCAPE))
	assert_null(game.versus)
	assert_null(game.pause, "Esc only skips it")
	_read(game)
	game._physics_process(1.0 / 60.0)
	assert_eq([game.sim.frame, game.sim.start_left], [1, Sim.START_COUNT - 1], "the fight, from the top of its count")


## The loading screen after a splash that was skipped: it stays while files are read, its share only grows, and then the fight.
func _read(game: Node2D) -> void:
	var frames := 0
	var was := 0.0
	while game.loader != null and frames < 1000:
		assert_eq(game._top_screen(), "versus")
		game._process(0.0)
		frames += 1
		if game.loader != null:
			assert_true(game.loader.share >= was and game.loader.share < 1.0, "the share grows and is never full before the end")
			was = game.loader.share
	assert_null(game.loader)
	assert_true(game._warming.is_empty(), "all read")


func test_a_skipped_splash_leaves_the_loading_screen_until_all_is_read() -> void:
	FramePlayer._cache.clear()
	var game := _splash()
	game.versus._input(_press(KEY_ESCAPE))
	assert_not_null(game.loader, "not all read: the loading screen")
	assert_true(game.hud.muted, "the count is not heard under it")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 0, "the fight waits")
	assert_eq(game.loader.wait.what, "Loading the fighters")
	_read(game)
	assert_false(game.hud.muted)
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 1, "then it begins")


func test_the_ticker_keeps_its_wait_and_says_the_seconds() -> void:
	var t: Ticker = add_child_autofree(Ticker.new())
	assert_false(t.visible, "nobody waits")
	t.say("Joining")
	assert_eq([t.visible, t.words()], [true, "Joining"])
	t._since -= 7000
	assert_eq(t.words(), "Joining, 7 s")
	t.say("Joining")
	assert_eq(t.words(), "Joining, 7 s", "the same wait goes on")
	t.say("Loading the fighters")
	assert_eq(t.words(), "Loading the fighters", "another begins anew")
	t.say("")
	assert_false(t.visible)


func test_the_pace_is_judged_from_its_end() -> void:
	var game := _splash()
	game._process(0.0)
	assert_true(game.draw_size.covered, "nothing under it counts")
	game.draw_size._settle = 0.0
	game._close_versus()
	assert_eq(game.draw_size._settle, DrawSize.SETTLE, "the fight's first seconds begin")
	game._process(0.0)
	assert_false(game.draw_size.covered)


func test_it_goes_on_its_own() -> void:
	var game := _splash()
	for n in VersusScreen.TIME - 1:
		game.versus._physics_process(1.0 / 60.0)
	assert_not_null(game.versus)
	game.versus._physics_process(1.0 / 60.0)
	assert_null(game.versus)


func test_a_rematch_has_none() -> void:
	var game := _splash()
	game._close_versus()
	game._restart()
	assert_null(game.versus)


func test_two_to_four_fighters_stand_on_screen_face_each_other_and_have_their_names() -> void:
	for n: int in [2, 3, 4]:
		var v: VersusScreen = _splash(n).versus
		assert_eq(v._seats.size(), n)
		assert_eq(v._seats.map(func(s: Dictionary) -> String: return s.fighter), ["knight", "huscarl", "knight", "huscarl"].slice(0, n))
		assert_eq(v._seats.map(func(s: Dictionary) -> bool: return s.cpu), [false, true, true, true].slice(0, n))
		assert_eq(v._seats[1].words, "LV %d" % FighterSelect.levels[1])
		assert_gt(v._fighters[0].scale.x, 0.0, "the left one looks right")
		assert_lt(v._fighters[-1].scale.x, 0.0, "the right one looks left")
		for k in n:
			var x: float = v._seats[k].x
			assert_between(x, 88.0, 960.0 - 76.0, "his plaque and coin are on the screen")
			assert_true(k == 0 or x - v._seats[k - 1].x >= 165.0, "and clear of his neighbour's")


## The tips are content/tips.json's now; every one of them is checked in tests/view/test_players.gd.
func test_the_tip_shown_is_one_of_the_files() -> void:
	var v: VersusScreen = _splash().versus
	var all: Array = VersusScreen.tips().general + VersusScreen.tips().fighters.knight + VersusScreen.tips().fighters.huscarl + VersusScreen.tips().stages.colosseum
	assert_true(all.any(func(tip: String) -> bool: return tip.to_upper() == v._tip), v._tip)
	for ch in v._tip:
		assert_true(ch == " " or ch in FighterSelect.PIXELS, "'%s' in: %s" % [ch, v._tip])
	assert_lt((v._tip.length() * 6 + 31) * VersusScreen.TIP_SIZE, 940, "with its TIP word, at the size it is drawn")


func test_a_pad_pulled_out_pauses_the_fight_and_a_new_one_joins_the_next() -> void:
	var game := _splash()
	InputReader.seats.assign([5, 6, -1, -1])
	game._on_pad(6, false)
	assert_null(game.versus)
	assert_not_null(game.pause, "pulled out on the splash: the pause, as in the fight")
	game = _splash()
	InputReader.seats.assign([5, 6, -1, -1])
	game._pad_join(7)
	assert_eq([game._joining, game.sim.fighters.size()], [3, 2], "the match shown is the one fought")


## Online the splash only covers the count: with it and without it, every tick steps the same frame to the same state,
## and it is gone before anyone can act. A rematch of the same players has none.
func test_online_it_never_holds_the_match() -> void:
	var states := []
	for on: bool in [false, true]:
		Main.splash = on
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		var hub := LoopbackTransport.hub(5, 0, 0, 0)
		game._go_online("", LoopbackTransport.new(hub, 0))
		var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
		for g: NetGame in [game.net, guest]:
			g._begin(11, 0, 1, PackedInt32Array([0, 1]))
		var frames := PackedInt32Array()
		var shown := 0
		for t in Sim.START_COUNT:
			LoopbackTransport.step(hub)
			game._physics_process(1.0 / 60.0)
			guest.tick(InputFrame.NEUTRAL)
			frames.append(game.sim.frame)
			if game.versus != null:
				shown += 1
				assert_gt(game.sim.start_left, Sim.GO_FRAMES + 60, "a second and more before GO")
		states.append([frames, game.sim.save_state(), guest.session.sim.save_state()])
		assert_true(shown > 60 if on else shown == 0, "shown %d ticks" % shown)
		game.net._begin(12, 0, 2, PackedInt32Array([0, 1]))
		game._physics_process(1.0 / 60.0)
		assert_null(game.versus, "a rematch")
	assert_eq(states[1], states[0], "the same frames and the same states")


func test_online_a_stalled_match_shows_its_message() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	LoopbackTransport.new(hub, 1)  # the guest is in the room, and never answers
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	game._physics_process(1.0 / 60.0)
	assert_not_null(game.versus)
	for t in 60:
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
	assert_null(game.versus)
	assert_string_contains(game.hud.banner, "Waiting")


## Review of batch C: the second of two on one fighter wears his second cloth here too, as in the fight.
func test_a_mirror_match_shows_both_cloths() -> void:
	var game := _splash(4)  # knight, huscarl, knight, huscarl
	for i in 4:
		var swap: Dictionary = game.alt_swap(i)
		assert_eq(swap.is_empty(), i < 2, "seat %d" % i)
		var m := game.versus._fighters[i].body.material as ShaderMaterial
		assert_eq(m.get_shader_parameter("alt_count"), (swap.get("from", PackedVector3Array()) as PackedVector3Array).size(), "seat %d" % i)


## Review of batch C: the count is not heard while the splash hides it.
func test_the_count_is_silent_under_it() -> void:
	var game := _splash()
	assert_true(game.hud.muted)
	Sfx.last_ui = ""
	game.hud._count_frame = -1
	game.hud._count_heard = ""
	game.hud.tick()
	assert_eq(Sfx.last_ui, "")
	game._close_versus()
	assert_false(game.hud.muted, "heard again once it is gone")


## On the web what lives of a map comes behind the title: the map stands still without it, and lives as soon as it came in under the splash.
func test_a_map_stands_still_until_what_lives_of_it_is_here() -> void:
	Packs._looked = true
	Packs.on = true
	Packs._packs = {"map/fleet": [1000.0, 0.0, 0.0, ""]}
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(PackedStringArray(["knight", "huscarl"]))
	game.picker.chosen.emit("fleet")
	var lives := func() -> bool: return game.stage.get_children().any(func(n: Node) -> bool: return n is StageView.Layer and (not n.loop.is_empty() or not n.alive.is_empty()))
	assert_true(game._still)
	assert_false(lives.call(), "still")
	assert_false(StageView.living_files("fleet", true).size() > 0, "nothing missing is asked for")
	Packs._here["map/fleet"] = true
	for n in 1000:
		if game._warm_next():
			continue
		break
	assert_false(game._still)
	assert_true(lives.call(), "it came in under the splash")
	assert_eq(game.stage.stage.hazards, game.sim.rules.hazards)
	Packs.on = false
	Packs._packs = {}
	Packs._here = {}


## With all of it here a pick still reads no big sheet in one block: one a call under the splash, or under the shut tempest once that is skipped.
func test_a_picked_map_is_read_a_picture_a_call() -> void:
	for skipped: bool in [false, true]:
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game.menu.local.emit()
		game.chooser.chosen.emit(PackedStringArray(["knight", "huscarl"]))
		await wait_process_frames(1)  # what an earlier test showed is let go
		var sheets: Array = Array(StageView.living_files("fleet", true))
		assert_false(sheets.all(func(path: String) -> bool: return ResourceLoader.has_cached(path)))
		game.set_process(false)
		game._still = true
		game._warming = PackedStringArray(["knight"])
		assert_false(game._come_alive(), "nothing is read for the old map under the select")
		game.picker.chosen.emit("fleet")
		var lives := func() -> bool: return game.stage.get_children().any(func(n: Node) -> bool: return n is StageView.Layer and not n.loop.is_empty())
		assert_true(game._still)
		assert_false(lives.call(), "none in the press")
		if skipped:
			game.versus.queue_free()
			game.versus = null
		while game._still and not game._warming.is_empty():
			var held: int = game._stage_ahead.size()
			if not game._warm_next():
				break
			assert_true(game._stage_ahead.size() <= held + 1, "one a call")
		assert_true(lives.call(), "it lives before the fight, skipped: %s" % skipped)
		assert_eq(game.stage.stage.hazards, game.sim.rules.hazards)
		game.queue_free()
		await wait_process_frames(1)


## A pack that lands once the fighters are read: seen under the splash still up; after that, by the next match on the same map.
func test_a_late_map_lives_under_the_splash_and_in_the_rematch() -> void:
	for rematch: bool in [false, true]:
		Packs._looked = true
		Packs.on = true
		Packs._packs = {"map/fleet": [1000.0, 0.0, 0.0, ""]}
		Packs._here = {}
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game.menu.local.emit()
		game.chooser.chosen.emit(PackedStringArray(["knight", "huscarl"]))
		game.picker.chosen.emit("fleet")
		var lives := func() -> bool: return game.stage.get_children().any(func(n: Node) -> bool: return n is StageView.Layer and not n.loop.is_empty())
		game._warm_all()
		assert_true(game._still and game._warming.is_empty(), "the fighters are read, the map is not here")
		if rematch:
			game._close_versus()
			game._restart()
			assert_false(lives.call(), "still on its way")
		Packs._here["map/fleet"] = true
		if rematch:
			game._restart()
		else:
			assert_not_null(game.versus)
			for n in 1000:
				if not game._come_alive():
					break
		assert_true(lives.call(), "the sea is there, rematch: %s" % rematch)
		assert_false(game._still)
		game.queue_free()
	Packs.on = false
	Packs._packs = {}
	Packs._here = {}
