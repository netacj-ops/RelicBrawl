extends SceneTree
## Plays the clips of clips.json. Pictures: every `every`-th one of a clip's window into out/<name>/ (or out/stills/, `stills=1`).
## With save=0 (the sound run) nothing is saved. Prints which movie frame each clip begins on.
var a := {"save": "1", "every": "1", "w": "1920", "h": "1080", "part": "0", "parts": "1"}
var game: Node
var size: Vector2i
func _init() -> void:
	_run()
func _run() -> void:
	for w in OS.get_cmdline_user_args():
		var kv := w.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	size = Vector2i(int(a.w), int(a.h))
	var clips: Array = JSON.parse_string(FileAccess.get_file_as_string("res://_film/clips.json"))
	seed(3)
	Music.path = ""  # the game's own volumes, not this PC's
	Finisher._loaded = true
	Gore._loaded = true
	Lighting._loaded = true
	Rumble._loaded = true
	Rumble.on = false
	root.gui_disable_input = true
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	DrawSize.held = true
	for i in 20:
		await process_frame
	for n in clips.size():
		if n % int(a.parts) != int(a.part):
			continue
		var c: Dictionary = clips[n]
		if c.has("skip"):
			continue
		if c.has("title"):
			await _title(c)
		elif c.has("select"):
			await _select(c)
		else:
			await _fight(c)
	quit()
func _keep(c: Dictionary, n: int) -> void:
	if n == 0:
		print("CLIP %s movie %d sim %d" % [c.name, Engine.get_frames_drawn(), game.sim.frame])
	var want: bool = a.save == "1" and n % int(a.every) == 0
	RenderingServer.render_loop_enabled = want or a.save == "0"
	if not want:
		return
	if root.size != size:
		root.borderless = true
		root.size = size
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_size() != size:
		img.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	var dir: String = "stills" if a.get("stills", "0") == "1" else String(c.name)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/" + dir))
	img.save_jpg("res://_film/out/%s/%s%04d.jpg" % [dir, String(c.name) + "_" if dir == "stills" else "", n], 0.95)
func _wait(n: int) -> void:
	RenderingServer.render_loop_enabled = a.save == "0"
	for i in n:
		await process_frame
func _title(c: Dictionary) -> void:
	game._open_title()
	RenderingServer.render_loop_enabled = true
	for i in 60:
		await process_frame
	await _wait(int(c.get("from", 0)))
	for n in int(c.len):
		await process_frame
		await _keep(c, n)
	game.title.start.emit()
	RenderingServer.render_loop_enabled = true
	for i in 90:
		await process_frame
	game._close_menu()
func _select(c: Dictionary) -> void:
	game.cpu_args.clear()
	game.picks = PackedStringArray(["knight", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion", "huscarl"])
	game._chosen = 2
	game.count = 2
	game._restart()
	game._pick_fighters(func() -> void: pass)
	var s: FighterSelect = game.chooser
	RenderingServer.render_loop_enabled = true
	for i in 150:
		await process_frame
	s.picked[1] = false
	for n in int(c.len):
		await process_frame
		for go: Array in c.select:  # [seat, fighter, from frame, frames]
			var p: int = go[0]
			var t: int = n - int(go[2])
			if t == 0:
				s.set_meta("at%d" % p, s._free[p])
			if t >= 0 and t <= int(go[3]):
				var k: float = smoothstep(0.0, 1.0, t / float(go[3]))
				s.hold(p, (s.get_meta("at%d" % p) as Vector2).lerp(s._slot(s._slot_of(s._ids.find(String(go[1])))).get_center(), k))
			if t == int(go[3]) + 6:
				s.drop(p)
		await _keep(c, n)
	RenderingServer.render_loop_enabled = true
	game._close_menu()
	for i in 60:
		await process_frame
func _fight(c: Dictionary) -> void:
	var who := PackedStringArray(c.who)
	game.cpu_args.assign(range(8))
	game.set_physics_process(false)
	game.count = who.size()
	for i in who.size():
		game.picks[i] = who[i]
	game.lives_arg = int(c.get("lives", 2))
	game._seed_given = true
	game.seed_value = int(c.seed)
	game._set_stage(String(c.map))
	game._restart()
	for w in who:
		while Finisher.warm_next(w):
			pass
	RenderingServer.render_loop_enabled = a.save == "0"
	for i in 400:
		await process_frame
		if i > 20 and game._warming.is_empty() and not game._still and not Transition.covering():
			break
	var sim: Sim = game.sim
	while sim.frame < int(c.from) - 60:
		for i in 100:
			if sim.frame < int(c.from) - 60:
				game._advance()
		await process_frame
	game.set_physics_process(true)
	while true:
		await process_frame
		if game.sim != sim:
			print("SPOILED %s: another match" % c.name)
			break
		if sim.frame >= int(c.to):
			break
		if sim.frame >= int(c.from):
			for e: Dictionary in sim.events:
				if e.type in ["hit", "throw", "ko"]:
					print("  %s %d %s %s kb %s" % [c.name, sim.frame - int(c.from), e.type, e.get("move", ""), e.get("kb", "")])
			await _keep(c, sim.frame - int(c.from))
		else:
			RenderingServer.render_loop_enabled = a.save == "0" or sim.frame >= int(c.from) - 12
	RenderingServer.render_loop_enabled = true
	for i in 10:
		await process_frame
