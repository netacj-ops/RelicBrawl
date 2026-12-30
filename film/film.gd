extends SceneTree
## Blackbeard's drawings so far, the monkey on him: at normal speed, nothing written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const ME := "pirate"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["fsmash", 62, 0, 0, 85], ["usmash", 40, 0, 0, 85], ["ds_out", 80, 0, 0, 75], ["ds_full", 62, 0, 0, 135], ["jabs", 40, 0, 0, 110], ["ftilt", 60, 0, 0, 70], ["utilt", 38, 0, 0, 74], ["dtilt", 44, 0, 0, 100], ["dash_attack", 130, 0, 0, 85], ["nair", 200, 75, 0, 70], ["fair", 200, 75, 0, 70], ["bair", 200, 75, 0, 70], ["uair", 200, 75, 0, 70], ["dair", 200, 75, 0, 80], ["throw", 150, 0, 0, 75], ["high_throw", 200, 75, 0, 80], ["ss_out", 84, 0, 0, 80], ["ss_air", 44, 70, 95, 85], ["plank", 90, 0, 0, 130], ["burn", 40, 0, 0, 190], ["bottle_high", 200, 75, 0, 80], ["throw_f", 24, 0, 0, 85], ["throw_b", 24, 0, 0, 95], ["throw_d", 24, 0, 0, 95], ["throw_u", 24, 0, 0, 90], ["dizzy", 90, 0, 0, 220], ["getup_attack", 38, 0, 0, 170], ["fall_getup", 38, 0, 0, 170], ["fall_rollf", 38, 0, 0, 170], ["fall_rollb", 38, 0, 0, 170], ["fall_tech", 38, 0, 0, 150], ["hang_climb", 220, 14, 0, 110], ["hang_roll", 220, 14, 0, 120], ["hang_attack", 220, 14, 0, 110], ["roll_f", 200, 0, 0, 60], ["roll_b", 60, 0, 0, 60], ["spot_dodge", 60, 0, 0, 50], ["air_dodge", 200, 75, 0, 50], ["leap", 200, 0, 0, 100], ["run", 220, 0, 0, 120], ["back_and_forth", 200, 0, 0, 120], ["walk", 220, 0, 0, 250], ["crouch", 90, 0, 0, 60], ["hit_light", 40, 0, 0, 60], ["hit_heavy", 40, 0, 0, 110], ["fight", 120, 0, 0, 1500]]

var game: Node
var pushed := -1

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, _me: Fighter) -> int:
	var on: bool = t >= 8 and t < 11
	if name.begins_with("fall_"):
		if name == "fall_tech":
			return InputFrame.pack(InputFrame.SHIELD, 0, 0) if _me.state == Fighter.State.TUMBLE and _me.vy > 0 and _me.y > game.sim.stage.floor_y - 30 * S else N
		if _me.state != Fighter.State.KNOCKDOWN or _me.state_frame < 30:
			return N
		return InputFrame.pack(0, {"fall_getup": 0, "fall_rollf": 100, "fall_rollb": -100}[name], -100 if name == "fall_getup" else 0)
	if name.begins_with("throw_") or name == "pummel":
		if t >= 8 and t < 11:
			return InputFrame.pack(InputFrame.GRAB, 0, 0)
		if _me.state == Fighter.State.GRAB_HOLD and _me.state_frame > 12:
			return InputFrame.pack(InputFrame.ATTACK if t % 2 == 0 else 0, 0, 0) if name == "pummel" else InputFrame.pack(0, {"throw_f": 100, "throw_b": -100, "throw_d": 0, "throw_u": 0}[name], 100 if name == "throw_d" else (-100 if name == "throw_u" else 0))
		return N
	if name.begins_with("hang"):
		if _me.state == Fighter.State.LEDGE_HANG and _me.state_frame > 25:
			return InputFrame.pack({"hang_climb": 0, "hang_roll": InputFrame.SHIELD, "hang_jump": InputFrame.JUMP, "hang_attack": InputFrame.ATTACK}[name], 0, -127 if name == "hang_climb" else 0)
		return N
	if name == "getup_attack":
		return InputFrame.pack(InputFrame.ATTACK, 0, 0) if _me.state == Fighter.State.KNOCKDOWN and _me.state_frame >= 30 else N
	match name:
		"fsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else N
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else N
		"fair", "bair", "uair", "dair": return InputFrame.pack(InputFrame.SMASH, 0, 0, {"fair": InputFrame.C_RIGHT, "bair": InputFrame.C_LEFT, "uair": InputFrame.C_UP, "dair": InputFrame.C_DOWN}[name]) if t >= 2 and t < 5 else N
		"high_throw": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if t >= 2 and t < 5 else N
		"bottle_high": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if t >= 2 and t < 5 else N
		"fight": return Bot.think(game.sim, 0, Bot.Mode.FIGHT, 9)
		"dizzy": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 4 and t < 60 else N
		"roll_f", "roll_b": return InputFrame.pack(InputFrame.SHIELD, (127 if name == "roll_f" else -127) if t >= 10 else 0, 0) if t >= 6 and t < 14 else N
		"spot_dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 127 if t >= 10 else 0) if t >= 6 and t < 14 else N
		"air_dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 6 and t < 9 else N
		"leap": return InputFrame.pack(InputFrame.JUMP, 0, 0) if (t >= 8 and t < 18) or (t >= 40 and t < 44) else N
		"back_and_forth": return InputFrame.pack(0, 127, 0) if t >= 8 and t < 45 else (InputFrame.pack(0, -127, 0) if t >= 45 and t < 85 else N)
		"burn": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if on else (InputFrame.pack(InputFrame.SPECIAL, 100, 0) if t >= 66 and t < 69 else N)
		"nair": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 2 and t < 5 else N
		"dspecial": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if on else N
		"taunt": return InputFrame.pack(InputFrame.TAUNT, 0, 0) if on else N
		"run": return InputFrame.pack(0, 127, 0) if t >= 8 and t < 80 else N
		"ds_near", "ds_edge", "ds_out", "ds_back": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else N
		"ds_full": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if t >= 8 and t < 80 else N
		"ss_near", "ss_core", "ss_edge", "ss_out", "ss_air": return InputFrame.pack(InputFrame.SPECIAL, 100, 0) if t >= 2 and t < 5 else N
		"dash_grab": return InputFrame.pack(InputFrame.GRAB if t >= 16 else 0, 127, 0) if t >= 8 and t < 19 else N
		"hang": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t >= 2 and t < 5 else N
		"dash_attack": return InputFrame.pack(InputFrame.ATTACK if t >= 16 else 0, 127, 0) if t >= 8 and t < 19 else N
		"plank": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t >= 8 and t < 11 else N
		"dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 6 and t < 9 else N
		"charge": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if t >= 8 and t < 50 else N
		"walk": return InputFrame.pack(0, mini(30 + (t - 8) * 8, 100), 0) if t >= 8 and t < 118 else (InputFrame.pack(0, -mini(30 + (t - 130) * 8, 100), 0) if t >= 130 and t < 240 else N)
		"crouch": return InputFrame.pack(0, 0, 127) if t >= 8 and t < 130 else N
		"dtilt", "dtilt_alone": return InputFrame.pack(InputFrame.ATTACK if t % 40 in [20, 21] and t < 70 else 0, 0, 100) if t >= 8 and t < 90 else N
		"ftilt", "ftilt_alone": return InputFrame.pack(InputFrame.ATTACK if t >= 9 else 0, 60, 0) if t >= 8 and t < 11 else N
		"utilt", "utilt_alone": return InputFrame.pack(InputFrame.ATTACK if t >= 9 else 0, 0, -60) if t >= 8 and t < 11 else N
		"jabs", "jabs_alone": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 8 and t < 75 else N
		"dsmash", "dsmash_alone", "dsmash_back": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else N
		"throw": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if on else N
		"off_edge": return InputFrame.pack(InputFrame.SPECIAL, 0, 0) if on else N
		"down_floor", "down_shield": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if t >= 3 and t < 6 else N
		"down_pit", "down_pit_hi": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if t >= 3 and t < 6 else (Bot.think(game.sim, 0, Bot.Mode.FIGHT, 9) if t > 45 else N)
		"ball": return InputFrame.pack(InputFrame.SPECIAL, 0, 127) if t >= 3 and t < 6 else N
		"ledge", "ledge_low": return InputFrame.pack(InputFrame.SPECIAL, 0, -127) if t >= 2 and t < 5 else (InputFrame.pack(0, 0, 0))
		"back_air": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if t >= 2 and t < 5 else N
		"combo": return _chase(t, _me)
	return N

## Out of a full hop, then after it: a dash, a short hop, a cut upward.
func _chase(t: int, me: Fighter) -> int:
	var g: Fighter = game.sim.fighters[1]
	if t < 8:
		return N
	if t < 22:
		return InputFrame.pack(InputFrame.JUMP, 0, 0)
	if t < 24:
		return InputFrame.pack(InputFrame.SPECIAL, 0, 0)
	if pushed < 0 and me.shot != 0 and me._moves.names[me.shot] == "monkey_off":
		pushed = t
	if t < 40 or (pushed > 0 and t > pushed + 40):
		return N
	if me.ground < 0:
		return InputFrame.pack(InputFrame.ATTACK, 0, -100) if pushed > 0 and t % 2 == 0 else N
	if absi(g.x - me.x) / S > 30 and me.state != Fighter.State.WALK:
		return InputFrame.pack(0, 127 * signi(g.x - me.x), 0)
	return InputFrame.pack(InputFrame.JUMP, 0, 0) if pushed > 0 and t >= pushed + 5 and me.state != Fighter.State.JUMPSQUAT else N

func _foe(name: String, t: int) -> int:
	if name == "grabbed":
		return InputFrame.pack(InputFrame.GRAB, 0, 0) if t >= 8 and t < 11 else (InputFrame.pack(0, -100, 0) if t >= 55 and t < 58 else N)
	if name.begins_with("fall_") or name == "getup_attack":
		return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if t >= 8 and t < 11 else N
	match name:
		"fight": return Bot.think(game.sim, 1, Bot.Mode.FIGHT, 7)
		"hit_light": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t >= 10 and t < 12 else N
		"hit_low": return InputFrame.pack(InputFrame.ATTACK if t >= 14 else 0, 0, 100) if t >= 6 and t < 16 else N
		"hit_heavy": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if t >= 8 and t < 11 else N
		"down_shield": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 2 else N
		"down_pit", "down_pit_hi": return Bot.think(game.sim, 1, Bot.Mode.FIGHT, 9) if t > 34 else N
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
			f.ground = -1 if up != 0 else 0
			f.state = Fighter.State.AIR if up != 0 else Fighter.State.IDLE
			f.facing = 1 - 2 * i
		if name.begins_with("hang"):
			me.jumps_left = 0
			me.vy = 2 * S
		if int(scene[1]) >= 200:  # room to move
			me.x = sim.stage.floor_left + 40 * S
			foe.x = sim.stage.floor_right - 25 * S
		me.percent = 25000 if name.begins_with("fall_") or name == "getup_attack" else 0
		if name.begins_with("down_pit"):  # both over the pit beside the left edge, Blackbeard over the foe
			me.x = sim.stage.floor_left - 45 * S
			foe.x = me.x
			foe.ground = -1
			foe.state = Fighter.State.AIR
			foe.percent = int(scene[5]) * 1000
		if name in ["down_floor", "down_shield"]:
			foe.x = me.x
		if name.begins_with("fall_") or name == "getup_attack":
			me.x += 80 * S
			foe.x += 80 * S
		if name == "dizzy":
			me.shield_hp = 2000
		if name == "off_edge":
			me.x = sim.stage.floor_right - 25 * S
			foe.x = sim.stage.floor_left + 40 * S
		if name.begins_with("ledge") or name.begins_with("hang"):
			me.x = sim.stage.floor_left - (14 if name.begins_with("hang") else 45) * S
		pushed = -1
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
			if n % 3 == 0:
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [name, n])
	quit()
