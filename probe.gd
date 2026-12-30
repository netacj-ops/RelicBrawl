extends Node
## For measuring only: fights by itself on one map and prints what each picture costs.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DrawSize._slow = 9.0

	for i in 60:
		await get_tree().process_frame
	var game: Node = get_tree().current_scene
	while game == null or not game.is_node_ready():
		await get_tree().process_frame
		game = get_tree().current_scene
	for i in 120:
		await get_tree().process_frame
	while Packs.on and not Packs.late(PackedStringArray(["knight", "shinobi", "chief", "jaguar"])).is_empty():
		await get_tree().process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 120:
			await get_tree().process_frame
	var tone := PackedByteArray()  # the real takes are not on GitHub: as many of the usual length in their places
	tone.resize(44100)
	var sound: Node = game.effects.sound
	for id: String in Sfx.FIGHTERS:
		for slot: String in Sfx.OWN:
			var a: Array = []
			for k in 4:
				var w := AudioStreamWAV.new()
				w.format = AudioStreamWAV.FORMAT_16_BITS
				w.mix_rate = 44100
				w.data = tone
				a.append(w)
			sound.takes[id + "_" + slot] = a
	for round_of in 0:  # all there is to read for four fighters, in one go: how much and in what steps
		FramePlayer._cache.clear()
		game._ahead.clear()
		if "_warmed" in game:
			game._warmed.clear()
		var each: Array = []
		var all0: int = Time.get_ticks_usec()
		game._warming = PackedStringArray(["knight", "shinobi", "chief", "jaguar"])
		while true:
			var c0: int = Time.get_ticks_usec()
			var more: bool = game._warm_next()
			each.append((Time.get_ticks_usec() - c0) / 1000.0)
			if not more:
				break
		game._warming.clear()
		var whole: float = (Time.get_ticks_usec() - all0) / 1000.0
		each.sort()
		var held := 0
		for id: String in ["knight", "shinobi", "chief", "jaguar"]:
			held += FramePlayer._cache[id].drawings._shown.size()
		print("PROBE READ %d steps, %.0f ms in all, a step %.1f middle, %.1f at nine in ten, longest %s; %d drawings unpacked" % [each.size(), whole, each[each.size() / 2], each[each.size() * 9 / 10], each.slice(-6), held])
		await get_tree().create_timer(1.0).timeout
	FramePlayer._cache.clear()
	game._ahead.clear()
	for id: String in ["montsaintmichel"]:
		game._close_menu()
		game.picks = PackedStringArray(["knight", "shinobi", "chief", "jaguar"])
		game._want = 4
		game.splash = true
		game.seed_value = 5
		game._seed_given = true
		RenderingServer.viewport_set_size(get_tree().root.get_viewport_rid(), 96, 54)  # drawing costs next to nothing: what is left is the processor's
		RenderingServer.viewport_set_global_canvas_transform(get_tree().root.get_viewport_rid(), Transform2D(0.0, Vector2(0.1, 0.1), 0.0, Vector2.ZERO))
		print("PROBE start")
		await get_tree().create_timer(1.0).timeout
		var t0: int = Time.get_ticks_usec()
		game._stage_chosen(id, false)
		game.cpu_args.assign([5, 5, 5, 5])
		var rows: Array = []
		await _measure(game, t0, 15.0, rows)
		_tell("START", rows, 15, true)
		while game.sim.frame < 60:
			await get_tree().process_frame
		print("PROBE fight")
		await get_tree().create_timer(3.0).timeout
		break
		rows = []
		await get_tree().create_timer(1.0).timeout
		await _measure(game, Time.get_ticks_usec(), 30.0, rows)
		_tell("FIGHT", rows, 30, false)
	print("PROBE end")


func _measure(game: Node, t0: int, long: float, rows: Array) -> void:
	var last: int = t0
	var read_at := 0.0
	var shown_at := 0.0
	while Time.get_ticks_usec() - t0 < long * 1e6:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		rows.append([(now - t0) / 1e6, (now - last) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, game._top, game.sim.frame])
		if read_at == 0.0 and game._warming.is_empty():
			read_at = (now - t0) / 1e6
			print("PROBE ALL READ after %.2f s, versus %s, shut %s" % [read_at, game.versus != null, Transition.waits()])
		if shown_at == 0.0 and game.versus == null and game.loader == null and not Transition.waits():
			shown_at = (now - t0) / 1e6
			print("PROBE FIGHT SEEN after %.2f s" % shown_at)
		last = now


func _tell(what: String, rows: Array, seconds: int, each: bool) -> void:
	for s: int in (range(seconds) if each else []) + [-1]:
		var mine: Array = rows.filter(func(r: Array) -> bool: return s < 0 or int(r[0]) == s)
		if mine.is_empty():
			continue
		var sum := [0.0, 0.0, 0.0]
		var most := 0.0
		for r: Array in mine:
			for k in 3:
				sum[k] += r[k + 1] / mine.size()
			most = maxf(most, r[1])
		print("PROBE %s %s: %d pictures, mean %.1f ms, longest %.0f, process %.2f, physics %.2f, %s, game frame %d" % [what, "all" if s < 0 else "second %d" % s, mine.size(), sum[0], most, sum[1], sum[2], mine[-1][4], mine[-1][5]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	print("PROBE %s longest: " % what, ", ".join(rows.slice(0, 12).map(func(r: Array) -> String: return "%.1fs %.0f ms %s" % [r[0], r[1], r[4]])))
