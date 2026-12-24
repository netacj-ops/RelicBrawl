extends SceneTree
## The Medjay's effects on one map (game argument stage=...): a run and skid, three smashes, all specials, the sun charge to
## full, the fight with the blaze on, and a finishing blow. The bar starts nearly full: filling it takes 26 s.
const S := Fighter.SUB
const SP := InputFrame.SPECIAL
## [name, gap to the foe in px, height above the floor, foe's %, frames, the ticks of the move for a still]
const SCENES := [["run", 0, 0, 0, 100, []], ["fsmash", 44, 0, 30, 100, [19, 24]], ["usmash", 8, 0, 30, 100, [15, 20]], ["dsmash", 34, 0, 30, 90, [10, 17]],
	["sspecial", 70, 0, 30, 100, [6, 9, 12, 16]], ["sspecial_air", 70, 60, 30, 110, [6, 9, 12, 16]], ["dspecial", 50, 0, 30, 150, [20, 32, 45, 55]], ["dspecial_air", 6, 70, 30, 100, [10, 14]],
	["uspecial", 90, 0, 0, 140, [30, 60]], ["blaze", 120, 0, 95, 900, []]]

var game: Node
var hit_at := -1

func _init() -> void:
	_run()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [game.stage_id, name])

func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""

func _press(name: String, t: int, sim: Sim) -> int:
	var on: bool = t >= 20 and t < 23
	var me: Fighter = sim.fighters[0]
	match name:
		"run": return InputFrame.pack(0, 127 if t >= 10 and t < 50 else 0, 0)
		"fsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else InputFrame.NEUTRAL
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else InputFrame.NEUTRAL
		"dsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else InputFrame.NEUTRAL
		"sspecial": return InputFrame.pack(SP, 127, 0) if on else InputFrame.NEUTRAL
		"sspecial_air": return InputFrame.pack(SP, 127, 0) if t < 3 else InputFrame.NEUTRAL
		"dspecial": return InputFrame.pack(SP, 0, 127) if on else InputFrame.NEUTRAL
		"dspecial_air": return InputFrame.pack(SP, 0, 127) if t < 3 else InputFrame.NEUTRAL
		"uspecial": return InputFrame.pack(SP if t < 90 else 0, 40, -127) if t >= 20 and t < 90 else InputFrame.NEUTRAL
		"blaze":
			if not me.powered() and hit_at < 0:
				if me.sun_bar() < Fighter.SUN_FULL:
					return InputFrame.pack(SP if t >= 20 else 0, 0, 0)
				return InputFrame.pack(SP if t % 40 < 2 and _doing(me) == "" else 0, 0, 0)
			if hit_at >= 0 or _doing(me) != "":
				return InputFrame.NEUTRAL
			var gap: int = (sim.fighters[1].x - me.x) / S
			if gap > 46:
				return InputFrame.pack(0, 60, 0)
			return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	return InputFrame.NEUTRAL

func _run() -> void:
	seed(3)
	Finisher.force = true
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	var only := PackedStringArray()  # only=blaze,uspecial: just these
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",")
	for scene: Array in SCENES:
		var name: String = scene[0]
		if not only.is_empty() and not name in only:
			continue
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = "medjay"
		game.picks[1] = "knight"
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.state = Fighter.State.IDLE
			f.x = middle + (-30 + i * int(scene[1])) * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.facing = 1 - 2 * i
		var me: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		foe.percent = int(scene[3]) * 1000
		if name == "run":
			me.x = sim.stage.floor_left + 60 * S
			foe.x = sim.stage.floor_right - 40 * S
		if int(scene[2]) > 0:
			me.y -= int(scene[2]) * S
			me.ground = -1
			me.state = Fighter.State.AIR
		if name == "blaze":
			me.sleeve_blow = Fighter.SUN_FULL - 70  # his bar stands there
			foe.lives = 1
		hit_at = -1
		game.camera.reset(sim)
		game.hud.muted = name != "blaze"
		game._ticks = 99999
		Replays.play = {"fighters": ["medjay", "knight"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		print("FILM scene ", name)
		var last := ""
		var was := 0
		var lit := false
		while Replays.at < int(scene[4]):
			var t: int = Replays.at
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= t:
				all.append(_press(name, all.size() / 2, sim))
				all.append(InputFrame.NEUTRAL)
			Replays.play.inputs = all
			await process_frame
			var now := _doing(me)
			if now != last:
				print("  ", t, " ", now, " bar ", me.sun_bar(), " power ", me.powered(), " foe ", foe.percent / 1000, " %")
			if now != "" and me.state_frame in (scene[5] as Array) and me.hitlag == 0 and (now != last or me.state_frame != was):
				_shot("%s_%02d" % [name, me.state_frame])
			last = now
			was = me.state_frame
			if name == "blaze":
				if me.powered() != lit:
					lit = me.powered()
					print("  ", t, " power ", lit)
				if lit and hit_at < 0 and t % 40 == 0:
					_shot("blaze_%03d" % t)
				if hit_at < 0 and foe.percent > 95000:
					hit_at = t
					print("  ", t, " the last blow, show ", not game.finisher._show.is_empty())
				if hit_at >= 0:
					if t - hit_at in [6, 20, 30, 40, 60, 90, 150]:
						_shot("finish_%03d" % (t - hit_at))
					if t - hit_at > 260:
						print("  winner ", sim.winner(), " finisher burst at ", game.finisher._burst_at)
						break
	quit()
