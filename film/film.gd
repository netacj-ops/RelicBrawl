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
	title._from -= 120
	await _shot("t_minotaur", 15)
	title._from -= 240
	await _shot("t_wolf", 15)
	title._pressed = int(title._t * 60.0)
	await _shot("menu_arrives", 24)
	await _shot("m_local", 120)
	for b: Button in game.menu.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or not MenuScene.SCENES.has(b.text) and b.text != "Options" or b.text == "Local play":
			continue
		b.grab_focus()
		await _shot("m_" + b.text.to_lower().replace(" ", "_"), 50)
	for name: String in ["training", "online", "join", "how", "own", "rest"]:
		game.menu.scene._want = name
		await _shot("s_" + name, 50)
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
	for to: String in ["fight", "fighters"]:
		Transition.ground = "colosseum" if to == "fight" else "dusk"
		var c: Transition = Transition.change(root, "versus" if to == "fight" else "menu", to)
		for k in 4:
			await _shot("cloud_%s_%d" % [to, k], [6, 6, 12, 8][k] if to == "fight" else 2)
			if not is_instance_valid(c):
				break
		await _shot("after", 40)
	quit()
