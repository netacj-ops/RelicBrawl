extends SceneTree
# the title, one press, the glide into the menu, every choice, Online and back, and Solo's list. film.sh
var game: Node
func _init() -> void:
	_save720()
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func _run() -> void:
	root.gui_disable_input = true  # the owner may be playing: his controller must not reach this window, nor this window rumble it
	Rumble._loaded = true
	Rumble.on = false
	Menu.online = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	await process_frame
	game.title.set_process_input(false)
	game.menu.set_process_input(false)
	Menu.on_pad = true
	await wait(90)
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_START
	press.pressed = true
	game.title._input(press)
	print("FILM: pressed at %d" % Engine.get_process_frames())
	await wait(170)
	for i in 4:  # Solo, Training, How to play, Online
		down()
		await wait([130, 250, 150, 110][i])
	Menu.click(root.gui_get_focus_owner() as BaseButton)
	print("FILM: online at %d" % Engine.get_process_frames())
	await wait(90)
	down()
	await wait(80)
	down()
	for ch in "K7M2":
		game.menu._code.insert_text_at_caret(ch)
		await wait(12)
	await wait(40)
	game.menu._go_back()
	await wait(50)
	down()
	await wait(60)
	for side in [SIDE_RIGHT, SIDE_RIGHT]:
		root.gui_get_focus_owner().find_valid_focus_neighbor(side).grab_focus()
		await wait(45)
	for i in 5:  # quickly round to the first
		down()
		await wait(7)
	await wait(110)
	quit()
func down() -> void:
	root.gui_get_focus_owner().find_valid_focus_neighbor(SIDE_BOTTOM).grab_focus()
	print("FILM: down at %d" % Engine.get_process_frames())

func _save720() -> void:
	var to := "res://_film/out/MENU"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	await process_frame
	print("SAVED720 from %d" % Engine.get_process_frames())
	while true:
		DrawSize._slow = 9.0
		if root.size != Vector2i(1280, 720): root.borderless = true; root.size = Vector2i(1280, 720)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(to + "/%05d.jpg" % Engine.get_process_frames(), 0.95)
