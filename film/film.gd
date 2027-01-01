extends SceneTree
## The light on all fighters and all maps.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const Z := InputFrame.SMASH
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion", "pirate", "legionary", "immortal", "han_vanguard", "ronin", "impi"]
const MAPS := ["castle", "causeway", "citadel", "cloudstep", "colosseum", "dusk", "fjord", "fleet", "grove", "harlech", "hohenwerfen", "hotgates", "malbork", "montsaintmichel", "oldstones", "pyramid", "quay", "steppe", "swamp", "temple"]
const AT := [-128, -62, 44, 112]  # px from the deck's middle; they face each other in pairs
const BOTH := true  # false: only the scenes filmed on the old light too
const J := InputFrame.JUMP
## who, from, to, buttons, stick x, right stick
const X := InputFrame.SPECIAL
## the first Knight charges his burning sword and strikes, the second walks left, right, left, right, the first Monk attacks
const KEYS := [[0, 20, 130, X, 0, 0], [0, 200, 203, A, 0, 0], [1, 30, 70, N, -70, 0], [1, 80, 120, N, 70, 0], [1, 130, 170, N, -70, 0], [1, 180, 230, N, 70, 0], [2, 150, 152, A, 0, 0]]
const OLD_KEYS := [[2, 20, 50, N, -70, 0], [2, 60, 100, N, 70, 0], [2, 100, 104, J, 70, 0], [0, 30, 32, A, 0, 0], [0, 110, 113, Z, 0, 4], [1, 120, 122, A, 0, 0], [3, 130, 133, Z, 0, 3]]
var scenes: Array = []  # name, stage, fighters, ticks, a picture of every tick (a clip) or only the last (a still)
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
	for n in 4:
		scenes.append(["roster_%d" % n, "colosseum", ALL.slice(n * 4, n * 4 + 4), 50, false])
	scenes.append(["four_castle", "castle", ["immortal", "ronin", "knight", "impi"], 50, false])
	scenes.append(["four_msm", "montsaintmichel", ["immortal", "ronin", "knight", "impi"], 50, false])
	for n in MAPS.size() if BOTH else 0:
		scenes.append(["map_" + MAPS[n], MAPS[n], [ALL[n * 2 % 14], ALL[(n * 2 + 1) % 14]], 40, false])
	if BOTH:
		scenes.append(["simple", "colosseum", ["knight", "huscarl", "shinobi", "medjay"], 50, false])
		scenes.append(["clip", "castle", ["knight", "knight", "monk", "monk"], 280, true])
	for sc: Array in scenes:
		var who: Array = sc[2]
		var many: int = who.size()
		game._set_stage(sc[1])
		game._seed_given = true
		game.seed_value = 3
		game.count = many
		for i in many:
			game.picks[i] = who[i]
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.SIMPLE if sc[0] == "simple" else Lighting.FULL
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in many:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = middle + int(AT[i] if many > 2 else [-50, 50][i]) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * (i % 2)
			f.invuln = 0
			f.percent = 0
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": who, "names": ["P1", "P2", "P3", "P4"].slice(0, many), "cpus": [false, false, false, false].slice(0, many), "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var took := 0
		for n in int(sc[3]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / many <= Replays.at:
				var t: int = all.size() / many
				for i in many:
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
