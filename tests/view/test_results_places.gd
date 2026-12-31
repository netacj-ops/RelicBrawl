extends GutTest
## The results' places (view/results_screen.gd, attack audit #23 and #53): losers by when they went out, the last
## out placed higher; a draw shares 1st; falls count from the lives the sim started with.


func _sim(n: int) -> Sim:
	return Sim.new(n, 1, 3)


func test_losers_are_placed_by_when_they_went_out() -> void:
	var sim := _sim(4)
	for i in [1, 2, 3]:
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
	sim.fighters[1].out_frame = 300  # out last of the three
	sim.fighters[2].out_frame = 100  # out first
	sim.fighters[3].out_frame = 200
	var rows: Array = ResultsScreen.placings(sim, sim.start_lives)
	assert_eq(rows.map(func(r: Array) -> int: return r[1]), [0, 1, 3, 2], "the winner, then the last out first")
	assert_eq(rows.map(func(r: Array) -> int: return r[0]), [1, 2, 3, 4])
	assert_eq(rows[1][3], 3, "falls from the sim's own start lives")


func test_a_draw_shares_first_place() -> void:
	var sim := _sim(2)
	for i in 2:
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
		sim.fighters[i].out_frame = 500
	var rows: Array = ResultsScreen.placings(sim, sim.start_lives)
	assert_eq(rows.map(func(r: Array) -> int: return r[0]), [1, 1], "both out on the same frame: a shared 1st")


## The clock ran out: level on stocks, the least damage is the better place, as Sim._ahead has it.
func test_the_clock_places_by_damage() -> void:
	for case: Array in [[[10, 40, 120], [1, 2, 3]], [[10, 10, 120], [1, 1, 3]]]:
		var sim := Sim.new(3, 1, 3, null, null, PackedStringArray(), "", 100)
		for i in 3:
			sim.fighters[i].percent = case[0][i] * 1000
		sim.frame = 100
		assert_true(sim.timed_out())
		assert_eq(ResultsScreen.placings(sim, 3).map(func(r: Array) -> int: return r[0]), case[1], str(case[0]))


func test_the_sim_records_the_frame_a_fighter_went_out() -> void:
	var sim := _sim(2)
	var f: Fighter = sim.fighters[1]
	f.lives = 1
	f.x = 1 << 30  # far past the blast zone
	sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	assert_eq(f.lives, 0)
	assert_eq(f.out_frame, 0, "out on frame 0")


## Unhandled presses: what view/main.gd would act on (Enter or Start: a rematch).
class Catcher extends Node:
	var got := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey or event is InputEventJoypadButton:
			got += 1


func _push(event: InputEvent, pressed: bool) -> void:
	event.pressed = pressed
	get_viewport().push_input(event)


## Fix plan stream 15: the results cannot be skipped unseen; both buttons wait for the reveal, and Enter, Space and the
## pad's confirms are swallowed until then.
func test_the_results_take_no_confirm_until_the_reveal_ends() -> void:
	var sim := _sim(2)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	var catcher := Catcher.new()
	add_child_autofree(catcher)
	var screen := ResultsScreen.new(sim, colours, 3, false)
	add_child_autofree(screen)
	watch_signals(screen)
	await wait_frames(10)
	var buttons: Array = screen.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 5, "Rematch, Change fighters, Stages, Menu, Details")
	for b: Button in buttons:
		assert_true(b.disabled, "%s: locked during the reveal" % b.text)
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	for e: InputEvent in [enter, pad]:
		_push(e, true)
		_push(e, false)
	for code: Key in [KEY_SPACE, KEY_KP_ENTER]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		assert_true(ResultsScreen._confirms(k), "key %d swallowed" % code)
	for jb: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_START]:
		var j := InputEventJoypadButton.new()
		j.button_index = jb
		assert_true(ResultsScreen._confirms(j), "pad button %d swallowed" % jb)
	assert_eq(catcher.got, 0, "Enter at frame 10 never reaches view/main.gd")
	assert_signal_not_emitted(screen, "again", "at frame 10: nothing")
	await wait_seconds(1.5)
	for b: Button in buttons:
		assert_false(b.disabled, "%s: open after the reveal" % b.text)
	_push(pad, true)
	_push(pad, false)
	assert_signal_emitted(screen, "again", "after the reveal the pad's confirm picks Again")


## Update 13's check in the browser: right from Rematch went up to "Save replay", then on a row of its own.
func test_left_and_right_stay_in_their_row() -> void:
	var sim := _sim(2)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	ResultsScreen.more = [["Save replay", func() -> void: pass]]
	var screen := ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, true)
	ResultsScreen.more = []
	add_child_autofree(screen)
	await wait_seconds(1.7)
	var went := PackedStringArray()
	for action: String in ["ui_right", "ui_right", "ui_right", "ui_left", "ui_left"]:
		var e := InputEventAction.new()
		e.action = action
		_push(e, true)
		_push(e, false)
		went.append((get_viewport().gui_get_focus_owner() as Button).text)
	assert_eq(went, PackedStringArray(["Change fighter", "Leave", "Details", "Leave", "Change fighter"]))


## Decision 52: the winner's pose waits on its first frame through the fade, then plays once in full.
func test_the_winners_pose_starts_after_the_fade() -> void:
	var sim := _sim(2)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var screen := ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false)
	add_child_autofree(screen)
	screen._t = ResultsScreen.FADE * 0.5
	assert_eq(screen.pose_frame(), 0, "held through the fade")
	screen._t = ResultsScreen.FADE + 1.0
	assert_eq(screen.pose_frame(), 60, "then from its start")


## The gate's finding: a clock win between level stocks read "Stocks 1, Falls 0" for both, with no reason given.
func test_a_match_the_clock_ended_shows_the_damage_that_decided_it() -> void:
	var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(), "", MatchClock.frames(1))
	sim.frame = sim.time_frames
	sim.fighters[0].percent = 11600
	var said: Array = _rows_said(sim)
	assert_true(said.any(func(t: String) -> bool: return t == "At 11.6%"), str(said))
	assert_true(said.any(func(t: String) -> bool: return t == "At 0.0%"), str(said))
	assert_false(_rows_said(_sim(2)).any(func(t: String) -> bool: return t.contains("%")), "only on the clock")
	said = _rows_said(sim, {"stats": MatchStats.new()})  # as the game makes it
	assert_true(said.any(func(t: String) -> bool: return t == "At 11.6%"), str(said))
	assert_has(said, "Damage")
	var rules := MatchRules.new()
	rules.mode = MatchRules.Mode.TIME
	var timed := Sim.new(2, 1, 3, null, null, PackedStringArray(), "", 0, rules)
	timed.frame = timed.time_frames
	timed.score[0] = 2
	said = _rows_said(timed, {"stats": MatchStats.new()})
	assert_has(said, "+2")
	assert_false(said.any(func(t: String) -> bool: return t.begins_with("At ")), "a Time match goes by its score")


func _rows_said(sim: Sim, extra := {}) -> Array:
	var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false, PackedStringArray(), [] as Array[bool], [], extra))
	return screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _events(list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(list)
	return out


## Smash plan 4.3: the match's numbers (view/match_stats.gd) from the sim's events: damage dealt and taken, KOs, falls,
## self-destructs, who KO'd whom; online a guessed hit is taken back by its key.
func test_the_stats_count_the_events() -> void:
	var stats := MatchStats.new()
	stats.heard(_events([{"type": "hit", "attacker": 0, "target": 1, "damage": 12400},
		{"type": "throw", "attacker": 0, "target": 1, "damage": 8000}, {"type": "pummel", "attacker": 2, "target": 1, "damage": 1300},
		{"type": "damage", "target": 0, "damage": 3000}, {"type": "shield_hit", "attacker": 1, "target": 0, "damage": 9000},
		{"type": "ko", "player": 1, "target": 1, "attacker": 0}, {"type": "ko", "player": 1, "target": 1, "attacker": 0},
		{"type": "ko", "player": 2, "target": 2, "attacker": -1}, {"type": "ko", "player": 0, "target": 0, "attacker": 2}]))
	assert_eq(Array(stats.dealt), [20400, 0, 1300, 0, 0, 0, 0, 0], "thousandths, as the sim counts")
	assert_eq(Array(stats.taken), [3000, 21700, 0, 0, 0, 0, 0, 0], "a blow on a shield is no damage")
	assert_eq([Array(stats.kos), Array(stats.falls), Array(stats.sds)], [[2, 0, 1, 0, 0, 0, 0, 0], [1, 2, 1, 0, 0, 0, 0, 0], [0, 0, 1, 0, 0, 0, 0, 0]])
	assert_eq(MatchStats.percent(20400), 20)
	assert_eq(stats.kod_line(0, PackedStringArray(["Gladiator", "Ronin", "Knight"])), "KO'd: Ronin x2")
	assert_eq(stats.kod_line(1, PackedStringArray(["Gladiator", "Ronin", "Knight"])), "")
	stats.heard(_events([{"type": "hit", "attacker": 1, "target": 0, "damage": 5000, "key": "9 hit 1 0 3 0"}]))
	assert_eq(stats.dealt[1], 5000)
	stats.withdraw(PackedStringArray(["9 hit 1 0 3 0", "never heard"]))
	stats.heard(_events([{"type": "damage", "target": 1, "damage": 2400, "by": 3}]))
	assert_eq(stats.dealt[3], 2400, "caltrops, a bite, a burn: his who left them")
	assert_eq([stats.dealt[1], stats.taken[0]], [0, 3000], "a rollback took the hit back")
	stats.clear()
	assert_eq(Array(stats.falls), [0, 0, 0, 0, 0, 0, 0, 0], "a new match counts from none")


## The fullest results stay on the screen: four fighters who each KO'd the others, a set's words, a note, Save replay.
func test_the_fullest_results_stay_on_the_screen() -> void:
	var stats := MatchStats.new()
	var list: Array = []
	for a in 4:
		for b in 4:
			if a != b:
				list.append({"type": "ko", "player": b, "target": b, "attacker": a})
	stats.heard(_events(list))
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]
	for n in [2, 4]:
		var sim := Sim.new(n, 1, 3, null, null, PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]).slice(0, n))
		for i in range(1, n):
			sim.fighters[i].lives = 0
		ResultsScreen.next_label = "Next match"
		ResultsScreen.notes = PackedStringArray(["Feat: win without losing a stock"])
		ResultsScreen.more = [["Save replay", func() -> void: pass]]
		var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, colours, 3, false, PackedStringArray(), [] as Array[bool], [],
			{"stats": stats, "frames": 60 * 83, "header": "Set 1 - 0"}))
		ResultsScreen.next_label = "Rematch"
		ResultsScreen.notes = PackedStringArray()
		ResultsScreen.more = []
		await wait_process_frames(3)
		assert_eq(screen.men.size(), n, "everybody is there")
		var words: Array = screen.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l is CloseView.Small or l.get_parent() in screen._parts)
		for part: Control in words + screen._buttons:
			assert_between(part.get_global_rect().end.y, 0.0, StageView.SCREEN.y, "%d fighters: %s, its foot" % [n, part.text])
		var foot: Control = screen._buttons[0].get_parent()
		assert_lt(foot.get_global_rect().end.x, 940.0, "%d fighters: one row, on the screen" % n)
		assert_lte(foot.get_global_rect().end.y, MapScreen.FOOT.position.y, "over the hints")


## Every fighter's name ends before his KOs, and what his win shows behind him stays out of the table.
func test_a_long_name_and_a_wide_win_keep_clear_of_the_numbers() -> void:
	var stats := MatchStats.new()
	var list: Array = []
	for k in 10:
		list.append({"type": "ko", "player": 1, "target": 1, "attacker": 0})
	stats.heard(_events(list))
	for who: String in Sim.fighter_list():
		var sim := Sim.new(2, 1, 3, null, null, PackedStringArray([who, who]))
		sim.fighters[1].lives = 0
		var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false, PackedStringArray(), [] as Array[bool], [],
			{"stats": stats, "frames": 60, "header": ""}))
		screen._t = 3.0
		await wait_process_frames(2)
		var words: Array = screen.find_children("*", "Label", true, false)
		var names: Array = words.filter(func(l: Label) -> bool: return l.text == FighterSelect.shown(who).to_upper())
		var kos: Array = words.filter(func(l: Label) -> bool: return l.text == "10")
		assert_eq([names.size(), kos.is_empty()], [2, false], who)
		assert_lte(screen._title.get_global_rect().end.x, ResultsScreen._middle(2) - ResultsScreen.HEAD + 4.0, who + ": the title ends before the winner's head")
		for l: Label in names:
			assert_lt(l.get_global_rect().end.x + 4.0, kos[0].get_global_rect().position.x, who)
		for f: FramePlayer in screen.men.values():
			assert_true(f.back == null or not f.back.visible, who + ": nothing behind him")


## Smash plan 4.3: a time match places by the score; with teams the winner's mate comes before the losers.
func test_a_time_match_places_by_score_and_a_team_together() -> void:
	var rules := MatchRules.new()
	rules.mode = MatchRules.Mode.TIME
	var timed := Sim.new(3, 1, 3, null, null, PackedStringArray(["gladiator", "ronin", "knight"]), "", 0, rules)
	timed.score = PackedInt32Array([-1, 2, 1])
	timed.frame = timed.time_frames
	assert_eq(timed.winner(), 1)
	assert_eq(ResultsScreen.placings(timed, 3).map(func(row: Array) -> int: return row[1]), [1, 2, 0])
	rules = MatchRules.new()
	rules.teams = PackedInt32Array([0, 1, 0, 1])
	var teams := Sim.new(4, 1, 3, null, null, PackedStringArray(), "", 0, rules)
	for i in [1, 3, 2]:
		teams.fighters[i].lives = 0
		teams.fighters[i].out_frame = {1: 90, 3: 80, 2: 10}[i]
	assert_eq(teams.winner(), 0)
	assert_eq(ResultsScreen.placings(teams, 3).map(func(row: Array) -> int: return row[1]), [0, 2, 1, 3], "the mate who fell first of all, second")


func _labels(screen: Node) -> String:
	return "\n".join(PackedStringArray(screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))


## Smash plan 4.3: every row has its numbers, for two players too; the header has the time and the set's line; the
## first button's word, the notes and the extra buttons are whatever was set before the screen was made.
func test_the_rows_show_the_numbers_and_the_extras() -> void:
	var stats := MatchStats.new()
	stats.heard(_events([{"type": "hit", "attacker": 0, "target": 1, "damage": 141000}, {"type": "hit", "attacker": 1, "target": 0, "damage": 62000},
		{"type": "ko", "player": 1, "target": 1, "attacker": 0}, {"type": "ko", "player": 2, "target": 2, "attacker": 0},
		{"type": "ko", "player": 2, "target": 2, "attacker": -1}]))
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW]
	var two := _sim(2)
	two.fighters[1].lives = 0
	var pressed := [0]
	ResultsScreen.next_label = "Next match"
	ResultsScreen.notes = PackedStringArray(["New best time"])
	ResultsScreen.more = [["Save replay", func() -> void: pressed[0] += 1]]
	var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(two, colours, 3, false, PackedStringArray(), [] as Array[bool], [],
		{"stats": stats, "frames": 60 * 83, "header": "Set 1 - 0"}))
	ResultsScreen.next_label = "Rematch"
	ResultsScreen.notes = PackedStringArray()
	ResultsScreen.more = []
	var text: String = _labels(screen)
	assert_eq(screen._numbers([1, 0, 3, 0], null), [["KOs", "2"], ["Damage", "141"], ["Stocks", "3"], ["Falls", "0"], ["Self-KOs", "0"], ["Taken", "62"]], "the winner's")
	assert_eq(screen._numbers([2, 1, 0, 3], null).map(func(p: Array) -> String: return p[1]), ["0", "62", "0", "1", "0", "141"])
	assert_string_contains(text, "KOs\n2\nDamage\n141\nStocks\n3\n0\n62\n0\n", "the first page")
	assert_eq(screen._pages.map(func(p: Control) -> bool: return p.visible), [true, false], "the rest waits behind Details")
	screen._details.pressed.emit()
	assert_eq(screen._pages.map(func(p: Control) -> bool: return p.visible), [false, true])
	screen._details.pressed.emit()
	assert_eq(screen._pages.map(func(p: Control) -> bool: return p.visible), [true, false], "and back")
	assert_eq(text.find("KO'd:"), -1, "with two fighters the KO list only repeats the falls")
	assert_string_contains(text, "Time 1:23      Set 1 - 0")
	assert_string_contains(text, "New best time")
	var words: Array = screen._buttons.map(func(b: Button) -> String: return b.text)
	assert_eq(words, ["Next match", "Stages", "Change fighters", "Save replay", "Menu", "Details"])
	screen._buttons[3].pressed.emit()
	assert_eq(pressed[0], 1, "an extra button calls what it was given")
	var three := Sim.new(3, 1, 3, null, null, PackedStringArray(["gladiator", "ronin", "knight"]))
	three.fighters[1].lives = 0
	three.fighters[2].lives = 0
	var wide: ResultsScreen = add_child_autofree(ResultsScreen.new(three, colours, 3, false, PackedStringArray(), [] as Array[bool], [], {"stats": stats}))
	assert_string_contains(_labels(wide), "KO'd: ", "three fighters: whom he KO'd")
	assert_eq(_labels(wide).find("Time "), -1, "no time given: none shown")
	assert_eq(wide._buttons[0].text, "Rematch", "and the usual first button")
	assert_eq(screen._numbers([1, 0, 3, 0], PackedInt32Array([2, -2]))[2], ["Score", "+2"], "a time match: the score, no stocks")
	var team := _sim(2)
	team.fighters[1].lives = 0
	team.rules.teams = PackedInt32Array([1, 0])
	var plate: ResultsScreen = add_child_autofree(ResultsScreen.new(team, colours, 3, false))
	assert_string_contains(_labels(plate), "TEAM B WINS", "teams: the header names the team")
	assert_string_contains(_labels(plate), "Falls\n0\n3", "no stats given: what the match itself knows")


## The win screen of 23 Dec: every map has its picture and its dark, a pose goes on breathing, what the HUD under it says is said on it.
func test_the_win_screen_on_every_map() -> void:
	for id in StageView.IDS:
		assert_true(ResourceLoader.exists(CloseView.DIR + id + ".png"), id)
		assert_true(ResultsScreen.LOOK.has(id), id)
	for who: String in ["chief", "huscarl", "monk", "shinobi", "knight", "medjay", "jaguar", "celtic_champion", "pirate", "ronin", "han_vanguard", "immortal", "legionary", "impi"]:
		var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who])).anims.victory
		var key: String = who + "/victory"
		assert_eq(ResultsScreen.pose_tick(a, key, 5), 5, "once through")
		for t in range(int(a.len), int(a.len) + 400, 7):
			var tick: int = ResultsScreen.pose_tick(a, key, t)
			assert_between(tick, int(a.at[ResultsScreen.BREATH.get(key, [a.at.size() - 1])[0]]), int(a.len) - 1, "%s: then only its last drawings" % who)
		var sim := Sim.new(2, 1, 3, null, null, PackedStringArray([who, "monk"]))
		sim.fighters[1].lives = 0
		var won: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false))
		var dot: float = won._figure.scale.y * won._figure.body.scale.x
		assert_has([2.0, 1.5], snappedf(dot, 0.001), "%s: whole steps, and larger than those behind him" % who)
		assert_eq(won._figure.position.y, ResultsScreen.STAND, "%s: on the same floor as every winner" % who)
		var tops: Array = a.rects.map(func(r: Array) -> float: return ResultsScreen.STAND + float(r[6]) * dot)
		assert_true(tops.slice(ResultsScreen.BREATH.get(key, [tops.size() - 1])[0]).all(func(y: float) -> bool: return y >= 0.0), "%s: all of him in the picture as he rests" % who)
		assert_lt(tops.filter(func(y: float) -> bool: return y < 0.0).size(), 2 if who == "knight" else 1, "%s: only the Knight's raised blade leaves the top, for one drawing" % who)
		assert_gt(float(tops.min()), -30.0, "%s: and only its tip" % who)
	var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(_sim(2), [Color.RED, Color.BLUE] as Array[Color], 3, true, PackedStringArray(), [] as Array[bool], [], {"stage": "quay"}))
	screen.tell("Press Esc or Back again to leave", "Room code:  ABCD")
	assert_string_contains(_labels(screen), "Press Esc or Back again to leave")
	assert_false(screen._menu.visible, "online Leave is the menu")
	await wait_process_frames(3)


## Before a map's own win picture is here its far painting stands in: it fills the screen, and its deck is under each of them.
func test_the_stand_in_has_its_deck_under_everyone() -> void:
	for id: String in StageView.IDS:
		var size: Vector2 = (load(StageView.DIR % id + "far.png") as Texture2D).get_size() * 1.5
		var at: Vector2 = ResultsScreen._stand_in(id, size.x / 1.5)
		assert_true(Rect2(at, size).encloses(Rect2(Vector2.ZERO, DrawSize.VIEW)), "%s fills it" % id)
		var from: Array = StageView.layers(id)[0].at
		var deck: Array = StageView.info(id).geometry.main
		assert_lte(at.x + (deck[0] * 2.0 - from[0]) * 1.5, 540.0, "%s: under the one farthest left" % id)
		assert_gte(at.x + (deck[2] * 2.0 - from[0]) * 1.5, 900.0, "%s: and right" % id)
