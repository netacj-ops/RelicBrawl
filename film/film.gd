extends SceneTree
## The gorier burst: the Knight, then the Jarl; the times of all that sounds are printed.
const S := Fighter.SUB
var game: Node
var shown := 0

func _init() -> void:
	_run()

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DirAccess.make_dir_recursive_absolute("res://_film/out/full")
	DrawSize.held = true
	DrawSize.low = false
	Finisher.force = true
	Finisher.drawn().chance.rush = 0
	Finisher.drawn().chance.decisive = 0
	for scene: Array in [["montsaintmichel", "huscarl", "knight", 1, 0], ["colosseum", "huscarl", "knight", 0, 1]]:
		game._set_stage(scene[0])
		game._seed_given = true
		game.seed_value = 5
		game.count = 2
		for i in 2:
			game.picks[i] = scene[1 + i]
		game._restart()
		Gore.mode = Gore.LIGHT if scene[3] else Gore.FULL
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + (-20 + i * 34) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.facing = 1 - 2 * i
			f.lives = 1
		sim.fighters[1].percent = 230 * 1000
		if scene[4]:
			var f: Fighter = sim.fighters[0]
			f.x = sim.fighters[1].x - 2 * S
			f.y -= 70 * S
			f.ground = -1
			f.state = Fighter.State.FALL
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		var all := PackedInt32Array()
		for t in 900:
			all.append(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN if scene[4] else InputFrame.C_RIGHT) if t >= (2 if scene[4] else 40) and t < (5 if scene[4] else 43) else InputFrame.NEUTRAL)
			all.append(InputFrame.NEUTRAL)
		Replays.play = {"fighters": [scene[1], scene[2]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": all}
		Replays.play_sim = sim
		Replays.at = 0
		print("FILM scene ", scene, " from ", shown)
		var told := false
		var blow := false
		var was := {}
		for k in 420:
			await process_frame
			shown += 1
			var show: Dictionary = game.finisher._show
			if not blow and not show.is_empty() and sim.frame >= int(show.open):
				blow = true
				print("FILM blow at ", shown, " frozen from ", shown - (sim.frame - int(show.f)))
			var all_of: Array = show.get("chunks", []) + show.get("bits", [])
			for id in all_of.size():
				var one: Dictionary = all_of[id]
				if one.hit > was.get(id, 0) and was.get(id, 0) == 0:
					print("FILM land ", shown, " x ", snappedf((one.at.x - game.camera.view.get_center().x) / game.camera.view.size.x * 2.0, 0.01), " ", "weapon" if one.stick != INF else "arm" if not one.has("cell") else "bone" if one.bone else "flesh", " ", "big" if one.big else "small")
				was[id] = one.hit
			if not told and not game.finisher._show.is_empty() and not game.finisher._show.chunks.is_empty():
				told = true
				print("FILM burst at ", shown, " pieces ", game.finisher._show.chunks.size(), " at the camera ", game.finisher._rush.things.size())
			if game.results != null:
				break
			var shot := root.get_texture().get_image()
			shot.save_jpg("res://_film/out/full/%05d.jpg" % shown, 0.95)
			if shown % 6 == 0 or told and game.finisher._show.get("flown", 99) < 24 or blow and not told:
				shot.shrink_x2()
				shot.save_png("res://_film/out/stills/s_%05d.png" % shown)
		print("FILM winner ", sim.winner(), " at ", shown)
	quit()
