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
	for stay in [20, 60, 120, 400]:  # pictures the title stands before the press
		game._open_title()
		for k in 3:
			await process_frame
		print("MEN after 3 pictures: ", game.title._duel.tex != null, " ", game.title._duel.modulate.a)
		for k in stay:
			await process_frame
		var s: TitleScreen = game.title
		print("STAY %d: %d fights read, reading %s" % [stay, s._duel._read.size(), TitleScreen.reading])
		if s._pressed < 0:
			s._pressed = int(s._t * 60.0)
			if "_stop" in TitleScreen:
				TitleScreen.set("_stop", true)
		while game.title != null:
			await process_frame
		await _frames("change after %d" % stay, 45)
	quit()
