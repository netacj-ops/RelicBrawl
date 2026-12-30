extends SceneTree
## What each opening costs, first and second time: the call, then the longest script and drawing part of the frames after it.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var from := 0
var drew := 0
var rows: Array = []


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		rows.append([(drew - from) / 1000.0, (Time.get_ticks_usec() - drew) / 1000.0]))
	_run()


func _step(name: String, act: Callable, n := 40) -> void:
	for i in 5:
		await process_frame
	rows.clear()
	var tex: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var t: int = Time.get_ticks_usec()
	act.call()
	var ms: float = (Time.get_ticks_usec() - t) / 1000.0
	for i in n:
		await process_frame
	var s: Array = rows.map(func(r: Array) -> float: return r[0])
	var d: Array = rows.map(func(r: Array) -> float: return r[1])
	var mid: Array = d.duplicate()
	mid.sort()
	print("OPEN %-22s call %6.1f  script most %6.1f @%d  draw most %6.1f @%d (usual %.1f)  tex %+.0f MB" % [name, ms, s.max(), s.find(s.max()), d.max(), d.find(d.max()), mid[mid.size() / 2],
			(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) - tex) / 1048576.0])


func _time(name: String, act: Callable) -> void:
	var t: int = Time.get_ticks_usec()
	act.call()
	print("PART %-34s %6.1f" % [name, (Time.get_ticks_usec() - t) / 1000.0])


func _run() -> void:
	if OS.get_environment("OPEN_KID") == "":  # the same openings in fresh games on this one machine, by turns
		for w: String in ["celtic_champion", "chief", "huscarl", "jaguar", "knight", "medjay", "monk", "shinobi"]:
			FramePlayer.pack(w)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
		for kid: String in ["whole", "single", "whole", "single"]:
			OS.set_environment("OPEN_KID", kid)
			var said: Array = []
			var code: int = OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "-s", "res://_film/film.gd"], said, true)
			print("KID %s ended %d" % [kid, code])
			for line: String in String(said[0]).split("\n"):
				if line.begins_with("OPEN") or line.begins_with("PART") or line.contains("SCRIPT ERROR"):
					print(kid, " ", line)
		quit()
		return
	if OS.get_environment("OPEN_KID") == "whole":
		Drawings.from = "user://none_%s_%s"
	Menu.web = true
	Menu.online = true
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	Drawings.in_memory = true
	Ahead.alone = true  # as in the browser
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game._want = 4
	for i in 400:
		await process_frame
	await _step("title > menu", func() -> void: game.title.start.emit())
	for turn in ["", " 2nd"]:
		game._want = 4
		await _step("menu > rules" + turn, func() -> void: game.menu.local.emit())
		await _step("rules > camp" + turn, func() -> void: game.ruler.done.emit())
		await _step("camp > stage" + turn, func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)))
		await _step("next tile" + turn, func() -> void: game.picker.move(1, 0))
		for i in 200:
			await process_frame
		var id: String = game.picker._ids[game.picker.cursor]
		await _step("stage > versus" + turn, func() -> void: game.picker.chosen.emit(id))
		for i in 150:
			await process_frame
		await _step("versus > fight" + turn, func() -> void: game._end_versus(), 200)
		game.cpu_args.assign([0, 1, 2, 3])
		await _step("fight" + turn, func() -> void: pass, 400)
		await _step("pause" + turn, func() -> void: game._open_pause(0))
		await _step("resume" + turn, func() -> void: game._close_menu())
		await _step("moves list" + turn, func() -> void: game._open_moves(Callable(), "knight", 0))
		await _step("fight > menu" + turn, func() -> void: game._open_menu())
	print("PART textures %.0f MB" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
	# the parts of stage > versus
	_time("Sim.new", func() -> void: Sim.new(4, 1, 3, game.tuning, game.moves, PackedStringArray(WHO), "temple", 0, MatchRules.new()))
	_time("set stage, other", func() -> void: game._set_stage("swamp"))
	_time("set stage, same", func() -> void: game._set_stage("swamp"))
	game._trickle = true
	_time("restart, art left for later", func() -> void: game._restart())
	game._trickle = false
	_time("show fighters", func() -> void: game._show_fighters())
	_time("four FramePlayers", func() -> void:
		for w in WHO:
			FramePlayer.new(w).free())
	_time("hud reset", func() -> void: game.hud.reset())
	_time("sound warm", func() -> void: game.effects.sound.warm())
	_time("open versus", func() -> void: game._open_versus())
	game._close_versus()
	_time("a pause panel made", func() -> void: PausePanel.new(0, [0]).free())
	_time("a select made", func() -> void: FighterSelect.new(PackedStringArray(WHO), func() -> Array[bool]: return [false, true, true, true] as Array[bool]).free())
	for size in [12, 16, 20, 24, 28, 34, 44, 60]:
		_time("letters of Cinzel at %d" % size, func() -> void:
			var f: FontFile = Tempest.CINZEL.duplicate()
			f.get_string_size("ABCDEFGHIJKLMNOPQRSTUVWXYZ", HORIZONTAL_ALIGNMENT_LEFT, -1, size)
			for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
				f.render_glyph(0, Vector2i(size, 0), f.get_glyph_index(size, c.unicode_at(0), 0)))
	quit()
