extends GutTest
## Random match on screen (view/looking.gd): the wait, a fight against the computer meanwhile, the room, and who is left alone.


func before_all() -> void:
	Looking.connects = false


func after_all() -> void:
	Looking.connects = true


func _game() -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._look_for()
	game.looking.tick()
	return game


func test_the_wait_and_training_meanwhile() -> void:
	var game := _game()
	assert_eq([game.room.shown.wait, game.room.shown.act], ["Looking for an opponent", "Train meanwhile"])
	assert_false(game._try_pause(), "no pause under it")
	game._confirm()
	assert_true(Training.on and game.looking.meanwhile and game.room == null)
	assert_not_null(game.looking._search, "it goes on")
	game.looking.join(LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0))
	assert_false(Training.on, "somebody is there: out of the practice room")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.room.shown.head, "Opponent found")
	assert_true(game.net.stranger)
	await wait_process_frames(1)


func test_nobody_is_said_and_the_computer_is_called_one() -> void:
	var game := _game()
	game.looking._since -= Looking.QUIET_MS
	game.looking.tick()
	assert_eq([game.room.shown.lines[0], game.room.shown.act], ["Nobody is looking right now", "Fight the computer"])
	game._confirm()
	assert_false(Training.on)
	assert_eq(game.cpu_mode, Bot.Mode.FIGHT)
	game._open_menu()
	assert_null(game.looking, "the menu ends the search")
	await wait_process_frames(1)


func test_left_alone_he_looks_on_and_three_times_is_enough() -> void:
	var game := _game()
	for k in Looking.TRIES:
		game.looking.join(LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0))
		game.net._end("The host left the room")
		game.looking.tick()
		assert_null(game.net)
		assert_eq(game.looking._why == "", k < Looking.TRIES - 1, "try %d" % k)
	assert_eq([game.room.shown.head, game.room.again()], ["No opponent", true])
	game._confirm()
	assert_eq(game.looking._why, "", "once more")
	game._back()
	assert_not_null(game.menu)
	assert_null(game.looking)
	await wait_process_frames(1)


func test_the_fight_begins_by_itself_after_both_cards() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game.looking.join(LoopbackTransport.new(hub, 0))
	var other := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.STAND))
	other.stranger = true
	game.net.has = Sim.fighter_list()
	for k in 90:
		LoopbackTransport.step(hub)
		game.net.loading = false
		game._physics_process(1.0 / 60.0)
		other.tick(InputFrame.NEUTRAL)
	assert_null(game.net.session, "the cards are shown first")
	assert_string_contains(game.room.shown.wait, "begins in")
	game.looking._met -= Looking.SHOW_MS
	for k in 30:
		LoopbackTransport.step(hub)
		game.net.loading = false
		game._physics_process(1.0 / 60.0)
		other.tick(InputFrame.NEUTRAL)
	assert_not_null(game.net.session)
	assert_not_null(other.session, "the other one took the rules for fair: %s" % other.over)
	assert_true(game.stage_id in RandomMatch.MAPS)
	await wait_process_frames(1)
