extends SceneTree
## Finishing blows: what each part costs a picture (with the measuring copy), and stills at the same ticks.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## map, fighters, the loser's %, gap, whether pieces come at the camera
const SCENES := [
	["montsaintmichel", ["knight", "huscarl"], 150, 34, false],
	["colosseum", ["huscarl", "knight"], 200, 38, false]]
const ALL := 34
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
	Replays.play = {"fighters": men, "names": ["P1", "P2", "P3"], "cpus": [false, false, false], "inputs": PackedInt32Array()}
	Replays.play_sim = sim
	Replays.at = 0
	return sim


func _run() -> void:
	seed(3)
	var probe: Variant = load("res://view/_probe.gd") if ResourceLoader.exists("res://view/_probe.gd") else null
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	Gore.mode = Gore.FULL
	Lighting.only = Lighting.FULL
	Finisher.on = true
	Finisher._loaded = true
	Finisher.force = true
	DrawSize.held = true
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for scene: Array in SCENES:
		var no: int = SCENES.find(scene)
		seed(3)
		Finisher.force_rush = scene[4]
		var men: Array = scene[1]
		var sim := _begin(scene[0], men)
		for i in men.size():
			var f: Fighter = sim.fighters[i]
			f.x = 240 * S + (2 * i - 1) * int(scene[3]) * S / 2 if i < 2 else 90 * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 if i != 1 else -1
			f.lives = 1
			f.invuln = 0
		sim.fighters[1].percent = int(scene[2]) * 1000
		game.camera.reset(sim)
		game.gore._dice.seed = 3  # the ordinary blood is thrown anew every run
		var rows: Array = []
		var from := -1
		for n in 260:
			if root.size != Vector2i(1920, 1080):
				root.size = Vector2i(1920, 1080)
			var press: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if n >= 40 and n < 43 else N
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / men.size() <= Replays.at:
				all.append(press)
				for i in men.size() - 1:
					all.append(N)
			Replays.play.inputs = all
			if probe != null:
				probe.t.clear()
			await process_frame
			var show: Dictionary = game.finisher._show
			for one: Finisher in game.finisher.others.values():
				if not one._show.is_empty():
					show = one._show
			if show.is_empty() or sim.frame < int(show.get("open", 0)):
				if from >= 0:
					break
				continue
			if from < 0:
				from = n
				print("SCENE %d %s opens at picture %d frame %d power %.2f rush %s" % [no, scene, n, sim.frame, show.power, Finisher.rushes(show.seed)])
			var at: int = n - from
			if probe != null:
				var row: Dictionary = probe.t.duplicate(true)
				row["render.setup"] = [int(RenderingServer.get_frame_setup_time_cpu() * 1000), 1]
				row["render.root"] = [int(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) * 1000), 1]
				row["calls"] = [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), 1]
				rows.append(row)
			if at in [3, 12, 30]:
				Replays.paused = true
				var all_of: Array = [["nothing hidden", null]]
				for one: Node in game.get_children() + game.finisher.get_children() + game.lighting.get_children() + game.stage.get_children():
					if one is CanvasItem and (one as CanvasItem).is_visible_in_tree():
						all_of.append(["%s/%s %s" % [one.get_parent().name, one.name, one.get_script().resource_path.get_file() if one.get_script() != null else one.get_class()], one])
				all_of.append(["nothing hidden", null])
				var none := 0.0
				for one: Array in all_of:
					if one[1] != null:
						RenderingServer.canvas_item_set_visible(one[1].get_canvas_item(), false)
					var sum := 0.0
					for k in 5:
						await process_frame
						if k > 1:
							sum += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) / 3.0
					if one[1] != null:
						RenderingServer.canvas_item_set_visible(one[1].get_canvas_item(), true)
					else:
						none = sum
					if one[1] == null or none - sum > 1.5:
						print("LAYER %d at %d: %.1f ms without %s (saves %.1f)" % [no, at, sum, one[0], none - sum])
				Replays.paused = false
			if at >= ALL:
				break
		for span: Array in [[0, 6], [6, 20], [20, 45], [45, 100], [0, 100]]:
			var sums := {}
			for k in range(span[0], mini(span[1], rows.size())):
				for key: String in rows[k]:
					var r: Array = sums.get_or_add(key, [0, 0, 0])
					r[0] += rows[k][key][0]
					r[1] = maxi(r[1], rows[k][key][0])
					r[2] += rows[k][key][1]
			var keys: Array = sums.keys()
			keys.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
			for key: String in keys.slice(0, 34):
				var many: float = span[1] - span[0]
				print("COST %d %03d-%03d %-28s mean %7.0f max %7d calls %.1f" % [no, span[0], span[1], key, sums[key][0] / many, sums[key][1], sums[key][2] / many])
	quit()
