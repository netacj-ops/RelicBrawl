extends SceneTree
## The parts that fly at the camera: three finishing blows at normal speed.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## map, fighters, the loser's %, gap, what is pressed
const SCENES := [
	["castle", ["monk", "shinobi"], 0, 150, ""],
	["causeway", ["monk", "shinobi"], 0, 150, ""],
	["colosseum", ["monk", "shinobi"], 0, 150, ""],
	["cloudstep", ["monk", "shinobi"], 0, 150, ""]]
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
	Replays.play = {"fighters": men, "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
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
	Gore.mode = Gore.FULL
	Finisher.on = true
	Finisher._loaded = true
	Finisher.force = true
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	var shown := 0
	for scene: Array in SCENES:
		var sim := _begin(scene[0], scene[1])
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = 240 * S + (2 * i - 1) * int(scene[3]) * S / 2
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
			f.lives = 1
			f.invuln = 0
		sim.fighters[1].percent = int(scene[2]) * 1000
		game.camera.reset(sim)
		print("SCENE %s frame %d" % [scene, shown])
		var was := -1
		var dir := "res://_film/out/frames_%d" % SCENES.find(scene)
		DirAccess.make_dir_recursive_absolute(dir)
		for n in 80:
			if "draw_size" in game:
				game.draw_size._slow = 9.0
			if root.size != Vector2i(1920, 1080):
				root.size = Vector2i(1920, 1080)
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(N)
				all.append(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if n >= 40 and n < 43 else N)
			Replays.play.inputs = all
			await process_frame
			if game.frames[1].chain != null and not game.frames[1].chain._row.is_empty() and n % 3 == 0:
				DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [scene[0], n])
		DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
		root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % scene[0])
		for i in 2:
			print("LIGHT %s %s %s" % [scene[0], scene[1][i], (game.frames[i].body.material as ShaderMaterial).get_shader_parameter("ambient")])
	quit()
