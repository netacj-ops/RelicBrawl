extends GutTest
## A line-up match on the screen: everybody of every line is read before the start, and who is drawn, heard and coloured
## follows who fights now.

const Main := preload("res://view/main.gd")
const A: PackedStringArray = ["knight", "chief", "monk"]
const B: PackedStringArray = ["huscarl", "monk", "knight"]

var _alts := FighterSelect.alts.duplicate()


func before_each() -> void:
	RulesScreen.path = ""
	MatchClock.minutes = 0


func after_each() -> void:
	FighterSelect.alts = _alts.duplicate()
	Main.cpu_mode = Bot.Mode.FIGHT


func _game() -> Node2D:
	Main.cpu_mode = Bot.Mode.OFF
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.rules = MatchRules.from_dict({"mode": MatchRules.Mode.LINEUP, "line_size": 3})
	game.lineup.assign([A, B])
	game.count = 2
	game._close_menu()
	game._restart()
	game.sim.start_left = 0
	return game


func _tick(game: Node, frames := 1) -> void:
	for k in frames:
		game._physics_process(1.0 / 60.0)


func _fall(game: Node, i: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	f.y = game.sim.stage.blast_bottom + Fighter.SUB
	f.ground = -1
	f.state = Fighter.State.AIR
	_tick(game)


func test_the_next_one_is_drawn_and_heard_after_a_fall() -> void:
	var game := _game()
	assert_eq(game.cast(), PackedStringArray(["knight", "huscarl", "chief", "monk"]), "who fights first, then the rest, each once")
	assert_eq(game.picks.slice(0, 2), PackedStringArray(["knight", "huscarl"]))
	_tick(game, 3)
	_fall(game, 0)
	assert_eq(game.frames[0].warrior, "chief", "the next one's drawings at once: he is out of view")
	assert_eq(game.effects.names[0], "knight", "the sounds of a fall are his who fell")
	assert_same(LineRow.moves({"names": ["knight", "huscarl"]}, 0, game.sim), game.sim._kit("knight").moves, "a blow's number is the fallen one's move")
	assert_same(game.sim.fighters[0]._moves, game.sim._kit("chief").moves)
	var loads: int = FramePlayer.loads
	_tick(game, Fighter.RESPAWN_GONE + 2)
	assert_eq(game.effects.names[0], "chief")
	assert_eq(FramePlayer.loads, loads, "no file is read on the way")
	assert_eq(game.frames[1].warrior, "huscarl")
	assert_eq(ResultsScreen.standing(game.sim), PackedStringArray(["chief", "huscarl"]))


func test_nobody_changes_colour_as_the_lines_go_on() -> void:
	var game := _game()
	FighterSelect.alts[0] = 2
	FighterSelect.alts[1] = 2
	var before: Array = [game.alt_swap(0, "monk"), game.alt_swap(1, "monk")]
	assert_ne(before[0], before[1], "two with him in their lines: two colours")
	_tick(game, 3)
	_fall(game, 0)
	assert_eq([game.alt_swap(0, "monk"), game.alt_swap(1, "monk")], before)


func test_a_seat_without_a_line_gets_one() -> void:
	var game := _game()
	game.rules.line_size = 5
	game._restart()
	for line: PackedStringArray in game.sim.lines:
		assert_eq(line.size(), 5)
	assert_eq(game.sim.lines[0][0], "knight", "his pick first")
	assert_true(RulesScreen._plain(game._match_rules()).lines.is_empty(), "the kept rules hold nobody's picks")


func test_a_decider_is_between_those_who_stood_at_the_end() -> void:
	var game := _game()
	_tick(game, 3)
	_fall(game, 0)
	game._decide = PackedInt32Array([0, 1])
	game._restart()
	assert_true(game.sim.lines.is_empty())
	assert_eq(game.sim.fighter_names, PackedStringArray(["chief", "huscarl"]))


func test_a_fall_is_told_by_name_on_the_results() -> void:
	var game := _game()
	_tick(game, 3)
	_fall(game, 0)
	_tick(game, 2)
	assert_eq(game.stats.fell_line(0), "Fell to himself")
	assert_eq(game.stats.fell_line(1), "")
	game.stats.fell_to[1] = PackedStringArray(["monk", "", "", "monk"])
	assert_eq(game.stats.fell_line(1), "Fell to %s, himself x2, %s" % [FighterSelect.shown("monk"), FighterSelect.shown("monk")])


func test_each_picks_his_line_one_after_the_other() -> void:
	var s := FighterSelect.new(PackedStringArray(["knight", "knight"]), func() -> Array[bool]: return [false, true] as Array[bool], 3)
	add_child_autofree(s)
	s.set_physics_process(false)
	assert_eq(s.lines[1].size(), 3, "the CPU has one")
	var tap := func(input: int) -> void:
		s.feed(0, input)
		s.feed(0, InputFrame.NEUTRAL)
	tap.call(InputFrame.NEUTRAL | InputFrame.ATTACK)
	tap.call(InputFrame.NEUTRAL | InputFrame.ATTACK)
	assert_eq(s.lines[0], PackedStringArray(["knight", "knight"]))
	assert_false(s.all_ready(), "one is missing")
	tap.call(InputFrame.NEUTRAL | InputFrame.SPECIAL)
	assert_eq(s.lines[0], PackedStringArray(["knight"]), "Special takes the last one back")
	assert_true(s.foot().any(func(row: Array) -> bool: return row[2] == "Take Back"), str(s.foot()))
	s.cursor[0] = s._ids.find(FighterSelect.RANDOM)
	s._at[0] = FighterSelect.RANDOM_SLOT
	tap.call(InputFrame.NEUTRAL | InputFrame.ATTACK)
	assert_eq(s.lines[0], PackedStringArray(["knight", FighterSelect.RANDOM]), "Random fills one place")
	tap.call(InputFrame.NEUTRAL | InputFrame.ATTACK)
	assert_true(s.all_ready())
	watch_signals(s)
	s.confirm()
	assert_signal_emitted(s, "chosen")
	assert_false(FighterSelect.RANDOM in s.lines[0], str(s.lines[0]))
	assert_eq(s.lines[0][0], "knight")


func test_a_guest_is_asked_for_his_line_and_fights_with_it() -> void:
	var game := _game()
	game.rules = MatchRules.new()  # he knows nothing of it: the host's rules say so
	game.lineup.clear()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var host := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	host.rules = MatchRules.from_dict({"mode": MatchRules.Mode.LINEUP, "line_size": 3})
	host.line = A
	host.fighter = A[0]
	host.has.assign(Sim.fighter_list())
	game._go_online("ABCD", LoopbackTransport.new(hub, 1))
	var run := func(until: Callable) -> void:
		for k in 900:
			LoopbackTransport.step(hub)
			host.tick(InputFrame.NEUTRAL)
			_tick(game)
			if until.call():
				return
			if k % 20 == 0:
				await wait_process_frames(1)  # files are read between pictures
	await run.call(func() -> bool: return game.chooser != null)
	assert_not_null(game.chooser, "the fire opens by itself")
	if game.chooser == null:
		return
	assert_eq(game.chooser.line, 3)
	assert_false(host.can_start(), "not before he has picked")
	for id in B:
		game.chooser._point(0, id)
		game.chooser.drop(0)
	game.chooser.confirm()
	await run.call(func() -> bool: return game.chooser == null and host.can_start())
	assert_true(host.can_start(), "%s %s" % [host.room_lines, host.status])
	host.confirm()
	await run.call(func() -> bool: return game.net.session != null and game.sim == game.net.session.sim)
	assert_eq(game.sim.lines, [A, B] as Array[PackedStringArray])
	assert_eq(game.frames[1].warrior, B[0])
	assert_eq(game.rules.mode, MatchRules.Mode.STOCK, "his own rules stay as he left them")
	host.leave()
	game.net.leave()
	await wait_process_frames(1)
