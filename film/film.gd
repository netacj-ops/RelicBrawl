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
	Menu.web = true  # as players see it: the browser version, online on
	Menu.online = true
	DrawSize._slow = 9.0  # the slow test machine would step the picture down to 960 x 540
	Replays.dir = "user://ui_replays"
	PlayerNames.list = PackedStringArray(["RAVEN", "WOLF", "", ""])
	root.size = Vector2i(1280, 720)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(3)
	game._open_menu()
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game.menu.local.emit()
	await _shot("rules", 90)
	game.ruler.move(1)
	game.ruler.change("stocks", 1)
	await _shot("rules_stocks", 20)
	game.ruler._turn(true)
	await _shot("rules_more", 30)
	game.ruler.done.emit()
	await _wait(60)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _shot("stage_select", 90)
	game.picker.move(1, 1)
	await _shot("stage_select_2", 60)
	_sub(SoloScreen.new())
	await _shot("solo")
	game._open_menu()
	game.menu.how.emit()
	await _shot("how_to_play")
	game.guide.show_page("knight")
	await _shot("moves_list", 90)
	game._open_menu()
	game.menu.controls.emit()
	await _shot("controls")
	game._close_menu()
	_records()
	_sub(RecordsScreen.new(false))
	await _shot("records")
	game._open_menu()
	game.menu.credits.emit()
	await _shot("credits")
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
