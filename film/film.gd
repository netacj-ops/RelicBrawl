extends SceneTree
## Stills of attacks as the game draws them, each once plain and once with the game's own hit and hurt areas (as the training shows them).
## [fighter, move, he has the coup, in the air, first frame, last frame]
const S := Fighter.SUB
const SHOTS := [["chief", "fsmash", 1, false, 26, 33], ["chief", "usmash", 1, false, 24, 30], ["chief", "dsmash", 1, false, 24, 30],
	["chief", "uair", 0, true, 7, 18], ["monk", "nair", 0, true, 5, 19]]

func _init() -> void:
	_run()

func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for shot: Array in SHOTS:
		for overlay: bool in [false, true]:
			game._seed_given = true
			game.seed_value = 3
			game.count = 2
			game.picks[0] = shot[0]
			game.picks[1] = "knight"
			game._set_stage("fjord")
			game._restart()
			Training.boxes = overlay
			var sim: Sim = game.sim
			sim.start_left = 0
			for i in 2:
				sim.fighters[i].spawn(0, 0)
				sim.fighters[i].state = Fighter.State.IDLE
				sim.fighters[i].x = (200 + 120 * i) * S
				sim.fighters[i].y = sim.stage.floor_y - (50 * S if shot[3] and i == 0 else 0)
				sim.fighters[i].ground = -1 if shot[3] and i == 0 else 0
				sim.fighters[i].facing = 1 - 2 * i
			var f: Fighter = sim.fighters[0]
			if shot[3]:
				f.state = Fighter.State.AIR
			f.coup = 600 * shot[2]
			f._start_attack(f._moves.names.find(shot[1]), 0)
			game.camera.reset(sim)
			game.hud.muted = true
			game._ticks = 99999
			Replays.play = {"fighters": [shot[0], "knight"], "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
			Replays.play_sim = sim
			Replays.at = 0
			var said := -1
			for t in 60:
				for k in 4:
					Replays.play.inputs.append(InputFrame.NEUTRAL)
				await process_frame
				if not f.attacking() or f.state_frame == said:
					continue
				said = f.state_frame
				if said < shot[4] or said > shot[5]:
					continue
				print(shot[1], " ", said, " at ", f.x / float(S), ",", f.y / float(S), " ghost ", f.ghost, " boxes ", sim.hitboxes(0))
				var on: Vector2 = game.frames[0].get_global_transform_with_canvas().origin
				var all: Image = root.get_texture().get_image()
				var part := Rect2i(int(on.x) - 130, int(on.y) - 190, 260, 230).intersection(Rect2i(Vector2i.ZERO, all.get_size()))
				all.get_region(part).save_png("res://_film/out/stills/%s_%s_%02d_%s.png" % [shot[0], shot[1], said, "areas" if overlay else "game"])
	quit()
