extends SceneTree
## Blackbeard's drawings so far, the monkey on him: at normal speed, nothing written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const ME := "pirate"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["stand", 200, 0, 0, 420], ["walk", 200, 0, 0, 150], ["run", 200, 0, 0, 160], ["jump", 200, 0, 0, 115],
	["monkey", 110, 0, 0, 290], ["monkey_walk", 110, 0, 0, 280], ["monkey_air", 120, 60, 0, 110], ["fsmash", 36, 0, 0, 100], ["fsmash_alone", 200, 0, 0, 80], ["usmash", 14, 0, 0, 90], ["usmash_alone", 200, 0, 0, 85], ["uair", 8, 50, 90, 60],
	["fair", 32, 60, 60, 70], ["fair_low", 18, 62, 36, 80], ["dair_alone", 200, 90, 0, 80], ["dair", 8, 90, 40, 80], ["roll_f", 40, 0, 0, 60], ["roll_b", 60, 0, 0, 60]]

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, _me: Fighter) -> int:
	var on: bool = t >= 8 and t < 11
	match name:
		"run", "dark_run": return InputFrame.pack(0, 127, 0) if t >= 8 and t < 62 else (InputFrame.pack(0, -127, 0) if t >= 62 and t < 118 else N)
		"jump": return InputFrame.pack(InputFrame.JUMP, 70, 0) if (t >= 8 and t < 28) or (t >= 40 and t < 56) else N
		"jump_back": return InputFrame.pack(InputFrame.JUMP, -90, 0) if t >= 8 and t < 26 else (InputFrame.pack(0, 0, 127) if t >= 44 and t < 48 else N)
		"roll_f": return InputFrame.pack(InputFrame.SHIELD, 127 if t >= 12 else 0, 0) if t >= 8 and t < 16 else N
		"roll_b": return InputFrame.pack(InputFrame.SHIELD, -127 if t >= 12 else 0, 0) if t >= 8 and t < 16 else N
		"spot": return InputFrame.pack(InputFrame.SHIELD, 0, 127 if t >= 12 else 0) if t >= 8 and t < 16 else N
		"air_dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 4 and t < 7 else N
		"duck_shield": return InputFrame.pack(0, 0, 110) if t >= 8 and t < 40 else (InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 52 and t < 90 else N)
		"fsmash", "fsmash_alone": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else N
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else N
		"usmash_alone": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if t >= 8 and t < 32 else N
		"uair", "uair_alone": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if t >= 2 and t < 5 else N
		"fair", "fair_alone", "fair_low": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if t >= 2 and t < 5 else N
		"walk": return InputFrame.pack(0, mini(30 + (t - 8) * 8, 100), 0) if t >= 8 and t < 135 else N
		"dair", "dair_alone": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if t >= 2 and t < 5 else N
		"monkey_walk": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if on else (InputFrame.pack(0, -mini(30 + (t - 150) * 8, 100), 0) if t >= 150 and t < 250 else N)
		"monkey_air": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if t >= 2 and t < 5 else N
		"monkey": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if on else N
	return N

func _foe(name: String, t: int) -> int:
	match name:
		"hit_light": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 10 and t < 12 else N
		"hit_low": return InputFrame.pack(InputFrame.ATTACK if t >= 14 else 0, 0, 100) if t >= 6 and t < 16 else N
		"hit_heavy": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if t >= 8 and t < 11 else N
		"duck_shield": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 58 and t < 60 else N
	return N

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
		if name == "dark_stand":
			game._set_stage("swamp")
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
		me.percent = 40000 if name == "hit_heavy" else 0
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
			if n == most / 3 or n % 24 == 12 or (name.begins_with("fsmash") or name.begins_with("uair") or name.begins_with("usmash") or name.begins_with("fair") or name.begins_with("dair")) and n % 4 == 0 or (name.begins_with("monkey") or name == "walk") and (n < 50 and n % 4 == 0 or n > 100 and n % 6 == 0):
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [name, n])
	quit()
