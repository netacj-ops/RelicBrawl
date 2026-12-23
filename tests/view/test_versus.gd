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
	game.chooser.chosen.emit(PackedStringArray(["gladiator", "ronin", "gladiator", "ronin"]).slice(0, want))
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
	game._physics_process(1.0 / 60.0)
	assert_eq([game.sim.frame, game.sim.start_left], [1, Sim.START_COUNT - 1], "the fight, from the top of its count")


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
		assert_eq(v._seats.map(func(s: Dictionary) -> String: return s.fighter), ["gladiator", "ronin", "gladiator", "ronin"].slice(0, n))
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
	var all: Array = VersusScreen.tips().general + VersusScreen.tips().fighters.gladiator + VersusScreen.tips().fighters.ronin + VersusScreen.tips().stages.colosseum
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
	var game := _splash(4)  # gladiator, ronin, gladiator, ronin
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
