extends SceneTree
## The menu with each word's fighters, the loading screen, the versus screen, four drawings of two cloud changes, the title's minotaur.
const OUT := "res://_film/out/stills"
var game: Node


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _shot(name: String, wait := 90) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _run() -> void:
	DrawSize.held = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	if game.title == null:
		game._open_title()
	await process_frame
	var title: TitleScreen = game.title
	title._pressed = 0
	await _shot("x", 60)
	game._close_menu()
	game.hide()
	var load_page := LoadScreen.new(PackedStringArray(["ronin", "immortal"]), "castle")
	load_page.share = 0.62
	root.add_child(load_page)
	await _shot("loader", 60)
	load_page.queue_free()
	var seats: Array[Dictionary] = []
	for who: String in ["legionary", "ronin"]:
		seats.append({"fighter": who, "colour": game.PLAYER_COLOURS[seats.size()], "cpu": false, "words": ["ACE", "BLADE"][seats.size()]})
	var v := VersusScreen.new("colosseum", seats)
	root.add_child(v)
	await _shot("versus", 120)
	for to: String in ["fight", "fighters", "results"]:
		Transition.ground = "montsaintmichel" if to == "fight" else "dusk"
		var c: Transition = Transition.change(root, "versus" if to == "fight" else "fight" if to == "results" else "menu", to)
		for k in 4:
			await _shot("cloud_%s_%d" % [to, k], [3, 3, 20, 4][k] if to == "fight" else 4)
			if not is_instance_valid(c):
				break
		await _shot("after", 40)
	quit()
