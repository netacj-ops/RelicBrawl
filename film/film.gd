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
	game._open_menu()
	await _shot("1_menu")
	game._close_menu()
	game.hide()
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
	var list := RecordsScreen.new(true, "title")
	root.add_child(list)
	list._turn_to(list.page_of(list._list.find_custom(func(f: Dictionary) -> bool: return f["rarity"] == 1)))
	await _shot("1_titles")
	list.queue_free()
	var s := CareerScreen.new()
	root.add_child(s)
	s._turn_to(1)
	await _shot("2_service")
	s._turn_to(4)
	await _shot("3_mmr")
	s.queue_free()
	var theirs := {"streak": 14, "titles": [31, 22, 9, 3, 1], "marks": {"monk": 4, "ronin": 3, "knight": 2, "impi": 1}, "show": ["clean_14", "wall_10", "flawless"], "duels": 4, "duels_lost": 2}
	theirs = Profile.checked_page(theirs)
	theirs["show"] = ["clean_14", "flawless_100", "no_jump"]
	await _screen(PageScreen.new("BLADE", {"title": "clean_14", "card": "fjord", "mmr": 1462, "fighter": "monk", "alt": 3, "wins": 212, "matches": 400, "kos": 803}, func() -> Variant: return theirs, true), "4_their_page")
	Records.gained = PackedStringArray(["flawless_100", "no_jump"])
	game.sim.fighters[1].lives = 0
	var r := ResultsScreen.new(game.sim, [Color.RED, Color.BLUE] as Array[Color], 3, false)
	root.add_child(r)
	for k in 200:
		await process_frame
	await _shot("5_results")
	quit()
