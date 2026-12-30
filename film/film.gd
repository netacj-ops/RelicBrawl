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
	["b01_idles", "castle", 120, 0, 440, [], [], ""],
	["b02_walk", "castle", 250, 0, 150, [[8, 70, 0, 60, 0, 0], [80, 140, 0, -60, 0, 0]], [], ""],
	["b03_run_turn_stop", "castle", 300, 0, 130, [[8, 48, 0, 127, 0, 0], [48, 84, 0, -127, 0, 0]], [], ""],
	["b04_jump_double", "castle", 200, 0, 110, [[8, 20, J, 0, 0, 0], [40, 44, J, 60, 0, 0]], [], ""],
	["b05_jump_back_fastfall", "castle", 60, 0, 90, [[8, 20, J, -127, 0, 0], [40, 60, 0, 0, 127, 0]], [], ""],
	["b06_crouch", "castle", 120, 0, 90, [[8, 65, 0, 0, 127, 0]], [], ""],
	["b07_teeter", "castle", 0, 0, 90, [[4, 60, 0, 60, 0, 0]], [], "teeter"],
	["b08_shield_hit", "castle", 40, 0, 110, [[4, 75, H, 0, 0, 0]], [[14, 16, A, 0, 0, 0], [44, 47, Z, 0, 0, 3]], ""],
	["b09_roll_f", "castle", 40, 0, 60, [[6, 10, H, 0, 0, 0], [10, 14, H, 127, 0, 0]], [], ""],
	["b10_roll_b", "castle", 40, 0, 60, [[6, 10, H, 0, 0, 0], [10, 14, H, -127, 0, 0]], [], ""],
	["b11_spot_dodge", "castle", 40, 0, 55, [[6, 10, H, 0, 0, 0], [10, 14, H, 0, 127, 0]], [], ""],
	["b12_air_dodge", "castle", 100, 0, 80, [[6, 18, J, 0, 0, 0], [24, 27, H, 0, 0, 0]], [], ""],
	["b13_ledge_climb", "castle", 100, 0, 90, [[34, 38, 0, 0, -127, 0]], [], "ledge"],
	["b14_ledge_roll", "castle", 100, 0, 90, [[34, 38, H, 0, 0, 0]], [], "ledge"],
	["b15_ledge_jump", "castle", 100, 0, 90, [[34, 38, J, 0, 0, 0]], [], "ledge"],
	["b16_lying_getup", "castle", 60, 0, 110, [[60, 63, 0, 0, -127, 0]], [], "lying"],
	["b17_lying_roll_f", "castle", 60, 0, 100, [[45, 48, 0, 127, 0, 0]], [], "lying"],
	["b18_lying_roll_b", "castle", 60, 0, 100, [[45, 48, 0, -127, 0, 0]], [], "lying"],
	["b19_hit_light", "castle", 34, 0, 70, [], [[10, 12, A, 0, 0, 0], [24, 26, A, 0, 0, 0], [40, 42, A, 0, 0, 0]], ""],
	["b20_hit_low", "castle", 38, 0, 70, [], [[8, 14, A, 0, 60, 0]], ""],
	["b21_hit_heavy_fall", "castle", 42, 0, 150, [], [[8, 11, Z, 0, 0, 3]], "hurt70"],
	["b22_hit_up", "castle", 30, 0, 130, [], [[8, 11, Z, 0, 0, 1]], "hurt40"],
	["b23_held_thrown", "castle", 30, 0, 130, [], [[8, 10, G, 0, 0, 0], [40, 42, A, 0, 0, 0], [70, 74, 0, -127, 0, 0]], ""],
	["b24_dizzy", "castle", 90, 0, 230, [[4, 120, H, 0, 0, 0]], [], "dizzy"],
	["b25_taunt", "castle", 90, 0, 110, [[8, 11, InputFrame.TAUNT, 0, 0, 0]], [], ""],
	["b26_dash_grab", "castle", 110, 0, 100, [[10, 26, 0, 127, 0, 0], [26, 29, G, 127, 0, 0]], [], ""],
	["b27_draw_cut_tap", "castle", 40, 0, 80, [[10, 12, B, 0, 0, 0]], [], ""],
	["b28_draw_cut_air", "castle", 44, 90, 90, [[4, 30, B, 0, 0, 0]], [], ""],
	["b29_side_tap", "castle", 70, 0, 90, [[10, 12, B, 127, 0, 0]], [], ""],
	["b30_side_air", "castle", 110, 95, 110, [[4, 24, B, 127, 0, 0]], [], ""],
	["b31_fsmash_full", "castle", 42, 0, 130, [[10, 75, Z, 0, 0, 4]], [], ""],
	["b32_usmash_full", "castle", 14, 0, 130, [[10, 75, Z, 0, 0, 1]], [], ""],
	["b33_dsmash_full", "castle", 28, 0, 130, [[10, 75, Z, 0, 0, 2]], [], ""],
	["b34_short_hop_fair_lands", "castle", 48, 0, 70, [[8, 10, J, 0, 0, 0], [18, 20, A, 127, 0, 0]], [], ""],
	["b35_ko_respawn", "causeway", 42, 0, 330, [], [[8, 11, Z, 0, 0, 3]], "ko"],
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
	for won: bool in [true, false]:
		var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(["ronin", "knight"] if won else ["knight", "ronin"]))
		sim.fighters[1].lives = 0
		var name := "36_win" if won else "37_defeat"
		DirAccess.make_dir_recursive_absolute("res://_film/out/" + name)
		var screen := ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false, PackedStringArray(), [] as Array[bool], [], {"stage": "castle", "frames": 6600})
		screen.layer = 100
		root.add_child(screen)
		for n in 260:
			await process_frame
			var pic := root.get_texture().get_image()
			pic.shrink_x2()
			pic.save_jpg("res://_film/out/%s/%03d.jpg" % [name, n], 0.95)
		screen.queue_free()
		await process_frame
	quit()
