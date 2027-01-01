extends SceneTree
const OUT := "res://_film/out/stills"
var game: Node


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1920, 1080)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _fire(seats: int, size: int, mine: Array, name: String) -> void:
	game.rules.line_size = size
	if game.ruler != null:
		game.ruler.rules.line_size = size
	game.count = seats
	game.lineup.clear()
	game.picks[0] = "knight"
	game.ruler.done.emit()
	await _wait(40)
	var c: FighterSelect = game.chooser
	for id: String in mine:
		c._point(0, id)
		c.drop(0)
		await _wait(20)
	await _wait(60)
	await _still(name)


func _fall(i: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	f.y = game.sim.stage.blast_bottom + Fighter.SUB
	f.ground = -1
	f.state = Fighter.State.AIR


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game.rules = MatchRules.from_dict({"mode": MatchRules.Mode.LINEUP, "line_size": 3})
	game._open_menu()
	await _wait(20)
	game.menu.local.emit()
	await _wait(60)
	print("MODE ", game.ruler.rules.mode)
	await _still("rules")
	await _fire(2, 3, ["knight", "ronin"], "fire_2x3")
	game.chooser.back.emit()
	await _wait(30)
	if game.ruler == null:
		game._pick_rules()
		await _wait(30)
	await _fire(4, 5, ["knight", "chief", "random", "ronin", "jaguar"], "fire_4x5")
	game.chooser.confirm()
	await _wait(60)
	print("LINES ", game.lineup)
	game.picker.chosen.emit("temple")
	await _wait(20)
	game._end_versus()
	for i in 1500:
		await process_frame
		if game.sim.start_left <= 0:
			break
	print("FIGHT ", game.sim.lines, " lives ", game.sim.fighters[0].lives)
	_fall(0)
	_fall(2)
	await _wait(40)
	await _still("fight_next")
	await _wait(200)
	_fall(0)
	await _wait(120)
	await _still("fight_second")
	for i in 600:
		for p in [1, 2, 3]:
			if not game.sim.fighters[p].state in [Fighter.State.RESPAWN, Fighter.State.OUT]:
				_fall(p)
		await process_frame
		if game.sim.winner() != -1:
			break
	for i in 900:
		await process_frame
		if game.results != null:
			break
	await _wait(120)
	await _still("results")
	if game.results != null:
		game.results._turn()
		await _wait(20)
		await _still("results_details")
	print("ALL DONE")
	quit()
