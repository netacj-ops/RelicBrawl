extends SceneTree
## Stills: the Squire page with a Squire, with another fighter on show, without one; the Profile page.
var game: Node

func _init() -> void:
	_run()

func _save(name: String) -> void:
	for k in 90:
		await process_frame
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	DrawSize.low = false
	for k in 30:
		await process_frame
	game._open_menu()
	var page := ProfileScreen.new()
	Menu.over(game.menu, page)
	await _save("4_profile")
	var s := SquireScreen.new()
	page._open(s)
	await _save("3_none_yet")
	while s._who != "knight":
		s._step(1)
		await process_frame
	s._take()
	SquireKeep.mine().learned = 700
	s._again(1)
	await _save("1_squire")
	s._step(1)
	await _save("2_another")
	quit()
