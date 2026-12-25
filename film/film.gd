extends SceneTree
## Main-thread milliseconds of every step through the menus: the press's own call, and the longest script part of a frame after it.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var from := 0
var worst := 0.0
var over := 0
var frames := 0


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void:
		var ms: float = (Time.get_ticks_usec() - from) / 1000.0
		frames += 1
		over += int(ms > 8.0)
		worst = maxf(worst, ms))
	_run()


func _watch(name: String, n: int) -> void:
	worst = 0.0
	over = 0
	frames = 0
	for i in n:
		await process_frame
	print("MS %-26s frames %3d  longest script part %6.1f  over 8 ms: %d" % [name, frames, worst, over])


func _step(name: String, act: Callable, n := 90) -> void:
	var t: int = Time.get_ticks_usec()
	act.call()
	print("MS %-26s the press itself %6.1f" % [name, (Time.get_ticks_usec() - t) / 1000.0])
	await _watch(name, n)


func _run() -> void:
	Menu.web = true
	Menu.online = true
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _watch("title, first 3 s", 180)
	await _watch("title, the next 3 s", 180)
	await _step("title > menu", func() -> void: game.title.start.emit())
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	var parts: int = Time.get_ticks_usec()
	var probe := RulesScreen.new(MatchRules.new(), 3, game.picks.slice(0, 2))
	print("MS a rules screen made: %.1f" % ((Time.get_ticks_usec() - parts) / 1000.0))
	probe.free()
	await _step("menu > rules", func() -> void: game.menu.local.emit())
	game._want = 4
	await _step("rules > camp", func() -> void: game.ruler.done.emit())
	await _step("camp > stage", func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)))
	await _step("stage: next tile", func() -> void: game.picker.move(1, 0), 60)
	await _step("stage: next tile", func() -> void: game.picker.move(1, 0), 60)
	await _step("stage > versus", func() -> void: game.picker.chosen.emit("fjord"), 60)
	await _watch("the splash's rest", 150)
	print("MS files left for the fight after 3.5 s of splash: %d" % Array(game._warming).reduce(func(a, id): return a + FramePlayer.left(id), 0))
	await _step("versus > on", func() -> void: game._end_versus(), 240)
	await _step("fight > menu", func() -> void: game._open_menu())
	await _step("menu > rules again", func() -> void: game.menu.local.emit())
	await _step("rules > camp again", func() -> void: game.ruler.done.emit())
	await _step("camp > stage again", func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)))
	await _step("stage > versus again", func() -> void: game.picker.chosen.emit("swamp"), 60)
	var t: int = Time.get_ticks_usec()
	root.get_texture().get_image()
	print("MS reading the frame back %.1f" % ((Time.get_ticks_usec() - t) / 1000.0))
	for id: String in ["gladiator", "huscarl", "monk", "jaguar"]:
		FramePlayer._cache.erase(id)
		t = Time.get_ticks_usec()
		var f := FramePlayer.new(id)
		var made: float = (Time.get_ticks_usec() - t) / 1000.0
		f.free()
		var most := 0.0
		var all := 0.0
		var n := 0
		while true:
			t = Time.get_ticks_usec()
			if not FramePlayer.warm_next(id):
				break
			var ms: float = (Time.get_ticks_usec() - t) / 1000.0
			most = maxf(most, ms)
			all += ms
			n += 1
		print("MS %s: made first %.1f, %d files, longest %.1f, all %.1f" % [id, made, n, most, all])
	quit()
