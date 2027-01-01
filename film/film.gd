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
	await _shot("x")
	game._close_menu()
	game.hide()
	PlayerNames.list[0] = "ACE"
	var w := Wire.new()
	w.me = 0
	w.code = "K7M4Q"
	var net := NetGame.new(Tuning.from_file(), Moves.from_file(), w, Bot.think.bind(Bot.Mode.FIGHT))
	net.player_name = "ACE"
	net.card = Profile.card("ACE", "huscarl")
	var room := RoomScreen.new(true)
	root.add_child(room)
	net.room_cards = [[0, "ACE", net.card]]
	var s: Dictionary = RoomScreen.of(net, true)
	s["cards"] = [[0, "GREYWOLF77", {"title": "quick", "card": "b_impi", "fighter": "celtic_champion", "alt": 0, "wins": 128, "matches": 300, "kos": 900, "mmr": 1482}],
		[1, "WWWWWWWWWW", {"title": "quick", "card": "longships", "fighter": "impi", "alt": 0, "wins": 128, "matches": 300, "kos": 900, "mmr": 1482}],
		[2, "GREYWOLF77", {"title": "team_10", "card": "b_knight", "fighter": "knight", "alt": 0, "wins": 128, "matches": 300, "kos": 900}],
		[3, "BLADE", {"title": "ladder", "card": "b_ronin", "fighter": "chief", "alt": 0, "wins": 0, "matches": 1, "kos": 0, "mmr": 1500}]]
	room.show_state(s)
	await _shot("room")
	quit()
