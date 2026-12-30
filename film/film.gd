extends SceneTree
## The parts that fly at the camera: three finishing blows at normal speed.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## map, fighters, the loser's %, gap, what is pressed
const SCENES := [
	["colosseum", ["knight", "huscarl"], 150, 34, "smash"],
	["montsaintmichel", ["celtic_champion", "chief"], 150, 38, "smash"],
	["pyramid", ["jaguar", "monk"], 150, 34, "up"]]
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
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	var sim := _begin("montsaintmichel", ["knight", "huscarl"])
	root.size = Vector2i(1920, 1080)
	for n in 7:
		var way: int = 1 if n % 2 == 0 else -1
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = (190 + n * 17 % 90 + (i * 34 - 17) * way) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.vx = 0
			f.vy = 0
			f.state = Fighter.State.IDLE
			f.facing = way * (1 - 2 * i)
			f.invuln = 0
		sim.fighters[1].percent = (20 + 6 * n) * 1000
		sim.fighters[0].percent = 100000
		for k in 85:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if way > 0 else InputFrame.C_LEFT) if k < 3 and n < 6 else InputFrame.pack(0, 127 * way, 0) if k > 60 or n == 6 else N)
				all.append(N)
			Replays.play.inputs = all
			await process_frame
			if (n == 5 and k == 58) or (n == 6 and k == 24):
				root.get_texture().get_image().save_png("res://_film/out/stills/%d.png" % n)
				print("STILL marks ", game.gore.marks.size(), " ", game.gore.marks.map(func(m: Dictionary) -> int: return m.cell))
	quit()
