extends GutTest
## Solo (smash plan part 7): the ladder (view/ladder.gd), the four hordes (view/horde.gd), the eight trials
## (content/trials.json, view/trials.gd), their list (view/solo_screen.gd) and the match view/main.gd makes of them.
## Needs the join lines in view/main.gd (_ready, _open_menu, _restart, _after_step, _open_results, _open_pause, _back).

const Main := preload("res://view/main.gd")


func before_each() -> void:
	Records.path = ""
	Records.load_file()


func after_each() -> void:
	SoloScreen.leave()
	SoloScreen.fighter = ""
	Main.cpu_mode = Bot.Mode.FIGHT
	MatchClock.minutes = 0
	FighterSelect.levels.fill(9)
	InputReader.seats.fill(-1)
	Replays.last = {}
	Replays._of = null
	ResultsScreen.next_label = "Rematch"
	ResultsScreen.notes = PackedStringArray()
	ResultsScreen.more = []


func _ko(victim: int, by: int) -> Array[Dictionary]:
	return [{"type": "ko", "player": victim, "target": victim, "attacker": by}]


func _texts(screen: Node) -> Array:
	return screen.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _press(screen: Node, text: String) -> void:
	for b: Button in screen.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			b.pressed.emit()
			return
	fail_test("no row " + text)


func test_the_ladder_meets_every_other_fighter_in_roster_order_then_his_own() -> void:
	Ladder.begin("ronin", 7)
	var others: Array = Array(Ladder.roster()).filter(func(id: String) -> bool: return id != "ronin")
	assert_eq(Array(Ladder.foes), others + ["ronin"], "the others in the roster's order, his own fighter last")
	assert_eq(Ladder.stages.size(), StageView.IDS.size())
	for id in StageView.IDS:
		assert_has(Array(Ladder.stages), id, "every stage once: none repeats")
	var first: Dictionary = SoloScreen.setup()
	assert_eq(Array(first["picks"]), ["ronin", others[0]])
	assert_eq(Array(first["lives"]), [2, 2], "two stocks each")
	assert_eq(first["stage"], Ladder.stages[0])
	Ladder.index = Ladder.foes.size() - 1
	assert_eq(Array(SoloScreen.setup()["lives"]), [2, 3], "the last fight: his 2 against 3")
	var again: PackedStringArray = Ladder.stages
	Ladder.begin("ronin", 7)
	assert_eq(Array(Ladder.stages), Array(again), "the same seed draws the same stages")


func test_the_ladder_counts_and_moves_on_only_after_a_win() -> void:
	Ladder.begin("gladiator", 1)
	var sim := Sim.new(2, 1, 2)
	SoloScreen.heard(sim, _ko(0, 1))
	SoloScreen.heard(sim, _ko(1, 0))
	assert_eq(Ladder.lost, 1, "his own falls, not the foe's")
	SoloScreen.on_match_over({"winner": 1, "frames": 600})
	assert_eq(Ladder.index, 0, "a lost fight is fought again")
	assert_eq(SoloScreen.next_label(), "Again")
	SoloScreen.on_match_over({"winner": 0, "frames": 900})
	assert_eq(Ladder.index, 1)
	assert_eq(SoloScreen.next_label(), "Next")
	assert_eq(Ladder.frames, 1500, "the lost fight's time counts too")
	assert_eq(SoloScreen.corner(), "Ladder 2 of %d" % Ladder.foes.size())
	for i in Ladder.foes.size() - 1:
		SoloScreen.on_match_over({"winner": 0, "frames": 60})
	assert_true(Ladder.cleared)
	assert_eq(SoloScreen.next_label(), "Again")
	var notes: PackedStringArray = SoloScreen.notes({})
	assert_eq(notes[0], "Ladder cleared")
	assert_eq(notes[1], "Fights won %d   Stocks lost 1   Time 0:%02d" % [Ladder.foes.size(), (1500 + 60 * (Ladder.foes.size() - 1)) / 60])
	SoloScreen.setup()
	assert_eq([Ladder.index, Ladder.lost, Ladder.frames, Ladder.cleared], [0, 0, 0, false], "Again after a cleared run: a new one")


func test_the_hordes_matches() -> void:
	Horde.begin("hundred", "knight", 3)
	var s: Dictionary = SoloScreen.setup()
	assert_eq(s["picks"].size(), 4)
	assert_eq(s["picks"][0], "knight")
	var foes: Array = Array(s["picks"]).slice(1)
	for f: String in foes:
		assert_ne(f, "knight", "other fighters")
		assert_eq(foes.count(f), 1, "each once while the roster has enough")
	assert_eq(Array(s["lives"]), [1, 99, 99, 99])
	assert_eq(s["rules"], {"lives": 99, "time": 0, "start": [0, 150, 150, 150], "launch": 100})
	Horde.begin("three", "knight", 3)
	assert_eq(SoloScreen.setup()["rules"]["time"], 10800)
	Horde.begin("merciless", "knight", 3)
	assert_eq(SoloScreen.setup()["rules"]["start"], [60, 0, 0, 0], "the CPUs at 0 %, he at 60 %")
	assert_eq(SoloScreen.kind(), "horde")


func _horde(mode: String, time := 0) -> Sim:
	Horde.begin(mode, "gladiator", 5)
	var s: Dictionary = SoloScreen.setup()
	var sim := Sim.new(4, 1, 99, null, null, s["picks"], s["stage"], time)
	SoloScreen.started(sim)
	return sim


func test_a_horde_counts_his_kos_and_ends() -> void:
	var sim: Sim = _horde("hundred")
	assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.lives), [1, 99, 99, 99], "his one stock against their 99")
	SoloScreen.heard(sim, _ko(2, 0))
	SoloScreen.heard(sim, _ko(3, 1))  # a CPU's KO
	SoloScreen.heard(sim, _ko(1, -1))  # a fall nobody caused
	assert_eq(Horde.kos, 1, "only the KOs credited to him")
	assert_eq(SoloScreen.corner(), "KOs 1")
	assert_eq(sim.winner(), -1)
	Horde.kos = Horde.GOAL - 1
	SoloScreen.heard(sim, _ko(1, 0))
	assert_eq(sim.winner(), 0, "Hundred ends at 100 KOs, and he has won")
	assert_eq(SoloScreen.notes({"frames": 9060})[0], "Hundred: 100 KOs in 2:31")
	var none: Array[Dictionary] = []
	sim = _horde("endless")
	assert_eq(Horde.kos, 0, "a new match counts from none")
	Horde.kos = 150
	SoloScreen.heard(sim, none)
	assert_eq(sim.winner(), -1, "Endless has no goal")
	sim.fighters[2].lives = 1
	SoloScreen.heard(sim, _ko(2, 0))
	assert_eq(sim.fighters[2].lives, 99, "the CPUs' stocks never run out")
	sim.fighters[0].lives = 0
	SoloScreen.heard(sim, none)
	assert_eq(sim.winner(), 1, "he has fallen: it ends, though three CPUs stood")
	assert_eq(SoloScreen.notes({})[0], "Endless: 151 KOs")
	sim = _horde("three", 100)
	sim.frame = 100
	assert_ne(sim.winner(), 0, "the clock alone gives the match to a CPU with more stocks")
	SoloScreen.heard(sim, none)
	assert_eq(sim.winner(), 0, "Three minutes: he stood when the time ran out")
	for k in 3:  # the game steps on through the GAME beat: the match stays his
		sim.step(PackedInt32Array([0, 0, 0, 0]))
		SoloScreen.heard(sim, _ko(2, 0))
		assert_eq(sim.winner(), 0, "still his, frame %d after the end" % (k + 1))
	assert_eq(Horde.kos, 0, "a fall after the end is no KO")
	SoloScreen.started(sim)
	assert_false(Horde.ended, "a new match may end again")


func test_the_eight_trials() -> void:
	var rows: Array[Dictionary] = Trials.list()
	assert_eq(Array(Trials.ids()), ["first_blood", "three_to_one", "glass", "two_on_one", "on_the_clock", "heavy_air", "last_stand", "the_wall"])
	for t in rows:
		Trials.begin(t["id"])
		assert_eq(SoloScreen.kind(), "trial")
		var s: Dictionary = SoloScreen.setup()
		assert_eq(s["lives"].size(), s["picks"].size(), t["id"])
		for f: String in s["picks"]:
			assert_has(Array(Sim.fighter_list()), f, t["id"])
		assert_has(Array(StageView.IDS), s["stage"], t["id"])
		assert_true(s["rules"]["start"].is_empty() or s["rules"]["start"].size() == s["picks"].size(), t["id"])
	Trials.begin("glass")
	assert_eq(SoloScreen.setup()["rules"]["start"], [100, 0])
	Trials.begin("heavy_air")
	assert_eq(SoloScreen.setup()["rules"]["launch"], 150)
	Trials.begin("on_the_clock")
	assert_eq(SoloScreen.setup()["rules"]["time"], 3600)
	Trials.begin("the_wall")
	assert_eq(Array(SoloScreen.setup()["lives"]), [3, 5])
	assert_eq(SoloScreen.notes({"winner": 0})[0], "Trial cleared: Three stocks against five")
	assert_eq(SoloScreen.notes({"winner": 1})[0], "Trial: Three stocks against five")
	Trials.begin("no_such_trial")
	assert_eq(SoloScreen.kind(), "", "an unknown trial starts nothing")


func test_the_solo_list() -> void:
	var s: SoloScreen = add_child_autofree(SoloScreen.new())
	watch_signals(s)
	var first: String = Ladder.roster()[0]
	assert_eq(_texts(s), ["Fighter: " + FighterSelect.shown(first), "Ladder", "Hundred", "Three minutes", "Endless", "Merciless", "Trials"])
	_press(s, "Fighter")
	assert_eq(SoloScreen.fighter, Ladder.roster()[1], "the row steps through the roster")
	s.lines[0].grab_focus()
	for step: Array in [[KEY_LEFT, 0], [KEY_A, -1], [KEY_D, 0], [KEY_RIGHT, 1]]:
		var e := InputEventKey.new()
		e.physical_keycode = step[0]
		e.pressed = true
		s._input(e)
		assert_eq(SoloScreen.fighter, Ladder.roster()[step[1]], "left and right too")
		assert_eq(s._man.warrior, SoloScreen.fighter, "and he comes to stand there")
	add_child_autofree(Menu.Held.new(func() -> bool: return true))  # the game's own: with a focus it makes the stick a d-pad
	for push: Array in [[0.7, 2], [0.9, 2], [0.1, 2], [-0.8, 1], [-0.7, 1], [0.0, 1]]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_X
		e.axis_value = push[0]
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		assert_eq(SoloScreen.fighter, Ladder.roster()[push[1]], "one push of the stick, one step (%.1f)" % push[0])
	_press(s, "Merciless")
	assert_signal_emitted(s, "play")
	assert_eq([SoloScreen.kind(), Horde.mode, Horde.fighter], ["horde", "merciless", Ladder.roster()[1]])
	_press(s, "Ladder")
	assert_eq([SoloScreen.kind(), Ladder.fighter], ["ladder", Ladder.roster()[1]], "one mode at a time")
	Records.data["trials"].append("glass")
	_press(s, "Trials")
	var list: Menu.ListScreen = s.get_child(s.get_child_count() - 1)
	var rows: Array = _texts(list)
	assert_eq(rows.size(), 8)
	assert_eq(rows[0], "Gladiator: Win with one stock each")
	assert_eq(rows[2], "Knight: You start every life at 100 %   (cleared)", "a cleared trial has its mark")
	_press(list, "Jarl")
	assert_eq([SoloScreen.kind(), Trials.id], ["trial", "on_the_clock"])
	assert_signal_emit_count(s, "play", 3)


func test_main_makes_the_solo_match_and_puts_local_play_back() -> void:
	var g: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var before: Array = [g.picks.duplicate(), g.stage_id, g.lives_arg, g.cpu_args.duplicate()]
	Trials.begin("on_the_clock")
	g._solo()
	assert_null(g.menu, "the fight is on")
	assert_eq(g.count, 2)
	assert_eq(Array(g.sim.fighter_names), ["huscarl", "knight"])
	assert_eq(g.stage_id, "causeway")
	assert_eq(g.sim.time_frames, MatchClock.frames(1), "a minute on the clock")
	assert_eq([g._is_cpu(0), g._is_cpu(1)], [false, true])
	Trials.begin("the_wall")
	InputReader.seats[1] = 5  # a second pad is seated: the foe stays the CPU's
	g._restart()
	assert_eq(Array(g.sim.fighter_names), ["knight", "huscarl"])
	assert_eq(g.sim.fighters.map(func(f: Fighter) -> int: return f.lives), [3, 5], "three stocks against five")
	assert_true(g._is_cpu(1))
	Horde.begin("endless", "ronin", 2)
	g._restart()
	assert_eq(g.count, 4)
	g._solo_heard(_ko(2, 0))
	assert_eq(g.hud.corner, "KOs 1")
	g._open_pause(0, false)
	for b: Button in g.pause.find_children("*", "Button", true, false):
		assert_eq(b.visible, b.text != "Change fighters", b.text)
	g._close_menu()
	g.sim.fighters[0].lives = 0
	g._physics_process(1.0 / 60.0)
	g._skip = true
	g._physics_process(1.0 / 60.0)
	assert_eq(ResultsScreen.notes[0], "Endless: 1 KOs   A new best")
	assert_eq(g.results._buttons.filter(func(b: Button) -> bool: return b.visible).map(func(b: Button) -> String: return b.text), ["Again", "Leave", "Change fighter", "Details"])
	g._back()
	assert_not_null(g.menu, "Leave is the menu")
	assert_eq(SoloScreen.kind(), "")
	assert_eq([g.picks, g.stage_id, g.lives_arg, g.cpu_args], before, "Local play finds its picks")
	assert_eq([g.count, g.sim.fighters.size(), MatchClock.minutes, g.hud.corner], [2, 2, 0, ""])


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


## A solo match in the game, past its countdown.
func _solo(g: Node2D) -> void:
	g._solo()
	g._close_menu()  # the versus splash
	g.sim.start_left = 0


func test_local_plays_rules_and_cpu_levels_stay_out_of_solo() -> void:
	var g := _game()
	g.rules = MatchRules.from_dict({"mode": 1, "teams": [0, 0, 1, 1], "launch": 200, "start": [300, 300, 300, 300], "pause": false, "first_to": 3})
	var local: Dictionary = g.rules.to_dict()
	FighterSelect.levels.assign([9, 1, 2, 3])
	Horde.begin("hundred", "ronin", 4)
	_solo(g)
	assert_eq([g.sim.rules.mode, g.sim.rules.teams.is_empty(), g.sim.rules.launch, g.sim.rules.pause], [MatchRules.Mode.STOCK, true, 100, true])
	assert_eq(g.sim.fighters.map(func(f: Fighter) -> int: return f.percent / 1000), [0, 150, 150, 150], "the horde's own start damage")
	assert_eq(FighterSelect.levels, [9, 9, 9, 9] as Array[int], "the game's own level, whatever Local play last had")
	var f6 := InputEventKey.new()
	f6.physical_keycode = KEY_F6
	f6.pressed = true
	g._unhandled_input(f6)
	assert_eq(g.cpu_mode, Bot.Mode.FIGHT, "F6 makes no standing dummies of the CPUs here")
	Trials.begin("glass")
	_solo(g)
	assert_eq(g.sim.fighters.map(func(f: Fighter) -> int: return f.percent / 1000), [100, 0])
	Trials.begin("heavy_air")
	_solo(g)
	assert_eq(g.sim.rules.launch, 150)
	g._open_menu()
	assert_eq(g.rules.to_dict(), local, "Local play's rules are back")
	assert_eq(FighterSelect.levels, [9, 1, 2, 3] as Array[int], "and its CPU levels")
	assert_eq(g.sim.rules.launch, 200)


## A pad that was seated as player 2 is still his: it is read, and pulled out it does not stop the CPU's fighter.
func test_any_pad_plays_a_solo_fight() -> void:
	InputReader.seats[1] = 4
	var g := _game()
	Trials.begin("glass")
	_solo(g)
	assert_true(g._is_cpu(1))
	if Bindings.rumble(0):
		assert_eq(g._pads_of(0), [4])
	g._on_pad(4, false)
	assert_eq(g._unplugged, [] as Array[int])
	assert_not_null(g.pause, "it pauses")
	InputReader.seats[1] = -1
	g._pad_join(5)
	InputReader.seats.assign([-1, -1, 6, -1])
	var foes: int = g.count
	g._pad_join(7)
	assert_eq(g.count, foes, "no more fighters than the mode has")
	InputReader.seats.assign([-1, -1, -1, -1])
	g._open_menu()


func test_leaving_in_mid_fight_keeps_local_plays_seats() -> void:
	for seats: int in [2, 4]:
		var g := _game()
		g._want = seats
		g._restart()
		for run in 2:
			if seats == 2:
				Horde.begin("endless", "ronin", 2)
			else:
				Trials.begin("glass")
			_solo(g)
			assert_eq(g.count, 4 if seats == 2 else 2)
			g._open_pause(0, false)
			g._open_menu()
			g._open_menu()  # as after Controls, How to play or Credits
			assert_eq([g.count, g.sim.fighters.size(), g._want], [seats, seats, 0])
			g._pick_fighters(func() -> void: pass)
			assert_eq(g.chooser.players.call().size(), seats, "the fighter select, run %d" % run)
			g._open_menu()


func test_a_lost_horde_run_is_headed_by_its_kos() -> void:
	var g := _game()
	Horde.begin("endless", "gladiator", 5)
	_solo(g)
	Horde.kos = 12
	g.sim.fighters[0].lives = 0
	for k in 5 + Main.RESULTS_AT:
		g._physics_process(1.0 / 60.0)
	assert_gt(g.sim.winner(), 0, "for the sim a CPU has won")
	assert_eq(g.hud._won(g.sim.winner()), "12 KOS")
	var said: Array = g.results.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(said, "12 KOS")
	assert_true(said.any(func(t: String) -> bool: return t.begins_with("Endless      Time")), str(said))
	for line: String in said:
		assert_false("WINS" in line or "V I C T O R" in line, line)
	assert_eq(Horde.heading(0), "", "he stood to the end: his win, as before")
	Horde.kos = 1
	assert_eq(Horde.heading(1), "1 KO")
	await wait_process_frames(1)


func test_three_minutes_ends_with_him_as_the_winner() -> void:
	var g := _game()
	Horde.begin("three", "gladiator", 5)
	_solo(g)
	g.count = 4
	g.sim.frame = g.sim.time_frames - 1
	g._advance()
	assert_eq(g.sim.winner(), 0)
	for k in Main.SKIP_FROM + 2:
		g._physics_process(1.0 / 60.0)
		assert_eq(g.sim.winner(), 0, "frame %d" % k)
	assert_null(g.results)
	Horde.kos = 20
	for i in 4:  # every row with its three lines
		g._heard(_ko((i + 1) % 4, i))
	g._confirm()  # the GAME beat is skipped
	g._physics_process(1.0 / 60.0)
	assert_not_null(g.results)
	assert_eq(Array(ResultsScreen.notes), ["Three minutes: 20 KOs   A new best", "Feat: Score 20 KOs in Three minutes"])
	await wait_process_frames(2)
	for part: Control in g.results.find_children("*", "BoxContainer", true, false) + g.results.find_children("*", "Label", true, false):
		assert_lt(part.get_global_rect().end.y, 540.0, "the fullest results are on the screen, their buttons too")
	Replays.dir = "user://test_solo_replays"  # as if this run could save one
	Replays.on_match_over({}, g)
	Replays.dir = Replays.DIR
	assert_eq(ResultsScreen.more, [], "no Save replay: a file cannot play a solo match back")
	assert_true(Replays.last.is_empty(), "nor is it recorded")


func test_the_records_lines_go_under_another_listeners() -> void:
	var g := _game()
	ResultsScreen.notes = PackedStringArray(["Replay"])
	g._solo_over({"winner": 0, "frames": 60, "solo": "replay", "seats": []})
	assert_eq(Array(ResultsScreen.notes), ["Replay"], "the watched replay's line stays")


func test_a_restarted_ladder_fight_costs_its_time_and_a_stock() -> void:
	var g := _game()
	Ladder.begin("ronin", 1)
	_solo(g)
	g._restart()
	assert_eq([Ladder.lost, Ladder.frames], [0, 0], "nothing fought yet: nothing lost")
	g.sim.frame = 600
	g._solo_heard([] as Array[Dictionary])
	g._restart()
	assert_eq([Ladder.lost, Ladder.frames], [1, 600 - Sim.START_COUNT + Sim.GO_FRAMES])
	g.sim.frame = 600
	g._solo_heard(_ko(0, 1))
	g._restart()
	assert_eq(Ladder.lost, 2, "the stock he lost in it, not one more")
	g.sim.frame = 600
	g._solo_heard([] as Array[Dictionary])
	g.sim.fighters[1].lives = 0
	SoloScreen.on_match_over({"winner": 0, "frames": 420})
	g._solo_heard([] as Array[Dictionary])  # the steps under the results
	g._restart()
	assert_eq([Ladder.index, Ladder.lost, Ladder.frames], [1, 2, 3 * 420], "Next is no restart")


## The owner: change characters at the end of any match. A horde begins again with the new fighter; a trial and a ladder
## half climbed keep theirs.
func test_a_horde_can_be_played_again_with_another_fighter() -> void:
	var g := _game()
	var local: PackedStringArray = g.picks.duplicate()
	FighterSelect.alts = PackedInt32Array([1, 2, 3, 0])
	Horde.begin("endless", "ronin", 2)
	_solo(g)
	g.sim.fighters[0].lives = 0
	g._physics_process(1.0 / 60.0)
	g._skip = true
	g._physics_process(1.0 / 60.0)
	g.results.fighters.emit()
	assert_not_null(g.chooser)
	g.chooser.back.emit()
	g._physics_process(1.0 / 60.0)
	assert_true(g.results != null and g.results.visible, "back: the results again")
	g.results.fighters.emit()
	FighterSelect.alts = PackedInt32Array([2, -1, -1, -1])  # as the one-seat select leaves them
	g.chooser.chosen.emit(PackedStringArray(["knight"]))
	assert_eq([g.sim.fighter_names[0], g.sim.fighters.size(), SoloScreen.kind(), Horde.mode], ["knight", 4, "horde", "endless"])
	g._open_menu()
	assert_eq(g.picks, local, "Local play keeps its picks")
	assert_eq(FighterSelect.alts, PackedInt32Array([1, 2, 3, 0]), "and its colours")
	FighterSelect.alts.fill(-1)
	Trials.begin("the_wall")
	assert_false(SoloScreen.can_change(), "a trial names its fighter")
	Ladder.begin("ronin", 1)
	assert_false(SoloScreen.can_change(), "one fighter climbs the ladder")
	Ladder.cleared = true
	assert_true(SoloScreen.can_change(), "cleared: a new run")
	SoloScreen.change("knight")
	assert_eq([Ladder.fighter, Ladder.index, Ladder.cleared], ["knight", 0, false])
	SoloScreen.leave()
