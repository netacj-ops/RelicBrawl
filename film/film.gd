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
	var s: TitleScreen = _ms("TitleScreen.new", func() -> Variant: return TitleScreen.new())
	var parts := s.get_children()
	for c in parts:
		c.hide()
	root.add_child(s)
	await _frames("split bare", 4)
	for c in parts:
		c.show()
		await _frames("split %s %s" % [c.get_class(), c.material], 3)
	s.queue_free()
	await _frames("gone", 3)
	_ms("open menu", game._open_menu)
	await _frames("menu stands", 20)
	_ms("open title", game._open_title)
	await _frames("title stands", 150)
	root.get_texture().get_image().save_png("res://_film/out/stills/title.png")
	var title: TitleScreen = game.title
	_ms("press: arrive", title._leave)
	await _frames("to the menu", 12)
	root.get_texture().get_image().save_png("res://_film/out/stills/glide.png")
	await _frames("to the menu", 33)
	root.get_texture().get_image().save_png("res://_film/out/stills/menu.png")
	_ms("Menu.new", func() -> Variant: return Menu.new()).free()
	_ms("TitleScreen.new", func() -> Variant: return TitleScreen.new()).free()
	_ms("MoveFx.new", func() -> Variant: return MoveFx.new(null)).free()
	_ms("load_sheets", func() -> Variant: return Effects.load_sheets(MoveFx.DIR))
	for pair in TitleScreen.PAIRS:
		var at: String = TitleScreen.DIR + pair
		_ms("text " + pair, func() -> Variant: return JSON.parse_string(FileAccess.get_file_as_string(at + ".json")))
		_ms("pictures " + pair, func() -> Variant: return [ResourceLoader.load(at + ".png", "", ResourceLoader.CACHE_MODE_IGNORE), ResourceLoader.load(at + "_light.png", "", ResourceLoader.CACHE_MODE_IGNORE)])
	game._open_title()
	title = game.title
	for k in 400:
		var at := Time.get_ticks_usec()
		title._process(0.0)
		if Time.get_ticks_usec() - at > 3000:
			print("MS taking, %d here: %.1f" % [title._duel._read.size(), (Time.get_ticks_usec() - at) / 1000.0])
		await process_frame
		if title._duel._read.size() == TitleScreen.PAIRS.size():
			break
	title.set_process(false)
	for pair in TitleScreen.PAIRS:
		title._duel.turn(TitleScreen.DIR + pair)
		var sum := 0
		var most := 0
		var pieces := 0
		var lit := 0
		var clear := 0
		var animals := 0
		var calls := 0
		var long: int = title._duel.ticks.size()
		for n in long:
			var t := Time.get_ticks_usec()
			title._duel.show_tick(n)
			t = Time.get_ticks_usec() - t
			sum += t
			most = maxi(most, t)
			var all: Array = title._duel.ticks[n][0] + title._duel.ticks[n][1]
			pieces += all.size()
			lit += all.filter(func(p: Array) -> bool: return p.size() > 7 and int(p[7]) == 1).size()
			clear += all.filter(func(p: Array) -> bool: return title._duel._tints[p[6]].a < 0.02).size()
			animals += title._duel._animals.size()
			if n % 60 == 0:
				var u := Time.get_ticks_usec()
				await process_frame
				await process_frame
				calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var lies := 0
		for f: Array in title._duel._floors:
			lies = maxi(lies, f.size())
		print("FIGHT %s: show_tick %.2f ms, worst %.1f; pieces %.1f lit %.1f unseen %.1f floor up to %d animals %.2f, draw calls %d" % [pair, sum / 1000.0 / long, most / 1000.0, float(pieces) / long, float(lit) / long, float(clear) / long, lies, float(animals) / long, calls / (long / 60)])
	quit()
