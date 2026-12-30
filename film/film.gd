extends SceneTree
## Stills of a name being typed at the camp: letters, all selected, empty, and the finished name.
const OUT := "res://_film/out/stills"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String, c: FighterSelect) -> void:
	await _wait(5)
	c._t = 600 + 1  # the caret is lit
	c._show()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _run() -> void:
	await process_frame
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game._open_menu()
	await _wait(20)
	game._pick_fighters(func() -> void: pass)
	await _wait(120)
	var c: FighterSelect = game.chooser
	c.edit_name(0)
	await _shot("empty", c)
	c._edit.text = "ab"
	c._edit.caret_column = 2
	await _shot("typing", c)
	c._edit.select_all()
	await _shot("selected", c)
	c._edit.text_submitted.emit("ab")
	await _shot("finished", c)
	quit()
