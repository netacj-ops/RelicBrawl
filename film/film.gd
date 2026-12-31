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
	["a01_jab", "montsaintmichel", 34, 0, 60, [[8, 11, A, 0, 0, 0], [16, 18, A, 0, 0, 0], [24, 26, A, 0, 0, 0], [32, 34, A, 0, 0, 0]], [], "jarl"],
	["a02_utilt", "montsaintmichel", 26, 0, 45, [[8, 11, A, 0, -55, 0]], [], "jarl"],
	["a03_dtilt", "montsaintmichel", 36, 0, 45, [[4, 40, N, 0, 90, 0], [8, 11, A, 0, 60, 0]], [], "jarl"],
	["a04_dash", "montsaintmichel", 110, 0, 70, [[8, 22, N, 127, 0, 0], [22, 25, A, 127, 0, 0]], [], "jarl"],
	["a05_fsmash", "montsaintmichel", 44, 0, 130, [[8, 80, Z, 0, 0, 4]], [], "jarl"],
	["a06_usmash", "montsaintmichel", 14, 0, 120, [[8, 70, Z, 0, 0, 1]], [], "jarl"],
	["a07_dsmash", "montsaintmichel", 40, 0, 110, [[8, 50, Z, 0, 0, 2]], [], "jarl"],
	["a08_nair", "montsaintmichel", 24, 60, 45, [[5, 8, A, 0, 0, 0]], [], "jarl_air"],
	["a09_fair", "montsaintmichel", 30, 60, 45, [[5, 8, A, 80, 0, 0]], [], "jarl_air"],
	["a10_bair", "montsaintmichel", 40, 60, 45, [[5, 8, A, -80, 0, 0]], [], ""],
	["a11_uair", "montsaintmichel", 14, 0, 60, [[4, 9, J, 0, 0, 0], [14, 17, A, 0, -80, 0]], [], "jarl_low"],
	["a12_dair", "montsaintmichel", 8, 70, 60, [[5, 8, A, 0, 80, 0]], [], "jarl"],
	["a13_bend", "montsaintmichel", 44, 0, 110, [[8, 60, B, 0, 0, 0]], [], "jarl"],
	["a14_tap", "montsaintmichel", 44, 0, 60, [[8, 11, B, 0, 0, 0]], [], "jarl"],
	["a15_saluki", "montsaintmichel", 90, 0, 70, [[8, 11, B, 127, 0, 0]], [], "jarl"],
	["a16_saker", "montsaintmichel", 100, 0, 90, [[8, 32, B, 127, 0, 0]], [], "jarl"],
	["a17_lion", "montsaintmichel", 60, 0, 120, [[8, 70, B, 127, 0, 0]], [], "jarl"],
	["a18_upb", "montsaintmichel", 60, 0, 80, [[8, 11, B, 0, -127, 0], [32, 35, A, 0, 0, 0]], [], "jarl"],
	["a19_vault", "montsaintmichel", 44, 0, 70, [[8, 11, B, 0, 127, 0]], [], "jarl"],
	["a20_getup", "montsaintmichel", 40, 0, 60, [], [], "getup"],
	["b1_fsmash", "colosseum", 44, 0, 130, [[8, 80, Z, 0, 0, 4]], [], "jarl"],
	["b2_usmash", "colosseum", 14, 0, 120, [[8, 70, Z, 0, 0, 1]], [], "jarl"],
	["b3_lion", "colosseum", 60, 0, 120, [[8, 70, B, 127, 0, 0]], [], "jarl"],
	["c1_fsmash", "montsaintmichel", 44, 0, 130, [[8, 80, Z, 0, 0, 4]], [], "jarlsimple"],
	["c2_lion", "montsaintmichel", 60, 0, 120, [[8, 70, B, 127, 0, 0]], [], "jarlsimple"],
	["c3_dsmash", "montsaintmichel", 40, 0, 110, [[8, 50, Z, 0, 0, 2]], [], "jarlsimple"],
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

## Pieces drawn, and world px covered by all pictures.
func _cost(scene: String, n: int) -> void:
	var m: MoveFx = game.effects.moving
	var pieces := 0
	var area := 0.0
	for b: Dictionary in m._bursts:
		var s: Dictionary = m.sheets[b.rule.sheet]
		if b.rule.has("spirit"):
			var made := Spirit.mesh(s, m.spirits[b.rule.spirit], b.duplicate(), [], MoveFx._rich())
			pieces += made[0].size() / 6
			for k in range(0, made[0].size(), 3):
				area += absf((made[1][made[0][k + 1]] - made[1][made[0][k]]).cross(made[1][made[0][k + 2]] - made[1][made[0][k]])) / 2.0
		elif b.rule.has("grains"):
			pieces += b.get("bits", []).size() * (1 + int(m.grains[b.rule.grains].get("tail", 0)))
		else:
			var k := 0
			while k < b.rule.ticks.size() - 2 and b.age >= int(b.rule.ticks[k + 1]):
				k += 1
			pieces += 1
			area += float(s.rects[k][2]) * s.rects[k][3] * s.px * s.px / 4.0
	if n == 1:
		print("SHEET ", m.sheets.im_ftilt.tex.get_size(), " format ", m.sheets.im_ftilt.tex.get_image().get_format(), " table ", m.sheets.im_fsmash.table)
	print("COST ", scene, " ", n, " ", pieces, " ", int(area))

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
		game.picks[0] = "immortal"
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
		Replays.play = {"fighters": ["immortal", game.picks[1]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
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
			_cost(sc[0], n)
			if n == 0:
				continue
			spot = spot.lerp(Vector2(clampi((me.x + g.x) / 2, me.x - 30 * S, me.x + 30 * S), me.y + 20 * S if me.y > sim.stage.floor_y else mini(me.y + 20 * S, sim.stage.floor_y)) / S, 0.15)
			var pic := root.get_texture().get_image()
			var mid: Vector2 = game.effects.get_global_transform_with_canvas() * spot * pic.get_width() / 960.0
			if sc[7] in ["fin", "full"]:
				pic.shrink_x2()
				pic.save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
			elif pic.get_width() == 1920:
				var box := Rect2i(clampi(int(mid.x) - 480, 0, 960), clampi(int(mid.y) - 440, 0, 540), 960, 540)
				pic.get_region(box).save_jpg("res://_film/out/%s/%03d.jpg" % [sc[0], n], 0.95)
	quit()
