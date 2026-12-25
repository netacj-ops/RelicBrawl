extends SceneTree
## The Highlander stands: four seconds and more on a dark and on a bright map, from near.
const S := Fighter.SUB
var game: Node

func _init() -> void:
	_run()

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
	for stage: String in ["colosseum", "montsaintmichel"]:
		game._set_stage(stage)
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = "celtic_champion"
		game.picks[1] = "jaguar"
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + (-35 + i * 70) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": ["celtic_champion", "jaguar"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		for n in 480:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(InputFrame.NEUTRAL)
				all.append(InputFrame.NEUTRAL)
			Replays.play.inputs = all
			await process_frame
			if n % 40 == 20:
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%03d.png" % [stage, n])
	quit()
