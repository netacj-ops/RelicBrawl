extends Node
# Test copy only. word show=full or show=simple: every map in that light, both deck ends in view, held for a picture (in Simple a second one 30 frames on);
# show=three: Quay, Causeway and Hot Gates alone in Full. show=frz: the longest picture of the stage select resting on three maps, and from Random to GO.
# Online, without a word: the longest pictures of the lobby and from the start message to GO.
# show=speed: five maps timed in both lights; show=switch: Full to Simple in a running fight, the pictures right after it kept.
const FIVE: Array[String] = ["causeway", "harlech", "montsaintmichel", "temple", "colosseum"]
var main: Node
var mode := ""
var list: Array = []  # [map, light]
var k := -1
var ran := 0  # sim frames since the map stands
var hold := 0
var ask := ""
var pics := 0
var last := 0
var count := 0
var sum := 0
var worst := 0
var begun := 0
var kept: Array = []  # [name, Image]
var waiting := -1
var step := 0
var until := 0
var took_all: Array[int] = []  # msec of each picture since the last _tell
var since := 0
var phase := ""
var undrawn := 0
var row := 0
var most_row := 0
var silent := 0
var dry: bool = DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_priority = 10001
	RenderingServer.frame_post_draw.connect(_drawn)

func wait() -> bool:
	return mode != "" and (k < 0 or Time.get_ticks_msec() < hold)

func _shot(what: String) -> void:
	ask = what
	pics = 0
	hold = Time.get_ticks_msec() + (30 if dry else 4000)

func _drawn() -> void:
	if waiting < 0:
		return
	if waiting < 6 and not dry:
		kept.append(["sw_%s_%d" % [list[k][0], waiting], main.get_viewport().get_texture().get_image()])
	waiting += 1

func _process(_d: float) -> void:
	var took: int = Time.get_ticks_usec() - last
	last += took
	took_all.append(took / 1000)
	if main.net != null:
		row = row + 1 if main.get("_gap") == true else 0  # after main's own _process: this picture is left out
		undrawn += 1 if row > 0 else 0
		most_row = maxi(most_row, row)
		if main.net.session != null and main.net.over == "":
			for seat: int in main.net._live():
				silent = maxi(silent, Time.get_ticks_msec() - main.net._heard.get(seat, main.net._began))
		_online()
	if mode == "":
		return
	if k < 0:
		if main.sim == null or Packs.coming("fighter/huscarl") or Packs.coming("fighter/knight") or Array(StageView.IDS).any(func(id: String) -> bool: return Packs.coming("map/" + id)):
			return
		for id: String in FIVE if mode == "speed" else ["harlech", "causeway"] if mode == "switch" else ["quay", "causeway", "hotgates"] if mode == "three" else Array(StageView.IDS):
			for light: int in [Lighting.FULL, Lighting.SIMPLE] if mode == "speed" else [Lighting.SIMPLE] if mode == "simple" else [Lighting.FULL]:
				list.append([id, light])
		print("TEST all maps are here")
		if mode == "frz":
			k = 0
			main._pick_stage()
			until = Time.get_ticks_msec() + (100 if dry else 6000)
			return
		_go()
		return
	if mode == "frz":
		_freeze()
		return
	if ask != "":
		pics += 1
		if pics == 4:
			print("SHOT " + ask)
			ask = ""
	if mode == "speed" and ran > 90 and begun > 0:
		count += 1
		if count > 10:
			sum += took
			worst = maxi(worst, took)
		if count == 50:
			print("TIME %s %s: %.1f ms a picture, longest %.1f, %d calls, %d prims, %d items" % [list[k][0], Lighting.NAMES[list[k][1]], sum / 40000.0, worst / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
			_go()

func _tell(what: String) -> void:
	var most: Array[int] = took_all.duplicate()
	most.sort()
	most.reverse()
	print("%s: undrawn %d so far, most in a row %d, longest silence %d ms, longest %d ms, next %s, %d pictures in %d ms" % [what, undrawn, most_row, silent, most[0] if not most.is_empty() else -1, most.slice(1, 5), most.size(), Time.get_ticks_msec() - since])
	_clear()

func _clear() -> void:
	took_all.clear()
	silent = 0
	since = Time.get_ticks_msec()

func _freeze() -> void:
	const RESTS: Array[String] = ["hohenwerfen", "pyramid", "temple"]
	var now: int = Time.get_ticks_msec()
	if step <= 3:
		if now < until:
			return
		if step > 0:
			_tell("FRZ rest " + RESTS[step - 1])
		if step < 3:
			main.picker.cursor = main.picker._ids.find(RESTS[step])
			main.picker._show()
			until = now + (300 if dry else 12000)
			_clear()
		else:
			StageSelect.random_out = PackedStringArray(Array(StageView.IDS).filter(func(id: String) -> bool: return id != "fleet"))  # the same draw in both builds
			main.picker.cursor = main.picker._ids.find("random")
			main.picker._show()
			until = now + (100 if dry else 3000)
		step += 1
	elif step == 4 and now >= until:
		_clear()
		main.picker.confirm()
		step = 5
	elif step == 5 and main._top == "fight" and main.versus == null and main.loader == null and main.sim.frame >= 1:
		_tell("FRZ random to the countdown, map " + main.stage_id)
		step = 6
	elif step == 6 and main.sim.start_left == 0:
		_tell("FRZ countdown to GO")
		mode = ""
		print("TEST end maps")
		if dry:
			get_tree().quit()

func _online() -> void:
	var s: Rollback = main.net.session
	var p: String = "select" if main.chooser != null else "lobby" if s == null else "start" if main.sim.start_left > 0 else "fight"
	if p == phase:
		if p == "fight" and Time.get_ticks_msec() - since >= 5000:  # five seconds at a time after GO
			_tell("NET FRZ seat %d fight, frame %d%s, map %s" % [main.net.net.me, main.sim.frame, ", over: " + main.net.over.replace("\n", " ") if main.net.over != "" else "", main.stage_id])
		return
	if phase != "":
		_tell("NET FRZ seat %d %s, map %s" % [main.net.net.me, phase, main.stage_id])
	phase = p
	_clear()

func _go() -> void:
	k += 1
	ran = 0
	count = 0
	sum = 0
	worst = 0
	begun = 1
	waiting = -1
	DrawSize.low = false
	if k >= list.size():
		print("TEST end maps")
		mode = ""
		if dry:
			get_tree().quit()
		return
	print("TEST now %s in %s" % [list[k][0], Lighting.NAMES[list[k][1]]])
	Lighting.only = list[k][1]
	main._set_stage(list[k][0])
	main._restart()
	main.sim.start_left = 0

func feed(inputs: PackedInt32Array) -> void:
	if mode in ["", "frz"] or k < 0 or k >= list.size():
		return
	var sim: Sim = main.sim
	for i in inputs.size():
		inputs[i] = InputFrame.NEUTRAL
	if ran == 0:
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = maxi(sim.stage.floor_left + 40 * Fighter.SUB, 90 * Fighter.SUB) if i == 0 else sim.stage.floor_right - 40 * Fighter.SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.facing = 1 - 2 * i
	ran += 1
	var id: String = list[k][0]
	if mode in ["full", "three"] and ran == 120:
		_shot("full_" + id)
	elif mode == "simple" and ran == 120:
		_shot("simple_%s_a" % id)
	elif mode == "simple" and ran == 150:
		_shot("simple_%s_b" % id)
	elif mode == "switch":
		inputs[0] = InputFrame.pack(0, 60 if ran % 120 < 60 else -60, 0)
		if ran == 120:
			_shot("sw_%s_before" % id)
		elif ran == 130:
			print("TEST switch to Simple on %s, level %d" % [id, Lighting.level()])
			DrawSize.low = true
			waiting = 0
		elif ran == 200:
			_shot("sw_%s_after" % id)
		elif ran == 201:
			print("TEST level now %d" % Lighting.level())
			for p: Array in kept:
				print("PNG %s %s" % [p[0], Marshalls.raw_to_base64((p[1] as Image).save_png_to_buffer())])
			kept.clear()
	if ran == (125 if mode in ["full", "three"] else 155 if mode == "simple" else 230 if mode == "switch" else 1 << 30):
		_go()
