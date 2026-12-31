extends SceneTree
## The spirit animals.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const Z := InputFrame.SMASH
const J := InputFrame.JUMP
const H := InputFrame.SHIELD
const G := InputFrame.GRAB
## name, stage, gap to the foe, his height, ticks, his presses [from, to, buttons, x, y, right stick], the foe's, setup
const SCENES := [
	["a01_wolf", "montsaintmichel", 70, 0, 85, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 0],
	["b01_wolf", "colosseum", 70, 0, 85, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 0],
	["a02_boar", "montsaintmichel", 60, 0, 85, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 1],
	["b02_boar", "colosseum", 60, 0, 85, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 1],
	["a03_minotaur", "montsaintmichel", 48, 0, 130, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 3],
	["b03_minotaur", "colosseum", 48, 0, 130, [[8, 11, B, 127, 0, 0]], [], "jarl", "legionary", 3],
	["a04_eagle_up", "montsaintmichel", 20, 0, 80, [[8, 11, Z, 0, 0, 1]], [], "jarl", "legionary", 0],
	["b04_eagle_up", "colosseum", 20, 0, 80, [[8, 11, Z, 0, 0, 1]], [], "jarl", "legionary", 0],
	["a05_eagle_rise", "montsaintmichel", 30, 60, 85, [[8, 11, B, 0, -127, 0]], [], "jarl", "legionary", 0],
	["b05_eagle_rise", "colosseum", 30, 60, 85, [[8, 11, B, 0, -127, 0]], [], "jarl", "legionary", 0],
	["a06_wall", "montsaintmichel", 44, 0, 95, [[8, 11, Z, 0, 0, 4]], [], "jarl", "legionary", 0],
	["b06_wall", "colosseum", 44, 0, 95, [[8, 11, Z, 0, 0, 4]], [], "jarl", "legionary", 0],
	["a07_fall", "montsaintmichel", 24, 90, 90, [[8, 11, B, 0, 127, 0]], [], "jarl", "legionary", 0],
	["b07_fall", "colosseum", 24, 90, 90, [[8, 11, B, 0, 127, 0]], [], "jarl", "legionary", 0],
	["a08_horse", "montsaintmichel", 44, 0, 105, [[8, 40, Z, 0, 0, 4]], [], "jarl", "immortal", 0],
	["b08_horse", "colosseum", 44, 0, 105, [[8, 40, Z, 0, 0, 4]], [], "jarl", "immortal", 0],
	["a09_falcon_up", "montsaintmichel", 14, 0, 100, [[8, 14, Z, 0, 0, 1]], [], "jarl", "immortal", 0],
	["b09_falcon_up", "colosseum", 14, 0, 100, [[8, 14, Z, 0, 0, 1]], [], "jarl", "immortal", 0],
	["a10_hounds", "montsaintmichel", 40, 0, 95, [[8, 14, Z, 0, 0, 2]], [], "jarl", "immortal", 0],
	["b10_hounds", "colosseum", 40, 0, 95, [[8, 14, Z, 0, 0, 2]], [], "jarl", "immortal", 0],
	["a11_lion", "montsaintmichel", 60, 0, 130, [[8, 70, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["b11_lion", "colosseum", 60, 0, 130, [[8, 70, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["a12_saluki", "montsaintmichel", 90, 0, 80, [[8, 11, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["b12_saluki", "colosseum", 90, 0, 80, [[8, 11, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["a13_falcon", "montsaintmichel", 66, 0, 90, [[8, 32, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["b13_falcon", "colosseum", 66, 0, 90, [[8, 32, B, 127, 0, 0]], [], "jarl", "immortal", 0],
	["a14_caracal", "montsaintmichel", 16, 40, 75, [[8, 11, A, 0, -127, 0]], [], "jarl_air", "immortal", 0],
	["b14_caracal", "colosseum", 16, 40, 75, [[8, 11, A, 0, -127, 0]], [], "jarl_air", "immortal", 0],
	["a15_leopard", "montsaintmichel", 20, 0, 95, [[8, 11, Z, 0, 0, 1]], [], "jarl", "impi", 0],
	["b15_leopard", "colosseum", 20, 0, 95, [[8, 11, Z, 0, 0, 1]], [], "jarl", "impi", 0],
	["a16_elephant", "montsaintmichel", 30, 0, 90, [[8, 11, Z, 0, 0, 2]], [], "jarl", "impi", 0],
	["b16_elephant", "colosseum", 30, 0, 90, [[8, 11, Z, 0, 0, 2]], [], "jarl", "impi", 0],
	["a17_buffalo", "montsaintmichel", 50, 0, 105, [[8, 11, Z, 0, 0, 4]], [], "jarl", "impi", 0],
	["b17_buffalo", "colosseum", 50, 0, 105, [[8, 11, Z, 0, 0, 4]], [], "jarl", "impi", 0],
	["a18_toss", "montsaintmichel", 20, 0, 80, [[8, 11, B, 0, -127, 0]], [], "jarl", "impi", 0],
	["b18_toss", "colosseum", 20, 0, 80, [[8, 11, B, 0, -127, 0]], [], "jarl", "impi", 0],
	["a19_ram", "montsaintmichel", 150, 0, 105, [[8, 11, B, 127, 0, 0], [46, 49, A, 0, 0, 0]], [], "jarl", "impi", 0],
	["b19_ram", "colosseum", 150, 0, 105, [[8, 11, B, 127, 0, 0], [46, 49, A, 0, 0, 0]], [], "jarl", "impi", 0],
	["a20_herd", "montsaintmichel", 150, 0, 115, [[8, 11, B, 127, 0, 0], [40, 43, H, 0, 0, 0]], [], "jarl", "impi", 0],
	["b20_herd", "colosseum", 150, 0, 115, [[8, 11, B, 127, 0, 0], [40, 43, H, 0, 0, 0]], [], "jarl", "impi", 0],
	["a21_ghosts", "montsaintmichel", 120, 0, 150, [[8, 11, B, 0, 127, 0]], [], "jarl_ghosts", "impi", 0],
	["b21_ghosts", "colosseum", 120, 0, 150, [[8, 11, B, 0, 127, 0]], [], "jarl_ghosts", "impi", 0],
]
var game: Node

func _init() -> void:
	_run()

func _press(keys: Array, t: int) -> int:
	var press := N
	for p: Array in keys:
		if t >= p[0] and t < p[1]:
			press = InputFrame.pack(p[2], p[3], p[4], p[5])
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
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	for id: String in game.effects.moving.spirits:
		if game.effects.moving.spirits[id].has("gait"):
			var before := Time.get_ticks_usec()
			Beast.grains(game.effects.moving.spirits[id], true)
			print("BUILD ", id, " ", (Time.get_ticks_usec() - before) / 1000.0, " ms")
	for sc: Array in SCENES:
		game._set_stage(sc[1])
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = sc[8]
		game.picks[1] = "huscarl" if sc[7].begins_with("jarl") or sc[7].begins_with("ledge") else "knight"
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.SIMPLE if sc[7].ends_with("simple") else Lighting.FULL
		Finisher.force = sc[7].ends_with("fin")
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = sc[3] if i == 0 else 0
			f.x = middle + (-int(sc[2]) / 2 + i * int(sc[2])) * S
			f.x = clampi(f.x, sim.stage.floor_left + 15 * S, sim.stage.floor_right - 15 * S)
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 - 2 * i
			f.invuln = 0
			f.percent = 0
		var me: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		if sc[7].begins_with("jarlhurt"):
			g.percent = 90000
		match sc[7]:
			"teeter":
				me.x = sim.stage.floor_right - 14 * S
				g.x = middle
			"ledge", "ledge42":
				me.ground = -1
				me.x = sim.stage.ledge_x(1)
				me.y = sim.stage.floor_y + 30 * S
				me.facing = -1
				me.ledge = 1
				me._enter(Fighter.State.LEDGE_HANG)
				g.x = sim.stage.floor_right - (42 if sc[7] == "ledge42" else 120) * S
				g.facing = 1
			"getup":
				me._start_attack(Moves.id_of("getup_attack"), 1)
			"lying":
				me._enter(Fighter.State.KNOCKDOWN)
				me.stun = 220
			"jarl_low":  # he jumps under one already up
				g.y = me.y - 62 * S
				g.ground = -1
				g.state = Fighter.State.AIR
				me.y -= 12 * S
				me.ground = -1
				me.state = Fighter.State.AIR
			"jarl_air":
				g.y = me.y
				g.ground = -1
				g.state = Fighter.State.AIR
			"jarl_ghosts":  # one on each side of the foe, both called
				for k in 2:
					Horns._keep(me, k, PackedInt32Array([g.x + (2 * k - 1) * 80 * S, sim.stage.floor_y, 400, 0, 0, 1 - 2 * k, 0, 0]))
			"edge":
				me.x = sim.stage.floor_right - 12 * S
				g.x = middle
			"fin", "jarl_fin":
				me.lives = 1
				g.lives = 1
				me.percent = 160000
			"hurt40":
				me.percent = 40000
			"hurt70":
				me.percent = 70000
			"ko":
				me.percent = 220000
			"dizzy":
				me.shield_hp = 3000
		if sc[8] == "legionary":
			me.charges = Fighter.CHARGES - int(sc[9])
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": [sc[8], game.picks[1]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var spot := Vector2(me.x, sim.stage.floor_y) / S
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				var t: int = all.size() / 2
				all.append(_press(sc[5], t))
				all.append(InputFrame.pack([A, J][t % 2], 127 * (1 - 2 * (t % 2)), 0, 0) if sc[7] == "mash" and t > 45 and g.state == Fighter.State.HELD else _press(sc[6], t))
			Replays.play.inputs = all
			DrawSize.low = false
			await process_frame
			var fp: FramePlayer = game.frames[0]
			var move: String = me._moves.names[me.move] if me.move >= 0 and me.move < me._moves.names.size() and me.state in [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL] else ""
			print("T ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " ", me.state_frame, " drawn ", fp.shown, " x ", snappedf(me.x / float(S), 0.1), " y ", (me.y - sim.stage.floor_y) / S, " foe ", Fighter.State.keys()[g.state], " ", g.percent / 1000)
			if n == 0:
				continue
			spot = spot.lerp(Vector2(clampi((me.x + g.x) / 2, me.x - 30 * S, me.x + 30 * S), me.y + 20 * S if me.y > sim.stage.floor_y else mini(me.y + 20 * S, sim.stage.floor_y)) / S, 0.15)
			var pic := root.get_texture().get_image()
			var mid: Vector2 = game.effects.get_global_transform_with_canvas() * spot * pic.get_width() / 960.0
			if true:  # the game's own camera
				pic.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
				pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			elif pic.get_width() == 1920:
				var box := Rect2i(clampi(int(mid.x) - 480, 0, 960), clampi(int(mid.y) - 440, 0, 540), 960, 540)
				pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
	quit()
