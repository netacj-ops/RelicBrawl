extends SceneTree
## The new Ronin's effects. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const Z := InputFrame.SMASH
## name, stage, gap to the foe, height, ticks, presses [from, to, buttons, x, y, right stick], move, stills at these frames of it
const G := InputFrame.GRAB
const SCENES := [
	["01_jabs", "castle", 32, 0, 90, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [38, 40, A, 0, 0, 0], [44, 46, A, 0, 0, 0]], "jab2", [4, 5, 6]],
	["02_ftilt", "castle", 40, 0, 60, [[10, 12, A, 60, 0, 0]], "ftilt", [6, 7, 9]],
	["03_utilt", "castle", 26, 0, 70, [[10, 12, A, 0, -60, 0]], "utilt", [6, 7, 9]],
	["04_dtilt", "castle", 80, 0, 80, [[8, 14, A, 0, 60, 0]], "dtilt", [17, 20, 22]],
	["05_dash_attack", "castle", 110, 0, 80, [[10, 26, 0, 127, 0, 0], [26, 28, A, 127, 0, 0]], "dash_attack", [4, 8, 12]],
	["06_fsmash", "castle", 42, 0, 90, [[10, 12, Z, 0, 0, 4]], "fsmash", [10, 14, 16, 19]],
	["07_usmash", "castle", 14, 0, 90, [[10, 12, Z, 0, 0, 1]], "usmash", [10, 13, 15, 17]],
	["08_dsmash", "castle", 28, 0, 90, [[10, 12, Z, 0, 0, 2]], "dsmash", [9, 14, 16]],
	["09_nair", "castle", 40, 40, 60, [[4, 6, A, 0, 0, 0]], "nair", [7, 9, 12]],
	["10_fair", "castle", 44, 45, 60, [[4, 6, A, 127, 0, 0]], "fair", [6, 8, 10]],
	["11_bair", "castle", -40, 50, 70, [[4, 6, A, -127, 0, 0]], "bair", [10, 13, 15]],
	["12_uair", "castle", 40, 90, 60, [[4, 6, A, 0, -127, 0]], "uair", [4, 6, 8]],
	["13_dair", "castle", 6, 70, 70, [[4, 6, A, 0, 127, 0]], "dair", [10, 12, 14]],
	["14_grab_pummel_fthrow", "castle", 30, 0, 170, [[10, 12, G, 0, 0, 0], [50, 52, A, 0, 0, 0], [90, 94, 0, 127, 0, 0]], "", []],
	["15_bthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, -127, 0, 0]], "", []],
	["16_uthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, 0, -127, 0]], "", []],
	["17_dthrow", "castle", 30, 0, 130, [[10, 12, G, 0, 0, 0], [50, 54, 0, 0, 127, 0]], "", []],
	["18_beam", "castle", 90, 0, 130, [[10, 72, B, 0, 0, 0]], "nspecial", [19, 22, 26]],
	["19_side", "castle", 60, 0, 110, [[10, 50, B, 127, 0, 0]], "sspecial", [20, 24, 28, 30]],
	["20_up_tap", "castle", 34, 0, 100, [[10, 12, B, 0, -127, 0], [12, 24, 0, 90, -90, 0]], "uspecial", [8, 11, 13]],
	["21_up_chain", "castle", 34, 0, 130, [[10, 40, B, 0, -127, 0]], "uspecial_chain", [2, 9, 16, 23]],
	["22_down_b", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [9, 11, 14, 18]],
	["23_down_b_air", "castle", 14, 110, 110, [[4, 6, B, 0, 127, 0]], "dspecial_air", [10, 15, 19]],
	["24_down_b_land", "castle", 80, 110, 90, [[4, 6, B, 0, 127, 0]], "dspecial_land", [1, 4, 9]],
	["25_ledge", "castle", 42, 0, 60, [[14, 16, A, 0, 0, 0]], "ledge_attack", [8, 15, 17, 20]],
	["26_getup", "castle", 34, 0, 60, [], "getup_attack", [12, 21, 23]],
]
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
	for sc: Array in SCENES:
		game._set_stage(sc[1])
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = "ronin"
		game.picks[1] = "knight"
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
			f.percent = 0
		var me: Fighter = sim.fighters[0]
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": ["ronin", "knight"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		if sc[0] == "25_ledge":
			me.ground = -1
			me.x = sim.stage.ledge_x(1)
			me.y = sim.stage.floor_y + 30 * S
			me.facing = -1
			me.ledge = 1
			me._enter(Fighter.State.LEDGE_HANG)
			sim.fighters[1].x = sim.stage.floor_right - 42 * S
			sim.fighters[1].facing = 1
			game.camera.reset(sim)
		if sc[0] == "26_getup":
			me._start_attack(Moves.id_of("getup_attack"), 1)
		var done := {}
		var spot := Vector2.ZERO
		var last := ""
		var lens: Transform2D
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				var t: int = all.size() / 2
				var press := N
				for p: Array in sc[5]:
					if t >= p[0] and t < p[1]:
						press = InputFrame.pack(p[2], p[3], p[4], p[5])
				all.append(press)
				all.append(N)
			Replays.play.inputs = all
			DrawSize.low = false
			await process_frame
			var move: String = me._moves.names[me.move] if me.move >= 0 and me.move < me._moves.names.size() and me.state in [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL] else ""
			var g: Fighter = sim.fighters[1]
			if move != last:
				print("FILM ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S)
				last = move
			if n > 0:  # the close-up: 960 x 540 of the 1920 x 1080 picture round one fixed spot of the map
				if n == 1:
					DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
					spot = Vector2((me.x + g.x) / 2, sim.stage.floor_y) / S
				spot = spot.lerp(Vector2(clampi((me.x + g.x) / 2, me.x - 60 * S, me.x + 60 * S), mini(me.y + 20 * S, sim.stage.floor_y)) / S, 0.15)  # on him, softly
				var pic := root.get_texture().get_image()
				var mid: Vector2 = game.effects.get_global_transform_with_canvas() * spot * pic.get_width() / 960.0
				var low := 100
				var box := Rect2i(clampi(int(mid.x) - 480, 0, pic.get_width() - 960), clampi(int(mid.y) - 540 + low, 0, pic.get_height() - 540), 960, 540)
				if pic.get_width() == 1920:  # a frame in which the slow machine fell back is left out
					pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			for at: int in sc[7]:
				if move == sc[6] and me.state_frame >= at and not done.has(at):
					done[at] = true
					var im := root.get_texture().get_image()
					var on: Vector2 = game.effects.get_global_transform_with_canvas() * (Vector2(me.x, me.y) / S) if "effects" in game else Vector2(im.get_size()) / 2.0
					print("STILL ", sc[0], " ", at, " ", on, " ", im.get_size())
					im.save_png("res://_film/out/stills/%s_%02d.png" % [sc[0], at])
	quit()
