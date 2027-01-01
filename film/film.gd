extends SceneTree
## The title over its film for 12 s, then a still of the title, the menu, the loading screen and the versus screen.
const OUT := "res://_film/out/stills"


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
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	if game.title == null:
		game._open_title()
	print("TITLE ", game.title.film != null)
	for k in 12:
		await _shot("title_%02d" % k, 60)
	var title: TitleScreen = game.title
	title._pressed = int(title._t * 60.0)
	await _shot("menu_arrives", 24)
	await _shot("menu", 200)
	game._close_menu()
	game.hide()
	var load_page := LoadScreen.new(PackedStringArray(["ronin", "immortal"]), "castle")
	load_page.share = 0.62
	root.add_child(load_page)
	await _shot("loader", 60)
	load_page.queue_free()
	for of: Array in [["versus", ["legionary", "ronin"]], ["versus_four", ["immortal", "han_vanguard", "impi", "knight"]]]:
		var seats: Array[Dictionary] = []
		for who: String in of[1]:
			seats.append({"fighter": who, "colour": game.PLAYER_COLOURS[seats.size()], "cpu": false, "words": ["ACE", "BLADE", "WOLF", "TEMUR"][seats.size()]})
		var v := VersusScreen.new("colosseum", seats)
		root.add_child(v)
		await _shot(of[0], 120)
		v.queue_free()
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://art/ui/menu/men_light.png.import"), ProjectSettings.globalize_path(OUT + "/men_light.png.import"))
	quit()
