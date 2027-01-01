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
	while t._duel._read.size() < 4 or t._still:
		await process_frame
	for k in 60:
		await process_frame
	game.hide()
	print("GAME ON LAYER BELOW ", t.layer)
	var d: Node = t._duel
	var all := {"rain0": t._rain[0], "lands": t._rain[1], "near": t._rain[2], "stage": t._stage, "lighting": t._lighting, "duel": d, "moving": d._moving, "shades": d._shades, "under": d._under, "over": d._over, "shine": t._shine, "column": t._column, "press": t._press}
	print("WHOLE ", await _cost(300))
	for name: String in all:
		all[name].hide()
		var off: Array = await _cost()
		all[name].show()
		print("WITHOUT %s: %s, with %s" % [name, off, await _cost()])
	for k in t._stage.get_child_count():
		t._stage.get_child(k).hide()
		var off: Array = await _cost(80)
		t._stage.get_child(k).show()
		print("WITHOUT layer %d: %s" % [k, off])
	t.set_process(false)
	print("NO SCRIPT ", await _cost())
	var f := int(t._t * 60.0)
	for part: Array in [["stage.at_frame", func(n: int) -> void: t._stage.at_frame(f + n)], ["show_tick", func(n: int) -> void: d.show_tick(100 + n)], ["shed", func(_n: int) -> void: d.shed()],
			["replay", func(n: int) -> void: d._relit(n, d.ticks[100 + n][2])], ["rain at", func(n: int) -> void: for r: TitleRain in t._rain: r.at(f + n)], ["shine at", func(n: int) -> void: t._shine.at(f + n, -1)]]:
		var us := Time.get_ticks_usec()
		for n in 200:
			part[1].call(n)
		print("CALL %s %.3f ms" % [part[0], (Time.get_ticks_usec() - us) / 200000.0])
	quit()
