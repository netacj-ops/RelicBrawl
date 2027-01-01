extends GutTest
## The match flow of view/main.gd (smash plan, part 4): menu > rules > fighters > stage, the match's numbers and
## `match_over`, a set (first to N wins), the sudden death after a tie, the pause rules and the stage choice rule.
## The controls and the rules are this test's own, never the owner's files.

const Main := preload("res://view/main.gd")

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_match_flow_%d.json" % OS.get_process_id()


func after_all() -> void:
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()


func before_each() -> void:
	RulesScreen.path = ""
	MatchClock.minutes = 0
	RulesScreen.sets.clear()
	RulesScreen.shown_set = 0
	StageSelect.random_out = PackedStringArray()
	StageSelect.random_pick = ""


func after_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	InputReader.mouse_down.clear()
	Main.cpu_mode = Bot.Mode.FIGHT
	Main.ask_rules = false
	Training.on = false
	MatchClock.minutes = 0
	if RulesScreen.path != "" and FileAccess.file_exists(RulesScreen.path):
		DirAccess.remove_absolute(RulesScreen.path)
	RulesScreen.path = ""


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


func _tick(game: Node, frames := 1) -> void:
	for k in frames:
		game._physics_process(1.0 / 60.0)


## A fight with `rules` on, the menu closed.
func _fight(rules: MatchRules = null) -> Node2D:
	var game := _game()
	if rules != null:
		game.rules = rules
	game._close_menu()
	game._restart()
	return game


## The fighters in `out` lose their last stock; then the GAME beat passes.
func _end(game: Node, out: Array) -> void:
	for i: int in out:
		game.sim.fighters[i].lives = 0
	_tick(game, 5 + Main.RESULTS_AT)


func _labels(screen: Node) -> String:
	return "\n".join(PackedStringArray(screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))


func test_the_menu_goes_rules_fighters_stage() -> void:
	var game := _game()
	game.menu.local.emit()
	assert_null(game.ruler, "headless: straight to the fighter select, as the other tests expect")
	assert_not_null(game.chooser)
	game._open_menu()
	Main.ask_rules = true
	game.menu.local.emit()
	assert_not_null(game.ruler, "Local play: the rules first")
	assert_null(game.chooser)
	assert_true(game._screen_open(), "the fight behind it waits")
	game.ruler.change("launch", 1)
	game.ruler.change("stocks", 1)
	game.ruler.done.emit()
	assert_null(game.ruler)
	assert_not_null(game.chooser, "then the fighters")
	assert_eq([game.rules.launch, game.lives_arg], [110, game.tuning.lives + 1])
	game.chooser.back.emit()
	assert_not_null(game.ruler, "back from the fighters: the rules")
	assert_eq(game.ruler.value("launch"), "1.1", "as they were left")
	game.ruler.done.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	assert_not_null(game.picker, "then the stage")
	assert_eq(game.picker.stocks, game.tuning.lives + 1, "its stocks picker shows the same rule")
	game.picker.chosen.emit("castle")
	assert_eq([game.sim.rules.launch, game.sim.fighters[0].lives], [110, game.tuning.lives + 1], "the fight has the rules")
	game.sim.rules.launch = 190
	assert_eq(game.rules.launch, 110, "the sim fights by a copy: the menus never change a match that runs")
	game._open_menu()
	game.menu.host.emit()
	assert_not_null(game.ruler, "Host online: the rules too")
	game.ruler.back.emit()
	assert_not_null(game.menu, "back from the rules: the menu")
	game.menu.training.emit()
	assert_null(game.ruler, "training has no rules to pick")
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("castle")
	assert_eq([game.sim.rules.launch, game.sim.rules.lives, game.sim.rules.pause], [100, 0, true], "and fights by the game as it ships")
	game._open_menu()
	await wait_process_frames(1)


func test_match_over_is_sent_once_with_the_numbers() -> void:
	var game := _fight()
	var heard: Array = []
	game.match_over.connect(func(summary: Dictionary) -> void: heard.append(summary))
	var events: Array[Dictionary] = [{"type": "hit", "attacker": 0, "target": 1, "damage": 88000},
		{"type": "ko", "player": 1, "target": 1, "attacker": 0}]
	game._heard(events)
	_end(game, [1])
	_tick(game, 30)
	assert_eq(heard.size(), 1, "once, when the results open")
	var s: Dictionary = heard[0]
	assert_eq([s.winner, s.stage, s.mode, s.solo], [0, game.stage_id, MatchRules.Mode.STOCK, ""])
	assert_eq(s.seats.size(), 2)
	assert_eq([s.seats[0].seat, s.seats[0].place, s.seats[0].kos, s.seats[0].dealt, s.seats[0].cpu], [0, 1, 1, 88, false])
	assert_eq([s.seats[1].place, s.seats[1].falls, s.seats[1].taken, s.seats[1].cpu, s.seats[1].fighter], [2, 1, 88, true, game.sim.fighter_names[1]])
	assert_string_contains(_labels(game.results), "Damage\n88\n", "the results show them")
	assert_string_contains(_labels(game.results), "Time 0:0")
	game._confirm()
	assert_eq(game.stats.dealt[0], 0, "a rematch counts from none")
	await wait_process_frames(1)


## In one go the results stopped the game for 120 ms: their parts are made in the pictures before, and they open no later.
func test_the_results_are_made_ready_before_they_open() -> void:
	var game := _fight()
	game.sim.fighters[1].lives = 0
	_tick(game)
	assert_gt(game._won_at, -1)
	while game.sim.frame - game._won_at < Main.RESULTS_AT - 1:
		_tick(game)
	assert_null(game.results, "not before their time")
	assert_not_null(game._made, "but made")
	assert_true(game._close.has(ResultsScreen.close_up(game.stage_id, not game.stage.platforms)), "and the map's picture read")
	var made: ResultsScreen = game._made
	_tick(game)
	assert_same(game.results, made, "on time")
	assert_null(game._made)
	game._restart()
	game.sim.fighters[1].lives = 0
	_tick(game)
	while game._made == null and game.sim.frame - game._won_at < Main.RESULTS_AT:
		_tick(game)
	assert_not_null(game._made)
	game._restart()
	assert_null(game._made, "a new fight: gone")
	await wait_process_frames(1)


func test_the_results_letters_are_drawn_once_before_the_fight() -> void:
	ResultsScreen._warm.clear()
	var on: Node = add_child_autofree(Node.new())
	var n := 0
	while ResultsScreen.warm_next(on, PackedStringArray(["knight", "huscarl"]), 2) and n < 100:
		n += 1
	assert_eq(on.get_child_count(), n, "a word a call")
	assert_eq(n, 1 + 6 + 2 * 3)
	assert_false(ResultsScreen.warm_next(on, PackedStringArray(["huscarl"]), 2), "none twice")


func test_first_to_two_is_a_set() -> void:
	var rules := MatchRules.new()
	rules.first_to = 2
	var game := _fight(rules)
	_end(game, [1])
	assert_eq(Array(game.wins), [1, 0, 0, 0, 0, 0, 0, 0])
	assert_string_contains(_labels(game.results), "Set 1 - 0")
	assert_eq(game.results._buttons[0].text, "Next match")
	var first: Sim = game.sim
	game._confirm()
	assert_ne(game.sim, first, "the next match starts")
	assert_eq(Array(game.wins), [1, 0, 0, 0, 0, 0, 0, 0], "the set goes on")
	assert_eq(game.hud.get("wins"), game.get("wins") if "wins" in game.hud else null, "the HUD has the set's wins, once it draws them")
	_end(game, [0])
	assert_string_contains(_labels(game.results), "Set 1 - 1")
	game._confirm()
	_end(game, [1])
	assert_eq(Array(game.wins), [2, 1, 0, 0, 0, 0, 0, 0])
	assert_string_contains(_labels(game.results), "wins the set")
	assert_eq(game.results._buttons[0].text, "Rematch", "the set is won: the usual buttons")
	_tick(game, 20)
	assert_eq(Array(game.wins), [2, 1, 0, 0, 0, 0, 0, 0], "a win is counted once")
	game._confirm()
	assert_eq(Array(game.wins), [0, 0, 0, 0, 0, 0, 0, 0], "a new set")
	game._close_menu()
	var teams := MatchRules.new()
	teams.first_to = 2
	teams.teams = PackedInt32Array([1, 0])
	game.rules = teams
	game._restart()
	_end(game, [1])
	assert_eq(Array(game.wins), [0, 1, 0, 0, 0, 0, 0, 0], "with teams the wins are the team's: player 1 is in team B")
	assert_string_contains(_labels(game.results), "Set 0 - 1")
	await wait_process_frames(1)


func test_a_tie_starts_a_sudden_death() -> void:
	var game := _fight()
	var heard: Array = []
	game.match_over.connect(func(summary: Dictionary) -> void: heard.append(summary))
	var ko: Array[Dictionary] = [{"type": "ko", "player": 1, "target": 1, "attacker": 0}]
	game._heard(ko)
	var first: Sim = game.sim
	for i in 2:
		game.sim.fighters[i].lives = 0
	_tick(game, 20)
	assert_eq(game.hud.banner, "SUDDEN DEATH", "in the GAME beat's place")
	_tick(game, Main.RESULTS_AT)
	assert_null(game.results, "no results yet")
	assert_ne(game.sim, first, "a decider started")
	assert_true(game.sim.rules.sudden)
	assert_eq(Array(game.sim.rules.seats), [0, 1], "between the tied seats")
	assert_eq(game.hud.banner, "")
	assert_false(game.rules.sudden, "the menu's rules are untouched")
	game._heard(ko)
	assert_eq(game.stats.falls[1], 1, "the decider's falls are not counted: the first match's numbers stay")
	_end(game, [0])  # player 2 wins the decider
	assert_not_null(game.results)
	assert_eq(heard.size(), 1)
	assert_eq([heard[0].winner, heard[0].seats[1].place, heard[0].seats[0].place], [1, 1, 2], "the decider's winner first")
	game._confirm()
	assert_false(game.sim.rules.sudden, "the rematch is a match as picked")
	var second: Sim = game.sim
	for round in 3:  # a tie, its decider tied, that one's decider tied too
		for i in 2:
			game.sim.fighters[i].lives = 0
		_tick(game, 5 + Main.RESULTS_AT)
	assert_ne(game.sim, second)
	assert_true(game.sim.rules.sudden, "the second decider")
	assert_not_null(game.results, "a second tied decider is a draw, as before")
	assert_eq(heard[1].winner, -2)
	game._confirm()
	var off := MatchRules.new()
	off.sudden_death = false
	game.rules = off
	game._restart()
	var third: Sim = game.sim
	_end(game, [0, 1])
	assert_eq(game.sim, third, "the rule off: no decider")
	assert_not_null(game.results, "a draw at once")
	await wait_process_frames(1)


## His pad comes out in the tie's GAME beat, where nothing pauses: the CPU must not fight his decider.
func test_a_pad_pulled_in_the_beat_of_a_tie_stands_idle_in_the_decider() -> void:
	InputReader.seats[1] = 4
	var game := _fight()
	for i in 2:
		game.sim.fighters[i].lives = 0
	_tick(game, 20)
	game._on_pad(4, false)
	_tick(game, Main.RESULTS_AT)
	assert_true(game.sim.rules.sudden)
	assert_false(game._is_cpu(1), "nobody's seat, not the CPU's")
	_end(game, [1])
	game._confirm()
	assert_true(game._is_cpu(1), "the next match: the CPU's, as after any other")
	await wait_process_frames(1)


## A third pad pressed in a fight that ends in a tie waits past the decider: its results open, and the next match has three.
func test_a_joined_pad_waits_past_the_decider() -> void:
	var game := _fight()
	game._joining = 3
	for i in 2:
		game.sim.fighters[i].lives = 0
	_tick(game, 20 + Main.RESULTS_AT)
	assert_true(game.sim.rules.sudden)
	assert_eq(game.sim.fighters.size(), 2, "the decider is the tied two's")
	_end(game, [1])
	assert_not_null(game.results, "and it ends")
	game._confirm()
	assert_eq(game.sim.fighters.size(), 3)
	await wait_process_frames(1)


## A Time match that ties: after its decider the rows are the first match's, so its score is too.
func test_a_time_ties_results_keep_the_score() -> void:
	var game := _game()
	game.rules = MatchRules.new()
	game.rules.mode = MatchRules.Mode.TIME
	MatchClock.minutes = 1
	game._close_menu()
	game._restart()
	for i in 2:
		game.sim.score[i] = 2
	game.sim.frame = game.sim.time_frames
	_tick(game, 5 + Main.RESULTS_AT)
	assert_true(game.sim.rules.sudden)
	_end(game, [1])
	assert_string_contains(_labels(game.results), "Score\n+2")
	await wait_process_frames(1)


## A pad that joined mid-fight is in the next match: a new set. The same people: whose turn the stage is stays.
func test_a_joined_player_starts_a_new_set() -> void:
	var rules := MatchRules.new()
	rules.first_to = 3
	var game := _fight(rules)
	_end(game, [1])
	assert_eq(Array(game.wins), [1, 0, 0, 0, 0, 0, 0, 0])
	game._joining = 3
	game._confirm()
	assert_eq([game.sim.fighters.size(), Array(game.wins)], [3, [0, 0, 0, 0, 0, 0, 0, 0]])
	await wait_process_frames(1)


## Online the player in charge starts the decider, as a rematch for the tied seats; Enter during its beat is no plain
## rematch, and the match after it is one as picked again.
func test_a_tie_online_starts_one_decider_for_both() -> void:
	var game := _game()
	game._close_menu()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var host := NetGame.new(game.tuning, game.moves, LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	game.net = host
	host.rules.launch = 120
	guest.rules.launch = 120
	for g: NetGame in [host, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]), _knights(2))
	var step := func() -> void:
		LoopbackTransport.step(hub)
		game._net_tick()
		guest.tick(InputFrame.NEUTRAL)
	for k in 5:
		step.call()
	var first: Sim = game.sim
	for g: NetGame in [host, guest]:
		for f in g.session.sim.fighters:
			f.lives = 0
	for k in 40:
		step.call()
	game._show_results()
	assert_eq(game.hud.banner, "SUDDEN DEATH")
	game._confirm()
	step.call()
	assert_eq(game.sim, first, "Enter in the beat starts nothing")
	for k in 200:
		if game.sim != first:
			break
		step.call()
		game._show_results()
	assert_ne(game.sim, first, "the decider started")
	assert_null(game.results)
	for g: NetGame in [host, guest]:
		assert_true(g.session.sim.rules.sudden)
		assert_eq([Array(g.session.sim.rules.seats), g.session.sim.rules.launch], [[0, 1], 120])
	assert_false(host.rules.sudden, "the next start is a match as picked")
	assert_eq(host.rules.launch, 120)
	assert_eq(game._first.rows.size(), 2, "the first match's places are kept")
	host.leave()
	guest.leave()
	await wait_process_frames(1)


func test_pause_off_opens_only_when_held() -> void:
	var rules := MatchRules.new()
	rules.pause = false
	var game := _fight(rules)
	var down := [true]
	game.pause_down = func(_by: int) -> bool: return down[0]
	assert_true(game._try_pause(), "the press is used up")
	assert_null(game.pause, "a tap does nothing")
	assert_eq(game.hud.corner, "Hold to pause")
	down[0] = false
	game._held_pause(game._hold, -1)
	assert_null(game.pause, "let go before the 60 frames: nothing")
	assert_eq(game.hud.corner, "")
	down[0] = true
	game._try_pause()
	game._try_pause()
	game._held_pause(game._hold - 1, -1)
	assert_null(game.pause, "a press that was let go opens nothing, though another is held now")
	game._held_pause(game._hold, -1)
	assert_not_null(game.pause, "held 60 frames: the pause, so nobody is trapped")
	game.pause.resume.emit()
	down[0] = false  # no button is down: the window lost the focus, or a pad came out
	assert_true(game._try_pause())
	assert_not_null(game.pause, "those pause at once")
	assert_eq(Main.PAUSE_HOLD, 60)
	game._close_menu()
	game.rules = MatchRules.new()
	game._restart()
	game._try_pause(0)
	assert_eq(game.pause.pauser, 0, "pause on: it opens at once, and only the pauser's Start or Esc resumes")
	game._close_menu()
	game._try_pause(1)
	assert_eq(game.pause.pauser, -1, "a CPU's seat: anyone")
	game._close_menu()
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	assert_eq(game.pause.pauser, PausePanel.KEYBOARD, "Esc: a keyboard paused it")
	game.pause.controls.emit()
	game.controls.back.emit()
	assert_not_null(game.pause, "back from the controls: the same pause")
	assert_eq(game.pause.pauser, PausePanel.KEYBOARD, "and still his")
	game._close_menu()
	game._try_pause(0)
	game.pause.fighters.emit()
	game.chooser.back.emit()
	assert_eq(game.pause.pauser, 0, "back from the fighters: still player 1's")
	await wait_process_frames(1)


func test_the_stage_choice_rule_names_who_picks() -> void:
	InputReader.seats[1] = 4  # player 2 holds a pad: two people
	var rules := MatchRules.new()
	rules.stage_pick = MatchRules.StagePick.TURNS
	var game := _fight(rules)
	game._pick_stage()
	assert_eq(game.picker.picker_seat, 0, "take turns: player 1 first")
	game.picker.chosen.emit("castle")
	_end(game, [1])
	game._confirm()
	assert_not_null(game.picker, "the next match: the stage select again")
	assert_eq(game.picker.picker_seat, 1, "player 2's turn")
	game.picker.chosen.emit("temple")
	assert_eq(game.stage_id, "temple")
	game.rules.stage_pick = MatchRules.StagePick.LOSER
	game._pick_stage()
	assert_eq(game.picker.picker_seat, 1, "loser picks: player 2 lost the last match")
	game.picker.chosen.emit("temple")
	_end(game, [0])
	game._confirm()
	assert_eq(game.picker.picker_seat, 0, "now player 1 lost")
	game._close_menu()
	game.rules.stage_pick = MatchRules.StagePick.RANDOM
	var played: Sim = game.sim
	game._confirm()
	assert_null(game.picker, "random: no screen")
	assert_ne(game.sim, played, "a match starts")
	assert_ne(game.stage_id, "temple", "on a stage drawn, never the one just played")
	game.rules.stage_pick = MatchRules.StagePick.PLAYERS
	_end(game, [1])
	var where: String = game.stage_id
	game._confirm()
	assert_null(game.picker, "players pick: Again keeps the stage, as before")
	assert_eq(game.stage_id, where)
	game._pick_stage()
	assert_eq(game.picker.picker_seat, -1, "and anyone picks")
	await wait_process_frames(1)


## The time limit saved with the rules is there again on the next start, on the rules screen and on the stage select.
func test_the_saved_time_limit_comes_back_through_main() -> void:
	RulesScreen.path = "user://test_flow_rules_%d.json" % OS.get_process_id()
	for mode: int in [MatchRules.Mode.STOCK, MatchRules.Mode.TIME]:
		var kept := MatchRules.new()
		kept.mode = mode as MatchRules.Mode
		kept.time = 5 * 3600
		RulesScreen.save_file(kept)
		MatchClock.minutes = 0  # as a game just opened
		var game := _game()
		Main.ask_rules = true
		game._pick_rules()
		assert_eq(game.ruler.value("time"), "5:00", "mode %d: the rules screen shows the saved time" % mode)
		game.ruler.done.emit()
		game.chooser.chosen.emit(game.picks.slice(0, game.count))
		assert_eq(game.picker.minutes, 5, "and the stage select")
		game.picker.add_time(1)
		game.picker.chosen.emit("castle")
		assert_eq(game.sim.rules.time, 8 * 3600, "the fight has what was picked there")
		assert_eq(RulesScreen.load_file().time, 8 * 3600, "and the file, for the next start")
		game._close_menu()
		Main.ask_rules = false
	await wait_process_frames(1)


## 1:00 and 2:00 are times the rules screen offers: the stage select shows them and can switch them off.
func test_the_stage_select_shows_and_changes_a_short_time() -> void:
	var game := _fight()
	for mins: int in [1, 2]:
		MatchClock.minutes = mins
		game._pick_stage()
		assert_eq(game.picker.minutes, mins)
		game.picker.add_time(-mins)
		assert_eq(game.picker.minutes, 0, "off")
		game.picker.chosen.emit("castle")
		assert_eq([MatchClock.minutes, game.sim.rules.time], [0, 0], "and it stays off")
		game._close_menu()
	var by_time := MatchRules.new()
	by_time.mode = MatchRules.Mode.TIME
	game.rules = by_time
	game._pick_stage()
	assert_eq(game.picker.minutes, 3, "a time match with no time picked: the 3:00 the sim plays")
	for n in 6:
		game.picker.add_time(1)
		assert_gt(game.picker.minutes, 0, "never off")
	var lives: int = game.picker.stocks
	game.picker.add_stocks(1)
	assert_eq(game.picker.stocks, lives, "and no stocks to pick")
	await wait_process_frames(1)


## A look at the fighter select is no new set; other fighters, more players or other rules are.
func test_the_set_ends_with_new_fighters_not_with_a_look() -> void:
	var rules := MatchRules.new()
	rules.first_to = 3
	rules.stage_pick = MatchRules.StagePick.LOSER
	InputReader.seats[1] = 4  # player 2 holds a pad: two people
	var game := _fight(rules)
	_end(game, [1])
	game._confirm()
	assert_eq(Array(game.wins), [1, 0, 0, 0, 0, 0, 0, 0])
	game.picker.back.emit()  # between two matches: the stage select, back to the fighters, the same ones go on
	assert_not_null(game.chooser)
	game.chooser.chosen.emit(game.picks.slice(0, 2))
	assert_eq([Array(game.wins), game.picker.picker_seat], [[1, 0, 0, 0, 0, 0, 0, 0], 1], "the set goes on, and player 2 lost the last one")
	game.picker.chosen.emit("castle")
	game._close_menu()
	game._try_pause(0)
	game.pause.fighters.emit()
	game.chooser.back.emit()
	assert_not_null(game.pause, "the same paused fight")
	assert_eq([Array(game.wins), game._loser, game._turn], [[1, 0, 0, 0, 0, 0, 0, 0], 1, 1])
	game._close_menu()
	_end(game, [1])
	game.results.fighters.emit()
	game.chooser.back.emit()
	assert_not_null(game.picker, "from the results: back to the stage, not out to the menu")
	assert_eq(Array(game.wins), [2, 0, 0, 0, 0, 0, 0, 0])
	game.picker.back.emit()
	var other: PackedStringArray = game.picks.slice(0, 2)
	other[0] = "huscarl" if other[0] != "huscarl" else "knight"
	game.chooser.chosen.emit(other)
	assert_eq([Array(game.wins), game._loser], [[0, 0, 0, 0, 0, 0, 0, 0], 1], "new fighters: a new set, by the same people")
	game.wins[0] = 1
	game.picker.back.emit()
	game.chooser.seats.emit(3)
	game.chooser.chosen.emit(PackedStringArray([other[0], other[1], "knight"]))
	assert_eq([Array(game.wins), game._loser], [[0, 0, 0, 0, 0, 0, 0, 0], -1], "a third player: all new")
	game._close_menu()
	game.wins[0] = 1
	Main.ask_rules = true
	game._pick_rules()
	game.ruler.done.emit()
	assert_eq(game.wins[0], 1, "the same rules: the set goes on")
	game._pick_rules()
	game.ruler.change("launch", 1)
	game.ruler.done.emit()
	assert_eq(game.wins[0], 0, "other rules: a new set")
	await wait_process_frames(1)


## Blood Oath from the menu sets the mode; in the file, and after the menu, everything is as he had it.
func test_blood_oath_is_lent_and_taken_back() -> void:
	RulesScreen.path = "user://test_flow_rules_%d.json" % OS.get_process_id()
	var game := _game()
	game.rules.launch = 110
	game.lives_arg = 4
	MatchClock.minutes = 5
	for hosting: bool in [false, true]:
		game._open_menu()
		game.menu.oath.emit(hosting)
		assert_not_null(game.chooser, "straight to the fighters")
		assert_eq([game.chooser.online, game.rules.mode, game._line_size(), game.rules.launch], [hosting, MatchRules.Mode.LINEUP, 3, 110])
		RulesScreen.save_file(game._match_rules())
		var kept: MatchRules = RulesScreen.load_file()
		assert_eq([kept.mode, kept.launch, kept.lives, kept.time], [MatchRules.Mode.STOCK, 110, 4, 5 * 3600], "the file has his own")
		MatchClock.minutes = 2
		game._open_menu()
		assert_eq([game.rules.mode, game._line_size(), game.rules.launch, game.lives_arg, MatchClock.minutes], [MatchRules.Mode.STOCK, 0, 110, 4, 5])
		assert_null(RulesScreen.aside)
		game.menu.local.emit()
		assert_eq(game._line_size(), 0, "Local play is not stuck in it")
	await wait_process_frames(1)


## Who joins with a code never sits at the camp fire, and still shows his page to who asks.
func test_a_guest_by_code_shows_his_page() -> void:
	var game := _game()
	game._go_online("test", LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 1))
	assert_true(game.net.own_page.is_valid())
	game.net.leave()
	await wait_process_frames(1)


## Who hosts a line-up match has picked his line: the room has all of it and does not send him to pick again.
func test_a_hosted_blood_oath_keeps_the_hosts_line() -> void:
	var game := _game()
	var his := PackedStringArray(["monk", "knight", "huscarl"])
	game.rules.mode = MatchRules.Mode.LINEUP
	game.lineup.resize(1)
	game.lineup[0] = his
	game._stage_chosen("swamp", true, LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0))
	assert_eq(game.net.rules.mode, MatchRules.Mode.LINEUP)
	assert_eq(game.net.line, his)
	game._net_tick()
	assert_null(game.chooser)
	game.net.leave()
	await wait_process_frames(1)


## The link of a line-up room says how many fighters each brings: its guest picks them at once, and the room does not ask again.
func test_a_guest_by_link_picks_his_line_once() -> void:
	for theirs: int in [3, 5]:
		var game := _game()
		game._open_menu()
		game._guest("TEST", 3)
		assert_eq([game.chooser.line, game.chooser.online], [3, true])
		var his := PackedStringArray(["monk", "knight", "huscarl"])
		game.lineup.resize(1)
		game.lineup[0] = his
		game._go_online("TEST", LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 1))
		game.net.rules.mode = MatchRules.Mode.LINEUP  # as the host's word brings them
		game.net.rules.line_size = theirs
		game._net_tick()
		assert_eq(game.net.line, his if theirs == 3 else PackedStringArray())
		assert_eq(game.chooser != null, theirs == 5, "asked only where the room plays another length by now")
		game.net.leave()
		await wait_process_frames(1)


## With stage choice Random a match starts without the select, but who asks for it gets it.
func test_random_still_shows_the_stages_to_who_asks() -> void:
	var rules := MatchRules.new()
	rules.stage_pick = MatchRules.StagePick.RANDOM
	var game := _fight(rules)
	_end(game, [1])
	var played: Sim = game.sim
	game.results.back.emit()
	assert_not_null(game.picker, "Choose a stage: the stage select")
	assert_eq(game.sim, played, "no new fight")
	game._close_menu()
	_tick(game)
	game._back()
	assert_not_null(game.picker, "Esc after a win: the same")
	game.picker.back.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	assert_null(game.picker, "forward from the fighters: a stage is drawn")
	assert_ne(game.sim, played)
	await wait_process_frames(1)


## `people` games in one match over a pretend network: [the hub, main with the game of seat `mine`, the others' NetGames].
func _online(people: int, mine := 0, rules := MatchRules.new()) -> Array:
	var game := _game()
	game._close_menu()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var nets: Array[NetGame] = []
	for seat in people:
		nets.append(NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, seat), Bot.think.bind(Bot.Mode.FIGHT)))
		nets[seat].rules = MatchRules.from_dict(rules.to_dict())
	for g in nets:
		g._begin(11, 0, 1, PackedInt32Array(range(people)), _knights(people))
	game.net = nets[mine]
	nets.remove_at(mine)
	_step([hub, game, nets], 5)
	return [hub, game, nets]


## As a real start names them: a rematch waits for the art of who was not in the last match.
func _knights(people: int) -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(people)
	out.fill("knight")
	return out


func _step(room: Array, times := 1) -> void:
	for k in times:
		LoopbackTransport.step(room[0])
		_tick(room[1])
		for g: NetGame in room[2]:
			if g.over == "":
				g.tick(InputFrame.NEUTRAL)


## Everybody's last stock at once, in every game still there; then `beat` frames.
func _tie(room: Array, beat: int) -> void:
	for g: NetGame in [room[1].net] + room[2]:
		if g.over == "" and g.net.id in room[0].ids:
			for f in g.session.sim.fighters:
				f.lives = 0
	_step(room, beat)


## The same, but on one frame of the fight in every game, as a real double KO is: their sums stay alike.
func _tie_on(room: Array, frame: int, beat: int) -> void:
	var games: Array = [room[1].net] + room[2]
	for k in 200:
		for g: NetGame in games:
			if g.session.sim.frame == frame:
				for f in g.session.sim.fighters:
					f.lives = 0
		if games.all(func(g: NetGame) -> bool: return g.session.sim.winner() == -2):
			break
		_step(room)
	assert_true(games.all(func(g: NetGame) -> bool: return g.session.sim.winner() == -2), "a tie in every game")
	_step(room, beat)


func _leave_all(room: Array) -> void:
	for g: NetGame in [room[1].net] + room[2]:
		g.leave()


func test_an_online_tie_of_three_starts_a_decider_also_under_f8() -> void:
	var room: Array = _online(3)
	var game: Node2D = room[1]
	var first: Sim = game.sim
	game._open_controls(game._close_menu)  # F8 on the machine in charge
	_tie(room, Main.RESULTS_AT + 20)
	assert_ne(game.sim, first, "it starts all the same: the others wait for it")
	assert_true(game.sim.rules.sudden)
	assert_eq(Array(game.sim.rules.seats), [0, 1, 2])
	for g: NetGame in room[2]:
		assert_true(g.session.sim.rules.sudden, "seat %d" % g.net.me)
	_leave_all(room)
	await wait_process_frames(1)


## Somebody dropped, or a friend is in the reopened room: the next start would be other people's match, so the tie is
## a draw, with its results and its numbers.
func test_an_online_tie_is_a_draw_when_the_players_changed() -> void:
	for dropped: bool in [true, false]:
		var room: Array = _online(3)
		var game: Node2D = room[1]
		var heard: Array = []
		game.match_over.connect(func(summary: Dictionary) -> void: heard.append(summary))
		if dropped:
			room[2][1].leave()
			_step(room, 10)
			assert_true(game.net.is_bot(2), "the CPU plays on for player 3")
		var first: Sim = game.sim
		_tie(room, 40)
		assert_eq(game.sim.winner(), -2)
		if not dropped:
			assert_eq(game.hud.banner, "SUDDEN DEATH")
			room[2].append(NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(room[0], 3), Bot.think.bind(Bot.Mode.FIGHT)))
		_step(room)
		assert_ne(game.hud.banner, "SUDDEN DEATH", "dropped %s: none is promised" % dropped)
		_step(room, Main.RESULTS_AT + 20)
		assert_eq(game.sim, first, "and no match starts by itself")
		assert_not_null(game.results, "the results instead")
		assert_eq([heard.size(), heard[0].winner if not heard.is_empty() else 0], [1, -2], "a draw, told once")
		assert_false(game.net.rules.sudden, "the room's rules are as picked")
		game.net.has = Sim.fighter_list()  # the art is read under drawn frames, which this test has none of
		game._confirm()
		_others_again(room)
		_step(room, 5)
		assert_ne(game.sim, first, "Enter: the rematch")
		assert_eq(game.sim.fighters.size(), 2 if dropped else 4)
		assert_false(game.sim.rules.sudden)
		_leave_all(room)
	await wait_process_frames(1)


## The friends press Again too: the rematch starts at once (NetGame.OPEN_MS).
func _others_again(room: Array) -> void:
	for g: NetGame in room[2]:
		if g.net.id in room[0].ids:
			g.confirm()


## A tie, its decider tied and that one's decider tied too: online it is a draw for everybody, on the host's screen
## and on a guest's, told once with the first match's places; the match after it is a plain one.
func test_an_online_decider_that_ends_in_ties_is_a_draw() -> void:
	for mine: int in [0, 1]:
		var room: Array = _online(2, mine)
		var game: Node2D = room[1]
		var heard: Array = []
		game.match_over.connect(func(summary: Dictionary) -> void: heard.append(summary))
		for n in Main.DECIDERS:
			var before: Sim = game.sim
			_tie_on(room, 40, Main.RESULTS_AT)
			if mine == 1:  # the host is a bare NetGame here: his screen's _start_decider
				room[2][0].rules.sudden = true
				room[2][0].rules.seats = PackedInt32Array([0, 1])
				room[2][0].confirm()
			_step(room, 20)
			assert_ne(game.sim, before, "seat %d: decider %d starts" % [mine, n + 1])
			assert_true(game.sim.rules.sudden)
			assert_null(game.results)
			assert_eq(heard.size(), 0, "seat %d: nothing is told before the end" % mine)
		var last: Sim = game.sim
		_tie_on(room, 40, Main.RESULTS_AT + Main.DECIDER_WAIT + 20)
		assert_eq(game.sim, last, "seat %d: no third decider" % mine)
		assert_not_null(game.results, "seat %d: the results" % mine)
		assert_eq([heard.size(), heard[0].winner if not heard.is_empty() else 0], [1, -2], "seat %d: a draw, told once" % mine)
		var other: NetGame = room[2][0]
		assert_eq([game.net.over, other.over], ["", ""])
		var same := 0
		for f: int in game.net.session.sums:
			if other.session.sums.has(f):
				same += 1
				assert_eq(game.net.session.sums[f], other.session.sums[f], "seat %d: the same at frame %d" % [mine, f])
		assert_gt(same, 3, "sums were compared")
		game.net.has = Sim.fighter_list()
		game._confirm()
		_others_again(room)
		_step(room, 5)
		assert_ne(game.sim, last, "seat %d: Enter: the rematch" % mine)
		assert_false(game.sim.rules.sudden)
		assert_false(other.session.sim.rules.sudden)
		_leave_all(room)
	await wait_process_frames(1)


## A guest who still expects the decider that the one in charge does not start is not left waiting.
func test_a_guest_is_not_stuck_when_no_decider_comes() -> void:
	var room: Array = _online(3, 1)
	var game: Node2D = room[1]
	_tie(room, Main.RESULTS_AT + 20)
	assert_eq(game.hud.banner, "SUDDEN DEATH", "he waits a little")
	assert_null(game.results)
	_step(room, Main.DECIDER_WAIT)
	assert_not_null(game.results, "then it is a draw")
	var first: Sim = game.sim
	game._confirm()
	_others_again(room)
	_step(room, 5)
	assert_ne(game.sim, first, "and Enter works again")
	_leave_all(room)
	await wait_process_frames(1)


## The wins go by place in the match, so they belong to the people who were in it.
func test_the_online_set_ends_when_the_players_change() -> void:
	var rules := MatchRules.new()
	rules.first_to = 3
	var room: Array = _online(3, 0, rules)
	var game: Node2D = room[1]
	game.wins[2] = 1
	var again := func() -> void:
		for g: NetGame in [game.net] + room[2]:
			if g.net.id in room[0].ids:
				for i in g.session.sim.fighters.size() - 1:
					g.session.sim.fighters[i].lives = 0
		_step(room, 40)
		var old: Sim = game.sim
		game.net.confirm()
		_others_again(room)
		_step(room, 5)
		assert_ne(game.sim, old, "the next match")
	again.call()
	assert_eq(Array(game.wins), [0, 0, 1, 0, 0, 0, 0, 0], "the same three: the set goes on")
	room[2][0].leave()
	_step(room, 10)
	assert_eq(Array(game.wins), [0, 0, 1, 0, 0, 0, 0, 0], "this match still counts for the three")
	again.call()
	assert_eq(game.sim.fighters.size(), 2)
	assert_eq(Array(game.wins), [0, 0, 0, 0, 0, 0, 0, 0], "two are left: a new set, nobody has another's win")
	game.wins[0] = 1
	game._room = []  # what _net_tick makes of a drop or a room that is a lobby again
	again.call()
	assert_eq(Array(game.wins), [0, 0, 0, 0, 0, 0, 0, 0], "the same seats, but maybe somebody else on one")
	game.wins[0] = 1
	room[2][1].leave()
	_step(room, 10)
	assert_null(game.net.session, "the last friend left: the lobby")
	assert_eq(Array(game.wins), [0, 0, 0, 0, 0, 0, 0, 0], "the next friend starts a new set")
	_leave_all(room)
	await wait_process_frames(1)


## A guest with F8's screen open never sees the results: the win counts for him all the same, once.
func test_an_online_win_counts_under_f8_when_the_host_goes_on() -> void:
	var rules := MatchRules.new()
	rules.first_to = 3
	var room: Array = _online(2, 1, rules)
	var game: Node2D = room[1]
	var host: NetGame = room[2][0]
	var heard: Array = []
	game.match_over.connect(func(summary: Dictionary) -> void: heard.append(summary.winner))
	game._open_controls(game._close_menu)
	for g: NetGame in [host, game.net]:
		g.session.sim.fighters[0].lives = 0
	_step(room, Main.SKIP_FROM + 20)
	assert_null(game.results)
	assert_eq([Array(game.wins), heard], [[0, 1, 0, 0, 0, 0, 0, 0], [1]])
	var old: Sim = game.sim
	host.confirm()
	game.net.confirm()
	_step(room, 5)
	assert_ne(game.sim, old, "the next match")
	for k in 10:  # each on his own frame 10: after a rematch one of them runs a frame ahead
		for g: NetGame in [host, game.net]:
			if g.session.sim.frame == 10:
				g.session.sim.fighters[0].lives = 0
		_step(room)
	_step(room, Main.RESULTS_AT + 20)
	assert_not_null(game.results)
	assert_eq([Array(game.wins), heard], [[0, 2, 0, 0, 0, 0, 0, 0], [1, 1]], "with the results: once too")
	_leave_all(room)
	await wait_process_frames(1)


## The room ending over the results said nothing: they stay, and now say why under the title.
func test_the_results_say_why_the_room_ended() -> void:
	var room: Array = _online(2, 1)
	var game: Node2D = room[1]
	for g: NetGame in [game.net] + room[2]:
		g.session.sim.fighters[0].lives = 0
	_step(room, Main.RESULTS_AT + 60)
	assert_not_null(game.results)
	assert_false("Everyone else" in game.results.line.text)
	var why := "Everyone else left the game\nIf it was only the connection, join again with code K7M4Q when their match ends"
	game.net._end(why)
	_tick(game, 2)
	assert_not_null(game.results, "they stay")
	assert_eq(game.results.line.text.replace("\n", " "), why.replace("\n", " "))
	assert_lte(game.results.line.text.split("\n").size(), 3, "over the table")
	_leave_all(room)
	await wait_process_frames(1)
