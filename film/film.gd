extends SceneTree
# Cost of 2 to 8 fighters: the sim alone, the CPU players, the picture, the picture memory. Prints lines "M ...".
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
var game: Node
func _init() -> void:
	_run()
func names(n: int, same: int) -> PackedStringArray:
	var out := PackedStringArray()
	for i in n:
		out.append(ALL[i % same])
	return out
func sims() -> void:
	var t := Tuning.from_file()
	var m := Moves.from_file()
	for n: int in [2, 4, 5, 6, 7, 8]:
		var sim := Sim.new(n, 7, 99, t, m, names(n, 8), "steppe")
		sim.start_left = 0
		var ins := PackedInt32Array()
		ins.resize(n)
		var step: Array[int] = []
		var bot := 0
		var save := 0
		var load_ := 0
		var check := 0
		for k in 2400:
			var a: int = Time.get_ticks_usec()
			for i in n:
				ins[i] = Bot.think(sim, i, Bot.Mode.FIGHT, 9)
			var b: int = Time.get_ticks_usec()
			var st := sim.save_state()
			var c: int = Time.get_ticks_usec()
			sim.load_state(st)
			var d: int = Time.get_ticks_usec()
			sim.step(ins)
			var e: int = Time.get_ticks_usec()
			if k % 60 == 0:
				sim.checksum()
				check += Time.get_ticks_usec() - e
			bot += b - a; save += c - b; load_ += d - c
			step.append(e - d)
		step.sort()
		var sum := 0
		for v in step: sum += v
		print("M sim n=%d step mean %.0f p50 %d p99 %d max %d us, all bots %.0f us, save %.0f load %.0f us, checksum %.0f us, state %d ints" % [n, sum / 2400.0, step[1200], step[2376], step[2399], bot / 2400.0, save / 2400.0, load_ / 2400.0, check / 40.0, sim.save_state().size()])
func mem() -> String:
	return "textures %.0f MB, video %.0f MB, static %.0f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6, OS.get_static_memory_usage() / 1e6]
func _run() -> void:
	sims()
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	print("M view start: ", mem())
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for c: Array in [[2, 8], [4, 8], [8, 4], [5, 8], [6, 8], [7, 8], [8, 8], [8, 1]]:
		var n: int = c[0]
		var who := names(n, c[1])
		for i in n: game.picks[i] = who[i]
		game._want = n
		game.cpu_args.assign(range(8))
		var t0: int = Time.get_ticks_msec()
		game._restart()
		var t1: int = Time.get_ticks_msec()
		game.sim.start_left = 0
		for k in 10: await process_frame
		var calls := 0
		var proc := 0.0
		var phys := 0.0
		var w0: int = Time.get_ticks_usec()
		for k in 150:
			await process_frame
			calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			proc += Performance.get_monitor(Performance.TIME_PROCESS)
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		print("M view n=%d different=%d read %d ms; %s; draw calls %d; process %.1f ms physics %.1f ms; whole frame %.1f ms" % [n, mini(n, c[1]), t1 - t0, mem(), calls / 150, proc / 0.15, phys / 0.15, (Time.get_ticks_usec() - w0) / 150000.0])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://_film/out/stills/n%d_%d.png" % [n, c[1]])
	quit()
