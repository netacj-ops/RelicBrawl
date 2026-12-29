extends SceneTree
## Stills of the controls screen: a gamepad's two pages with both sticks off, and the smash directions with them on.
const OUT := "res://_film/out/stills"
const PAD := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await _wait(60)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _run() -> void:
	await process_frame
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game._open_menu()
	await _wait(20)
	InputReader.seats[0] = PAD
	Bindings.joy_names = {PAD: "Some Gamepad"}
	Menu.on_pad = true
	Menu.last_pad = PAD
	game.menu.controls.emit()
	await _wait(20)
	var c: ControlsScreen = game.controls
	c._pick_kind("pad")
	c.lines[c._ids.find("smash_up")].grab_focus()
	await _shot("smashes_sticks_on")
	c._step("right_stick", 3)
	c.lines[c._ids.find("left_stick")].grab_focus()
	await _wait(5)
	c._step("left_stick", 1)
	await _shot("sticks_off_message")
	c._say("")
	await _shot("sticks_off")
	c.lines[c._ids.find("jump")].grab_focus()
	await _shot("buttons_sticks_off")
	quit()
