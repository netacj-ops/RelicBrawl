extends SceneTree
## The main menu, the rules, the stage select and the pause: a walk through them, then stills in other windows and with a pad.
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
	print("SHOT %02d %s %s top=%s" % [n, name, img.get_size(), Engine.get_frames_drawn()])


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
	Menu.over(game.menu, screen)


func _key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
	await _wait(1)


func _keys(ks: Array, apart := 16) -> void:
	for k: Key in ks:
		await _key(k)
		await _wait(apart)


func _mark(what: String) -> void:
	print("MARK %s %d" % [what, Engine.get_frames_drawn()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Menu.web = true
	Menu.online = true
	DrawSize._slow = 9.0
	PlayerNames.list = PackedStringArray(["RAVEN", "WOLF", "", ""])
	root.size = Vector2i(1280, 720)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(3)
	if game.title == null:
		game._open_title()
	await _wait(120)
	game.title.start.emit()
	await _wait(80)
	_mark("menu")
	await _keys([KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP], 14)
	await _shot("main_menu", 30)
	await _keys([KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN], 6)
	await _shot("main_menu_online", 50)
	await _keys([KEY_DOWN], 30)
	await _shot("main_menu_foot", 20)
	await _keys([KEY_DOWN], 40)
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	_mark("rules")
	await _key(KEY_ENTER)
	await _shot("rules_coming", 5)
	await _wait(30)
	await _keys([KEY_DOWN, KEY_RIGHT], 12)
	await _shot("rules_coin", 1)
	await _shot("rules", 40)
	await _keys([KEY_DOWN, KEY_RIGHT], 12)
	await _shot("rules_time", 20)
	await _keys([KEY_DOWN, KEY_RIGHT, KEY_LEFT, KEY_DOWN], 12)
	await _shot("rules_more_line", 10)
	await _key(KEY_ENTER)
	await _shot("rules_more", 40)
	await _keys([KEY_ESCAPE, KEY_DOWN], 20)
	_seats([2, 3])
	game._want = 4
	game.ruler.done.emit()
	await _wait(40)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	_mark("stages")
	await _shot("stages", 80)
	await _keys([KEY_RIGHT, KEY_DOWN, KEY_DOWN], 14)
	await _shot("stages_moved", 50)
	await _keys([KEY_LEFT, KEY_UP, KEY_UP], 14)
	_mark("stages end")
	game.picker.chosen.emit("colosseum")
	for i in 1500:
		await process_frame
		if game.versus == null and game.loader == null and i > 60:
			break
	await _wait(30)
	await _fight(560)
	_seats([2, 3])
	await _wait(30)
	_mark("pause")
	game._open_pause(0)
	await _shot("pause", 50)
	await _keys([KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT], 14)
	await _shot("pause_sound", 20)
	await _keys([KEY_UP, KEY_UP, KEY_UP], 14)
	await _shot("pause_controls", 20)
	_mark("pause end")
	Menu.on_pad = true
	Menu.last_pad = 3
	for pad: String in ["Xbox Wireless Controller", "DualSense Wireless Controller", "Generic USB Joystick"]:
		Bindings.joy_names[3] = pad
		game.pause._canvas.queue_redraw()
		await _shot("pad_" + pad.get_slice(" ", 0).to_lower(), 6)
	game._close_menu()
	for s: Array in [["1080p", Vector2i(1920, 1080)], ["narrow", Vector2i(1024, 768)], ["wide", Vector2i(1720, 720)]]:
		root.size = s[1]
		Menu.on_pad = s[0] != "1080p"
		Bindings.joy_names[3] = "Xbox Wireless Controller"
		game._open_menu()
		await _shot(s[0] + "_menu", 60)
		game.menu.local.emit()
		await _shot(s[0] + "_rules", 60)
		game.ruler.done.emit()
		await _wait(20)
		game.chooser.chosen.emit(PackedStringArray(WHO))
		await _shot(s[0] + "_stages", 60)
		game.picker.back.emit()
		await _wait(5)
	quit()
