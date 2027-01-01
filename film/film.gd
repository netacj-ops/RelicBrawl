extends SceneTree
## Today's title with its first fight: from=<tick of the fight> to=<tick>, then it stops. A still every second.
const OUT := "res://_film/out/stills"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _arg(key: String, other: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return int(a.get_slice("=", 1))
	return other


func _run() -> void:
	DrawSize.held = true
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	if game.title == null:
		game._open_title()
	await process_frame
	await process_frame
	var t: TitleScreen = game.title
	t._from -= _arg("from", 0)
	for k in _arg("to", 600) - _arg("from", 0):
		await process_frame
		if k % 30 == 15:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/t_%04d.png" % [OUT, _arg("from", 0) + k])
	print("LIGHT ", Lighting.level(), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
