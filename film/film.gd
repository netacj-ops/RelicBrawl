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


var pre := 0
var post := 0


## Each picture: scripts / drawing / the rest, ms.
func _frames(what: String, n: int) -> void:
	var out := PackedStringArray()
	for k in n:
		var t := Time.get_ticks_usec()
		await process_frame
		var t1 := Time.get_ticks_usec()
		out.append("%d(%d,%d)" % [(t1 - t) / 1000, (pre - t) / 1000, (post - pre) / 1000])
	print("FRAMES %s: %s" % [what, " ".join(out)])


func _run() -> void:
	RenderingServer.frame_pre_draw.connect(func() -> void: pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: post = Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for k in 90:
		await process_frame
	await _frames("boot title", 6)
	game.title._draw_under(true)
	await _frames("menu drawn under it", 4)
	game.title._leave()
	await _frames("to the menu, first", 50)
	_ms("open menu", game._open_menu)
	await _frames("menu stands", 5)
	_ms("open title", game._open_title)
	game.title.set_process(false)
	await _frames("title, still", 4)
	game.title.set_process(true)
	await _frames("title goes", 20)
	_ms("press: arrive", game.title._leave)
	await _frames("to the menu", 45)
	for k in 3:
		_ms("open title", game._open_title)
		await _frames("title", 14)
		game.title._leave()
		await _frames("to the menu", 45)
	quit()
