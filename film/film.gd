extends SceneTree
## Stills: blood on every map, all fighters stained; then what it costs at eight.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const MEN := ["celtic_champion", "chief", "shinobi", "medjay", "jaguar", "knight", "monk", "huscarl"]
const MAPS := ["castle", "fjord", "hohenwerfen", "causeway", "harlech", "fleet", "citadel", "cloudstep", "colosseum", "grove", "hotgates", "malbork", "montsaintmichel", "oldstones", "pyramid", "steppe", "swamp", "temple", "quay"]
var game: Node


func _init() -> void:
	_run()


func _begin(map: String, men: Array) -> Sim:
	game._set_stage(map)
	game._seed_given = true
	game.seed_value = 3
	game.count = men.size()
	for i in men.size():
		game.picks[i] = men[i]
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game.hud.muted = true
	game._ticks = 99999
	var none := PackedInt32Array()
	none.resize(men.size() * 4000)
	none.fill(N)
	var names := []
	var cpus := []
	for i in men.size():
		names.append("P%d" % (i + 1))
		cpus.append(false)
		sim.fighters[i].percent = 112000
	Replays.play = {"fighters": men, "names": names, "cpus": cpus, "inputs": none}
	Replays.play_sim = sim
	Replays.at = 0
	return sim


func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	Gore.mode = Gore.FULL
	for n: int in [5, 1, 2, 4]:
		var sim := _begin(MAPS[n], [MEN[n % 5], MEN[(n + 1) % 5]])
		var st: Stage = sim.stage
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = 240 * S + (2 * i - 1) * 45 * S
			f.y = st.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
			f.invuln = 0
		for k in 80:
			await process_frame
			game.gore._red.fill(0.8)
			if k == 2:
				for g in st.platforms.size() + 1:
					for j in 14 if g == 0 else 5:
						var l: float = maxf(st.surface_end(g, -1) / float(S), 40.0)
						var r: float = minf(st.surface_end(g, 1) / float(S), 440.0)
						game.gore._drop(Vector2(lerpf(l, r, (j + 0.5) / (14.0 if g == 0 else 5.0)), st.surface_y(g) / float(S) - 10.0), Vector2.ZERO)
						if j % 4 == 1:
							game.gore._drops[-1].big = true
				game.gore._lay({sheet = "gore_puddles", cell = 7, on = 0, x = 150.0 - st.floor_left / float(S), off = 2.0, flip = 1.0, fine = false})
				for x: float in [st.floor_right / float(S) + 14.0, st.floor_right / float(S) + 30.0, st.floor_left / float(S) - 16.0, st.floor_right / float(S) + 22.0]:
					game.gore._drop(Vector2(x, 215.0), Vector2.ZERO)
			if k == 79:
				root.get_texture().get_image().save_png("res://_film/out/stills/%02d_%s.png" % [n, MAPS[n]])
				print("CLOUDS ", game.gore.marks.filter(func(m: Dictionary) -> bool: return m.on == -1).size())
				print("STILL %s marks %d at %d %d" % [MAPS[n], game.gore.marks.size(), sim.fighters[0].x / S, sim.fighters[1].x / S])
	# the cost
	var sim := _begin("colosseum", MEN)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for turn in 16:
		Gore.mode = Gore.FULL if turn % 2 == 0 else Gore.OFF
		var cpu := []
		var gpu := []
		for k in 90:
			await process_frame
			if turn % 2 == 0:
				game.gore._red.fill(0.8)
				while game.gore.marks.size() < 60:
					game.gore._lay({sheet = "gore_puddles", cell = 3, on = 0, x = 5.0 * game.gore.marks.size(), off = 2.0, flip = 1.0, fine = false})
				for j in 20 if k % 15 == 0 else 0:
					game.gore._drop(Vector2(240, 120), Vector2(randf_range(-3, 3), -2))
			if k >= 30:
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		cpu.sort()
		gpu.sort()
		var at := Time.get_ticks_usec()
		for k in 200:
			game.gore.bleed([] as Array[Dictionary], sim, game.frames, func(_i: int) -> bool: return false)
		print("COST blood %s: draw cpu %.2f ms, gpu (software) %.2f ms, a step %.3f ms" % ["full" if turn % 2 == 0 else "off", cpu[30], gpu[30], (Time.get_ticks_usec() - at) / 200000.0])
	quit()
