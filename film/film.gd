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
	await _frames("still", 20)
	var on := CanvasLayer.new()
	on.layer = 50
	root.add_child(on)
	for turn in 2:
		var box := VBoxContainer.new()
		_ms("logo", func() -> Variant: return Tempest.logo(box, 62))
		on.add_child(box)
		await _frames("logo", 4)
		box.queue_free()
		_ms("cloud", func() -> Variant: return Transition.change(game, "menu", "title"))
		await _frames("cloud", 40)
		var t: TitleScreen = _ms("TitleScreen.new", func() -> Variant: return TitleScreen.new())
		t._rain.hide()
		t._far.hide()
		t._press.hide()
		t._column.hide()
		_ms("add", root.add_child.bind(t))
		await _frames("title bare", 5)
		for n: Array in [["press", t._press], ["far rain", t._far], ["near rain", t._rain], ["name", t._column]]:
			n[1].show()
			await _frames(n[0], 4)
		t.queue_free()
		await _frames("gone", 4)
	_ms("open title", game._open_title)
	await _frames("title stands", 20)
	quit()
