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
	Menu.over(game.menu, screen)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Menu.web = true
	Menu.online = true
	DrawSize._slow = 9.0
	Replays.dir = "user://ui_replays"
	PlayerNames.list = PackedStringArray(["RAVEN", "WOLF", "", ""])
	root.size = Vector2i(1280, 720)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(3)
	if game.title == null:
		game._open_title()
	await _wait(60)
	game.title.start.emit()
	await _shot("main_menu", 110)
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game.menu.local.emit()
	await _shot("rules", 80)
	game.ruler.move(1)
	await _wait(20)
	game.ruler.change("stocks", 1)
	await _wait(30)
	_seats([2, 3])
	game._want = 4
	game.ruler.done.emit()
	await _shot("select", 110)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _wait(70)
	await _shot("stages", 40)
	game.picker.chosen.emit("colosseum")
	await _shot("versus", 130)
	for i in 900:
		await process_frame
		if game.versus == null and game.loader == null:
			break
	await _wait(60)
	game._open_pause()
	await _shot("pause", 60)
	game._open_menu()
	game.menu.training.emit()
	await _wait(20)
	game.chooser.chosen.emit(PackedStringArray(["knight", "shinobi"]))
	await _wait(20)
	_seats([1])
	game.picker.chosen.emit("montsaintmichel")
	await _wait(90)
	Training.inputs_on = true
	await _shot("training", 30)
	game._open_pause()
	await _wait(10)
	for b: Button in game.pause.lines:
		if b.text == "Training options":
			b.pressed.emit()
			break
	await _shot("training_options", 60)
	_keep(["RAVEN", "WOLF"])
	game._open_menu()
	game.menu.how.emit()
	await _wait(40)
	game.guide.show_page("knight")
	await _shot("moves", 60)
	_sub(load("res://view/sound_test.gd").new())
	await _shot("sound_test", 50)
	var edit := LineEdit.new()
	edit.placeholder_text = "Room code"
	_sub(Menu.Letters.new(edit))
	await _shot("letters", 30)
	_records()
	_sub(RecordsScreen.new(false))
	await _shot("records", 60)
	_sub(load("res://view/replay_screen.gd").new())
	await _shot("replays", 60)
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
