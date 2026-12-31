extends SceneTree
## Every move with a trail of his own.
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
	["a1_full", "montsaintmichel", 56, 0, 150, [[8, 100, Z, 0, 0, 4]], [], "jarl"],
	["a2_full", "colosseum", 56, 0, 150, [[8, 100, Z, 0, 0, 4]], [], "jarl"],
	["b_jabs", "montsaintmichel", 40, 0, 95, [[8, 10, A, 0, 0, 0], [24, 26, A, 0, 0, 0], [44, 46, A, 0, 0, 0]], [], "jarl"],
	["c_ftilt", "colosseum", 64, 0, 60, [[7, 10, A, 60, 0, 0]], [], "jarl"],
	["d_utilt", "montsaintmichel", 34, 0, 60, [[7, 10, A, 0, -60, 0]], [], "jarl"],
	["e_dtilt", "montsaintmichel", 120, 0, 75, [[4, 14, N, 0, 90, 0], [14, 16, A, 0, 60, 0]], [], "jarl"],
	["f_dash", "montsaintmichel", 150, 0, 75, [[5, 14, N, 120, 0, 0], [14, 16, A, 120, 0, 0]], [], "jarl"],
	["g_usmash", "colosseum", 14, 0, 75, [[6, 8, Z, 0, 0, 1]], [], "jarl"],
	["h_dsmash", "montsaintmichel", 40, 0, 75, [[6, 8, Z, 0, 0, 2]], [], "jarl"],
	["i_nair", "montsaintmichel", 54, 40, 60, [[3, 5, A, 0, 0, 0]], [], "jarl_air"],
	["j_fair", "colosseum", 50, 40, 60, [[3, 5, A, 90, 0, 0]], [], "jarl_air"],
	["k_bair", "montsaintmichel", -46, 40, 60, [[3, 5, A, -90, 0, 0]], [], "jarl_air"],
	["l_uair", "colosseum", 20, 0, 60, [[3, 5, A, 0, -90, 0]], [], "jarl_low"],
	["m_dair", "montsaintmichel", 30, 45, 60, [[3, 5, A, 0, 90, 0]], [], "jarl"],
	["n_beam", "montsaintmichel", 150, 0, 110, [[6, 46, B, 0, 0, 0]], [], "jarl"],
	["o_nfull", "colosseum", 90, 0, 150, [[6, 90, B, 0, 0, 0]], [], "jarl"],
	["o2_nfull", "montsaintmichel", 180, 0, 150, [[6, 90, B, 0, 0, 0]], [], "jarl"],
	["p_side", "montsaintmichel", 130, 0, 90, [[6, 20, B, 120, 0, 0]], [], "jarl"],
	["q_sidefull", "colosseum", 130, 0, 165, [[6, 90, B, 120, 0, 0]], [], "jarl"],
	["r_up", "montsaintmichel", 60, 0, 70, [[6, 8, B, 60, -110, 0]], [], "jarl"],
	["s_chain", "colosseum", 60, 0, 85, [[6, 40, B, 90, -60, 0]], [], "jarl"],
	["t_down", "montsaintmichel", 46, 0, 70, [[6, 8, B, 0, 110, 0]], [], "jarl"],
	["u_plunge", "colosseum", 22, 70, 80, [[3, 5, B, 0, 110, 0]], [], "jarl"],
	["v_ledge", "montsaintmichel", 0, 0, 80, [[8, 10, A, 0, 0, 0]], [], "ledge42"],
	["w_getup", "colosseum", 34, 0, 55, [], [], "getup"],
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
		var men: int = 3 if sc[7].ends_with("three") else 2
		game.count = men
		game.picks[2] = "jaguar"
		game.picks[0] = "ronin"
		game.picks[1] = "huscarl"
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.SIMPLE if sc[7] == "simple" else Lighting.FULL
		Finisher.force = sc[7].ends_with("fin")
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in men:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = sc[3] if i == 0 else 0
			f.x = middle + (-int(sc[2]) / 2 + i * int(sc[2])) * S
			f.x = clampi(f.x, sim.stage.floor_left + 15 * S, sim.stage.floor_right - 15 * S)
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 if i == 0 else -1
			f.invuln = 0
			f.percent = 0
		var me: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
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
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": ["ronin", game.picks[1], "jaguar"].slice(0, men), "names": ["P1", "P2", "P3"].slice(0, men), "cpus": [false, false, false].slice(0, men), "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var spot := Vector2(me.x, sim.stage.floor_y) / S
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / men <= Replays.at:
				var t: int = all.size() / men
				all.append(_press(sc[5], t))
				for m in men - 1:
					all.append(N)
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
			if sc[7].begins_with("wide"):
				pic.shrink_x2()
				pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			elif pic.get_width() == 1920:
				var box := Rect2i(clampi(int(mid.x) - 480, 0, 960), clampi(int(mid.y) - 440, 0, 540), 960, 540)
				pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
	quit()
