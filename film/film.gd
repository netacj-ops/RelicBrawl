extends SceneTree
## One still of every screen, from the real game, for looking at them side by side.
const OUT := "res://_film/out/stills"
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var n := 0


class Wire:  # a room as the rooms server would have it (tests/view/test_room_screen.gd)
	extends Transport
	func peers() -> PackedInt32Array:
		return PackedInt32Array([1])


func _init() -> void:
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String, frames := 60) -> void:
	await _wait(frames)
	await RenderingServer.frame_post_draw
	n += 1
	var img: Image = root.get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [OUT, n, name])
	print("SHOT %02d %s %s top=%s" % [n, name, img.get_size(), game._top_screen()])


func _seats(cpus: Array) -> void:
	game.cpu_args.assign(cpus)
	if not 1 in game.human_seats:
		game.human_seats.append(1)


## The computer fights the match on, without drawing every tick, up to the end or tick `to`.
func _fight(to := 1 << 30) -> void:
	_seats([0, 1, 2, 3])
	for k in 30000:
		if game.sim.winner() != -1 or game.sim.frame >= to:
			break
		game._physics_process(1.0 / 60.0)
		if k % 60 == 59:
			await process_frame
	print("FIGHT ended at tick %d winner %d" % [game.sim.frame, game.sim.winner()])


func _keep(names: Array) -> void:
	Replays.last.names = names
	Replays.last.cpus = names.map(func(s: String) -> bool: return s == "CPU")
	print("REPLAY ", Replays.save())


func _sub(screen: CanvasLayer) -> void:
	game._open_menu()
	await process_frame
	await process_frame
	Menu.over(game.menu, screen)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Menu.web = true  # as players see it: the browser version, online on
	Menu.online = true
	DrawSize._slow = 9.0  # the slow test machine would step the picture down to 960 x 540
	Replays.dir = "user://ui_replays"
	PlayerNames.list = PackedStringArray(["RAVEN", "WOLF", "", ""])
	root.size = Vector2i(1280, 720)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(3)
	if game.title == null:
		game._open_title()
	await _shot("title", 240)
	game.title.start.emit()
	await _shot("main_menu", 180)
	game.menu._show_net(true)
	await _shot("online_menu")
	var solo := SoloScreen.new()
	await _sub(solo)
	await _shot("solo_ladder_hordes")
	Menu.over(solo, solo._trials())
	await _shot("trials")
	game._open_menu()
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game.menu.local.emit()
	await _shot("rules")
	game.ruler.move(1)
	game.ruler.change("stocks", 1)
	await _shot("rules_value_changed", 20)
	game.ruler.change("stocks", -1)
	game.ruler.change("stocks", -1)
	game.ruler._turn(true)
	await _shot("rules_more", 30)
	game.ruler._turn(false)
	_seats([2, 3])
	game._want = 4
	game.ruler.done.emit()
	await _wait(60)
	game.chooser.feed(0, InputFrame.NEUTRAL | InputFrame.ATTACK)
	await _shot("fighter_select")
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _shot("stage_select", 90)
	game.picker.chosen.emit("colosseum")
	for i in 400:
		await process_frame
		if game.versus != null and game.versus._t >= 110:
			break
	await _shot("versus", 0)
	for i in 900:
		await process_frame
		if game.versus == null and game.loader == null:
			break
	var load_screen := LoadScreen.new(PackedStringArray(WHO), "colosseum")
	load_screen.share = 0.55
	root.add_child(load_screen)
	await _shot("loading")
	load_screen.queue_free()
	await _wait(60)
	await _fight(560)
	_seats([2, 3])
	await _shot("fight", 20)
	game._open_pause()
	await _shot("pause")
	game._close_menu()
	await _fight()
	_seats([2, 3])
	_keep(["RAVEN", "WOLF", "CPU", "CPU"])
	for i in 1500:
		await process_frame
		if game.results != null:
			break
	await _shot("results", 260)
	for m: Array in [["huscarl", "monk", "fjord"], ["chief", "jaguar", "swamp"]]:
		game._want = 2
		game.picks[0] = m[0]
		game.picks[1] = m[1]
		game.lives_arg = 1
		game._set_stage(m[2])
		game._restart()
		await _wait(30)
		await _fight()
		_keep(["RAVEN", "WOLF"])
	game._open_menu()
	game.menu.training.emit()
	await _wait(60)
	game.chooser.chosen.emit(PackedStringArray(["knight", "shinobi"]))
	await _wait(60)
	_seats([1])
	game.picker.chosen.emit("montsaintmichel")
	await _wait(120)
	Training.inputs_on = true
	var f: Array = game.sim.fighters
	f[1].x = f[0].x + 38 * Fighter.SUB * f[0].facing
	for k in 24:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = k % 8 < 3
		press.position = Vector2(640, 200)
		if k % 8 in [0, 3]:
			Input.parse_input_event(press)
		await process_frame
	await _shot("training", 6)
	game._open_pause()
	await _wait(30)
	for b: Button in game.pause.lines:
		if b.text == "Training options":
			b.pressed.emit()
			break
	await _shot("training_options")
	game.pause.get_children().filter(func(c: Node) -> bool: return c is Training.Page)[0]._turn_to(1)
	await _shot("training_options_2", 30)
	game._open_menu()
	game.menu.how.emit()
	await _shot("how_to_play")
	game.guide.turn(1)
	await _shot("buttons", 30)
	game.guide.turn(1)
	await _shot("tips", 30)
	game.guide.show_page("knight")
	await _shot("moves_list", 90)
	game._open_menu()
	game.menu.controls.emit()
	await _shot("controls")
	game.controls._turn_to(2)
	await _shot("settings_sound", 40)
	await _sub(load("res://view/sound_test.gd").new())
	await _shot("sound_test")
	var edit := LineEdit.new()
	edit.placeholder_text = "Room code"
	root.add_child(edit)
	edit.text = "K7M"
	await _sub(Menu.Letters.new(edit))
	await _shot("letters")
	game._close_menu()
	var wire := Wire.new()
	wire.me = 0
	wire.code = "K7M4Q"
	var net := NetGame.new(Tuning.from_file(), Moves.from_file(), wire, Bot.think.bind(Bot.Mode.FIGHT))
	net._links[1] = 1
	net._has[1] = [net.fighter]
	net._pings[1] = 38
	var room := RoomScreen.new(true, "")
	root.add_child(room)
	room.show_state(RoomScreen.of(net, true))
	await _shot("online_room")
	room.queue_free()
	_records()
	await _sub(RecordsScreen.new(false))
	await _shot("records")
	await _sub(ArchiveScreen.new())
	await _shot("archive")
	await _sub(load("res://view/replay_screen.gd").new())
	await _shot("replays")
	game._close_menu()
	var watch := Replays.WatchPanel.new()
	root.add_child(watch)
	await _shot("replay_panel")
	watch.queue_free()
	game._open_menu()
	game.menu.credits.emit()
	await _shot("credits")
	game.credits._scroll.scroll_vertical = 700
	await _shot("credits_2", 5)
	Menu.on_pad = true
	Menu.last_pad = 3
	var sizes := [["pad_unknown", Vector2i(1280, 720), "Generic USB Joystick"], ["pad_sony_narrow", Vector2i(1024, 768), "DualSense Wireless Controller"], ["pad_xbox_wide", Vector2i(1720, 720), "Xbox Wireless Controller"]]
	for z: Array in sizes:
		root.size = z[1]
		Bindings.joy_names[3] = z[2]
		game._open_menu()
		game.menu.how.emit()
		game.guide.turn(1)
		await _shot(z[0] + "_buttons", 30)
		game._open_menu()
		game.menu.controls.emit()
		await _shot(z[0] + "_controls", 30)
		await _sub(load("res://view/sound_test.gd").new())
		await _shot(z[0] + "_sound", 30)
		await _sub(Menu.Letters.new(edit))
		await _shot(z[0] + "_letters", 30)
		await _sub(load("res://view/replay_screen.gd").new())
		await _shot(z[0] + "_replays", 30)
	print("ALL DONE ", n)
	quit()


## Sample numbers: a film run keeps no records of its own.
func _records() -> void:
	var one := func(m: int, w: int, k: int, f: int, s: int, who: String) -> Dictionary:
		return {"matches": m, "wins": w, "kos": k, "falls": f, "sds": s, "frames": m * 9000, "fighters": {who: {"matches": m, "wins": w}}}
	var ladder := {}
	for i in WHO.size():
		ladder[WHO[i]] = {"stocks_lost": i, "frames": 26000 + 3100 * i}
	Records.read()
	Records.data = Records.clean({"players": {"RAVEN": one.call(64, 37, 151, 120, 9, "knight"), "WOLF": one.call(58, 24, 118, 133, 14, "celtic_champion"),
		"STORM": one.call(21, 11, 47, 40, 3, "chief"), "NOVA": one.call(9, 2, 12, 24, 5, "shinobi")}, "ladder": ladder,
		"horde": {"hundred": 9800, "three": 41, "endless": 63, "merciless": 7}, "trials": [], "feats": []})
