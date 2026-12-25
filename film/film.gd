extends SceneTree
## From the title through the menus into a fight, twice: slowly with the splash left alone, and as fast as a player can with the
## splash skipped. Says at the first tick of the count, and at GO, how many files of the fighters are still unread.
const OUT := "res://_film/out/stills"
var game: Node


func _init() -> void:
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _left(who: Array) -> int:
	return who.reduce(func(sum: int, id: String) -> int: return sum + FramePlayer.left(id), 0)


func _say(what: String, who: Array) -> void:
	print("AT %s: unread %d, asked %d, warming %s, beside %s, top %s, start_left %d" % [what, _left(who), Ahead._asked.size(), game._warming, Ahead.beside, game._top_screen(), game.sim.start_left])


func _way(name: String, who: Array, pause: int, skip: bool) -> void:
	game._open_menu()
	await _wait(pause)
	_say(name + " menu", who)
	game.picks[0] = who[0]
	game.picks[1] = who[1]
	game.menu.local.emit()
	await _wait(pause)
	game.ruler.done.emit()
	await _wait(pause)
	_say(name + " fighter select", who)
	game.chooser.chosen.emit(PackedStringArray(who))
	await _wait(pause)
	_say(name + " stage select", who)
	game.picker.chosen.emit("fjord" if skip else "temple")
	await _wait(10)
	_say(name + " versus", who)
	if skip:
		game._end_versus()
	else:
		await _wait(100)
		await _still(name + "_versus")
	var seen := {}
	for i in 3000:
		await process_frame
		if game.loader != null and not seen.has("loader"):
			seen.loader = i
			_say(name + " loading screen", who)
			await _still(name + "_loading")
		if game.sim.start_left < Sim.START_COUNT and not seen.has("count"):
			seen.count = i
			_say(name + " FIRST TICK OF THE COUNT", who)
			await _still(name + "_count")
		if game.sim.start_left <= Sim.GO_FRAMES:
			_say(name + " GO", who)
			break
	await _wait(60)
	await _still(name + "_fight")
	_say(name + " a second later", who)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(120)
	print("OPEN ", game._top_screen(), " touching ", Transition.touching)
	await _way("slow", ["knight", "medjay"], 90, false)
	await _way("fast", ["huscarl", "jaguar"], 3, true)
	print("ALL DONE")
	quit()
