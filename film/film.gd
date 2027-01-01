extends SceneTree
## Stills: the menu, the select, the profile page, its challenges, a lobby with four cards, the versus screen for two and four.
const OUT := "res://_film/out/stills"


class Wire:
	extends Transport
	func peers() -> PackedInt32Array:
		return PackedInt32Array([1, 2, 3])


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	AudioServer.set_bus_mute(0, true)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	root.gui_disable_input = true
	_run()


func _shot(name: String) -> void:
	for i in 70:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _screen(s: CanvasLayer, name: String) -> void:
	root.add_child(s)
	await _shot(name)
	s.queue_free()
	await process_frame


func _run() -> void:
	await process_frame
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for i in 60:
		await process_frame
	var p: Dictionary = Records.entry("ACE", true)
	PlayerNames.list[0] = "ACE"
	p.merge({"matches": 148, "wins": 1091, "kos": 312, "falls": 240, "sds": 9, "frames": 1301500, "title": "wins_1000", "card": "cloudstep",
		"fighters": {"huscarl": {"matches": 60, "wins": 41, "kos": 130}, "knight": {"matches": 88, "wins": 50 - 20, "kos": 182}},
		"maps": {"fjord": 9, "castle": 2}, "did": {"parry": 37, "streak": 6, "flawless": 12, "tech": 21}, "colours": {"huscarl": "blue"}}, true)
	p["career"]["rivals"] = {"BLADE": {"won": 3, "lost": 5, "last": 0, "at": 9}}
	p["shown"] = ["wins_1000", "win_500", "kos_100"]
	for f in Records.feats():
		if Records.value(f["record"]) >= int(f["number"]):
			Records.data["feats"].append(f["id"])
	p["career"].merge({"mmr": 1482, "duels": 4, "took": 103, "rated": [[1411, 16, 0], [1395, 103, 1], [1292, 16, 0]]}, true)
	p["looked"] = {"title": Records.data["feats"].size() - 3, "card": Records.data["feats"].size() - 40}
	Menu.online = true
	Menu.web = false
	game._open_menu("Profile")
	await _shot("1_menu")
	game._close_menu()
	game.hide()
	var c := PickScreen.new("card")
	root.add_child(c)
	await _shot("b_cards")
	c._turn_to(2)
	await _shot("b_cards2")
	c.queue_free()
	await _screen(PickScreen.new("title"), "c_titles")
	await _screen(ManageScreen.new(), "d_look")
	await _screen(ProfileScreen.new(), "e_profile")
	var who: PackedStringArray = ["ACE", "BLADE", "TEMUR", "WOLF"]
	for i in 4:
		PlayerNames.list[i] = who[i]
		Records.entry(who[i], true).merge({"matches": 20 + i, "wins": 9 + i, "kos": 40, "title": ["wins_1000", "win_10", "team_10", "play_50"][i], "card": ["malbork", "camp", "longships", "fjord"][i]}, true)
	for id: String in ["win_10", "team_10", "play_50", "card_fjord", "card_malbork", "card_camp", "card_longships"]:
		if not id in Records.data["feats"]:
			Records.data["feats"].append(id)
	var cpu: Array[bool] = [false, false, false, false]
	var four := FighterSelect.new(PackedStringArray(["knight", "pirate", "huscarl", "chief"]), func() -> Array[bool]: return cpu)
	four.colours = game.PLAYER_COLOURS
	await _screen(four, "2_select_four")
	var two: Array[bool] = [false, true]
	four = FighterSelect.new(PackedStringArray(["knight", "pirate"]), func() -> Array[bool]: return two)
	four.colours = game.PLAYER_COLOURS
	await _screen(four, "3_select_two")
	for kind: String in ["4_results_two", "5_results_four", "6_results_eight", "7_results_rated"]:
		var n: int = {"5_results_four": 4, "6_results_eight": 8}.get(kind, 2)
		var sim := Sim.new(n, 1, 3, null, null, PackedStringArray(["knight", "huscarl", "chief", "monk", "ronin", "jaguar", "pirate", "impi"]).slice(0, n))
		for i in range(1, n):
			sim.fighters[i].lives = 0
			sim.fighters[i].state = Fighter.State.OUT
			sim.fighters[i].out_frame = i * 100
		var colours: Array[Color] = []
		colours.assign(game.PLAYER_COLOURS)
		var cards: Array = range(n).map(func(i: int) -> Array: return [Profile.card(who[i], "knight") if i < 4 else {}, who[i] if i < 4 else "CPU"])
		var r := ResultsScreen.new(sim, colours, 3, false, (who + PackedStringArray(["CPU", "CPU", "CPU", "CPU"])).slice(0, n), [] as Array[bool], [], {"frames": 7200, "stage": "colosseum", "cards": cards, "rated": kind.begins_with("7")})
		if kind.begins_with("7"):
			r.add_child(RatingLine.new("ranked", "ACE", "BLADE", 1482, 1500))
		await _screen(r, kind)
	var seats: Array[Dictionary] = [{"fighter": "knight", "colour": Color.RED, "words": "ACE", "card": Profile.card("ACE", "knight")}, {"fighter": "ronin", "colour": Color.BLUE}]
	Ladder.begin("knight", 3)
	await _screen(TowerScreen.new("colosseum", seats, 0), "8_tower_start")
	await _screen(TowerScreen.new("colosseum", seats, 5, TowerScreen.Kind.LOST), "9_tower_lost")
	game.picker = StageSelect.new("castle", 3, 0, false, StageView.IDS)
	game.count = 2
	root.add_child(game.picker)
	game._cards_here()
	await _shot("a_stages")
	quit()
