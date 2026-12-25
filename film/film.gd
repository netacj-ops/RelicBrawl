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


var rolling := false
var pics := 0


func _roll() -> void:
	if rolling:
		root.get_texture().get_image().save_jpg("res://_film/out/walk/%05d.jpg" % pics, 0.95)
		pics += 1


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute("res://_film/out/walk")
	RenderingServer.frame_post_draw.connect(_roll)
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
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	rolling = true
	await _wait(20)
	await _keys([KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP], 13)
	await _shot("main_menu", 14)
	await _key(KEY_ENTER)
	await _wait(28)
	await _keys([KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_RIGHT], 13)
	await _shot("rules", 16)
	_seats([2, 3])
	game._want = 4
	game.ruler._go(true)
	await _wait(12)
	rolling = false
	await _wait(30)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	rolling = true
	await _wait(34)
	await _keys([KEY_RIGHT, KEY_DOWN, KEY_DOWN], 13)
	await _shot("stage_select", 40)
	rolling = false
	game.picker.chosen.emit("montsaintmichel")
	for i in 1500:
		await process_frame
		if game.versus == null and game.loader == null and i > 60:
			break
	await _wait(30)
	await _fight(560)
	_seats([2, 3])
	await _wait(30)
	rolling = true
	await _wait(10)
	game._open_pause(0)
	await _shot("pause", 34)
	await _keys([KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_LEFT], 13)
	await _wait(20)
	print("PICS %d" % pics)
	quit()
