extends SceneTree
## Times of the title's main-thread work, ms.
var game: Node
var log_ := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _ms(what: String, f: Callable) -> Variant:
	var t := Time.get_ticks_usec()
	var out: Variant = f.call()
	print("MS %-34s %.1f" % [what, (Time.get_ticks_usec() - t) / 1000.0])
	return out


func _frames(what: String, n: int) -> void:
	var worst := PackedStringArray()
	for k in n:
		var t := Time.get_ticks_usec()
		await process_frame
		worst.append("%.0f" % ((Time.get_ticks_usec() - t) / 1000.0))
	print("FRAMES %s: %s" % [what, " ".join(worst)])


func _key() -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	return key


func _cost(what: String) -> void:
	var at := Time.get_ticks_usec()
	var calls := 0
	var drew := 0
	for k in 200:
		await process_frame
		drew += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		calls += int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0)
	print("COST %s: a whole picture %.1f ms, scripts %.1f ms, draw calls %.0f" % [what, (Time.get_ticks_usec() - at) / 200000.0, calls / 200000.0, drew / 200.0])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for k in 90:
		await process_frame
	if game.title != null:
		game.title._leave()
	await _frames("to the menu, first", 50)
	for turn in 2:
		_ms("open menu", game._open_menu)
		await _frames("menu stands", 10)
		_ms("open title", game._open_title)
		await _frames("title stands", 70)
		print("STILL ", game.title._still)
		root.get_texture().get_image().save_png("res://_film/out/stills/open_%d.png" % turn)
		for k in 300:
			await process_frame
		print("READ ", game.title._duel._read.size(), " still ", game.title._still)
		await _cost("title, all here")
		root.get_texture().get_image().save_png("res://_film/out/stills/all_%d.png" % turn)
		game.title._input(_key())
		while game.title != null:
			await process_frame
		await _frames("change", 12)
		root.get_texture().get_image().save_png("res://_film/out/stills/glide_%d.png" % turn)
		await _frames("change", 33)
	game._close_menu()
	game._set_stage("causeway")
	for k in 260:
		await process_frame
	print("TOP ", game._top_screen(), " ", game.stage_id, " ", root.size)
	await _cost("fight")
	root.get_texture().get_image().save_png("res://_film/out/stills/fight.png")
	quit()
