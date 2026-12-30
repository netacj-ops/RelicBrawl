extends SceneTree
## Blackbeard's charged monkey. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const J := InputFrame.JUMP
const H := InputFrame.SHIELD
const Z := InputFrame.SMASH
## name, stage, gap, height, ticks, presses [from, to, buttons, x, y], stills at these ticks, the foe's presses
const SCENES := [
	["warm", "castle", 90, 0, 40, [], [], []],
	["tap", "castle", 100, 0, 150, [[10, 12, B, 0, 0]], [22, 30], []],
	["half", "castle", 130, 0, 190, [[10, 53, B, 0, 0]], [25, 34, 40, 46, 52, 60], []],
	["full", "castle", 190, 0, 260, [[10, 100, B, 0, 0]], [36, 60, 76, 84, 88, 94, 98, 104, 108, 112, 116, 124, 170], []],
	["air_tap", "fjord", 100, 80, 130, [[4, 6, B, 0, 0]], [], []],
	["air_full", "fjord", 150, 0, 230, [[4, 14, J, 0, 0], [26, 100, B, 0, 0]], [50, 70, 92], []],
	["block", "castle", 170, 0, 210, [[10, 90, B, 0, 0]], [110], [[60, 150, H, 0, 0]]],
	["struck", "castle", 36, 0, 130, [[10, 100, B, 0, 0]], [66], [[58, 60, A, 0, 0]]],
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
		game.picks[0] = "pirate"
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
		Replays.play = {"fighters": ["pirate", "knight"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var done := {}
		var last := ""
		var lens: Transform2D
		for n in int(sc[4]):
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				var t: int = all.size() / 2
				var press := N
				for p: Array in sc[5]:
					if t >= p[0] and t < p[1]:
						press = InputFrame.pack(p[2], p[3], p[4])
				var his := N
				for p: Array in sc[7]:
					if t >= p[0] and t < p[1]:
						his = InputFrame.pack(p[2], p[3], p[4])
				all.append(press)
				all.append(his)
			Replays.play.inputs = all
			await process_frame
			var move: String = me._moves.names[me.move] if me.move >= 0 and me.move < me._moves.names.size() and me.state in [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL] else ""
			var g: Fighter = sim.fighters[1]
			if n % 6 == 0:
				print("AT ", sc[0], " ", n, " ", me.state_frame, " c", me.charge, " shot ", me._moves.names[me.shot] if me.shot > 0 else "-", " ", me.shot_age, " ahead ", (me.shot_x - me.x) / S, " foe ", (g.x - me.x) / S, " up ", (sim.stage.floor_y - g.y) / S, " ", g.percent)
			if move != last:
				print("FILM ", sc[0], " ", n, " ", Fighter.State.keys()[me.state], " ", move, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S)
				last = move
			for at: int in sc[6]:
				if n >= at and not done.has(at):
					done[at] = true
					var im := root.get_texture().get_image()
					var on: Vector2 = game.effects.get_global_transform_with_canvas() * (Vector2(me.x, me.y) / S) if "effects" in game else Vector2(im.get_size()) / 2.0
					print("STILL ", sc[0], " ", at, " ", on, " ", im.get_size())
					im.save_png("res://_film/out/stills/%s_%02d.png" % [sc[0], at])
	quit()
