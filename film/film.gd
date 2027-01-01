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
	for i in 72:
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
	p.merge({"matches": 1502, "wins": 1091, "kos": 312, "falls": 240, "sds": 9, "frames": 1301500, "title": "wins_1000", "card": "cloudstep",
		"fighters": {"huscarl": {"matches": 60, "wins": 41, "kos": 130}, "knight": {"matches": 88, "wins": 50 - 20, "kos": 182}},
		"maps": {"fjord": 9, "castle": 2}, "did": {"parry": 37, "streak": 6, "flawless": 12, "tech": 21}, "colours": {"huscarl": "blue"}}, true)
	p["career"]["rivals"] = {"BLADE": {"won": 3, "lost": 5, "last": 0, "at": 9}}
	p["shown"] = ["wins_1000", "win_500", "kos_100"]
	for f in Records.feats():
		if Records.value(f["record"]) >= int(f["number"]):
			Records.data["feats"].append(f["id"])
	var c: Dictionary = p["career"]
	c.merge({"dealt": 48210, "taken": 39780, "duels": 4, "duels_lost": 2, "hit": 43, "combo": 9, "most": 7, "mmr": 1482, "took": 103, "frames": {"huscarl": 620000, "knight": 681500},
		"fatal": {"huscarl": {"fsmash": 31, "slam": 44, "fair": 12}, "knight": {"usmash": 20}}}, true)
	p["did"].merge({"comeback": 11, "finish": 23, "decisive": 4, "untouched": 2})
	p["streak"] = 3
	var mmr := 1200
	for k in 20:
		var up: int = 16 if k % 3 != 1 else -12
		if k == 15:
			up = 103
		mmr += up
		c["rated"].push_front([mmr, up, int(k == 15)])
	for k in 10:
		c["last"].append({"who": ["huscarl", "knight", "huscarl"][k % 3], "foes": ["ronin", "monk", "impi"].slice(0, 1 + 2 * int(k % 4 == 3)), "map": ["fjord", "castle", "montsaintmichel", "causeway"][k % 4], "mode": 0, "won": int(k % 3 != 1), "frames": 5000 + k * 777})
	c["rivals"] = {"BLADE": {"won": 3, "lost": 8, "last": 0, "at": 9}, "GREYWOLF": {"won": 9, "lost": 2, "last": 1, "at": 9}, "MOSS": {"won": 1, "lost": 1, "last": 1, "at": 3}}
	var over := CanvasLayer.new()
	Records.gained = PackedStringArray(["flawless_100", "no_jump"])
	over.add_child(Rarity.Won.new(Records.gained, Vector2(40, 115)))
	over.layer = 50
	root.add_child(over)
	for i in 25:
		await process_frame
	await _shot("8_won")
	over.queue_free()
	await _screen(ProfileScreen.new(), "0_profile")
	var s := CareerScreen.new()
	root.add_child(s)
	for k in 6:
		if k > 0:
			s._turn_to(k)
		await _shot("%d_%s" % [k + 1, CareerScreen.PAGES[k].to_lower().replace(" ", "_")])
	s.queue_free()
	quit()
