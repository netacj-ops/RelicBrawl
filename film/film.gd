extends SceneTree
## Today's title with its fights, one by one: from=<tick of the fight> to=<tick>, then it stops. A still every second.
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
	for pair in TitleScreen.PAIRS.size():
		if _arg("only", pair) != pair:
			continue
		t._pair = pair - 1
		t._next()
		t._from -= _arg("from", 0)
		for k in _arg("to", 600) - _arg("from", 0):
			await process_frame
			if k % _arg("every", 30) == 15:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%d_%04d.png" % [OUT, pair, _arg("from", 0) + k])
	print("LIGHT ", Lighting.level(), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	for pair in TitleScreen.PAIRS:
		for f in [pair + ".png.import", pair + "_light.png.import"]:
			DirAccess.copy_absolute(ProjectSettings.globalize_path("res://art/ui/title/" + f), ProjectSettings.globalize_path(OUT + "/" + f))
	quit()
