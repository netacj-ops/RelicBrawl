extends GutTest
## The player's profile (view/profile.gd), its card (view/player_card.gd) and page (view/profile_screen.gd), the 100 titles and 24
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
		var r: String = f["record"]
		var of: String = r.get_slice(":", 1)
		assert_true(r in Records.DID or r in Records.COUNTS or r in ["fighters_won", "maps_won", "ladder", "ladder_clean"]
				or (r.get_slice(":", 0) in ["fighter", "kos"] and of in Sim.fighter_list()) or (r.begins_with("map:") and of in StageView.IDS), r + " is counted")
		if f.has("title"):
			titles[f["title"]] = true
			assert_lte(f["title"].length(), 20, f["title"])
		else:
			cards[f["card"]] = true
			assert_has(Profile.CARDS, f["card"])
	assert_eq([titles.size(), cards.size(), Profile.CARDS.size(), Profile.cards().size()], [100, 20, 24, 4], "four cards are free")
	for id: String in Profile.CARDS:
		assert_eq((load(PlayerCard.ART % id) as Texture2D).get_size() * 2.0, PlayerCard.PAINTED, id)
	assert_false("CloseView.DIR" in FileAccess.get_file_as_string("res://view/player_card.gd"), "a map's painting is in a pack that comes later")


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
	assert_false(c.has("key") or c.has("account"), "neither leaves the device with a card")
	Profile.put("ACE", "title", "win_500")
	assert_eq(Profile.card("ACE", "knight")["title"], "", "not one he has not earned")


func test_a_strangers_card_is_checked() -> void:
	var plain: Dictionary = Profile.checked(null)
	for bad: Variant in ["x", 7, [], {"title": "no such", "card": ["x"], "fighter": "nobody", "alt": "red", "wins": -5, "matches": 1.5, "kos": null},
			{"title": "card_fjord"}]:
		assert_eq(Profile.checked(bad), plain)
	var got: Dictionary = Profile.checked({"title": "win_1", "card": "ravens", "fighter": "monk", "alt": 99.0, "wins": 1e30, "matches": 3.0, "kos": 4.0, "mmr": 3000.0, "more": "x"})
	assert_eq([got["title"], got["card"], got["fighter"], got["alt"], got["wins"], got["matches"]], ["win_1", "ravens", "monk", MatchRules.SEATS - 1, 999999, 3])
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
	assert_eq(s.did[0], {"ko_smash": 1, "ko_bottom": 1, "clank": 1})
	assert_eq(s.did[1], {"parry": 1, "clank": 1, "tech": 1}, "who blocked it, parried it")
	s.withdraw(PackedStringArray(["a"]))
	assert_eq(s.did[1]["parry"], 0, "a guess taken back")
	assert_eq([MatchStats.kind(Moves.NAMES.find("nair")), MatchStats.kind(18), MatchStats.kind(0), MatchStats.kind(-1)], ["ko_air", "ko_special", "", ""])
	s.clear()
	assert_eq(s.did[0], {})


func test_the_page() -> void:
	PlayerNames.list[0] = ""
	_match("P1")
	var page: ProfileScreen = add_child_autofree(ProfileScreen.new())
	assert_eq(page._man.warrior, "huscarl", "his best stands there")
	assert_true(page.step_line(ProfileScreen.ROWS.find("Title"), 1))
	assert_eq(Profile.look("P1")["title"], Profile.titles()[0])
	page.step_line(ProfileScreen.ROWS.find("Colour"), 1)
	assert_eq(Profile.colour("P1", "huscarl"), 1)
	page.step_line(ProfileScreen.ROWS.find("Card"), 1)
	assert_has(Profile.cards(), Profile.look("P1")["card"])
	page._name()
	page._edit.text_submitted.emit("Wolf!")
	assert_eq([page.name_now, PlayerNames.list[0], Records.data["players"].keys()], ["Wolf", "Wolf", ["Wolf"]])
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
	row.put(people)
	assert_eq(row.get_child_count(), 8)
	var last: PlayerCard = row.get_child(7)
	assert_lt(row.position.y + last.position.y + last.size.y, 496.0, "clear of the foot")
	await wait_process_frames(2)
