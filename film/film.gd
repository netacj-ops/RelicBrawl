extends SceneTree
## The Highlander against the Jaguar on Mont-Saint-Michel: all he can do, one scene a move, at normal speed. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const ME := "knight"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["h10", 41, 0, 0, 125, "monk"], ["h34", 41, 0, 0, 155, "huscarl"], ["h75", 41, 0, 0, 205, "chief"], ["h125", 41, 0, 0, 270, "monk"]]

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, me: Fighter) -> int:
	return InputFrame.pack(B, 0, 0) if t >= 8 and t < 8 + int(name.substr(1)) else N

## The Jaguar stands still but for the blow into the counter.
func _foe(name: String, t: int) -> int:
	return InputFrame.pack(A, 0, 0) if (name == "counter" and t in [18, 19]) or (name == "counter_air" and t in [4, 5]) else N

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
	var shown := 0
	for scene: Array in SCENES:
		var name: String = scene[0]
		game._set_stage("montsaintmichel" if name in ["h10", "h75"] else "colosseum")
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = ME
		game.picks[1] = scene[5]
		Engine.time_scale = 1.0
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		var me: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = scene[2 + i]
			f.x = middle + (-40 + i * int(scene[1])) * S * (1 if true else -1)
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = (1 - 2 * i) * (1 if true else -1)
		if int(scene[1]) >= 200:  # room to move
			me.x = sim.stage.floor_left + 40 * S
			foe.x = sim.stage.floor_right - 25 * S
		if name == "steps_ledge":  # beside the stage and under its edge, no jump left
			me.x = sim.stage.floor_left - 70 * S
			me.y = sim.stage.floor_y + 60 * S
			me.ground = -1
			me.state = Fighter.State.AIR
			me.jumps_left = 0
		foe.percent = 30000
		if name == "win":
			foe.lives = 1
			foe.percent = 170000
		game.camera.reset(sim)
		Engine.time_scale = 1.0 if true else 0.5
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": [ME, scene[5]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		print("FILM scene ", name, " from %.1f s" % (shown / 60.0))
		var last := ""
		var most: int = scene[4]
		for n in most:
			var t: int = Replays.at
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= t:
				all.append(_press(name, all.size() / 2, me))
				all.append(_foe(name, all.size() / 2))
			Replays.play.inputs = all
			await process_frame
			shown += 1
			var now := "%s | %s" % [_doing(me), _doing(foe)]
			if now != last:
				print("  ", t, " ", now, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S, " foe ", foe.percent / 1000, " % won ", sim.winner())
			last = now
	quit()
