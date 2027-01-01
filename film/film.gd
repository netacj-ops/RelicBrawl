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
	p["looked"] = {"title": Records.data["feats"].size() - 3, "card": Records.data["feats"].size() - 40}
	Profile.rating = 1482
	Friends.now = Friends.new("ws://localhost:1")
	ManageScreen.account = Account.new("ws://localhost:1")
	await _screen(ProfileScreen.new(), "1_profile")
	var m := ManageScreen.new()
	root.add_child(m)
	await _shot("2_look")
	m._tab()
	await _shot("3_account")
	m.queue_free()
	var c := PickScreen.new("card")
	root.add_child(c)
	c._turn_to(c.page_of(c._list.find_custom(func(one: Dictionary) -> bool: return not one.own)))
	await _shot("4_cards")
	c.queue_free()
	await _screen(PickScreen.new("title"), "5_titles")
	quit()
