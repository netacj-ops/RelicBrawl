extends SceneTree
## What each opening costs, first and second time: the call, then the longest script and drawing part of the frames after it.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var from := 0
var drew := 0
var rows: Array = []
var log_on := false
var last := {}


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		rows.append([(drew - from) / 1000.0, (Time.get_ticks_usec() - drew) / 1000.0])
		if log_on:
			var now := {tex = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1), nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), warming = game._warming.size(), versus = game.versus != null, world = game.visible, picker = game.picker != null, busy = game.draw_size.busy, size = root.size}
			if rows[-1][1] > 45.0:
				print("SLOW @%d draw %.1f script %.1f before %s now %s" % [rows.size() - 1, rows[-1][1], rows[-1][0], last, now])
			last = now)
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
		for kid: String in ["whole", "single", "notouch", "single"]:
			OS.set_environment("OPEN_KID", kid)
			var said: Array = []
			var code: int = OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "-s", "res://_film/film.gd"], said, true)
			print("KID %s ended %d" % [kid, code])
			for line: String in String(said[0]).split("\n"):
				if line.begins_with("OPEN") or line.begins_with("SLOW") or line.contains("SCRIPT ERROR"):
					print(kid, " ", line)
		quit()
		return
	if OS.get_environment("OPEN_KID") == "notouch":
		Transition.touching = false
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
	for turn in [""]:
		game._want = 4
		await _step("menu > rules" + turn, func() -> void: game.menu.local.emit())
		await _step("rules > camp" + turn, func() -> void: game.ruler.done.emit())
		await _step("camp > stage" + turn, func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)))
		await _step("next tile" + turn, func() -> void: game.picker.move(1, 0))
		for i in 200:
			await process_frame
		var id: String = game.picker._ids[game.picker.cursor]
		log_on = true
		await _step("stage > versus" + turn, func() -> void: game.picker.chosen.emit(id))
		log_on = false
		for i in 150:
			await process_frame
	quit()
