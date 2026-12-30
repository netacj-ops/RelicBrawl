extends Node
# Measuring copy only: three finishing blows with fixed presses; what each part costs a picture, in the browser.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const SCENES := [["montsaintmichel", ["knight", "huscarl"], 150, 34, false], ["montsaintmichel", ["knight", "huscarl"], 150, 34, false], ["montsaintmichel", ["knight", "huscarl"], 150, 34, true]]
var game: Node

func _ready() -> void:
	_run()

func _run() -> void:
	for k in 90:
		await get_tree().process_frame
	game = get_tree().current_scene
	print("PROBE here %s" % game)
	game._close_menu()
	Gore._loaded = true
	Gore.mode = Gore.FULL
	Lighting.only = Lighting.FULL
	Finisher.on = true
	Finisher._loaded = true
	Finisher.force = true
	DrawSize.held = true
	var probe: GDScript = load("res://view/_probe.gd")
	for no in SCENES.size():
		var scene: Array = SCENES[no]
		seed(3)
		Finisher.force_rush = scene[4]
		var men: Array = scene[1]
		game._set_stage(scene[0])
		game._seed_given = true
		game.seed_value = 3
		game.count = men.size()
		for i in men.size():
			game.picks[i] = men[i]
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		game._ticks = 99999
		Replays.play = {"fighters": men, "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = 240 * S + (2 * i - 1) * int(scene[3]) * S / 2
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
			f.lives = 1
			f.invuln = 0
		sim.fighters[1].percent = int(scene[2]) * 1000
		game.camera.reset(sim)
		var press: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
		var all := PackedInt32Array()
		for n in 2000:
			all.append(press if n >= 160 and n < 163 else N)
			all.append(N)
		Replays.play.inputs = all
		var rows: Array = []
		var open := false
		var frame := -1
		var calm := false
		var calm_from := -1
		var last := 0
		for n in 3000:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			if not open:
				var show: Dictionary = game.finisher._show
				if not calm and sim.frame > 20:
					calm = true  # the same fight before the blow, for 40 pictures
					JavaScriptBridge.eval("window._look('calm start')")
					calm_from = n
				if calm_from >= 0 and n == calm_from + 40:
					JavaScriptBridge.eval("window._look('calm, 40 pictures')")
				if show.is_empty() or sim.frame < int(show.get("open", 0)):
					continue
				open = true
				Replays.paused = true
				JavaScriptBridge.eval("window._go=0")
				print("PROBE open %d frame %d" % [no, sim.frame])
				while int(JavaScriptBridge.eval("window._go")) == 0:
					await get_tree().process_frame
				Replays.paused = false
				JavaScriptBridge.eval("window._look('waiting')")
				probe.t.clear()
				last = Time.get_ticks_usec()
				frame = sim.frame
				continue
			var row: Dictionary = probe.t.duplicate(true)
			probe.t.clear()
			row["picture"] = [now - last, 1]
			row["steps"] = [(sim.frame - frame) * 1000, 1]
			row["frame"] = [sim.frame, 1]
			last = now
			frame = sim.frame
			row["engine.process"] = [int(Performance.get_monitor(Performance.TIME_PROCESS) * 1e6), 1]
			row["calls"] = [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), 1]
			rows.append(row)
			if rows.size() in [1, 3, 6, 10, 20, 40, 80]:
				JavaScriptBridge.eval("window._look('blow to %d')" % rows.size())
			if rows.size() >= 80:
				break
		print("PROBE close %d" % no)
		for span: Array in [[0, 40], [0, 80]]:
			var sums := {}
			for k in range(span[0], span[1]):
				for key: String in rows[k]:
					var r: Array = sums.get_or_add(key, [0, 0, 0])
					r[0] += rows[k][key][0]
					r[1] = maxi(r[1], rows[k][key][0])
					r[2] += rows[k][key][1]
			var keys: Array = sums.keys()
			keys.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
			for key: String in keys.slice(0, 48):
				print("COST %d %02d-%02d %-26s mean %7d max %7d calls %.1f" % [no, span[0], span[1], key, sums[key][0] / (span[1] - span[0]), sums[key][1], sums[key][2] / float(span[1] - span[0])])
		JavaScriptBridge.eval("window._go=0")
	print("PROBE end")
