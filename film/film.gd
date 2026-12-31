extends SceneTree


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	DrawSize._slow = 9.0
	root.size = Vector2i(1920, 1080)
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(c: FighterSelect, name: String, men: Array, colours: Array, up: bool) -> void:
	for who: String in ["legionary", "immortal", "impi", "ronin"]:  # a CPU always shows his picked picture: for the normal one that is put in its place
		for s: String in ["_l", "_r", "_c"]:
			Seated.pictures[who + s + "_pick"] = load("res://art/ui/select/sit_" + who + s + ("_pick" if up else "") + ".png")
	for i in men.size():
		c.cursor[i] = c._ids.find(men[i])
		c.picked[i] = true
		FighterSelect.alts[i] = colours[i]
	await _wait(90)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://_film/out/stills/%s.png" % name))


func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game._open_menu()
	await _wait(20)
	game.picks[0] = "legionary"; game.picks[1] = "immortal"; game.picks[2] = "impi"; game.picks[3] = "ronin"
	game._want = 4
	game.menu.local.emit()
	await _wait(20)
	game.ruler.done.emit()
	await _wait(30)
	var c: FighterSelect = game.chooser
	print("ids ", c._ids, " seats ", c._cpu.size())
	for up: bool in [false, true]:
		var t := "_pick" if up else ""
		await _shot(c, "a" + t, ["legionary", "immortal", "impi", "ronin"], [0, 0, 0, 0], up)
		await _shot(c, "b" + t, ["legionary", "immortal", "ronin", "impi"], [0, 0, 0, 0], up)
	await _shot(c, "d_colours", ["impi", "impi", "impi", "impi"], [1, 2, 3, 4], true)
	await _shot(c, "e_colours", ["impi", "impi", "impi", "impi"], [5, 6, 7, 0], true)
	c.picked[3] = false
	c.remove_cpu()
	await _wait(20)
	print("seats ", c._cpu.size())
	for up: bool in [false, true]:
		await _shot(c, "c" + ("_pick" if up else ""), ["legionary", "immortal", "impi"], [0, 0, 0], up)
	await _shot(c, "f_colours", ["impi", "impi", "impi"], [1, 4, 2], true)
	quit()
