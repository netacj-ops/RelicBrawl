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
	["a1_fox", "montsaintmichel", 120, 0, 72, [[5, 8, A, 60, 0, 0]], [], "jarl", "ronin"],
	["a2_crane", "montsaintmichel", 90, 0, 72, [[5, 8, A, 0, -60, 0]], [], "jarl", "ronin"],
	["a3_raven", "montsaintmichel", 90, 80, 72, [[3, 6, A, 127, 0, 0]], [], "jarl", "ronin"],
	["b1_fox", "colosseum", 120, 0, 72, [[5, 8, A, 60, 0, 0]], [], "jarl", "ronin"],
	["b2_crane", "colosseum", 90, 0, 72, [[5, 8, A, 0, -60, 0]], [], "jarl", "ronin"],
	["b3_raven", "colosseum", 90, 80, 72, [[3, 6, A, 127, 0, 0]], [], "jarl", "ronin"],
	["z_immortal", "montsaintmichel", 44, 0, 100, [[8, 40, Z, 0, 0, 4]], [], "jarl", "immortal"],
	["z_immortal_up", "montsaintmichel", 30, 0, 100, [[8, 40, Z, 0, 0, 1]], [], "jarl", "immortal"],
	["z_legionary", "montsaintmichel", 44, 0, 100, [[8, 40, Z, 0, 0, 4]], [], "jarl", "legionary"],
	["z_legionary_up", "montsaintmichel", 30, 0, 100, [[8, 40, Z, 0, 0, 1]], [], "jarl", "legionary"],
	["z_han_vanguard", "montsaintmichel", 44, 0, 100, [[8, 40, Z, 0, 0, 4]], [], "jarl", "han_vanguard"],
	["z_han_vanguard_up", "montsaintmichel", 30, 0, 100, [[8, 40, Z, 0, 0, 1]], [], "jarl", "han_vanguard"],
	["z_impi", "montsaintmichel", 44, 0, 100, [[8, 40, Z, 0, 0, 4]], [], "jarl", "impi"],
	["z_impi_up", "montsaintmichel", 30, 0, 100, [[8, 40, Z, 0, 0, 1]], [], "jarl", "impi"],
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
		game.picks[0] = sc[8]
		game.picks[1] = "huscarl" if sc[7].begins_with("jarl") else "knight"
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
		Replays.play = {"fighters": [sc[8], game.picks[1]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		if not sc[0].begins_with("z"):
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
			if sc[0].begins_with("z"):
				var on: Array = game.effects.moving._bursts.filter(func(b: Dictionary) -> bool: return b.rule.has("spirit")).map(func(b: Dictionary) -> String: return b.rule.spirit)
				if n % 3 == 0:
					print("SUM ", sc[0], " ", n, " ", on, " ", hash(pic.get_data()))
			else:
				var box := Rect2i(clampi(int(mid.x) - 400, 0, 720), clampi(int(mid.y) - 560, 0, 405), 1200, 675)
				pic = pic.get_region(box)
				pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
				if n >= 6 and n <= 50 and n % 2 == 0:
					pic.save_png("res://_film/out/stills/%s_%02d.png" % [sc[0], n])
	var mv: MoveFx = game.effects.moving
	for id: String in ["rn_fox", "rn_crane", "rn_raven"]:
		var how: Dictionary = mv.spirits[id]
		var s: Dictionary = mv.sheets[how.sheet]
		var all: PackedFloat32Array = Beast.grains(how, true).surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		var few: PackedFloat32Array = Beast.grains(how, false).surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		var late := 0
		for k in range(0, all.size(), 16):
			late += int(all[k] + all[k + 1] > Beast.ends(how) + 0.01 or all[k + 1] <= 0.0)
		var b := {at = Vector2.ZERO, side = 1, age = int(how.hit), who = 0, id = "0/x", left = 1.0}
		print("CHECK ", id, " corners ", all.size() / 4, " simple ", few.size() / 4, " late ", late, " body ", Beast.mesh(s, how, b, [], true)[1].size(), " simple ", Beast.mesh(s, how, b, [], false)[1].size())
	quit()
