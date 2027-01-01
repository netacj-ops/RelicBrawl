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
	var s: TitleScreen = game.title
	var m: Node = game.menu.scene
	s._draw_under(true)
	await _frames("menu under it", 3)
	m._process(0.016)
	await _frames("menu a step on", 3)
	s._rain.hide()
	s._far.hide()
	s._press.hide()
	await _frames("rain and press gone", 3)
	s.set_process(false)
	s._duel._world.hide()
	s._duel.modulate.a = 0.9
	await _frames("fight thinner", 3)
	s._column.modulate.a = 0.9
	await _frames("name thinner", 3)
	s._shine.hide()
	s._shine._light.set_shader_parameter("band", -999.0)
	await _frames("shine gone", 3)
	m._place.modulate.a = 0.5
	m._dark.modulate.a = 0.5
	m._text.modulate.a = 0.5
	m._name.modulate.a = 0.5
	await _frames("menu thinner", 3)
	s.layer = m.get_canvas_layer_node().layer - 1
	await _frames("menu on top", 3)
	s._leave()
	await _frames("to the menu, first", 50)
	Transition.read(load("res://art/ui/transition/vortex_band.png"))
	await _frames("its picture", 3)
	Transition.play(game, Transition.Kind.PUFF)
	await _frames("cloud alone", 20)
	_ms("open title", game._open_title)
	await _frames("title", 14)
	quit()
