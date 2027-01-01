extends SceneTree
## What each part of the title costs the main thread, and a 1v1 beside it, drawn tiny so that filling pixels hardly counts.
var game: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _cost(n := 150) -> Array:
	var t := Time.get_ticks_usec()
	var drew := 0
	for k in n:
		await process_frame
		drew += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return [(Time.get_ticks_usec() - t) / 1000.0 / n, float(drew) / n]


func _small(on: bool) -> void:
	game.draw_size.set_process(false)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(96, 54) if on else Vector2i(960, 540)


func _run() -> void:
	DrawSize.held = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for k in 200:
		await process_frame
	_small(true)
	for k in 30:
		await process_frame
	print("FIGHT ", await _cost(400))
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._end_gap()
	print("UNDER ", await _cost())
	var t := TitleScreen.new()
	t._t = TitleScreen.LATER
	root.add_child(t)
	t._still = true
	var was := -2
	while t._duel._read.size() < 4 or t._still:
		Transition.fresh.clear()
		if TitleScreen._task != was:
			was = TitleScreen._task
			print("TASK ", was, " at ", Time.get_ticks_msec(), " came ", TitleScreen._came.size(), " alive ", t._alive.size(), " still ", t._still, " has ", t._duel._read.keys())
		await process_frame
	for k in 60:
		await process_frame
	game.hide()
	print("GAME ON LAYER BELOW ", t.layer)
	game.hud.hide()
	print("WHOLE ", await _cost(600))
	_small(false)
	for k in 30:
		await process_frame
	print("WHOLE, 960x540 ", await _cost(300))
	t.free()
	game.show()
	game.hud.show()
	game.process_mode = Node.PROCESS_MODE_INHERIT
	for k in 30:
		await process_frame
	print("FIGHT, 960x540 ", await _cost(300))
	quit()
