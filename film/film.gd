extends SceneTree
## The new Ronin, what the moves' film leaves out: standing, running, dodging, shield, ledge, lying, hurt, held, dizzy, taunt, win and defeat.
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
	["a01_jabs", "castle", 32, 0, 90, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [38, 40, A, 0, 0, 0], [44, 46, A, 0, 0, 0]], [], ""],
	["a02_ftilt", "castle", 40, 0, 60, [[10, 12, A, 60, 0, 0]], [], ""],
	["a03_utilt", "castle", 26, 0, 70, [[10, 12, A, 0, -60, 0]], [], ""],
	["a04_dtilt", "castle", 80, 0, 80, [[8, 14, A, 0, 60, 0]], [], ""],
	["a05_dash_attack", "castle", 110, 0, 80, [[10, 26, 0, 127, 0, 0], [26, 28, A, 127, 0, 0]], [], ""],
	["a06_fsmash", "castle", 42, 0, 90, [[10, 12, Z, 0, 0, 4]], [], ""],
	["a07_usmash", "castle", 14, 0, 90, [[10, 12, Z, 0, 0, 1]], [], ""],
	["a08_dsmash", "castle", 28, 0, 90, [[10, 12, Z, 0, 0, 2]], [], ""],
	["a09_nair", "castle", 40, 40, 60, [[4, 6, A, 0, 0, 0]], [], ""],
	["a10_fair", "castle", 44, 45, 60, [[4, 6, A, 127, 0, 0]], [], ""],
	["a11_bair", "castle", -40, 50, 70, [[4, 6, A, -127, 0, 0]], [], ""],
	["a12_uair", "castle", 40, 90, 60, [[4, 6, A, 0, -127, 0]], [], ""],
	["a13_dair", "castle", 6, 70, 70, [[4, 6, A, 0, 127, 0]], [], ""],
	["a14_grab_pummel_fthrow", "castle", 30, 0, 170, [[10, 12, G, 0, 0, 0], [50, 52, A, 0, 0, 0], [90, 94, 0, 127, 0, 0]], [], ""],
	["a15_bthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, -127, 0, 0]], [], ""],
	["a16_uthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, 0, -127, 0]], [], ""],
	["a17_dthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, 0, 127, 0]], [], ""],
	["a18_beam", "castle", 90, 0, 130, [[10, 72, B, 0, 0, 0]], [], ""],
	["a19_side", "castle", 60, 0, 110, [[10, 50, B, 127, 0, 0]], [], ""],
	["a20_up_tap", "castle", 34, 0, 100, [[10, 12, B, 0, -127, 0], [12, 24, 0, 90, -90, 0]], [], ""],
	["a21_up_chain", "castle", 34, 0, 130, [[10, 40, B, 0, -127, 0]], [], ""],
	["a22_down_b", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], [], ""],
	["a23_down_b_air", "castle", 14, 110, 110, [[4, 6, B, 0, 127, 0]], [], ""],
	["a24_down_b_land", "castle", 80, 110, 90, [[4, 6, B, 0, 127, 0]], [], ""],
	["a25_ledge", "castle", 42, 0, 60, [[14, 16, A, 0, 0, 0]], [], "ledge42"],
	["a26_getup", "castle", 34, 0, 60, [], [], "getup"],
	["a27_jarl_slam", "castle", 28, 0, 110, [], [[10, 12, B, 0, 127, 0]], "jarl"],
	["a28_jarl_slam_air", "castle", 28, 80, 110, [], [[4, 6, B, 0, 127, 0]], "jarl_air"],
	["a29_dye1", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye1"],
	["a30_dye2", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye2"],
	["a31_dye3", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye3"],
	["a32_dye5", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye5"],
	["a33_dye6", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye6"],
	["a34_dye7", "castle", 90, 0, 75, [[6, 36, 0, 60, 0, 0], [40, 44, H, 0, 0, 0], [44, 48, H, -127, 0, 0]], [], "dye7"],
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
		game.count = 2
		game.picks[0] = "ronin"
		game.picks[1] = "huscarl" if sc[7].begins_with("jarl") else "knight"
		root.size = Vector2i(1920, 1080)
		FighterSelect.alts[0] = int(sc[7].substr(3)) if sc[7].begins_with("dye") else -1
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
			"jarl_air":
				g.y = me.y
				g.ground = -1
				g.state = Fighter.State.AIR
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
		Replays.play = {"fighters": ["ronin", game.picks[1]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
		var spot := Vector2(me.x, sim.stage.floor_y) / S
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				var t: int = all.size() / 2
				all.append(_press(sc[5], t))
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
			if pic.get_width() == 1920:
				var box := Rect2i(clampi(int(mid.x) - 480, 0, 960), clampi(int(mid.y) - 440, 0, 540), 960, 540)
				pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
	quit()
