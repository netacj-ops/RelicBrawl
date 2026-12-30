extends SceneTree
## The fight's blood on Smugglers' Cave, about 15 s at normal speed: a blade, a staff, an axe. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## fighters, their %, then [ticks, places (px from the floor's middle, surface), what each does]
const SCENES := [
	[["knight", "monk"], [84, 44], [
		[480, [[-250, 0], [-160, 0]], [
			[["near", 40], ["wait", 8], ["smash", 2], ["wait", 66], ["near", 44], ["wait", 6], ["tilt", 3], ["wait", 400]],
			[["wait", 255], ["rise", 1], ["near", 40], ["wait", 5], ["smash", 20], ["wait", 400]]], [84, 44]],
		[165, [[-14, 1], [10, 1]], [
			[["wait", 10], ["up", 3], ["wait", 400]],
			[["wait", 400]]], [96, 66]]]],
	[["huscarl", "knight"], [96, 52], [
		[300, [[-250, 0], [-180, 0]], [
			[["near", 42], ["wait", 8], ["tilt", 3], ["wait", 34], ["near", 40], ["wait", 8], ["down", 6], ["wait", 20], ["near", 70], ["wait", 400]],
			[["wait", 400]]], [96, 52]]]]]

var game: Node
var plan: Array = [[], []]
var since := [0, 0]


func _init() -> void:
	_run()


func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")


func _press(i: int, sim: Sim) -> int:
	if plan[i].is_empty():
		return N
	var f: Fighter = sim.fighters[i]
	var foe: Fighter = sim.fighters[1 - i]
	var way: int = 1 if foe.x > f.x else -1
	var step: Array = plan[i][0]
	var out: int = N
	var over := false
	if step[0] in ["smash", "tilt", "down", "up"] and since[i] == 0 and not f.state in [Fighter.State.IDLE, Fighter.State.WALK]:
		return N
	if step[0] == "near" and since[i] == 0 and f.state != Fighter.State.IDLE:
		return N
	since[i] += 1
	match step[0]:
		"near":
			over = absi(foe.x - f.x) <= int(step[1]) * S
			out = N if over else InputFrame.pack(0, 127 * way, 0)
		"away":
			out = InputFrame.pack(0, -127 * way, 0)
			over = since[i] >= int(step[1])
		"rise":  # up from the floor
			out = InputFrame.pack(0, 0, -127) if f.state == Fighter.State.KNOCKDOWN and since[i] % 4 < 2 else N
			over = f.state == Fighter.State.IDLE
		"wait":
			over = since[i] >= int(step[1])
		"smash":
			out = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if way > 0 else InputFrame.C_LEFT)
			over = since[i] >= int(step[1])
		"up":
			out = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
			over = since[i] >= int(step[1])
		"down":
			out = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
			over = since[i] >= int(step[1])
		"tilt":
			out = InputFrame.pack(InputFrame.ATTACK, 60 * way, 0)
			over = since[i] >= int(step[1])
	if over:
		plan[i].pop_front()
		since[i] = 0
	return out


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
	Gore.mode = Gore.FULL
	var shown := 0
	for scene: Array in SCENES:
		game._set_stage("montsaintmichel")
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = scene[0][0]
		game.picks[1] = scene[0][1]
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		game.hud.muted = true
		game._ticks = 99999
		var middle: int = 240 * S
		Replays.play = {"fighters": scene[0], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		for i in 2:
			sim.fighters[i].percent = int(scene[1][i]) * 1000
		for part: Array in scene[2]:
			for i in 2:
				var f: Fighter = sim.fighters[i]
				var lives: int = f.lives
				f.spawn(0, 0)
				f.percent = int(part[3][i]) * 1000
				f.lives = lives
				f.ground = int(part[1][i][1])
				f.x = middle + int(part[1][i][0]) * S
				f.y = sim.stage.surface_y(f.ground)
				f.state = Fighter.State.IDLE
				f.facing = 1 - 2 * i
				plan[i] = (part[2][i] as Array).duplicate()
				since[i] = 0
			game.camera.reset(sim)
			print("FILM part from %.1f s" % (shown / 60.0))
			var last := ""
			for n in int(part[0]):
				var all: PackedInt32Array = Replays.play.inputs
				while all.size() / 2 <= Replays.at:
					for i in 2:
						all.append(_press(i, sim))
				Replays.play.inputs = all
				await process_frame
				shown += 1
				for e: Dictionary in sim.events:
					if e.type == "hit":
						print("  HIT %d by %d kb %d size %d angle %d" % [shown, e.attacker, e.kb, Effects.size(e.kb, e.damage, e.hitlag, e.tags), e.angle / 100])
				var now := "%s | %s" % [_doing(sim.fighters[0]), _doing(sim.fighters[1])]
				if now != last:
					print("  ", shown, " ", now, " x ", sim.fighters[0].x / S, " ", sim.fighters[1].x / S, " % ", sim.fighters[0].percent / 1000, " ", sim.fighters[1].percent / 1000, " marks ", game.gore.marks.size(), " red ", game.gore._red)
				last = now
				if n == int(part[0]) - 1:
					root.get_texture().get_image().save_png("res://_film/out/stills/%d.png" % shown)
	quit()
