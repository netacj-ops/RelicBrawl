extends SceneTree
## The Highlander against the Jaguar on Mont-Saint-Michel: all he can do, one scene a move, at normal speed. Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const ME := "celtic_champion"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["walk", 250, 0, 0, 170], ["run", 250, 0, 0, 125], ["jumps", 200, 0, 0, 120],
	["jab1_2_3", 30, 0, 0, 105], ["ftilt", 46, 0, 0, 80], ["utilt", 22, 0, 0, 90], ["dtilt", 34, 0, 0, 70], ["dash_attack", 120, 0, 0, 105],
	["fsmash", 46, 0, 0, 110], ["fsmash_held", 46, 0, 0, 150], ["usmash", 20, 0, 0, 105], ["dsmash", 26, 0, 0, 105],
	["nair", 20, 90, 90, 80], ["fair", 26, 90, 90, 80], ["bair", -22, 90, 90, 80], ["uair", 6, 60, 95, 80], ["dair", 8, 100, 40, 90],
	["grab_f", 24, 0, 0, 125], ["grab_b", 24, 0, 0, 110], ["grab_u", 24, 0, 0, 110], ["grab_d", 24, 0, 0, 115],
	["bear", 55, 0, 0, 100], ["charge", 110, 0, 0, 100], ["charge_cut", 112, 0, 0, 110], ["charge_air", 90, 70, 70, 90],
	["steps_ledge", 200, 0, 0, 150], ["steps_foe_above", 4, 30, 120, 135], ["counter", 26, 0, 0, 125], ["counter_air", 16, 100, 100, 135],
	["taunt", 160, 0, 0, 125], ["win", 46, 0, 0, 480]]

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, me: Fighter) -> int:
	var on: bool = t >= 10 and t < 13
	var early: bool = t >= 3 and t < 6
	if name.begins_with("grab"):
		if on:
			return InputFrame.pack(InputFrame.GRAB, 0, 0)
		if me.state != Fighter.State.GRAB_HOLD:
			return N
		if name == "grab_f" and t < 50:
			return InputFrame.pack(A, 0, 0) if t % 24 < 2 else N
		return InputFrame.pack(0, {"f": 127, "b": -127}.get(name.right(1), 0), {"u": -127, "d": 127}.get(name.right(1), 0))
	match name:
		"walk": return InputFrame.pack(0, 60, 0) if t >= 10 and t < 95 else (InputFrame.pack(0, -60, 0) if t >= 110 and t < 155 else N)
		"run": return InputFrame.pack(0, 127, 0) if t >= 10 and t < 50 else (InputFrame.pack(0, -127, 0) if t >= 72 and t < 98 else N)
		"jumps": return InputFrame.pack(InputFrame.JUMP, 40, 0) if (t >= 8 and t < 28) or (t >= 34 and t < 50) else N
		"jab1_2_3": return InputFrame.pack(A, 0, 0) if t >= 10 and t < 60 and (t - 10) % 12 < 2 else N
		"ftilt": return InputFrame.pack(A if t >= 14 else 0, 60, 0) if t >= 8 and t < 16 else N
		"utilt": return InputFrame.pack(A, 0, -50) if on else N
		"dtilt": return InputFrame.pack(A if t >= 16 else 0, 0, 100) if t >= 8 and t < 30 else N
		"dash_attack": return InputFrame.pack(A if t >= 19 else 0, 127, 0) if t >= 10 and t < 22 else N
		"fsmash", "win": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else N
		"fsmash_held": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if t >= 10 and t < 75 else N
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else N
		"dsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else N
		"nair": return InputFrame.pack(A, 0, 0) if early else N
		"fair": return InputFrame.pack(A, 100, 0) if early else N
		"bair": return InputFrame.pack(A, -100, 0) if early else N
		"uair": return InputFrame.pack(A, 0, -100) if early else N
		"dair": return InputFrame.pack(A, 0, 100) if early else N
		"bear": return InputFrame.pack(B, 0, 0) if on else N
		"charge": return InputFrame.pack(B, 127, 0) if on else N
		"charge_cut": return InputFrame.pack(B, 127, 0) if on else (InputFrame.pack(A, 0, 0) if me.state == Fighter.State.SPECIAL and me.state_frame in [24, 25] else N)
		"charge_air": return InputFrame.pack(B, 127, 0) if early else N
		"steps_ledge": return InputFrame.pack(B, 60, -127) if early else (InputFrame.pack(0, 127, 0) if t >= 6 and t < 110 and me.ground < 0 and me.state != Fighter.State.LEDGE_HANG else N)
		"steps_foe_above": return InputFrame.pack(B, 0, -127) if t < 3 else N
		"counter": return InputFrame.pack(B, 0, 127) if on else N
		"counter_air": return InputFrame.pack(B, 0, 127) if t < 3 else N
		"taunt": return InputFrame.pack(InputFrame.TAUNT, 0, 0) if on else N
	return N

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
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = ME
		game.picks[1] = "jaguar"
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
		foe.percent = 30000
		if name == "win":
			foe.lives = 1
			foe.percent = 170000
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": [ME, "jaguar"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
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
			if n == most / 3 or (name == "win" and n in [200, 300, 470]):
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [name, n])
	quit()
