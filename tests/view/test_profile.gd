extends GutTest
## The player's profile (view/profile.gd), its card (view/player_card.gd) and page (view/profile_screen.gd), the 160 titles and 40
## cards, and what the fight's events count. The file is this test's own.

var _real := ""
var _names := PackedStringArray()


func before_each() -> void:
	_real = Records.path
	_names = PlayerNames.list.duplicate()
	Records.path = "user://test_profile_%d.json" % OS.get_process_id()
	Records.load_file()


func after_each() -> void:
	DirAccess.remove_absolute(Records.path)
	Records.path = _real
	Records.load_file()
	PlayerNames.list = _names


func _match(name: String, more := {}) -> void:
	var seat := {"seat": 0, "fighter": "huscarl", "name": name, "cpu": false, "kos": 2, "falls": 0, "sds": 0, "taken": 5, "won": true, "did": {"parry": 3}}
	seat.merge(more, true)
	Records.on_match_over({"winner": 0, "frames": 600, "stage": "fjord", "mode": 0, "solo": "", "seats": [seat, {"seat": 1, "fighter": "knight", "name": "CPU", "cpu": true}]})


func test_a_hundred_titles_and_twenty_four_cards() -> void:
	var titles := {}
	var cards := {}
	for f in Records.feats():
		assert_true(f.has("title") != f.has("card"), f["id"] + " gives one thing")
		assert_lte(f["words"].length(), 42, f["id"])
		assert_between(f["rarity"], 0, Rarity.LEGENDARY)
		var r: String = f["record"]
		var of: String = r.get_slice(":", 1)
		assert_true(r in Records.DID or r in Records.COUNTS or r in Records.SUMS or r in Records.BESTS or r in ["titles", "fighters_150", "one_fighter", "fighters_won", "maps_won", "ladder", "ladder_clean"]
				or _a_move_of(r) or (r.get_slice(":", 0) in ["fighter", "kos"] and of in Sim.fighter_list()) or (r.begins_with("map:") and of in StageView.IDS), r + " is counted")
		if f.has("title"):
			titles[f["title"]] = true
			assert_lte(f["title"].length(), 20, f["title"])
		else:
			cards[f["card"]] = true
			assert_has(Profile.CARDS, f["card"])
	assert_eq([titles.size(), cards.size(), Profile.CARDS.size(), Profile.cards().size()], [159, 39, 40, 0], "nothing is free, and two things wait for the Minotaur")
	for id: String in Profile.CARDS:
		assert_eq((load(PlayerCard.ART % id) as Texture2D).get_size() * 2.0, PlayerCard.PAINTED, id)
	assert_false("CloseView.DIR" in FileAccess.get_file_as_string("res://view/player_card.gd"), "a map's painting is in a pack that comes later")


## "move:<fighter>:<moves>": his file has each of them, or it is one the events name.
func _a_move_of(record: String) -> bool:
	if not record.begins_with("move:"):
		return false
	var moves: Moves = Moves.from_file(Sim.MOVES_DIR + String(Sim.fighter_def(record.get_slice(":", 1)).moves) + ".json")
	for move in record.get_slice(":", 2).split("+"):
		if not (move in moves.names or move in [MatchStats.COUNTER, MatchStats.CLOSED]):
			return false
	return true


## What the new fields keep, drop and clamp, written by hand; and a career never goes to a copy.
func test_a_career_from_a_file() -> void:
	var file := FileAccess.open(Records.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"players": {"ACE": {"matches": 5, "wins": 2, "look": 7, "shown": ["win_1", "nonsense", "play_1", 4], "career": {
		"dealt": 1e30, "hit": 31, "combo": -4, "mmr": "high", "duels": 2, "hits": {"ronin": {"beam": 9, "no such name!": 4, "fair": "x"}, "nobody": {"jab1": 3}},
		"frames": {"ronin": 7200}, "last": [{"who": "ronin", "foes": ["knight", 7, "x"], "map": "moon", "won": 9, "frames": 60}, {"who": "x"}, 5],
		"rated": [[1216, 16, 0], [1113, -103, 1], ["x", 2, 3, 4], 9], "rivals": {"BLADE": {"won": 1, "lost": 4, "last": 0, "at": 3}, "<b>": {}, "P2": {"won": 1}}}}}}))
	file.close()
	Records.load_file()
	var p: Dictionary = Records.data["players"]["ACE"]
	assert_eq([p["look"], p["shown"]], [Profile.LOOKS.size() - 1, ["win_1", "play_1"]])
	assert_eq(p["career"], Records.career().merged({"dealt": Records.TOP, "hit": 31, "duels": 2, "hits": {"ronin": {"beam": 9}}, "frames": {"ronin": 7200},
		"last": [{"who": "ronin", "foes": ["knight"], "map": "", "mode": 0, "won": 1, "frames": 60}], "rated": [[1216, 16, 0], [1113, -103, 1]],
		"rivals": {"BLADE": {"won": 1, "lost": 4, "last": 0, "at": 3}}}, true))
	assert_eq([Records.nemesis(p["career"]), Records.nemesis(p["career"], true)], ["BLADE", ""])
	var copy: Dictionary = Profile.to_copy("ACE")
	assert_false(copy["profile"].has("career"))
	assert_true(Profile.merge("ACE", JSON.parse_string(JSON.stringify(copy))))
	assert_eq(Records.data["players"]["ACE"]["career"]["hit"], 31)


## What the rated fights leave, and the rivals: never more than are kept.
func test_ratings_and_rivals() -> void:
	for k in 25:
		Records.rated("ACE", 1, 16, 1200 + k * 16, k == 0, 300 if k == 1 else 0)
	Records.rated("ACE", 0, 103, 1481, true)
	var p: Dictionary = Records.data["players"]["ACE"]
	var c: Dictionary = p["career"]
	assert_eq([c["rated"].size(), c["rated"][0], c["mmr"], c["duels"], c["duels_lost"], c["took"], p["did"]["above"]], [Records.RATED, [1481, -103, 1], 1584, 1, 1, 16, 1])
	for k in 30:
		for again in (4 if k == 0 else 1):
			_online("FOE%d" % k, false)
	assert_eq([c["rivals"].size(), c["rivals"]["FOE0"]["lost"], c["rivals"].has("FOE29"), c["last"].size()], [Records.RIVALS, 4, true, Records.LAST])
	assert_eq(Records.nemesis(c), "FOE0")
	_online("FOE0", true)
	assert_eq(p["did"]["nemesis"], 1)


func _online(foe: String, won: bool) -> void:
	Records.on_match_over({"winner": 0 if won else 1, "frames": 600, "stage": "fjord", "mode": 0, "solo": "", "seats": [
		{"seat": 0, "fighter": "knight", "name": "ACE", "cpu": false, "won": won}, {"seat": 1, "fighter": "monk", "name": foe, "cpu": false, "won": not won}]}, 0)


## His page as others get it: through JSON and back the same, a stranger's rubbish nothing, and closed it is empty.
func test_a_page_for_others() -> void:
	var had: String = PlayerNames.list[0]
	PlayerNames.list[0] = "ACE"
	_match("ACE")
	Records.data["players"]["ACE"]["fighters"]["huscarl"]["kos"] = 60
	Records.data["players"]["ACE"]["shown"] = ["play_1", "kos_5000"]
	var page: Dictionary = Profile.page()
	assert_eq([page["marks"], page["show"], page["titles"][0] > 0], [{"huscarl": 2}, ["play_1"], true], "only what he has is shown")
	assert_eq(Profile.checked_page(JSON.parse_string(JSON.stringify(page))), page)
	assert_eq([Profile.told()["who"], Profile.told()["page"].has("duels"), Profile.told()["page"]["name"]], [1, false, "ACE"])
	for bad: Variant in [null, "x", 4, [], {}]:
		assert_eq(Profile.checked_page(bad), {})
	var odd: Dictionary = Profile.checked_page({"titles": [1e9, -3, "x"], "marks": {"knight": 99, "nobody": 2}, "show": ["win_1", "win_1", "x", "play_1"], "streak": 1.5, "secret": 1})
	assert_eq([odd["titles"], odd["marks"], odd["show"], odd["streak"], odd.has("secret")], [[Records.feats().size(), 0, 0, 0, 0], {"knight": 5}, ["win_1"], 0, false])
	var shown: PageScreen = add_child_autofree(PageScreen.new("BLADE", page, func() -> Variant: return page, true))
	await wait_process_frames(3)
	assert_eq(shown._page, page)
	Profile.put("ACE", "look", 2)
	assert_eq(Profile.page(), {})
	PlayerNames.list[0] = had


## A file as the game wrote it before the profiles.
func test_an_old_file_loses_nothing() -> void:
	var old := {"players": {"ACE": {"matches": 49.0, "wins": 9.0, "kos": 99.0, "falls": 7.0, "sds": 2.0, "frames": 5000.0, "fighters": {"huscarl": {"matches": 20.0, "wins": 6.0}}}},
		"ladder": {"ronin": {"stocks_lost": 1.0, "frames": 20000.0}}, "horde": {"hundred": 9000.0, "three": 4.0, "endless": 0.0, "merciless": 0.0},
		"trials": ["glass"], "feats": ["play_1", "play_10", "win_1", "win_huscarl", "ladder", "hundred"]}
	var file := FileAccess.open(Records.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	Records.load_file()
	_match("ACE")
	Records.load_file()
	var p: Dictionary = Records.data["players"]["ACE"]
	assert_eq([p["matches"], p["wins"], p["kos"], p["falls"], p["sds"], p["frames"]], [50, 10, 101, 7, 2, 5600])
	assert_eq(p["fighters"]["huscarl"], {"matches": 21, "wins": 7, "kos": 2})
	assert_eq(Records.data["ladder"]["ronin"], {"stocks_lost": 1, "frames": 20000})
	assert_eq([Records.data["horde"]["hundred"], Records.data["trials"]], [9000, ["glass"]])
	for id: String in old["feats"] + ["play_50", "win_10", "kos_100"]:
		assert_true(Records.done(id), id)
	assert_has(Profile.titles(), "play_10", "a feat done long ago gives its title")


func test_his_first_name_takes_his_numbers_along() -> void:
	_match("P1")
	_match("ACE")
	assert_eq(Records.data["players"].keys(), ["ACE"])
	assert_eq(Records.data["players"]["ACE"]["matches"], 2)
	var key: String = Records.data["players"]["ACE"]["key"]
	_match("P1")
	_match("BLADE")
	assert_ne(Records.data["players"]["BLADE"]["key"], key)
	assert_false(Profile.rename("BLADE", "ACE"), "nobody lands in another's profile")
	assert_true(Profile.rename("BLADE", "CLAW"))
	assert_eq([Records.data["players"]["CLAW"]["matches"], Records.data["players"]["ACE"]["matches"]], [2, 2])
	_match("ACE", {"seat": 1})
	assert_eq(Records.data["players"]["ACE"]["key"], key)


func test_best_fighter_and_colours() -> void:
	PlayerNames.list[0] = "ACE"
	_match("ACE")
	_match("ACE", {"fighter": "monk", "won": false})
	_match("ACE", {"fighter": "monk", "won": false})
	assert_eq(Profile.best(Profile.look("ACE")), "huscarl", "the most wins")
	Profile.put("ACE", "pin", "monk")
	Profile.keep_colour("ACE", "monk", 2)
	Records.load_file()
	var c: Dictionary = Profile.card("ACE", "knight")
	assert_eq([c["fighter"], c["alt"], c["wins"], c["title"], c["card"]], ["monk", 2, 1, "", Profile.PLAIN])
	Profile.put("ACE", "card", "longships")
	assert_eq(Profile.card("ACE", "knight")["card"], Profile.PLAIN, "an unearned one is the plain cloth")
	Profile.put("ACE", "card", "causeway")
	assert_eq(Profile.checked(Profile.card("ACE", "knight"))["card"], "causeway", "earned with the first match")
	assert_false(c.has("key") or c.has("account"), "neither leaves the device with a card")
	Profile.put("ACE", "title", "win_500")
	assert_eq(Profile.card("ACE", "knight")["title"], "", "not one he has not earned")


## Who reached a challenge before it was there has what it gives as soon as his file is read; nothing is told as won in this match.
func test_an_old_file_has_the_new_cards_at_once() -> void:
	assert_eq([Profile.titles().size(), Profile.cards().size(), Profile.news("title"), Profile.news("card")], [0, 0, [], []], "a new player has none")
	Records.gained = PackedStringArray()
	var file := FileAccess.open(Records.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"players": {"ACE": {"matches": 6, "wins": 2, "card": "camp"}}, "feats": ["play_1", "win_1"]}))
	file.close()
	Records.load_file()
	assert_eq(Array(Profile.cards()), ["causeway", "camp", "rain_banners"])
	assert_eq([Profile.card("ACE", "knight")["card"], Records.gained.size()], ["camp", 0])


func test_a_strangers_card_is_checked() -> void:
	var plain: Dictionary = Profile.checked(null)
	for bad: Variant in ["x", 7, [], {"title": "no such", "card": ["x"], "fighter": "nobody", "alt": "red", "wins": -5, "matches": 1.5, "kos": null},
			{"title": "card_fjord"}]:
		assert_eq(Profile.checked(bad), plain)
	var got: Dictionary = Profile.checked({"title": "win_1", "card": "ravens", "fighter": "monk", "alt": 99.0, "wins": 1e30, "matches": 3.0, "kos": 4.0, "mmr": 3000.0, "more": "x"})
	assert_eq([got["title"], got["card"], got["fighter"], got["alt"], got["wins"], got["matches"]], ["win_1", "ravens", "monk", MatchRules.SEATS - 1, 999999, 3])
	for row: Array in [["causeway", 0, 0, false, ""], ["causeway", 1, 0, false, "causeway"], ["camp", 9, 0, false, ""], ["longships", 9, 4, false, ""], ["longships", 9, 4, true, "longships"]]:
		assert_eq(Profile.checked({"card": row[0], "matches": row[1], "wins": row[2], "earned": row[3]})["card"], row[4], "%s from an older page or a newer one" % [row])
	add_child_autofree(PlayerCard.new({}, "NOBODY", Vector2(404, 98)))  # the plain one, without an error
	assert_eq(got.keys(), plain.keys(), "nothing else comes in, no MMR either")
	assert_eq(Profile.checked_room("x"), [])
	assert_eq(Profile.checked_room([[0.0, "<ACE>", {}], [1], "x", [99.0, "B", null]]), [[0, "ACE", plain], [MatchRules.SEATS - 1, "B", plain]])


func test_a_copy_never_lowers_a_number() -> void:
	_match("ACE")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Profile.to_copy("ACE")))
	assert_false(copy["profile"].has("key"))
	_match("ACE")
	copy["profile"]["kos"] = 50.0
	copy["profile"]["maps"]["castle"] = 4.0
	copy["profile"]["title"] = "win_1"
	copy["feats"].append("kos_500")
	copy["ladder"]["ronin"] = {"stocks_lost": 0.0, "frames": 900.0}
	assert_true(Profile.merge("ACE", copy))
	var p: Dictionary = Records.data["players"]["ACE"]
	assert_eq([p["matches"], p["kos"], p["maps"], p["did"]["parry"], p["title"]], [2, 50, {"fjord": 2, "castle": 4}, 6, "win_1"])
	assert_true(Records.done("kos_500") and Records.done("play_1"))
	assert_eq(Records.data["ladder"]["ronin"], {"stocks_lost": 0, "frames": 900})
	assert_false(Profile.merge("ACE", "rubbish"))
	assert_eq(p["matches"], 2)


func test_what_the_events_count() -> void:
	var s := MatchStats.new()
	var hit := {"type": "hit", "attacker": 0, "target": 1, "damage": 5000, "move": Moves.NAMES.find("fsmash")}
	s.heard([hit, {"type": "ko", "player": 1, "target": 1, "attacker": 0, "line": Sim.Line.BOTTOM},
		{"type": "parry", "attacker": 0, "target": 1, "key": "a"}, {"type": "clank", "attacker": 0, "target": 1}, {"type": "tech", "player": 1}] as Array[Dictionary])
	assert_eq(s.did[0], {"ko_smash": 1, "ko_low": 1, "ko_bottom": 1, "clank": 1})
	assert_eq(s.did[1], {"parry": 1, "clank": 1, "tech": 1}, "who blocked it, parried it")
	s.withdraw(PackedStringArray(["a"]))
	assert_eq(s.did[1]["parry"], 0, "a guess taken back")
	assert_eq([MatchStats.kind(Moves.NAMES.find("nair")), MatchStats.kind(18), MatchStats.kind(0), MatchStats.kind(-1)], ["ko_air", "ko_special", "", ""])
	s.clear()
	assert_eq(s.did[0], {})


func test_the_page() -> void:
	PlayerNames.list[0] = ""
	_match("P1")
	var page: ManageScreen = add_child_autofree(ManageScreen.new())
	assert_eq(page._man.warrior, "huscarl", "his best stands there")
	assert_true(page.step_line(ManageScreen.LOOK.find("Title"), 1))
	assert_eq(Profile.look("P1")["title"], Profile.titles()[0])
	page.step_line(ManageScreen.LOOK.find("Colour"), 1)
	assert_eq(Profile.colour("P1", "huscarl"), 1)
	page.step_line(ManageScreen.LOOK.find("Card"), 1)
	assert_has(Profile.cards(), Profile.look("P1")["card"])
	page._name()
	page._edit.text_submitted.emit("Wolf!")
	assert_eq([page.name_now, PlayerNames.list[0], Records.data["players"].keys()], ["Wolf", "Wolf", ["Wolf"]])
	await wait_process_frames(2)


## The pickers: what he has first, what came since the last look is new once, a rarity alone, and a locked one is not put on.
func test_the_pickers() -> void:
	PlayerNames.list[0] = ""
	var old: Dictionary = Records.clean({"players": {"P1": {"matches": 1}}, "feats": ["play_1"]})
	assert_eq(old["players"]["P1"]["looked"], {"title": 1, "card": 1}, "in a file from before nothing is new")
	_match("P1")
	assert_has(Profile.news("title"), "win_1")
	assert_false(JSON.stringify(Profile.to_copy("P1")).contains("looked"), "it stays on this device")
	for part: String in ["title", "card"]:
		var s: PickScreen = add_child_autofree(PickScreen.new(part))
		assert_true(s._all.any(func(one: Dictionary) -> bool: return one.new))
		assert_eq([s._all[0].to, s._all.filter(func(one: Dictionary) -> bool: return one.own and one.to != "").size()], ["", (Profile.titles() if part == "title" else Profile.cards()).size()], "what he has, and nothing for nothing")
		assert_eq(Profile.news(part), [], "looked at")
		var owned: Array = s._list.map(func(one: Dictionary) -> bool: return one.own)
		var first: int = owned.find(false)
		assert_false(true in owned.slice(first), "his first")
		var had: String = s._worn()
		s._wear(first)
		assert_eq(s._worn(), had)
		s.lines[1].grab_focus()
		assert_eq(s._was[1][part], s._list[1].to, "his card shows the one he is on")
		s._wear(1)
		assert_eq(Profile.look("P1")[part], s._list[1].to)
		for n in s._kinds.size() - 1:
			s._tab()
			assert_true(s._list.all(func(one: Dictionary) -> bool: return one.rare == s._kind and one.to != ""))
			assert_true(range(s.lines.size()).all(func(k: int) -> bool: return s.rect_of(k).end.y < 485.0), "clear of the page mark")
		s._tab()
		assert_eq(s._kind, PickScreen.ALL)
	await wait_process_frames(2)


## His own page has its doors, and the account's lines follow the account.
func test_the_profile_s_doors() -> void:
	PlayerNames.list[0] = ""
	Profile.put("P1", "look", Profile.LOOKS.size() - 1)
	var page: ProfileScreen = add_child_autofree(ProfileScreen.new())
	assert_eq(page.lines.slice(0, 2).map(func(b: Button) -> String: return b.text), ["Manage account", "Career"])
	assert_false(page._page.is_empty(), "closed to the others, not to him")
	page.lines[0].pressed.emit()
	var m: ManageScreen = page.get_child(-1)
	m._tab()
	await wait_process_frames(2)
	assert_eq(m.lines[m.chosen].text, "Name")
	var account: Account = autofree(Account.new("ws://localhost:1"))
	ManageScreen.account = account
	m._read()
	assert_eq(m.lines[-1].text, "Delete account")
	m.lines[-1].pressed.emit()
	var a: AccountScreen = m.get_child(-1)
	assert_eq(a.lines[a.chosen].text, "Delete account", "it opens on that line")
	Records.entry("P1")["account"]["off"] = true
	a.back.emit()
	assert_true(m.lines.any(func(b: Button) -> bool: return b.text == "Keep an account"))
	ManageScreen.account = null
	m._go_back()
	await wait_process_frames(2)


## A room's cards: made once, made again when one changes, for eight too.
func test_the_cards_of_a_room() -> void:
	var row: PlayerCard.Row = add_child_autofree(PlayerCard.Row.new())
	var people: Array = []
	for i in 8:
		people.append([i, "WWWWWWWWWW", Profile.card("", "monk")])
	row.put(people.slice(0, 4))
	var first: Node = row.get_child(0)
	row.put(people.slice(0, 4))
	assert_eq(row.get_child(0), first)
	row.put([[0, "WWWWWWWWWW", {"title": "quick", "card": "b_impi", "fighter": "celtic_champion", "wins": 128, "matches": 300, "kos": 900, "mmr": 1482}]])
	var full: PlayerCard = row.get_child(0)
	var name: Label = full.find_children("*", "Label", true, false)[0]
	for end: float in full._words.map(func(w: Array) -> float: return w[0] + PixelLetters.wide(w[2])) + [20.0 + CloseView.wide("WWWWWWWWWW", name.get_theme_font_size("font_size"))]:
		assert_between(end, 21.0, full._man.position.x - PlayerCard.REACH, "clear of his fighter")
	row.put(people)
	assert_eq(row.get_child_count(), 8)
	var last: PlayerCard = row.get_child(7)
	assert_lt(row.position.y + last.position.y + last.size.y, 496.0, "clear of the foot")
	await wait_process_frames(2)


## The facts of a fight that no single event tells.
func test_rows_deeds_and_moves() -> void:
	var s := MatchStats.new()
	var sim := Sim.new(2, 1, 3)
	var blow := {"type": "hit", "attacker": 0, "target": 1, "move": 7, "damage": 12000}
	s.heard([blow, blow.merged({"key": "a"}, true), blow] as Array[Dictionary])
	assert_eq(s.best_row(0), [3, 12])
	s.withdraw(["a"])
	assert_eq(s.best_row(0), [2, 12], "one a rollback took back is out of the row")
	s.watch(sim)
	s.heard([blow] as Array[Dictionary])
	assert_eq(s.best_row(0), [2, 12], "he could act in between")
	assert_eq(MatchStats.by_name(s.struck[0], sim.fighters[0]._moves), {"fsmash": 3})
	for k in 2:
		s.heard([{"type": "ko", "player": 0, "target": 0, "attacker": 1}] as Array[Dictionary])
	for k in 3:
		s.heard([{"type": "parry", "attacker": 1, "target": 0}, blow, {"type": "ko", "player": 1, "target": 1, "attacker": 0}] as Array[Dictionary])
	assert_eq(Array(s.deeds(0, 2, 3)), ["no_jump", "no_special", "no_shield", "bare", "end_parry", "comeback", "comeback_3"])
	assert_eq(Array(s.deeds(0, 2, 0))[-1], "end_parry", "with the clock there is no last life")
	assert_eq(s.fatal[0][7], 3)


## The six pages of a career open, empty and full, and the rivals can be forgotten.
func test_the_career_pages() -> void:
	var had: String = PlayerNames.list[0]
	PlayerNames.list[0] = "ACE"
	for full: bool in [false, true]:
		if full:
			for k in 12:
				_online("FOE%d" % k, k % 2 == 0)
				Records.rated("ACE", k % 2, 16, 1200 + k * 7, k == 5)
		var s: CareerScreen = add_child_autofree(CareerScreen.new())
		for p in CareerScreen.PAGES.size():
			s.lines[s.pages[p]].grab_focus()
			await wait_process_frames(3)
			assert_eq(s.page_of(s.chosen), p)
		if full:
			s.lines[-1].grab_focus()
			s.lines[-1].pressed.emit()
			assert_false(Records.data["players"]["ACE"]["career"]["rivals"].is_empty(), "asked first")
			s.lines[-1].pressed.emit()
			await wait_process_frames(2)
			assert_eq(Records.data["players"]["ACE"]["career"]["rivals"], {})
	PlayerNames.list[0] = had


static func _cards_on(s: Node) -> Array:
	return s.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PlayerCard and not c.is_queued_for_deletion())


func _apart(cards: Array) -> void:
	for a: PlayerCard in cards:
		assert_true(Rect2(Vector2.ZERO, StageView.SCREEN).encloses(a.get_rect()))
		for b: PlayerCard in cards:
			assert_true(a == b or not a.get_rect().grow(-2.0).intersects(b.get_rect()), "one on another")


## The cards on the other screens: there for who has a name, none over another or off the screen, and not made anew without a cause.
func test_the_cards_on_the_menus() -> void:
	PlayerNames.list[0] = "ACE"
	var m: Menu = add_child_autofree(Menu.new())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	m._card.gui_input.emit(click)
	assert_true(m.get_children().any(func(c: Node) -> bool: return c is ProfileScreen), "a press on it opens his page")
	PlayerNames.list[1] = "BLADE"
	PlayerNames.list[2] = ""
	PlayerNames.list[3] = "WOLF"
	var cpu: Array[bool] = [false, false, false, true]
	var s: FighterSelect = add_child_autofree(FighterSelect.new(PackedStringArray(["knight", "monk", "chief", "ronin"]), func() -> Array[bool]: return cpu))
	s._hang_cards()
	var was: Array = _cards_on(s)
	assert_eq(was.size(), 2, "the CPU and who has no name have none")
	s._hang_cards()
	assert_eq(_cards_on(s), was, "kept")
	PlayerNames.list[2] = "TEMUR"
	s._hang_cards()
	assert_eq(_cards_on(s).size(), 3)
	_apart(_cards_on(s))
	cpu.append(false)
	s._cpu = cpu
	s._hang_cards()
	assert_eq(_cards_on(s).size(), 0, "no room from five on")


func test_the_cards_on_the_results() -> void:
	for row: Array in [[2, false, [0, 1], 2, 1], [2, true, [0, 1], 2, 0], [2, false, [], 0, 0], [3, false, [0, 2], 2, 1], [4, false, [0, 1, 3], 3, 0], [8, false, [0, 1, 2, 3, 4, 5, 6, 7], 0, 0]]:
		var n: int = row[0]
		var sim := Sim.new(n, 1, 3, null, null, PackedStringArray(["knight", "huscarl", "chief", "monk", "ronin", "jaguar", "pirate", "impi"]).slice(0, n))
		for i in range(1, n):
			sim.fighters[i].lives = 0
			sim.fighters[i].state = Fighter.State.OUT
			sim.fighters[i].out_frame = i * 100
		var colours: Array[Color] = []
		colours.resize(8)
		colours.fill(Color.RED)
		var cards: Array = range(n).map(func(i: int) -> Array: return [Profile.card("ACE", "knight") if i in row[2] else {}, "ACE"])
		var s: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, colours, 3, false, PackedStringArray(), [] as Array[bool], [], {"cards": cards, "rated": row[1]}))
		var there: Array = _cards_on(s)
		assert_eq([there.size(), there.filter(func(c: PlayerCard) -> bool: return c.size == PlayerCard.LARGE).size()], [row[3], row[4]], str(row))
		_apart(there)
		for c: PlayerCard in there:
			assert_lt(c.get_rect().end.y, 468.0, "over the choices")
