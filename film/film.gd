extends SceneTree
## All moves of the Immortal.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const Z := InputFrame.SMASH
const J := InputFrame.JUMP
const H := InputFrame.SHIELD
const G := InputFrame.GRAB
## name, stage, gap to the foe, his height, ticks, his presses [from, to, buttons, x, y, right stick], the foe's, setup, him, foe
const M := "montsaintmichel"
const K := "castle"
const V := "immortal"
const SCENES := [
	["a00_size", M, 60, 0, 14, [], [], "row", V, "ronin"],
	["b01_idle_walk", M, 150, 0, 90, [[20, 80, 0, 50, 0, 0]], [], "", V, "huscarl"],
	["b02_run_stop", M, 190, 0, 90, [[4, 50, 0, 127, 0, 0], [54, 75, 0, -127, 0, 0]], [], "left", V, "huscarl"],
	["b03_double_jump", M, 70, 0, 100, [[6, 12, J, 0, 0, 0], [30, 36, J, 0, 0, 0]], [], "", V, "huscarl"],
	["b04_guard_dodges", M, 80, 0, 190, [[4, 34, H, 0, 0, 0], [50, 52, H, 0, 0, 0], [52, 54, H, 0, 127, 0], [95, 97, H, 0, 0, 0], [97, 99, H, 127, 0, 0], [140, 142, H, 0, 0, 0], [142, 144, H, -127, 0, 0]], [], "", V, "huscarl"],
	["c01_jabs", M, 30, 0, 80, [[6, 8, A, 0, 0, 0], [12, 14, A, 0, 0, 0], [18, 20, A, 0, 0, 0], [24, 26, A, 0, 0, 0], [30, 32, A, 0, 0, 0], [36, 38, A, 0, 0, 0]], [], "", V, "huscarl"],
	["c02_ftilt", M, 44, 0, 65, [[6, 9, A, 80, 0, 0]], [], "", V, "huscarl"],
	["c03_utilt", M, 26, 0, 60, [[6, 9, A, 0, -80, 0]], [], "", V, "huscarl"],
	["c04_dtilt", M, 34, 0, 55, [[2, 9, 0, 0, 80, 0], [9, 12, A, 0, 80, 0]], [], "", V, "huscarl"],
	["c05_dash_attack", M, 150, 0, 90, [[4, 24, 0, 127, 0, 0], [24, 27, A, 127, 0, 0]], [], "left", V, "huscarl"],
	["d01_fsmash", M, 46, 0, 95, [[6, 8, Z, 0, 0, 4]], [], "", V, "huscarl"],
	["d02_usmash", M, 18, 0, 95, [[6, 8, Z, 0, 0, 1]], [], "", V, "huscarl"],
	["d03_dsmash", M, 30, 0, 95, [[6, 8, Z, 0, 0, 2]], [], "", V, "huscarl"],
	["d04_fsmash_held", M, 46, 0, 140, [[6, 60, Z, 0, 0, 4]], [], "", V, "huscarl"],
	["e01_nair", M, 26, 0, 70, [[4, 8, J, 0, 0, 0], [14, 17, A, 0, 0, 0]], [], "", V, "knight"],
	["e02_fair", M, 34, 0, 70, [[4, 8, J, 0, 0, 0], [14, 17, A, 127, 0, 0]], [], "air", V, "knight"],
	["e03_bair", M, 34, 0, 70, [[4, 8, J, 0, 0, 0], [14, 17, A, -127, 0, 0]], [], "back", V, "knight"],
	["e04_uair", M, 20, 0, 90, [[2, 5, A, 0, -127, 0]], [], "over", V, "knight"],
	["e05_dair", M, 12, 80, 85, [[4, 7, A, 0, 127, 0]], [], "", V, "knight"],
	["f01_damascus_tap", M, 46, 0, 75, [[6, 8, B, 0, 0, 0]], [], "", V, "huscarl"],
	["f02_damascus_full", M, 46, 0, 120, [[6, 80, B, 0, 0, 0]], [], "", V, "huscarl"],
	["f03_damascus_axe", M, 120, 0, 110, [[10, 28, B, 0, 0, 0]], [[4, 7, B, 0, 0, 0]], "", V, "chief"],
	["f04_saluki", M, 90, 0, 95, [[6, 8, B, 127, 0, 0]], [], "", V, "huscarl"],
	["f05_saker", M, 60, 0, 110, [[6, 34, B, 127, 0, 0]], [], "", V, "huscarl"],
	["f06_lion", M, 58, 0, 125, [[6, 80, B, 127, 0, 0]], [], "", V, "huscarl"],
	["f07_new_moon", M, 150, 0, 150, [[6, 9, B, 0, -127, 0]], [], "", V, "huscarl"],
	["f08_new_moon_early", M, 30, 0, 130, [[6, 9, B, 0, -127, 0], [22, 24, A, 0, 0, 0]], [], "air", V, "huscarl"],
	["f09_vault", M, 46, 0, 90, [[6, 9, B, 0, 127, 0]], [], "", V, "huscarl"],
	["f10_unbroken", M, 40, 0, 110, [[12, 15, B, 0, 127, 0]], [[12, 14, A, 0, 0, 0]], "", V, "knight"],
	["g_throw_f", M, 22, 0, 115, [[4, 6, G, 0, 0, 0], [26, 28, A, 0, 0, 0], [46, 49, 0, 127, 0, 0]], [], "", V, "huscarl"],
	["g_throw_b", M, 22, 0, 115, [[4, 6, G, 0, 0, 0], [26, 28, A, 0, 0, 0], [46, 49, 0, -127, 0, 0]], [], "", V, "huscarl"],
	["g_throw_u", M, 22, 0, 115, [[4, 6, G, 0, 0, 0], [26, 28, A, 0, 0, 0], [46, 49, 0, 0, -127, 0]], [], "", V, "huscarl"],
	["g_throw_d", M, 22, 0, 115, [[4, 6, G, 0, 0, 0], [26, 28, A, 0, 0, 0], [46, 49, 0, 0, 127, 0]], [], "", V, "huscarl"],
	["h01_lying_getup", M, 90, 0, 110, [[50, 53, 0, 0, -127, 0]], [], "lying", V, "huscarl"],
	["h02_getup_attack", M, 34, 0, 100, [[40, 43, A, 0, 0, 0]], [], "lying", V, "huscarl"],
	["h03_ledge", M, 0, 0, 100, [[30, 33, 0, 0, -127, 0]], [], "ledge", V, "huscarl"],
	["h04_ledge_attack", M, 0, 0, 100, [[24, 27, A, 0, 0, 0]], [], "ledge42", V, "huscarl"],
	["i01_taunt", M, 90, 0, 125, [[6, 8, InputFrame.TAUNT, 0, 0, 0]], [], "", V, "huscarl"],
	["j_ronin_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "ronin", V],
	["j_knight_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "knight", V],
	["j_huscarl_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "huscarl", V],
	["j_jaguar_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "jaguar", V],
	["j_celtic_champion_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "celtic_champion", V],
	["j_pirate_holds", M, 22, 0, 95, [[4, 6, G, 0, 0, 0], [44, 47, 0, 127, 0, 0]], [], "", "pirate", V],
	["j_jarl_slam", M, 30, 0, 130, [[4, 7, B, 127, 0, 0]], [], "", "huscarl", V],
	["j_jarl_slam_up", M, 30, 0, 130, [[4, 7, B, 0, -127, 0]], [], "", "huscarl", V],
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
	for sc: Array in SCENES:
		game._set_stage(sc[1])
		game._seed_given = true
		game.seed_value = 3
		var who: Array = [sc[8], sc[9], "knight", "huscarl", "chief", "monk"].slice(0, 6 if sc[7] == "row" else (3 if sc[7] == "two" else 2))
		game.count = who.size()
		for i in who.size():
			game.picks[i] = who[i]
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.SIMPLE if sc[7] == "simple" else Lighting.FULL
		Finisher.force = sc[7] == "fin"
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in who.size():
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = sc[3] if i == 0 else 0
			f.x = middle + ((-int(sc[2]) / 2 + i * int(sc[2])) if sc[7] != "row" else (i * 2 - 5) * 26) * S
			f.x = clampi(f.x, sim.stage.floor_left + 15 * S, sim.stage.floor_right - 15 * S)
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 if sc[7] == "row" else (1 if i == 0 else -1)
			f.invuln = 0
			f.percent = 0
		var me: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		match sc[7]:
			"two":
				sim.fighters[2].x = me.x + 28 * S
				sim.fighters[2].y -= 62 * S
				sim.fighters[2].ground = -1
				sim.fighters[2].state = Fighter.State.AIR
			"left":
				me.x -= 60 * S
				g.x -= 60 * S
			"back":
				me.facing = -1
				g.y -= 30 * S
				g.ground = -1
				g.state = Fighter.State.AIR
			"air":
				g.y -= 50 * S
				g.ground = -1
				g.state = Fighter.State.AIR
			"over":
				g.y = me.y - 62 * S
				g.ground = -1
				g.state = Fighter.State.AIR
				me.y -= 12 * S
				me.ground = -1
				me.state = Fighter.State.AIR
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
			"edge":
				me.x = sim.stage.floor_right - 12 * S
				g.x = middle
			"fin":
				me.lives = 1
				g.lives = 1
				me.percent = 220000
				g.percent = 220000
			"hurt40":
				me.percent = 40000
			"hurt70":
				me.percent = 70000
			"ko":
				me.percent = 220000
			"dizzy":
				me.shield_hp = 3000
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": who, "names": ["P1", "P2", "P3", "P4", "P5", "P6"].slice(0, who.size()), "cpus": who.map(func(_w): return false), "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var spot := Vector2(me.x, sim.stage.floor_y) / S
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / who.size() <= Replays.at:
				var t: int = all.size() / who.size()
				var mine: int = _press(sc[5], t)
				if sc[7].begins_with("chain") and me.state == Fighter.State.SPECIAL and me.state_frame >= 16 and me.state_frame % 3 == 0:
					mine = InputFrame.pack(B, 0, {"chain": 0, "chainup": -127, "chaindown": 127}[sc[7]], 0)
				all.append(mine)
				for i in who.size() - 2:
					all.append(N)
				all.append(_press(sc[6], t))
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
			if sc[7] == "row":
				if n == 11:
					pic.save_png("res://_film/out/stills/size.png")
				pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			elif pic.get_width() == 1920:
				var box := Rect2i(clampi(int(mid.x) - 480, 0, 960), clampi(int(mid.y) - 440, 0, 540), 960, 540)
				pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
	quit()
