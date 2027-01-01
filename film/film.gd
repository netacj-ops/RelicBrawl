extends SceneTree
## Finishing blows: what each part costs a picture (with the measuring copy), and stills at the same ticks.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## map, fighters, the loser's %, gap, whether pieces come at the camera
const ALL := 160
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
	Finisher.drawn()["chance"] = {}
	DrawSize.held = true
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	for what: String in ["today", "new"]:
		FightCamera.old = what == "today"
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + what)
		seed(3)
		var sim := _begin("montsaintmichel", ["knight", "huscarl"])
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = (223 if i == 0 else 257) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 if i == 0 else -1
			f.lives = 1
			f.invuln = 0
		sim.fighters[1].percent = 150000
		game.camera.reset(sim)
		game.gore._dice.seed = 3
		var hit := -1
		var no := 0
		for n in 420:
			var press: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if n >= 40 and n < 43 else N
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(press)
				all.append(N)
			Replays.play.inputs = all
			await process_frame
			if hit < 0 and sim.finish_left > 0:
				hit = n
			if n >= 46:
				root.get_texture().get_image().save_png("res://_film/out/%s/%04d.png" % [what, no])
				print("VIEW %s %d f%d hitlag %d left %d wide %.1f" % [what, no, sim.frame, sim.fighters[1].hitlag, sim.finish_left, game.camera.view.size.x])
				no += 1
			if hit >= 0 and n > hit + 100:
				break
	quit()
