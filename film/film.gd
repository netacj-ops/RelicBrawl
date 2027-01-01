extends SceneTree
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const H := InputFrame.SHIELD
const BOXES := true
## name, move ("" = by presses), gap to the foe, his height, ticks, presses [from, to, buttons, x, y], setup, stills (his frame in the move, or the tick when negative)
const SCENES := [
	["jab1", "jab1", -95, 0, 70, [], "", [5]],
	["jab2", "jab2", -95, 0, 70, [], "", [5]],
	["jab3", "jab3", -95, 0, 70, [], "", [6]],
	["ftilt", "ftilt", -95, 0, 70, [], "", [9]],
	["utilt", "utilt", -95, 0, 70, [], "", [6, 8]],
	["dtilt", "dtilt", -95, 0, 70, [], "", [6]],
	["dash_attack", "dash_attack", -95, 0, 70, [], "", [8, 12]],
	["fsmash", "fsmash", -95, 0, 70, [], "", [18, 29]],
	["usmash", "usmash", -95, 0, 70, [], "", [14, 16, 18]],
	["dsmash", "dsmash", -95, 0, 70, [], "", [15]],
	["getup_attack", "getup_attack", -95, 0, 70, [], "", [19, 24]],
	["uspecial", "uspecial", -95, 0, 70, [], "", [7, 9]],
	["nair", "nair", -95, 110, 70, [], "", [7, 14]],
	["fair", "fair", -95, 110, 70, [], "", [9, 11]],
	["bair", "bair", -95, 110, 70, [], "", [10]],
	["uair", "uair", -95, 110, 70, [], "", [8, 14]],
	["dair", "dair", -95, 110, 70, [], "", [14]],
	["sspecial_air", "sspecial_air", -95, 110, 70, [], "", [9]],
	["toss_dive", "toss_dive", -95, 110, 70, [], "", [8]],
	["stampede_leap", "stampede_leap", -95, 110, 70, [], "", [21]],
	["spear", "nspecial", -95, 0, 40, [], "shot", [-22]],
	["ram3", "", -95, 0, 60, [[40, 42, A, 0, 0]], "start_sspecial", [-45]],
	["herd", "", -95, 0, 70, [[40, 42, H, 0, 0]], "start_herd", [-46, -52, -58]],
	["runners", "horns_call", -95, 0, 50, [], "far_ghosts", [-37, -41]],
	["crouch", "", -95, 0, 24, [[0, 24, 0, 0, 127]], "", [-20]],
	["lying", "", -95, 0, 16, [], "lying", [-12]],
	["hanging", "", -95, 0, 14, [], "ledge", [-10]],
	["grab", "", -95, 0, 14, [[2, 4, InputFrame.GRAB, 0, 0]], "", [-9]]
]
var game: Node

func _init() -> void:
	_run()

func _press(keys: Array, t: int) -> int:
	var press := N
	for p: Array in keys:
		if t >= p[0] and t < p[1]:
			press = InputFrame.pack(p[2], p[3], p[4], 0)
	return press

func _more() -> void:
	if not BOXES or game.sim == null:
		return
	for b in game.sim.shot_boxes(0):
		game._capsule(Vector2(b[0], b[1]) / S, Vector2(b[2], b[3]) / S, float(b[4]) / S, Color(1.0, 0.6, 0.0), true)
	for g in Horns.blows(game.sim, 0):
		for b in g.boxes:
			game._capsule(Vector2(b[0], b[1]) / S, Vector2(b[2], b[3]) / S, float(b[4]) / S, Color(1.0, 0.6, 0.0), true)
	for k in 2:
		var h: PackedInt32Array = Horns.read(game.sim.fighters[0], k)
		if not h.is_empty():
			game._capsule(Vector2(h[0], h[1] - Horns.BODY[0]) / S, Vector2(h[0], h[1] - Horns.BODY[1]) / S, float(Horns.BODY[2]) / S, Color(0.3, 1.0, 0.5), false)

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
	game.over.draw.connect(_more)
	for sc: Array in SCENES:
		game._set_stage("montsaintmichel")
		game._seed_given = true
		game.seed_value = 3
		var row: bool = sc[6] == "row"
		var who: Array = ["knight", "huscarl", "impi", "ronin", "legionary", "monk"] if row else ["impi", "huscarl"]
		game.count = who.size()
		for i in who.size():
			game.picks[i] = who[i]
		root.size = Vector2i(1920, 1080)
		Lighting.only = Lighting.FULL
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		Training.boxes = BOXES
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in who.size():
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = sc[3] if i == 0 else 0
			f.x = middle + ((i * 2 - 5) * 26 if row else i * int(sc[2])) * S
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 if row or i == 0 else -1
			f.invuln = 0
			f.percent = 0
		var me: Fighter = sim.fighters[0]
		if sc[6] == "start_herd" or sc[6] == "start_sspecial":
			me.x -= 110 * S
		var g: Fighter = sim.fighters[1]
		match sc[6]:
			"ghosts":
				for k in 2:
					Horns._keep(me, k, PackedInt32Array([me.x + [-60, 60][k] * S, me.y, 400, 0, 0, 1 - 2 * k, 0, 0]))
			"far_ghosts":
				for k in 2:
					Horns._keep(me, k, PackedInt32Array([me.x + [-150, -110][k] * S, me.y, 400, 0, 0, 1, 0, 0]))
			"shut":
				for k in 2:
					Horns._keep(me, k, PackedInt32Array([g.x + [-70, 70][k] * S, me.y, 400, 0, 0, 1 - 2 * k, 0, 0]))
			"lying":
				me._enter(Fighter.State.KNOCKDOWN)
				me.stun = 220
			"ledge":
				me.ground = -1
				me.x = sim.stage.ledge_x(1)
				me.y = sim.stage.floor_y + 30 * S
				me.facing = -1
				me.ledge = 1
				me._enter(Fighter.State.LEDGE_HANG)
				g.x = sim.stage.floor_right - 120 * S
		if sc[6] == "start_sspecial" or sc[6] == "start_herd":
			me._start_special(me._moves.names.find("sspecial"))
		elif sc[1] != "":
			if Moves.id_of(sc[1]) >= 0:
				me._start_attack(Moves.id_of(sc[1]), 1)
			else:
				me._start_special(me._moves.names.find(sc[1]))
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": who, "names": ["P1", "P2", "P3", "P4", "P5", "P6"].slice(0, who.size()), "cpus": who.map(func(_w): return false), "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var done := {}
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / who.size() <= Replays.at:
				all.append(_press(sc[5], all.size() / who.size()))
				for i in who.size() - 1:
					all.append(N)
			Replays.play.inputs = all
			DrawSize.low = false
			await process_frame
			var fp: FramePlayer = game.frames[0]
			var move: String = me._moves.names[me.move] if me.move >= 0 and me.move < me._moves.names.size() else ""
			print("T ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " ", me.state_frame, " drawn ", fp.shown, " x ", snappedf(me.x / float(S), 0.1), " foe ", Fighter.State.keys()[g.state], " ", g.percent / 1000)
			var key: int = -n if -n in sc[7] else me.state_frame
			if n > 0 and key in sc[7] and not done.has(key) and (key < 0 or move == sc[1] or sc[1] == ""):
				done[key] = true
				var pic := root.get_texture().get_image()
				var at := Vector2(me.x + me.facing * 30 * S, me.y) / S
				if f_shot(me, sc):
					at = Vector2(me.shot_x, me.shot_y + 20 * S) / S
				if sc[6] == "shut":
					at = Vector2(g.x, g.y) / S
				if row:
					at = Vector2(middle, sim.stage.floor_y) / S
				var mid: Vector2 = game.effects.get_global_transform_with_canvas() * at * pic.get_width() / 960.0
				var w: int = 1000 if not row else 1500
				var h: int = 620 if not row else 560
				var r := Rect2i(Vector2i(mid) - Vector2i(w / 2, h * 3 / 4), Vector2i(w, h)).intersection(Rect2i(Vector2i.ZERO, pic.get_size()))
				pic.get_region(r).save_png("res://_film/out/stills/%s_%s%03d.png" % [sc[0], "t" if key < 0 else "", absi(key)])
	quit()

func f_shot(me: Fighter, sc: Array) -> bool:
	return sc[6] in ["shot", "start_herd"] and me.shot != 0 and me.shot_left > 0
