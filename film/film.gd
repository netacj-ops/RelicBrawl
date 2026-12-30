extends SceneTree
## The Highlander against the Jaguar on Mont-Saint-Michel: all he can do, one scene a move, at normal speed. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const ME := "celtic_champion"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["tap", 48, 0, 0, 80], ["half", 52, 0, 0, 130], ["full", 58, 0, 0, 205], ["shield_tap", 48, 0, 0, 80], ["shield_half", 52, 0, 0, 125], ["shield_full", 58, 0, 0, 180]]
const HELD := {"tap": 3, "half": 66, "full": 120}

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, _me: Fighter) -> int:
	return InputFrame.pack(B, 0, 0) if t >= 10 and t < 10 + HELD[name.get_slice("_", name.get_slice_count("_") - 1)] else N

func _foe(name: String, t: int) -> int:
	return InputFrame.pack(InputFrame.SHIELD, 0, 0) if name.begins_with("shield") and t >= 10 + HELD[name.trim_prefix("shield_")] - 4 and t < 10 + HELD[name.trim_prefix("shield_")] + 40 else N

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
		game._set_stage("colosseum" if SCENES.find(scene) % 2 == 0 else "montsaintmichel")
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = ME
		game.picks[1] = "knight"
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
			f.x = middle + (-40 + i * int(scene[1])) * S
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 - 2 * i
		if int(scene[1]) >= 200:  # room to move
			me.x = sim.stage.floor_left + 40 * S
			foe.x = sim.stage.floor_right - 25 * S
		if name == "steps_ledge":  # beside the stage and under its edge, no jump left
			me.x = sim.stage.floor_left - 70 * S
			me.y = sim.stage.floor_y + 60 * S
			me.ground = -1
			me.state = Fighter.State.AIR
			me.jumps_left = 0
		foe.percent = 0
		if name == "win":
			foe.lives = 1
			foe.percent = 170000
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": [ME, "knight"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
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
			if n in [12 + HELD[name.get_slice("_", name.get_slice_count("_") - 1)] / 2, 9 + HELD[name.get_slice("_", name.get_slice_count("_") - 1)], 9 + HELD[name.get_slice("_", name.get_slice_count("_") - 1)] + 13, 9 + HELD[name.get_slice("_", name.get_slice_count("_") - 1)] + 20]:
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [name, n])
	quit()
