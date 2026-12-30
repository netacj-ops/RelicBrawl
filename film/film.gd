extends SceneTree
## The new Ronin's effects. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const Z := InputFrame.SMASH
## name, stage, gap to the foe, height, ticks, presses [from, to, buttons, x, y, right stick], move, stills at these frames of it
const SCENES := [
	["beam", "castle", 190, 0, 130, [[10, 72, B, 0, 0, 0]], "nspecial", [19, 21, 23, 26, 29, 32, 36, 40]],
	["beam_air", "castle", 230, 150, 110, [[3, 48, B, 0, 0, 0]], "nspecial", [10, 18, 20, 22, 24, 27, 32, 40]],
	["side_air", "castle", 230, 120, 110, [[3, 24, B, 127, 0, 0]], "sspecial", [8, 11, 13, 16, 22, 26, 28, 30, 32, 38, 48]],
	["side_air_hit", "fjord", 60, 45, 100, [[3, 7, B, 127, 0, 0]], "sspecial", [28, 30, 33]],
	["beam_hit", "fjord", 90, 0, 120, [[10, 72, B, 0, 0, 0]], "nspecial", [22, 24, 28, 32]],
	["side", "castle", 230, 0, 110, [[10, 50, B, 127, 0, 0]], "sspecial", [16, 20, 24, 28, 30, 33]],
	["side_hit", "fjord", 60, 0, 100, [[10, 14, B, 127, 0, 0]], "sspecial", [24, 28, 30, 33]],
	["side_full", "castle", 230, 0, 140, [[10, 84, B, 127, 0, 0]], "sspecial", [16, 18, 20, 22, 24, 26, 28, 30, 33]],
	["up_tap", "castle", 200, 0, 90, [[10, 12, B, 90, -90, 0]], "uspecial", [10, 13, 16]],
	["up_hold", "castle", 200, 0, 110, [[10, 40, B, 0, -127, 0]], "uspecial_chain", [4, 10, 16, 23, 27]],
	["down_g", "castle", 200, 0, 90, [[10, 12, B, 0, 127, 0]], "dspecial", [9, 11, 14, 18]],
	["down_hit", "fjord", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [8, 11, 14, 18, 22, 27]],
	["down_mid", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [8, 11, 14, 18, 22, 27]],
	["v2", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [18]],
	["v3", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [18]],
	["v4", "castle", 34, 0, 100, [[10, 12, B, 0, 127, 0]], "dspecial", [18]],
	["down_a", "castle", 200, 130, 100, [[4, 6, B, 0, 127, 0]], "dspecial_air", [15, 17, 19, 21, 23, 25]],
	["land", "castle", 200, 130, 60, [[4, 6, B, 0, 127, 0]], "dspecial_land", [1, 4, 9]],
	["jab", "castle", 200, 0, 90, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [34, 36, A, 0, 0, 0]], "jab3", [1, 3, 5, 7, 9, 14, 20, 28]],
	["ftilt", "castle", 200, 0, 50, [[10, 12, A, 60, 0, 0]], "ftilt", [9, 12]],
	["utilt", "castle", 200, 0, 50, [[10, 12, A, 0, -60, 0]], "utilt", [7, 9, 12]],
	["dtilt", "castle", 200, 0, 50, [[8, 14, A, 0, 60, 0]], "dtilt", [1, 3, 5, 7, 8, 10, 12, 16, 21]],
	["dtilt_hit", "fjord", 52, 0, 60, [[8, 14, A, 0, 60, 0]], "dtilt", [6, 7, 9]],
	["jab_one", "fjord", 200, 0, 50, [[10, 12, A, 0, 0, 0]], "jab1", [6]],
	["jab_hit", "castle", 34, 0, 100, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [36, 38, A, 0, 0, 0]], "jab3", [2, 7, 9]],
	["fsmash", "castle", 200, 0, 70, [[10, 12, Z, 0, 0, 4]], "fsmash", [14, 16, 19]],
	["usmash", "castle", 200, 0, 70, [[10, 12, Z, 0, 0, 1]], "usmash", [14, 17]],
	["dsmash", "castle", 200, 0, 70, [[10, 12, Z, 0, 0, 2]], "dsmash", [14, 17]],
	["nair", "castle", 200, 130, 70, [[4, 6, A, 0, 0, 0]], "nair", [1, 5, 8, 10, 11, 12, 13, 14, 16, 17, 18, 20, 24, 34]],
	["nair_back", "fjord", -38, 45, 60, [[4, 6, A, 0, 0, 0]], "nair", [11, 13, 15]],
	["fair", "castle", 200, 90, 60, [[4, 6, A, 127, 0, 0]], "fair", [7, 9, 12]],
	["bair", "castle", 200, 90, 60, [[4, 6, A, -127, 0, 0]], "bair", [13, 16]],
	["uair", "castle", 200, 90, 60, [[4, 6, A, 0, -127, 0]], "uair", [7, 9]],
	["z_dtilt", "castle", 200, 0, 60, [[8, 14, A, 0, 60, 0]], "dtilt", [5, 9, 12, 14, 16, 17, 18, 19, 20, 22, 23, 25, 28, 31, 34, 38]],
	["z_dtilt_warm", "causeway", 80, 0, 70, [[8, 14, A, 0, 60, 0]], "dtilt", [6, 11, 14, 17, 18, 20, 22, 24, 25, 26, 27, 28, 29, 34, 38]],
	["z_dtilt_hit", "castle", 80, 0, 80, [[8, 14, A, 0, 60, 0]], "dtilt", [20, 21, 22, 23, 26]],
	["z_jab", "castle", 200, 0, 90, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [36, 38, A, 0, 0, 0]], "jab3", [1, 5, 7, 8, 9, 10, 12, 15, 21, 29]],
	["z_jab_hit", "castle", 32, 0, 100, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0], [38, 40, A, 0, 0, 0], [44, 46, A, 0, 0, 0]], "jab3", [5, 8, 9, 10]],
	["z_ftilt_hit", "castle", 38, 0, 70, [[10, 12, A, 60, 0, 0]], "ftilt", [3, 5, 6, 7, 8, 9, 10, 12, 16, 24]],
	["z_ledge", "castle", 60, 0, 150, [[90, 92, A, 0, 0, 0]], "ledge_attack", [2, 8, 15, 16, 17, 18, 20, 26, 36]],
	["z_climb", "castle", 200, 0, 130, [[60, 64, 0, -127, 0, 0]], "", []],
	["z_nair", "castle", 200, 130, 60, [[4, 6, A, 0, 0, 0]], "nair", [2, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 18]],
	["z_getup", "castle", 200, 0, 60, [], "getup_attack", [5, 12, 18, 19, 20, 21, 22, 23, 24, 26, 30, 35, 36, 38]],
	["z_up_tap", "castle", 200, 0, 90, [[10, 12, B, 0, -127, 0], [12, 24, 0, 90, -90, 0]], "uspecial", [3, 6, 8, 10, 11, 12, 13, 15, 18, 22]],
	["z_up_hold", "castle", 200, 0, 110, [[10, 40, B, 0, -127, 0]], "uspecial_chain", [1, 2, 3, 5, 7, 9, 12, 14, 15, 18, 20, 21, 22, 23, 26, 30]],
	["z_up_air", "castle", 260, 90, 100, [[3, 5, B, 0, -127, 0], [5, 34, B, 127, -25, 0]], "uspecial_chain", [2, 3, 7, 9, 15, 19, 22, 24]],
	["z_up_hit", "causeway", 34, 0, 110, [[10, 40, B, 90, -100, 0]], "uspecial_chain", [2, 3, 9, 15, 19, 21, 22, 23, 25, 28]],
	["z_dsmash", "castle", 200, 0, 80, [[10, 12, Z, 0, 0, 2]], "dsmash", [3, 5, 7, 9, 10, 12, 14, 15, 16, 18, 24, 34, 40]],
	["z_dsmash_hit", "causeway", 34, 0, 130, [[10, 50, Z, 0, 0, 2]], "dsmash", [5, 7, 9, 11, 14, 15, 16, 18, 22]],
	["z_dsmash_back", "castle", -24, 0, 80, [[10, 12, Z, 0, 0, 2]], "dsmash", [14, 15, 16]],
	["z_dodge", "castle", 200, 0, 60, [[10, 40, InputFrame.SHIELD, 0, 0, 0], [18, 22, InputFrame.SHIELD, 0, 127, 0]], "", []],
	["y_jab2", "castle", 200, 0, 80, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0]], "jab2", [2, 3, 4, 5, 6, 7, 9, 12]],
	["y_jab2_hit", "castle", 34, 0, 80, [[10, 12, A, 0, 0, 0], [22, 24, A, 0, 0, 0]], "jab2", [5, 6]],
	["y_utilt", "castle", 200, 0, 60, [[10, 12, A, 0, -60, 0]], "utilt", [2, 5, 6, 7, 8, 9, 11, 14, 20]],
	["y_utilt_hit", "castle", 26, 0, 80, [[10, 12, A, 0, -60, 0]], "utilt", [6, 7, 8]],
	["y_uair", "castle", 200, 90, 60, [[4, 6, A, 0, -127, 0]], "uair", [2, 4, 5, 6, 7, 8, 9, 11, 14, 18, 22]],
	["y_grab", "castle", 200, 0, 60, [[10, 12, InputFrame.GRAB, 0, 0, 0]], "", []],
	["y_grab_hit", "castle", 34, 0, 60, [[10, 12, InputFrame.GRAB, 0, 0, 0]], "", []],
	["z_jab1", "castle", 200, 0, 40, [[10, 12, A, 0, 0, 0]], "jab1", [6, 8]],
	["dair", "castle", 200, 90, 60, [[4, 6, A, 0, 127, 0]], "dair", [13, 16]],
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
		if not String(sc[0]).begins_with("y_"):
			continue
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
		var way: Array = {"v2": [44, 72], "v3": [50, 80], "v4": [58, 72]}.get(sc[0], [50, 80])
		if sc[0] == "down_mid":
			sim.fighters[1].percent = 60000
		for h in me._moves.list[me._moves.names.find("dspecial")].hitboxes:
			if h.damage == 110:
				h.angle = way[0]
				h.bkb = way[1]
		if sc[0] in ["z_ledge", "z_climb"]:
			me.ground = -1
			me.x = sim.stage.ledge_x(1)
			me.y = sim.stage.floor_y + 30 * S
			me.facing = -1
			me.ledge = 1
			me._enter(Fighter.State.LEDGE_HANG)
			sim.fighters[1].x = sim.stage.floor_right - (42 if sc[0] == "z_ledge" else 160) * S
			sim.fighters[1].facing = 1
			game.camera.reset(sim)
		if sc[0] == "z_getup":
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
			if sc[0] in ["down_hit", "down_mid", "v2", "v3", "v4"] and n % 3 == 0 and n > 14:
				print("GAP ", sc[0], " ", n, " ", move, " ", me.state_frame, " ahead ", (g.x - me.x) / S, " he up ", (sim.stage.floor_y - me.y) / S, " foe up ", (sim.stage.floor_y - g.y) / S, " ", Fighter.State.keys()[g.state], " ", g.stun, " ", g.percent)
			if move != last:
				print("FILM ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S)
				last = move
			if n > 0:  # the close-up: 960 x 540 of the 1920 x 1080 picture round one fixed spot of the map
				if n == 1:
					spot = Vector2((me.x + (40 * S if sc[0] == "z_dtilt" else 0 if sc[0] in ["z_getup", "z_nair", "z_climb", "z_dodge", "z_dsmash", "z_jab", "z_jab1"] else g.x - me.x) / 2) / float(S), sim.stage.floor_y / float(S))
					DirAccess.make_dir_recursive_absolute("res://_film/out/" + sc[0])
				if sc[0] == "z_nair" or sc[0].begins_with("z_up"):
					spot = Vector2(me.x, me.y) / S
				var pic := root.get_texture().get_image()
				var mid: Vector2 = game.effects.get_global_transform_with_canvas() * spot * pic.get_width() / 960.0
				var low := 200 if sc[0] in ["z_ledge", "z_climb"] else 100
				var box := Rect2i(clampi(int(mid.x) - 480, 0, pic.get_width() - 960), clampi(int(mid.y) - 540 + low, 0, pic.get_height() - 540), 960, 540)
				if pic.get_width() == 1920:  # a frame in which the slow machine fell back is left out
					pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			if sc[0] == "z_ledge" and n in [10, 50, 80]:
				root.get_texture().get_image().save_png("res://_film/out/stills/z_hang_%02d.png" % n)
			for at: int in sc[7]:
				if move == sc[6] and me.state_frame >= at and not done.has(at):
					done[at] = true
					var im := root.get_texture().get_image()
					var on: Vector2 = game.effects.get_global_transform_with_canvas() * (Vector2(me.x, me.y) / S) if "effects" in game else Vector2(im.get_size()) / 2.0
					print("STILL ", sc[0], " ", at, " ", on, " ", im.get_size())
					im.save_png("res://_film/out/stills/%s_%02d.png" % [sc[0], at])
	quit()
