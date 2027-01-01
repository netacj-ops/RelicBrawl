extends SceneTree
## The lighting sample: three maps, today beside two strengths (Lighting.more), four fighters; then a short fight at each strength.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const Z := InputFrame.SMASH
const WHO := ["immortal", "ronin", "knight", "impi"]
const AT := [-128, -62, 44, 112]  # px from the deck's middle; they face each other in pairs
## name, stage, strength, ticks, a picture of every tick (a clip) or only the last (a still)
const SCENES := [
	["castle_0", "castle", 0.0, 50, false], ["castle_1", "castle", 1.0, 50, false], ["castle_2", "castle", 2.0, 50, false],
	["colosseum_0", "colosseum", 0.0, 50, false], ["colosseum_1", "colosseum", 1.0, 50, false], ["colosseum_2", "colosseum", 2.0, 50, false],
	["msm_0", "montsaintmichel", 0.0, 50, false], ["msm_1", "montsaintmichel", 1.0, 50, false], ["msm_2", "montsaintmichel", 2.0, 50, false],
	["clip_1", "castle", 1.0, 230, true], ["clip_2", "castle", 2.0, 230, true],
]
## who, from, to, buttons, stick x, right stick
const KEYS := [[0, 30, 32, A, 0, 0], [0, 60, 62, A, 70, 0], [0, 110, 113, Z, 0, 4], [2, 50, 53, Z, 0, 4], [2, 130, 132, A, 0, 0], [3, 170, 172, A, 0, 0], [1, 180, 183, Z, 0, 3]]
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
	DrawSize.held = true
	for sc: Array in SCENES:
		Lighting.more = sc[2]
		game._set_stage(sc[1])
		game._seed_given = true
		game.seed_value = 3
		game.count = 4
		for i in 4:
			game.picks[i] = WHO[i]
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.FULL
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 4:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + int(AT[i]) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * (i % 2)
			f.invuln = 0
			f.percent = 0
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": WHO, "names": ["P1", "P2", "P3", "P4"], "cpus": [false, false, false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var took := 0
		for n in int(sc[3]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 4 <= Replays.at:
				var t: int = all.size() / 4
				for i in 4:
					var press := N
					for k: Array in KEYS if sc[4] else []:
						if k[0] == i and t >= k[1] and t < k[2]:
							press = InputFrame.pack(k[3], k[4], 0, k[5])
					all.append(press)
			Replays.play.inputs = all
			DrawSize.low = false
			var t0 := Time.get_ticks_usec()
			await process_frame
			took += Time.get_ticks_usec() - t0
			if n == 0 or not (sc[4] or n == int(sc[3]) - 1):
				continue
			var pic := root.get_texture().get_image()
			pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			if not sc[4]:
				pic.save_png("res://_film/out/stills/%s.png" % sc[0])
		print("FRAME ", sc[0], " ", took / int(sc[3]), " usec a frame")
	quit()
