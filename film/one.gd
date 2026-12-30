extends SceneTree
## Still scenes, Full, 1920 x 1080: what a picture costs to draw.
var view: RID


func _init() -> void:
	_run()


func _cost(game: Node) -> Array:
	var draw := 0.0
	var side := 0.0
	var scripts := 0.0
	var cpu := 0.0
	var seen := {}
	for l: Node in game.stage.get_children():
		if "now" in l and l.now != null:
			RenderingServer.viewport_set_measure_render_time(l.now.get_viewport_rid(), true)
			seen[l] = l._picture
	for i in 68:
		await process_frame
		await RenderingServer.frame_post_draw
		if i < 8:
			for l: Node in seen:
				seen[l] = l._picture
			continue
		draw += RenderingServer.viewport_get_measured_render_time_gpu(view) / 60.0
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) / 60.0
		scripts += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
		for l: Node in seen:
			if seen[l] != l._picture:
				seen[l] = l._picture
				side += RenderingServer.viewport_get_measured_render_time_gpu(l.now.get_viewport_rid()) / 60.0
	return [draw, side, cpu, scripts]


func _open() -> Node:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 60:
		await process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 60:
			await process_frame
		game._close_menu()
	view = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	return game


func _fight(game: Node, id: String, men: int) -> void:
	game.picks = PackedStringArray(["knight", "medjay", "monk", "huscarl"].slice(0, men))
	game._want = men
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	var none: Array[int] = []
	game.cpu_args.assign(none)
	game.sim.start_left = 0
	while game.sim.frame < 40:
		await process_frame


func _run() -> void:
	var game: Node = await _open()
	await _fight(game, "montsaintmichel", 2)
	game.set_physics_process(false)
	game.set_process(false)
	for n: Node in [game.hud, game.effects]:
		n.set_process(false)
		n.set_physics_process(false)
	var out := PackedStringArray()
	var drawn: FramePlayer = game.frames[0]
	SwordFire.warm()
	drawn.fire = SwordFire.new(drawn)
	drawn.fire._dice.seed = 11
	var where: String = ProjectSettings.globalize_path("res://").trim_suffix("/").get_file()
	var spent := 0
	for part: Array in [[InputFrame.pack(InputFrame.SPECIAL, 127, 0), "side"], [InputFrame.pack(InputFrame.SPECIAL, 0, 0), "neutral"]]:
		var middle: int = (game.sim.stage.floor_left + game.sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = game.sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + i * 40 * Fighter.SUB
			f.y = game.sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
		for t in 260:
			var press: int = part[0] if (t % 14 < 4 if part[1] == "side" else t < 100) else InputFrame.NEUTRAL
			game.sim.step(PackedInt32Array([press, InputFrame.NEUTRAL]))
			var from: int = Time.get_ticks_usec()
			for i in 2:
				game._place(i)
			SwordFire.light(game.frames, game.sim)
			spent += Time.get_ticks_usec() - from
			await RenderingServer.frame_post_draw
			var got: Image = root.get_texture().get_image()
			out.append(got.get_data().get_string_from_ascii().md5_text() if false else _sum(got))
			if t in [22, 60, 110]:
				got.save_png("/tmp/still_%s_%s%d.png" % [where, part[1], t])
	FileAccess.open("/tmp/sums_%s" % where, FileAccess.WRITE).store_string("\n".join(out))
	print("ONE placing took %d us a step, states seen %d" % [spent / 520, out.size()])
	quit()


func _sum(got: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(got.get_data())
	return h.finish().hex_encode()
