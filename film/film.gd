extends SceneTree
## The Ronin (left) beside the Vanguard: walk, run and turn, run and jumps. The same presses for both.
const S := Fighter.SUB
const J := InputFrame.JUMP
## stage, ticks, his start left of the middle px, presses [from, to, buttons, x]
const SCENES := [
	["walk", 130, 150, [[8, 118, 0, 50]]],
	["run", 135, 170, [[8, 52, 0, 127], [52, 104, 0, -127]]],
	["jump", 120, 170, [[8, 80, 0, 127], [30, 40, J, 127], [56, 62, J, 127]]],
]
var game: Node

func _init() -> void:
	_run()

func _press(keys: Array, t: int) -> int:
	var press := InputFrame.NEUTRAL
	for p: Array in keys:
		if t >= p[0] and t < p[1]:
			press = InputFrame.pack(p[2], p[3], 0, 0)
	return press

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
	DirAccess.make_dir_recursive_absolute("res://_film/out/speed")
	DrawSize.held = true
	var shot := 0
	for sc: Array in SCENES:
		game._set_stage("montsaintmichel")
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = "ronin"
		game.picks[1] = "han_vanguard"
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.FULL
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + (-int(sc[2]) + i * 90) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1
			f.invuln = 0
			f.percent = 0
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": ["ronin", "han_vanguard"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		for n in int(sc[1]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				var mine: int = _press(sc[3], all.size() / 2)
				all.append(mine)
				all.append(mine)
			Replays.play.inputs = all
			DrawSize.low = false
			await process_frame
			for i in 2:
				var f: Fighter = sim.fighters[i]
				print("T ", sc[0], " ", n, " p", i, " ", Fighter.State.keys()[f.state], " ", f.state_frame, " drawn ", game.frames[i].shown, " x ", snappedf(f.x / float(S), 0.1), " y ", (f.y - sim.stage.floor_y) / S)
			if n == 0:
				continue
			var pic := root.get_texture().get_image()
			var mid: Vector2 = game.effects.get_global_transform_with_canvas() * (Vector2(sim.fighters[0].x + sim.fighters[1].x, 2 * sim.stage.floor_y) / 2.0 / S) * pic.get_width() / 960.0
			pic.get_region(Rect2i(clampi(int(mid.x) - 640, 0, 640), clampi(int(mid.y) - 560, 0, 360), 1280, 720)).save_jpg("res://_film/out/speed/%04d.jpg" % shot, 0.95)
			shot += 1
	quit()
