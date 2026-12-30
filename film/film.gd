extends SceneTree
## Packs, a real export cut title first, and a fight of eight: memory, frame times.
const MEN: Array[String] = ["jaguar", "celtic_champion", "medjay", "chief", "knight", "huscarl", "monk", "shinobi"]
var from := 0
var spent := 0.0


class Mark extends Node:
	static var seen: Array = []
	var after := ""
	func _process(_d: float) -> void:
		seen.append([Time.get_ticks_usec(), after])


func _mark(at: Node, depth := 0) -> void:
	for c: Node in at.get_children():
		if depth < 2:
			_mark(c, depth + 1)
		var m := Mark.new()
		m.after = "%s %s" % [at.get_path_to(c), c.get_script().resource_path.get_file() if c.get_script() != null else c.get_class()]
		m.after = ("/".join([at.name, m.after])) if depth > 0 else m.after
		at.add_child(m)
		at.move_child(m, c.get_index() + 1)


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


func _say(name: String, exe: String, args: Array, lines: int) -> void:
	var said: Array = []
	var code: int = OS.execute(exe, args, said, true)
	var rows: PackedStringArray = String(said[0]).strip_edges().split("\n")
	for row in rows.slice(maxi(0, rows.size() - lines)):
		print("EIGHT %s: %s" % [name, row])
	print("EIGHT %s ended %d" % [name, code])


func _run() -> void:
	var home: String = ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(home + "_film/out/stills")
	var exe: String = OS.get_executable_path()
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 60:
		await process_frame
	for w in MEN:
		FramePlayer.pack(w)
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 60:
			await process_frame
		game._close_menu()
	for way: String in ["single"]:
		Drawings.from = "user://none_%s_%s" if way == "whole" else Drawings.FILE
		FramePlayer.tight = false
		FramePlayer._cache.clear()
		game._ahead.clear()
		for f: FramePlayer in game.frames:
			f.warrior = ""
			f.anims = {}
		game.picks = PackedStringArray(MEN)
		game._want = 8
		game.seed_value = 5
		game._seed_given = true
		game._set_stage("temple")
		var t := Time.get_ticks_usec()
		game._restart()
		print(("EIGHT " + way + " fight of %d made in %.0f ms") % [game.sim.fighters.size(), (Time.get_ticks_usec() - t) / 1000.0])
		game.cpu_args.assign([0, 1, 2, 3, 4, 5, 6, 7])
		game.sim.start_left = 0
		var times: Array = []
		var most := 0.0
		for i in 260:
			await process_frame
			await RenderingServer.frame_post_draw
			if i == 100:
				_mark(game)
			if i in [147, 176, 177, 194]:
				var gaps: Array = []
				for m in range(1, Mark.seen.size()):
					gaps.append([snappedf((Mark.seen[m][0] - Mark.seen[m - 1][0]) / 1000.0, 0.01), Mark.seen[m][1]])
				gaps.sort()
				gaps.reverse()
				print("MARK @%d frame %.1f ms; to the last mark %.1f; largest: %s" % [i, spent, (Mark.seen[-1][0] - from) / 1000.0, gaps.slice(0, 7)])
				var steps: Array = game.get_children().filter(func(n: Node) -> bool: return n is CanvasItem and not n is Mark)
				print("MARK   main draws: game.queue %s, physics ticks %d" % [steps.size(), Engine.get_physics_frames()])
			Mark.seen.clear()
			times.append([snappedf(spent, 0.1), i])
			most = maxf(most, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
			if i == 300:
				root.get_texture().get_image().save_png("res://_film/out/stills/" + way + ".png")
		times.sort()
		print("EIGHT %s worst [ms, frame]: %s" % [way, times.slice(-14)])
		times = times.map(func(t2: Array) -> float: return t2[0])
		var held := 0
		for w in MEN:
			held += FramePlayer._cache[w].drawings._held if FramePlayer._cache.has(w) and FramePlayer._cache[w].drawings != null else 0
		print(("EIGHT " + way + " 900 frames: script usual %.2f, 99 of 100 under %.2f, worst %.1f ms; textures most %.0f MB, the drawings %.0f of them") % [times[130], times[257], times[-1], most, held / 1048576.0])
	quit()
