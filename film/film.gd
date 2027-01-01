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
	game._pick_fighters(Callable(), false)
	await _shot("2_select")
	game._close_menu()
	game.hide()
	var p: Dictionary = Records.entry("ACE", true)
	PlayerNames.list[0] = "ACE"
	p.merge({"matches": 148, "wins": 91, "kos": 312, "falls": 240, "sds": 9, "frames": 1301500, "title": "win15_huscarl", "card": "fjord",
		"fighters": {"huscarl": {"matches": 60, "wins": 41, "kos": 130}, "knight": {"matches": 88, "wins": 50 - 20, "kos": 182}},
		"maps": {"fjord": 9, "castle": 2}, "did": {"parry": 37, "streak": 6, "flawless": 12, "tech": 21}, "colours": {"huscarl": "blue"}}, true)
	for f in Records.feats():
		if Records.value(f["record"]) >= int(f["number"]):
			Records.data["feats"].append(f["id"])
	await _screen(ProfileScreen.new(), "3_profile")
	var list := RecordsScreen.new(true)
	root.add_child(list)
	list._turn_to(list.pages.find(list.pages[3]))
	await _shot("4_challenges")
	list.queue_free()
	var w := Wire.new()
	w.me = 0
	w.code = "K7M4Q"
	var net := NetGame.new(Tuning.from_file(), Moves.from_file(), w, Bot.think.bind(Bot.Mode.FIGHT))
	net.player_name = "ACE"
	net.card = Profile.card("ACE", "huscarl")
	net.room_cards = [[0, "ACE", net.card],
		[1, "BLADE", {"title": "ladder", "card": "camp", "fighter": "monk", "alt": 3, "wins": 212, "matches": 400, "kos": 803}],
		[2, "GREYWOLF77", {"title": "win_immortal", "card": "harlech", "fighter": "immortal", "alt": 0, "wins": 7, "matches": 12, "kos": 15}],
		[3, "", {}]]
	var room := RoomScreen.new(true)
	root.add_child(room)
	room.show_state(RoomScreen.of(net, true))
	await _shot("5_room_four")
	net.room_cards = net.room_cards.slice(0, 2)
	room.show_state(RoomScreen.of(net, true))
	await _shot("6_room_two")
	room.queue_free()
	for n: int in [2, 4]:
		var seats: Array[Dictionary] = []
		for i in n:
			var who: String = ["huscarl", "monk", "immortal", "knight"][i]
			seats.append({"fighter": who, "colour": game.PLAYER_COLOURS[i], "cpu": false, "words": ["ACE", "BLADE", "GREYWOLF77", "P4"][i],
				"card": net.card if i == 0 else {"title": ["", "ladder", "win_immortal", ""][i], "card": ["", "camp", "harlech", "swamp"][i], "fighter": who, "wins": 20 * i, "kos": 31 * i}})
		await _screen(VersusScreen.new("castle", seats), "7_versus_%d" % n)
	quit()
