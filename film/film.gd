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
	await _wait(120)
	game._open_menu()
	await _wait(5)
	var solo := SoloScreen.new()
	await _sub(solo)
	var trials: Node = solo._trials()
	trials._done = [Trials.list()[1].id, Trials.list()[3].id]
	Menu.over(solo, trials)
	await _shot("trials")
	game._open_menu()
	Bindings.joy_names[3] = "Generic USB Joystick"
	InputReader.seats[0] = 3
	Menu.on_pad = true
	Menu.last_pad = 3
	game.menu.how.emit()
	game.guide.turn(1)
	await _shot("buttons", 60)
	game._open_menu()
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game.menu.local.emit()
	await _wait(30)
	_seats([2, 3])
	game._want = 4
	game.ruler.done.emit()
	await _wait(60)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _wait(60)
	game.picker.chosen.emit("colosseum")
	await _wait(150)
	for i in 1200:
		await process_frame
		if game.versus == null and game.loader == null:
			break
	InputReader.seats[0] = 3
	await _wait(60)
	await _shot("fight", 60)
	quit()
