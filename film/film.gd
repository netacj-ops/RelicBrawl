extends SceneTree
## The Impi in a match, his drawings so far.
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
const V := "impi"
const SCENES := [
	["a_skull", M, 46, 0, 110, [[4, 6, B, 0, 127, 0], [36, 38, A, 0, 0, 0]], [], "behind", V, "knight"],
	["b_air", M, 48, 40, 60, [[2, 4, B, 127, 0, 0]], [], "air", V, "knight"],
	["c_two_spears", M, 130, 0, 90, [[8, 10, B, 0, 0, 0]], [], "guards", V, "knight"],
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

## The full spear: old and new start, on and beside the floor, near and far.
func _spear() -> void:
	for at: Array in [[28, -28], [41, -36]]:
		for put: Array in [[60, 160], [120, 180], [120, 220], [120, 270], [120, 330]]:
			for foe: String in ["knight", "chief", "shinobi"]:
				var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([V, foe]))
				sim.start_left = 0
				for i in 2:
					var f: Fighter = sim.fighters[i]
					f.spawn(0, 0)
					f.x = put[i] * S
					f.y = sim.stage.floor_y
					f.ground = 0
					f.state = Fighter.State.IDLE
					f.facing = 1 - 2 * i
				var me: Fighter = sim.fighters[0]
				var mv: Moves.Move = me._moves.get_move(me._moves.names.find("nspecial"))
				mv.shot_x = at[0]
				mv.shot_y = at[1]
				var hits := 0
				var way := []
				for n in 150:
					sim.step(PackedInt32Array([InputFrame.pack(B, 0, 0) if n < 90 else N, N]))
					hits += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "hit").size()
					if n in [0, 1, 2, 60, 95] or (me.shot != 0 and me.shot_age == 1):
						way.append([n, me.x / S, me.ground, me.state, me.shot_x / S, me.shot_y / S])
				print("SPEAR from %s, he %d foe %d %s: %d hits, %d; %s" % [at, put[0], put[1], foe, hits, sim.fighters[1].percent, way])
				mv.shot_x = 41
				mv.shot_y = -36


## Each stretch in which a ghost stands behind the foe: does he call, and if not, what kept him.
func _calls() -> void:
	var all := {}
	for m in 20:
		var foe: String = ["ronin", "knight", "medjay", "chief", "huscarl", "monk", "shinobi"][m % 7]
		var sim := Sim.new(2, m + 1, 3, Tuning.from_file(), null, PackedStringArray([V, foe]), ["", "fjord", "causeway", "oldstones"][m % 4])
		sim.start_left = 0
		var f: Fighter = sim.fighters[0]
		var t: Fighter = sim.fighters[1]
		var on := false
		var free := 0
		var called := false
		for n in 5400:
			if sim.winner() != -1:
				break
			var press: int = Bot.think(sim, 0, Bot.Mode.FIGHT, 9)
			var now: bool = Horns.out(f) > 0 and Bot._between(f, t)
			if now:
				var can: bool = (f.state in Bot.ACT_STATES or f.state in [Fighter.State.AIR, Fighter.State.DASH, Fighter.State.SKID]) and not t.intangible() and f.hitlag == 0 and f.x > sim.stage.floor_left and f.x < sim.stage.floor_right
				free += int(can)
				if not can:
					var why := "busy %s %s" % [Fighter.State.keys()[f.state], "foe safe" if t.intangible() else ""]
					all[why] = all.get(why, 0) + 1
			elif on:
				var kind := "stretch, called" if called else ("stretch, never free" if free == 0 else "stretch, free %d, no call" % free)
				all[kind] = all.get(kind, 0) + 1
				free = 0
				called = false
			on = now
			sim.step(PackedInt32Array([press, Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
			called = called or (f.state == Fighter.State.SPECIAL and f._moves.names[f.move] == "horns_call")
	print("CALLS ", all)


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
	_spear()
	_calls()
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
			"ghosts":
				for q in 2:
					Horns._keep(me, q, PackedInt32Array([g.x + (60 + 30 * q) * S, me.y, 400, 0, 0, -1, 0, 0]))
			"behind":
				Horns._keep(me, 0, PackedInt32Array([g.x + 104 * S, me.y, 400, 0, 0, -1, 0, 0]))
				Horns._keep(me, 1, PackedInt32Array([g.x + 124 * S, me.y, 400, 0, 0, -1, 0, 0]))
			"guards":
				Horns._keep(me, 0, PackedInt32Array([g.x + 70 * S, me.y, 400, 0, 0, -1, 0, 0]))
				Horns._keep(me, 1, PackedInt32Array([me.x - 30 * S, me.y, 400, 0, 0, 1, 0, 0]))
			"two":
				sim.fighters[2].x = me.x + 28 * S
				sim.fighters[2].y -= 62 * S
				sim.fighters[2].ground = -1
				sim.fighters[2].state = Fighter.State.AIR
			"r0", "r1", "r2", "r3":
				me.charges = Fighter.CHARGES - int(String(sc[7])[1])
			"horse":
				me.x = sim.stage.floor_left + 40 * S
				g.x = me.x + int(sc[2]) * S
				me.charges = Fighter.CHARGES - 2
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
			print("T ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " ", me.state_frame, " drawn ", fp.shown, " x ", snappedf(me.x / float(S), 0.1), " y ", (me.y - sim.stage.floor_y) / S, " gap ", snappedf(absi(g.x - me.x) / float(S), 0.1), " foe ", Fighter.State.keys()[g.state], " ", g.percent / 1000)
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
