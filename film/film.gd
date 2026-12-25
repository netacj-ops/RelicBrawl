extends SceneTree
## The Jaguar against the Knight, one scene a move, its name on the picture: to find sliding feet, jumps in size and wrong places.
## match=2400: instead of the scenes so many ticks of a real match, the computer in both, no text.
## Game arguments: stage=colosseum players=2; only=nspecial,uspecial: just these.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## [name, gap to the foe in px, height above the floor, ticks]
const SCENES := [["walk", 300, 0, 170], ["run_skid_turn", 300, 0, 130], ["jump_doublejump_land", 300, 0, 170], ["shield_rolls", 200, 0, 130],
	["grab_pummel_fthrow", 24, 0, 130], ["grab_bthrow", 24, 0, 100], ["grab_uthrow", 24, 0, 100], ["grab_dthrow", 24, 0, 100],
	["jab1_2_3", 34, 0, 95], ["ftilt", 48, 0, 55], ["utilt", 24, 0, 80], ["dtilt", 34, 0, 50], ["dash_attack", 110, 0, 110],
	["fsmash", 50, 0, 85], ["usmash", 8, 0, 70], ["dsmash", 28, 0, 70],
	["nair", 40, 0, 65], ["fair", 40, 0, 65], ["bair", -36, 0, 65], ["uair", 90, 0, 65], ["dair", 14, 70, 75],
	["nspecial", 110, 0, 160], ["nspecial_air", 100, 50, 100], ["sspecial", 56, 0, 80], ["sspecial_air", 40, 60, 75],
	["uspecial_catch", 50, 0, 130], ["uspecial_ledge", 0, 0, 130], ["dspecial", 40, 0, 130], ["dspecial_air", 10, 90, 80], ["taunt", 120, 0, 215],
	["shield_up_hold_drop", 200, 0, 90], ["pivot_grab", -16, 0, 130], ["fsmash_full_charge", 50, 0, 150], ["dair_land", 200, 70, 75], ["nair_hits", 28, 20, 70],
	["uspecial_ledge_right", 0, 0, 130], ["leaping_grab_air", 35, 60, 150], ["ledge_attack", 0, 0, 110], ["dair_fast_fall", 200, 150, 80],
	["chain_miss", 250, 0, 100], ["chain_catch_full", 115, 0, 130], ["climb_far_left", 0, 0, 130], ["climb_far_right", 0, 0, 130]]

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, sim: Sim) -> int:
	var on: bool = t >= 10 and t < 13
	var me: Fighter = sim.fighters[0]
	if name.begins_with("grab"):
		if on:
			return InputFrame.pack(InputFrame.GRAB, 0, 0)
		if me.state != Fighter.State.GRAB_HOLD:
			return N
		if name.contains("pummel") and t < 50:
			return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t % 24 < 2 else N
		var way: String = name.get_slice("_", name.get_slice_count("_") - 1)
		return InputFrame.pack(0, {"fthrow": 127, "bthrow": -127}.get(way, 0), {"uthrow": -127, "dthrow": 127}.get(way, 0))
	match name:
		"walk": return InputFrame.pack(0, 60, 0) if t >= 10 and t < 90 else (InputFrame.pack(0, -60, 0) if t >= 110 and t < 150 else N)
		"run_skid_turn": return InputFrame.pack(0, 127, 0) if t >= 10 and t < 50 else (InputFrame.pack(0, -127, 0) if t >= 75 and t < 100 else N)
		"jump_doublejump_land": return InputFrame.pack(InputFrame.JUMP, 40, 0) if (t >= 10 and t < 30) or (t >= 34 and t < 50) else N
		"shield_rolls":
			if t >= 10 and t < 100:
				return InputFrame.pack(InputFrame.SHIELD, 127 if t in [35, 36, 37] else (-127 if t in [75, 76, 77] else 0), 0)
			return N
		"jab1_2_3": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 10 and t < 60 and (t - 10) % 12 < 2 else N
		"ftilt": return InputFrame.pack(InputFrame.ATTACK if t >= 14 else 0, 60, 0) if t >= 8 and t < 16 else N
		"utilt": return InputFrame.pack(InputFrame.ATTACK, 0, -50) if on else N
		"dtilt": return InputFrame.pack(InputFrame.ATTACK if t >= 16 else 0, 0, 100) if t >= 8 and t < 30 else N
		"dash_attack": return InputFrame.pack(InputFrame.ATTACK if t >= 19 else 0, 127, 0) if t >= 10 and t < 22 else N
		"fsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else N
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else N
		"dsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else N
		"nair", "fair", "bair", "uair":
			if t >= 5 and t < 14:
				return InputFrame.pack(InputFrame.JUMP, 0, 0)
			if t >= 18 and t < 21:
				return InputFrame.pack(InputFrame.ATTACK, {"fair": 100, "bair": -100}.get(name, 0), -100 if name == "uair" else 0)
			return N
		"dair": return InputFrame.pack(InputFrame.ATTACK, 0, 100) if t < 3 else N
		"nspecial": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if t >= 10 and t < 40 else N
		"nspecial_air": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if t < 3 else N
		"sspecial": return InputFrame.pack(InputFrame.SPECIAL, 127, 0) if on else N
		"sspecial_air": return InputFrame.pack(InputFrame.SPECIAL, 127, 0) if t < 3 else N
		"uspecial_catch": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t < 3 else N
		"chain_miss", "chain_catch_full": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t >= 5 and t < 8 else N
		"climb_far_left", "climb_far_right":
			var home := 1 if name.ends_with("left") else -1
			return InputFrame.pack(InputFrame.SPECIAL, 60 * home, -127) if t >= 8 and t < 10 else (InputFrame.pack(0, 127 * home, 0) if t < 40 else N)
		"leaping_grab_air": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if t < 3 else N
		"ledge_attack": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if me.state == Fighter.State.LEDGE_HANG and me.state_frame in [30, 31] else N
		"dair_fast_fall": return InputFrame.pack(InputFrame.ATTACK, 0, 100) if t < 3 else (InputFrame.pack(0, 0, 127) if t % 10 in [2, 3, 4, 5] else N)
		"uspecial_ledge", "uspecial_ledge_right": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t >= 1 and t < 4 else N
		"dspecial": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if on else N
		"dspecial_air": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if t < 3 else N
		"shield_up_hold_drop": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 10 and t < 60 else N
		"pivot_grab":
			if me.state == Fighter.State.GRAB_HOLD:
				return InputFrame.pack(0, 127 * me.facing, 0)
			if t >= 10 and t < 14:  # a dash away from him, the grab, and the stick back at once
				return InputFrame.pack(InputFrame.GRAB if t == 13 else 0, 127, 0)
			return InputFrame.pack(InputFrame.GRAB, -127, 0) if t in [14, 15, 16] else N
		"fsmash_full_charge": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if t >= 10 and t < 110 else N
		"dair_land": return InputFrame.pack(InputFrame.ATTACK, 0, 100) if t < 3 else N
		"nair_hits": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t < 3 else N
		"taunt": return InputFrame.pack(InputFrame.TAUNT, 0, 0) if on else N
	return N

func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 100
	var label := Label.new()
	label.position = Vector2(12, 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)
	root.add_child(layer)
	for k in 3:
		await process_frame
	game._close_menu()
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("match="):
			label.hide()
			await _match(int(a.trim_prefix("match=")))
			quit()
			return
	for scene: Array in SCENES:
		var name: String = scene[0]
		if not only.is_empty() and not name in only:
			continue
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = "jaguar"
		game.picks[1] = "knight"
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.state = Fighter.State.IDLE
			f.x = middle + (-40 + i * int(scene[1])) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.facing = 1 - 2 * i
		var me: Fighter = sim.fighters[0]
		if int(scene[1]) >= 200 and int(scene[2]) == 0:  # room to move
			me.x = sim.stage.floor_left + 70 * S
			sim.fighters[1].x = sim.stage.floor_right - 30 * S
		if int(scene[2]) > 0:
			me.y -= int(scene[2]) * S
			me.ground = -1
			me.state = Fighter.State.AIR
		if name == "uspecial_ledge":  # beside the floor, under its edge
			me.x = sim.stage.floor_left - 45 * S
			me.y = sim.stage.floor_y + 30 * S
			me.ground = -1
			me.state = Fighter.State.AIR
			sim.fighters[1].x = middle + 60 * S
		if name == "uspecial_ledge_right":  # the same at the other side
			me.x = sim.stage.floor_right + 45 * S
			me.y = sim.stage.floor_y + 30 * S
			me.facing = -1
			me.ground = -1
			me.state = Fighter.State.AIR
			sim.fighters[1].x = middle - 60 * S
			sim.fighters[1].facing = 1
		if name.begins_with("climb_far"):  # 120 px outside, level with the floor, no jump left
			var out := -1 if name.ends_with("left") else 1
			me.x = (sim.stage.floor_left if out < 0 else sim.stage.floor_right) + out * 120 * S
			me.facing = -out
			me.jumps_left = 0
			me.ground = -1
			me.state = Fighter.State.AIR
			sim.fighters[1].x = middle - out * 60 * S
			sim.fighters[1].facing = out
		if name == "ledge_attack":  # he falls past the edge, takes hold and strikes from there
			me.x = sim.stage.floor_left - 14 * S
			me.y = sim.stage.floor_y - 5 * S
			me.ground = -1
			me.state = Fighter.State.AIR
			sim.fighters[1].x = sim.stage.floor_left + 40 * S
			sim.fighters[1].facing = -1
		if name in ["uspecial_catch", "leaping_grab_air"]:  # the chain is thrown up ahead: the foe hangs there
			sim.fighters[1].y -= (75 if name == "uspecial_catch" else 85) * S
			sim.fighters[1].ground = -1
			sim.fighters[1].state = Fighter.State.AIR
		var held := 0
		if name == "chain_catch_full":  # held in the air at the chain's end, until it takes him
			sim.fighters[1].y -= 140 * S
			sim.fighters[1].ground = -1
			sim.fighters[1].state = Fighter.State.AIR
			held = sim.fighters[1].y
		sim.fighters[1].percent = 30000
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": ["jaguar", "knight"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		print("FILM scene ", name)
		var last := ""
		var most: int = int(scene[3])
		var shot := false
		while Replays.at < most:
			var t: int = Replays.at
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= t:
				all.append(_press(name, all.size() / 2, sim))
				all.append(N)
			Replays.play.inputs = all
			if held != 0 and sim.fighters[1].state == Fighter.State.AIR and me.state == Fighter.State.SPECIAL or held != 0 and t < 8:
				sim.fighters[1].y = held
				sim.fighters[1].vy = 0
			await process_frame
			var now := _doing(me)
			label.text = "%s   tick %d\n%s %d" % [name, t, now, me.state_frame]
			if now != last:
				print("  ", t, " ", now, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S, " foe ", sim.fighters[1].percent / 1000, " %")
			last = now
			if not shot and t >= most / 3:
				shot = true
				root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	quit()

func _match(most: int) -> void:
	game._seed_given = true
	game.seed_value = 3
	game.count = 2
	game.picks[0] = "jaguar"
	game.picks[1] = "knight"
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game.camera.reset(sim)
	game._ticks = 99999
	Replays.play = {"fighters": ["jaguar", "knight"], "names": ["CPU", "CPU"], "cpus": [false, false], "inputs": PackedInt32Array()}
	Replays.play_sim = sim
	Replays.at = 0
	var last := ["", ""]
	while Replays.at < most and sim.winner() == -1:
		var t: int = Replays.at
		var all: PackedInt32Array = Replays.play.inputs
		while all.size() / 2 <= t:
			for i in 2:
				all.append(Bot.think(sim, i, Bot.Mode.FIGHT, 9))
		Replays.play.inputs = all
		await process_frame
		for i in 2:
			var now := _doing(sim.fighters[i])
			if now != last[i]:
				print("MATCH ", t, " ", ["jaguar", "knight"][i], " ", now, " ", sim.fighters[i].percent / 1000, "% lives ", sim.fighters[i].lives)
			last[i] = now
