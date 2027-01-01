extends GutTest
## The lifetime records (view/records.gd, smash plan part 7): what a match adds, whom it counts, the file with every
## value checked, Conquest's bests, the feats board that locks nothing, and the Archive's pages (view/archive_screen.gd,
## view/records_screen.gd). The file is this test's own, never the owner's user://records.json.

var _real := ""


func before_all() -> void:
	_real = Records.path


func before_each() -> void:
	Records.path = "user://test_records_%d.json" % OS.get_process_id()
	Records.load_file()
	Records.gained = PackedStringArray()


func after_each() -> void:
	SoloScreen.leave()
	if FileAccess.file_exists(Records.path):
		DirAccess.remove_absolute(Records.path)
	Records.path = _real
	Records.load_file()


func _seat(seat: int, name: String, fighter: String, cpu := false, kos := 0, falls := 0, sds := 0) -> Dictionary:
	return {"seat": seat, "fighter": fighter, "name": name, "cpu": cpu, "place": 1, "kos": kos, "falls": falls, "sds": sds, "dealt": 0, "taken": 0}


func _match(winner: int, seats: Array, solo := "", frames := 3600) -> Dictionary:
	return {"winner": winner, "frames": frames, "stage": "castle", "mode": 0, "solo": solo, "seats": seats}


func test_headless_keeps_no_file() -> void:
	assert_eq(_real, "", "a test run or a film reads and writes nothing")
	Records.path = ""
	assert_false(Records.save_file())


func test_a_match_counts_the_named_humans_only() -> void:
	Records.on_match_over(_match(0, [_seat(0, "ACE", "huscarl", false, 2, 1), _seat(1, "P2", "knight"), _seat(2, "CPU", "chief", true, 1, 2)]))
	var players: Dictionary = Records.data["players"]
	assert_eq(players.keys(), ["ACE"], "not P2, who has no name of his own, and never a CPU")
	var made: Dictionary = players["ACE"].duplicate()
	assert_eq([made["key"].length(), made["key"].is_valid_hex_number()], [32, true], "a silent key of his own")
	made.erase("key")
	assert_eq(made, {"matches": 1, "wins": 1, "kos": 2, "falls": 1, "sds": 0, "frames": 3600, "fighters": {"huscarl": {"matches": 1, "wins": 1, "kos": 2}},
			"maps": {"castle": 1}, "did": {"friends": 1, "streak": 1}, "streak": 1, "title": "", "card": "", "pin": "", "colours": {}, "account": {}, "shown": [], "look": 1, "unseen": 0, "friends": {}, "looked": {"title": 0, "card": 0},
			"career": Records.career().merged({"most": 2, "frames": {"huscarl": 3600}, "last": [{"who": "huscarl", "foes": ["knight", "chief"], "map": "castle", "mode": 0, "won": 1, "frames": 3600}]}, true)})
	assert_eq(Array(Records.gained), ["play_1", "win_1", "win_huscarl", "card_causeway", "card_camp"])
	Records.gained = PackedStringArray()  # the next match begins
	Records.on_match_over(_match(1, [_seat(0, "ACE", "knight", false, 0, 3, 1), _seat(1, "BLADE", "huscarl", false, 3)]))
	assert_eq([players["ACE"]["matches"], players["ACE"]["wins"], players["ACE"]["falls"], players["ACE"]["sds"]], [2, 1, 4, 1])
	assert_eq(players["ACE"]["fighters"]["knight"], {"matches": 1, "wins": 0, "kos": 0})
	assert_eq(Array(Records.gained), ["flawless", "untouched"], "BLADE's; a feat is told once")
	for solo: String in ["replay", "training"]:
		Records.on_match_over(_match(0, [_seat(0, "ACE", "huscarl")], solo))
	assert_eq(players["ACE"]["matches"], 2, "a replay and training count nothing")
	Records.on_match_over(_match(-2, [_seat(0, "ACE", "huscarl")]))
	assert_eq([players["ACE"]["matches"], players["ACE"]["wins"]], [3, 1], "a draw is no win")
	var kept: Dictionary = Records.data.duplicate(true)
	Records.load_file()
	assert_eq(Records.data, kept, "saved after each match, and read back the same")


## Teams: main says of every seat whether it won; winner() names one of the side only.
func test_the_whole_team_wins() -> void:
	var g: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var heard: Array = []
	g.match_over.connect(func(s: Dictionary) -> void: heard.append(s))
	g._close_menu()
	g._want = 4
	g.rules = MatchRules.from_dict({"teams": [0, 1, 0, 1]})
	g._restart()
	for i: int in [0, 1, 3]:
		g.sim.fighters[i].lives = 0
	g._physics_process(1.0 / 60.0)
	g._skip = true
	g._physics_process(1.0 / 60.0)
	assert_eq(heard[0]["seats"].map(func(s: Dictionary) -> bool: return s["won"]), [true, false, true, false], "he who fell first won with his mate")
	Records.data = Records.blank()  # the game counted that one itself
	var seats: Array = [_seat(0, "ACE", "huscarl", false, 1, 2), _seat(1, "BLADE", "knight"), _seat(2, "CLAW", "chief"), _seat(3, "DUSK", "knight")]
	for i in 4:
		seats[i]["won"] = i % 2 == 0
	Records.on_match_over(_match(2, seats))
	var players: Dictionary = Records.data["players"]
	assert_eq(["ACE", "BLADE", "CLAW", "DUSK"].map(func(n: String) -> int: return players[n]["wins"]), [1, 0, 1, 0])
	assert_eq(players["ACE"]["fighters"]["huscarl"]["wins"], 1)


func test_online_only_this_pcs_own_player_counts() -> void:
	Records.on_match_over(_match(1, [_seat(0, "ACE", "ronin", false, 0, 3), _seat(1, "STRANGER", "knight", false, 3)]), 0)
	assert_eq(Records.data["players"].keys(), ["ACE"])
	assert_eq(Array(Records.gained), ["play_1", "online_1", "card_causeway"], "his win lights none of this PC's feats")


func test_many_new_feats_take_one_line() -> void:
	Records.data["players"]["ACE"] = {"matches": 9, "wins": 9, "kos": 99, "falls": 0, "sds": 0, "frames": 0, "fighters": {}}
	Records.on_match_over(_match(0, [_seat(0, "ACE", "huscarl", false, 1)]))
	assert_eq(Array(Records.gained).slice(0, 2), ["play_1", "play_10"])
	assert_eq(Records.data["feats"].size(), 12, "all of them are kept")


func test_every_value_of_the_file_is_checked() -> void:
	assert_eq(Records.clean("rubbish"), Records.blank())
	assert_eq(Records.clean({"players": [], "ladder": 3, "feats": null}), Records.blank())
	var got: Dictionary = Records.clean({
		"players": {"<b>ACE!": {"matches": 3.0, "wins": "many", "kos": 1e40, "falls": -2, "sds": 1.5, "frames": 60.0,
				"fighters": {"nobody": {"matches": 1.0}, "huscarl": {"matches": 2.0}, "knight": 7, "ronin": {"matches": 4.0, "wins": 1.0}}},
			"P2": {"matches": 9.0}, "": {"matches": 9.0}, "VIPER": "no row"},
		"ladder": {"huscarl": {"stocks_lost": 1.0, "frames": 5000.0}, "ghost": {"stocks_lost": 0.0, "frames": 9.0}, "knight": {"stocks_lost": 0.0}},
		"feats": ["play_1", "zzz", ["play_10"]], "more": true})
	assert_eq(got["players"].keys(), ["bACE"])
	for k: String in Records.fresh():
		if not k in Records.COUNTS and k != "fighters":
			assert_eq(got["players"]["bACE"][k], Records.fresh()[k] if k != "looked" else {"title": 1, "card": 1}, k + ": a file from before the profiles has none")
			got["players"]["bACE"].erase(k)
	assert_eq(got["players"], {"bACE": {"matches": 3, "wins": 0, "kos": Records.TOP, "falls": 0, "sds": 0, "frames": 60,
			"fighters": {"huscarl": {"matches": 2, "wins": 0, "kos": 0}, "ronin": {"matches": 4, "wins": 1, "kos": 0}}}}, "one off the roster keeps his; a name is cleaned, a wrong value is 0, an unknown fighter is dropped")
	assert_eq(got["ladder"], {"huscarl": {"stocks_lost": 1, "frames": 5000}})
	assert_eq(got["feats"], ["play_1"])
	assert_eq(got.keys(), Records.blank().keys())
	var file := FileAccess.open(Records.path, FileAccess.WRITE)
	file.store_string("{\"players\": {\"ACE\": ")
	file.close()
	Records.load_file()
	assert_eq(Records.data, Records.blank(), "a broken file: nothing kept, no error")
	assert_true(Records.save_file())
	assert_eq(FileAccess.get_file_as_string(Records.path + ".bad"), "{\"players\": {\"ACE\": ", "but a copy stays when the next match is saved")
	DirAccess.remove_absolute(Records.path + ".bad")
	assert_false(FileAccess.file_exists(Records.path + ".tmp"))
	assert_true(JSON.parse_string(FileAccess.get_file_as_string(Records.path)) is Dictionary)


func test_the_solo_bests() -> void:
	Ladder.begin("ronin", 1)
	Ladder.lost = 3
	Ladder.index = Ladder.foes.size() - 1
	Records.on_match_over(_match(0, [_seat(0, "P1", "ronin")], "ladder", 600))
	assert_eq(Records.data["ladder"], {"ronin": {"stocks_lost": 3, "frames": 600}}, "kept for a player without a name too")
	assert_eq(Array(Records.notes).slice(1), ["Fights won %d   Stocks lost 3   Time 0:10   A new best" % Ladder.foes.size()])
	assert_true("play_1" in Records.gained and "ladder" in Records.gained)
	assert_eq(Records.data["players"].keys(), ["P1"], "the first player counts before he has a name")
	Ladder.begin("ronin", 2)
	Ladder.lost = 4
	Ladder.index = Ladder.foes.size() - 1
	Records.on_match_over(_match(0, [], "ladder", 100))
	assert_eq(Records.data["ladder"]["ronin"]["stocks_lost"], 3, "a worse run changes nothing")
	Ladder.begin("ronin", 3)
	Ladder.index = Ladder.foes.size() - 1
	Records.on_match_over(_match(0, [], "ladder", 900))
	assert_eq(Records.data["ladder"]["ronin"], {"stocks_lost": 0, "frames": 900})
	assert_true(Records.done("ladder_clean"))


func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Records.path))


## A file of an older slate is emptied when it is read, once; the next start keeps what was done since.
func test_everybody_begins_anew_once() -> void:
	for mark: Dictionary in [{}, {"slate": 0}, {"slate": "1"}]:
		var file := FileAccess.open(Records.path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"players": {"ACE": {"matches": 400, "wins": 300, "kos": 2000, "key": "ab".repeat(16), "title": "play_10", "card": "camp",
			"account": {"rev": 9, "off": true}, "friends": {"4": {"name": "BEE", "card": {}}}, "career": {"mmr": 1900}}},
			"ladder": {"ronin": {"stocks_lost": 0, "frames": 900}}, "horde": {"hundred": 9000}, "trials": ["glass"], "feats": ["play_1", "play_10", "hundred"]}.merged(mark)))
		file.close()
		Records.load_file()
		assert_eq(Records.data, Records.blank())
		assert_eq(JSON.stringify(_file()), JSON.stringify(JSON.parse_string(JSON.stringify(Records.blank()))), "on the disk too, before anything is counted")
	for start in 2:  # nothing is open at the start, nor after another one
		assert_eq(Profile.titles().size(), 0)
		assert_eq(Records.feats().filter(func(f: Dictionary) -> bool: return Records.done(f["id"]) or Records.value(f["record"]) > 0), [])
		Records.load_file()
	var p: Dictionary = Records.entry("ACE", true)
	assert_eq([p["key"].length(), p["key"] == "ab".repeat(16), p["account"]], [32, false, {}], "a new key, and an account again")
	Records.on_match_over(_match(0, [_seat(0, "ACE", "huscarl", false, 1)]))
	var done: Array = Records.data["feats"].duplicate()
	assert_has(done, "play_1")
	assert_does_not_have(done, "play_10")
	for start in 2:
		Records.load_file()
		assert_eq([Records.data["feats"], Records.data["players"]["ACE"]["matches"], Records.data["players"]["ACE"]["key"]], [done, 1, p["key"]], "the second start keeps it")


func test_the_feats_board() -> void:
	var feats: Array[Dictionary] = Records.feats()
	assert_eq(feats.size(), 200 - 2, "the Minotaur waits")
	var ids: Array = feats.map(func(f: Dictionary) -> String: return f["id"])
	for f in feats:
		assert_eq(ids.count(f["id"]), 1, f["id"])
		assert_false(Records.done(f["id"]), f["id"])
		assert_eq(Records.value(f["record"]), 0, f["record"] + " counts from nothing")
	for id in Ladder.roster():
		assert_has(ids, "win_" + id, "a feat for every fighter")
	Records.data["players"]["ACE"] = {"matches": 49, "wins": 9, "kos": 99, "falls": 0, "sds": 0, "frames": 0, "fighters": {}}
	Records.on_match_over(_match(0, [_seat(0, "ACE", "knight", false, 1, 1)]))
	for id: String in ["play_1", "play_10", "play_50", "win_1", "win_10", "kos_100", "win_knight"]:
		assert_true(Records.done(id), id)
	for id: String in ["win_50", "flawless", "win_huscarl"]:
		assert_false(Records.done(id), id)
	assert_eq(RecordsScreen.step_of({"record": "frames", "number": 2160000}, 1301500), "6 h 01 min of 10 h")
	var page: RecordsScreen = add_child_autofree(RecordsScreen.new(true))
	assert_eq(page.lines.size(), feats.size(), "every feat is on the board, done or not")
	for k in range(1, feats.size()):
		assert_true(feats[k - 1]["rarity"] <= feats[k]["rarity"], "the common ones first")
	for p in page.pages.size():
		var end: int = page.pages[p + 1] if p + 1 < page.pages.size() else feats.size()
		assert_between(end - page.pages[p], 1, RecordsScreen.FEATS_A_PAGE)
	var lit: int = Records.feats().filter(func(f: Dictionary) -> bool: return Records.done(f["id"])).size()
	assert_eq(lit, 11, "the done ones are lit")


func test_the_records_page_and_the_archive() -> void:
	Records.data["players"]["ACE"] = {"matches": 12, "wins": 5, "kos": 30, "falls": 20, "sds": 2, "frames": 301500,
			"fighters": {"gladiator": {"matches": 9, "wins": 4}, "huscarl": {"matches": 3, "wins": 1}}}
	Records.data["players"]["WOLF"] = {"matches": 40, "wins": 1, "kos": 3, "falls": 80, "sds": 0, "frames": 600, "fighters": {}}
	Records.data["ladder"]["chief"] = {"stocks_lost": 2, "frames": 15120}
	var pages: Array[Array] = RecordsScreen.entries(Records.data)
	assert_eq(pages[0], [{name = "WOLF", cells = ["40", "1", "3", "80", "0"], who = "", time = "0:10"},
			{name = "ACE", cells = ["12", "5", "30", "20", "2"], who = "huscarl", time = "1:23:45"}], "the most matches first, and his most played of those on the roster")
	assert_eq(pages[1].map(func(e: Dictionary) -> String: return e.who), Array(Ladder.roster()), "a line a fighter")
	for e: Dictionary in pages[1]:
		assert_eq(e.cells, ["2", "4:12"] if e.who == "chief" else ["-", "-"])
	assert_eq(RecordsScreen.entries(Records.blank())[0][0].name, "No matches yet")
	var a: ArchiveScreen = add_child_autofree(ArchiveScreen.new())
	var texts: Array = a.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	var want: Array = ["Records", "Challenges"]
	for other: Array in ArchiveScreen.OTHERS:
		if ResourceLoader.exists(other[1]):
			want.append(other[0])  # another part's screen: a row only when its script is in the build
	assert_eq(texts, want)
	watch_signals(a)
	a.find_children("*", "Button", true, false)[1].pressed.emit()
	var page: RecordsScreen = a.get_child(a.get_child_count() - 1)
	assert_eq(page.layer, a.layer + 1, "the page opens over the list")
	assert_false(a._canvas.is_visible_in_tree(), "which is hidden under it")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	page._input(esc)
	assert_true(a._canvas.is_visible_in_tree(), "back: the list again")
	assert_true(page.is_queued_for_deletion())
	assert_signal_not_emitted(a, "back", "one back, one step")


## Every page with as much on it as it can hold is on the 960 x 540 screen, clear of the hint bar at the foot.
func test_the_fullest_pages_fit_the_screen() -> void:
	for i in 8:
		Records.data["players"]["WWWWWWWWWWWWWWWW%d" % i] = {"matches": 99999, "wins": 99999, "kos": 99999, "falls": 99999, "sds": 9999,
				"frames": 99 * 216000, "fighters": {"gladiator": {"matches": 9, "wins": 4}}}
	Records.data["players"] = Records.clean(Records.data)["players"]  # names as long as the game lets them be
	for id in Ladder.roster():
		Records.data["ladder"][id] = {"stocks_lost": 99, "frames": 215000}
	var solo: SoloScreen = add_child_autofree(SoloScreen.new())
	for list: Menu.ListScreen in [add_child_autofree(RecordsScreen.new(false)), add_child_autofree(RecordsScreen.new(true)), solo]:
		list.lines[0].grab_focus()
		for n in list.lines.size() + 1:  # Down goes through every page and round to the first line
			assert_eq(list.get_viewport().gui_get_focus_owner(), list.lines[n % list.lines.size()])
			var on: Rect2 = Rect2(list.lines[list.chosen].position, list.lines[list.chosen].size)
			assert_eq(on, list.rect_of(list.chosen), "no line taller than its band, and the chosen one is on the page shown")
			assert_lt(on.end.y, MapScreen.FOOT.position.y - (25.0 if list.pages.size() > 1 else 0.0), "clear of the page mark and the foot")
			list.lines[list.chosen].find_valid_focus_neighbor(SIDE_BOTTOM).grab_focus()
