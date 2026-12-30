extends SceneTree
## What the first 20 seconds after the map pick cost, picture by picture, in real time.


func _init() -> void:
	_run()


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	Ahead.alone = true
	FramePlayer.tight = true
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 120:
			await process_frame
	for id: String in ["montsaintmichel", "fleet", "montsaintmichel"]:
		game._close_menu()
		game.picks = PackedStringArray(["knight", "medjay", "monk", "huscarl"])
		game._want = 4
		game.splash = true
		game.seed_value = 5
		game._seed_given = true
		var cpu: Array[int] = [5, 5, 5, 5]
		var t0: int = Time.get_ticks_usec()
		game._stage_chosen(id, false)
		game.cpu_args.assign(cpu)
		var chosen: float = (Time.get_ticks_usec() - t0) / 1000.0
		var rows: Array = []
		var last: int = t0
		while Time.get_ticks_usec() - t0 < 22000000:
			await process_frame
			var now: int = Time.get_ticks_usec()
			rows.append([(now - t0) / 1e6, (now - last) / 1000.0, game._top, game._warming.size(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, game.sim.frame])
			last = now
		print("START %s: the pick itself %.0f ms" % [id, chosen])
		for s in 22:
			var mine: Array = rows.filter(func(r: Array) -> bool: return int(r[0]) == s)
			if mine.is_empty():
				continue
			var all := 0.0
			var most := 0.0
			var proc := 0.0
			for r: Array in mine:
				all += r[1]
				most = maxf(most, r[1])
				proc += r[4]
			print("SEC %d: mean %.1f, most %.0f, scripts %.1f, %s, still to read %d, game frame %d" % [s, all / mine.size(), most, proc / mine.size(), mine[-1][2], mine[-1][3], mine[-1][5]])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		print("LONG ", rows.slice(0, 10).map(func(r: Array) -> String: return "%.2fs %.0fms %s" % [r[0], r[1], r[2]]))
	var kinds := {}
	for who: String in ["knight", "medjay", "monk", "huscarl"]:
		for f: String in DirAccess.get_files_at("res://art/frames/" + who):
			if f.ends_with(".png"):
				_time(kinds, "light maps" if f.ends_with("_light.png") else "sheets and others", "res://art/frames/%s/%s" % [who, f])
	for id: String in ["montsaintmichel", "fleet"]:
		for f: String in DirAccess.get_files_at("res://art/stages/" + id):
			if f.ends_with(".png"):
				_time(kinds, "map %s %s" % [id, f.get_basename() if f in ["sky.png", "clouds.png", "moves.png", "far.png"] else ("loops" if "_" in f else "rest")], "res://art/stages/%s/%s" % [id, f])
	for k: String in kinds:
		print("READ %s: %d files, %.0f ms, %.1f MB unpacked" % [k, kinds[k][0], kinds[k][1], kinds[k][2]])
	quit()


func _time(kinds: Dictionary, kind: String, path: String) -> void:
	var t: int = Time.get_ticks_usec()
	var tex: Texture2D = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var ms: float = (Time.get_ticks_usec() - t) / 1000.0
	var had: Array = kinds.get(kind, [0, 0.0, 0.0])
	kinds[kind] = [had[0] + 1, had[1] + ms, had[2] + tex.get_width() * tex.get_height() * 4 / 1048576.0]
