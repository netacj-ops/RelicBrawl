extends SceneTree
## Stills of the account's page, the room with its choice, the page with the stake and the result, beside the main menu and the versus screen.

class Wire:
	extends Transport
	func peers() -> PackedInt32Array:
		return PackedInt32Array([1])

var game: Node


func _init() -> void:
	_run()


func _shot(name: String, wait := 40) -> void:
	for k in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("still ", name)


func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 5:
		await process_frame
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	game._open_menu()
	await _shot("1_menu", 90)
	game._close_menu()
	var people: Array = [[0, "ACE", Profile.checked({"title": "win_1", "card": "camp", "fighter": "huscarl", "wins": 41, "matches": 80, "kos": 190})],
		[1, "TEMUR", Profile.checked({"title": "play_10", "card": "falcons", "fighter": "monk", "wins": 63, "matches": 99, "kos": 240})]]
	people[0][2]["mmr"] = 1240
	people[1][2]["mmr"] = 1315
	var inks: Array[Color] = [game.PLAYER_COLOURS[0], game.PLAYER_COLOURS[1]]
	for kind: String in ["duel", "ranked"]:
		var page := DuelScreen.new({"id": "a", "kind": kind, "me": 1240, "them": 1315, "win": 121 if kind == "duel" else 19, "lose": 79 if kind == "duel" else 13}, people, inks)
		root.add_child(page)
		await _shot("2_" + kind, 60)
		if kind == "duel":
			page.lines[1].grab_focus()
			page._accept()
			await _shot("3_accepted", 30)
		page.free()
	var w := Wire.new()
	w.me = 0
	w.code = "K7M4Q"
	var net := NetGame.new(Tuning.from_file(), Moves.from_file(), w, Bot.think.bind(Bot.Mode.FIGHT))
	net._links[1] = 1
	net._has[1] = Array(Sim.fighter_list())
	net._names[1] = "TEMUR"
	net.player_name = "ACE"
	for one: Array in people:
		one[2].erase("mmr")
	net.room_cards = people
	net.rated.mmr = {0: 1240, 1: 1315}
	net.rated.want = "duel"
	var room := RoomScreen.new(true)
	root.add_child(room)
	room.show_state(RoomScreen.of(net, true))
	print("room ", RoomScreen.of(net, true))
	await _shot("4_room", 60)
	room.free()
	var account := Account.new("ws://localhost:1")
	var own := AccountScreen.new(account)
	root.add_child(own)
	await _shot("5_account", 60)
	own._code()
	await _shot("6_code", 20)
	own.free()
	game.count = 2
	game.picks[0] = "huscarl"
	game.picks[1] = "monk"
	game._restart()
	game.splash = true
	game._open_versus()
	await _shot("7_versus", 50)
	game._close_versus()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var sim: Sim = game.sim
	sim.fighters[1].lives = 0
	ResultsScreen.more = [["Ranked rematch", func() -> void: pass]]
	var colours: Array[Color] = inks
	var results := ResultsScreen.new(sim, colours, 3, true, PackedStringArray(["ACE", "TEMUR"]), [false, false] as Array[bool], [], {"stage": "fjord", "frames": 5400})
	root.add_child(results)
	results.layer = 60
	results.add_child(DuelScreen.Count.new({"won": 1, "points": 121, "from": 1240, "now": 1361}, "duel"))
	await _shot("8_result", 260)
	quit()
