extends Node
# Test copy only. word show=full or show=simple: every map in that light, both deck ends in view, held for a picture (in Simple a second one 30 frames on);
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
	if mode == "":
		return
	var took: int = Time.get_ticks_usec() - last
	last += took
	if k < 0:
		if main.sim == null or Packs.coming("fighter/huscarl") or Packs.coming("fighter/knight") or Array(StageView.IDS).any(func(id: String) -> bool: return Packs.coming("map/" + id)):
			return
		for id: String in FIVE if mode == "speed" else ["harlech", "causeway"] if mode == "switch" else Array(StageView.IDS):
			for light: int in [Lighting.FULL, Lighting.SIMPLE] if mode == "speed" else [Lighting.SIMPLE] if mode == "simple" else [Lighting.FULL]:
				list.append([id, light])
		print("TEST all maps are here")
		_go()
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
	if mode == "" or k < 0 or k >= list.size():
		return
	var sim: Sim = main.sim
	for i in inputs.size():
		inputs[i] = InputFrame.NEUTRAL
	if ran == 0:
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = sim.stage.floor_left + 40 * Fighter.SUB if i == 0 else sim.stage.floor_right - 40 * Fighter.SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.facing = 1 - 2 * i
	ran += 1
	var id: String = list[k][0]
	if mode == "full" and ran == 120:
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
	if ran == (125 if mode == "full" else 155 if mode == "simple" else 230 if mode == "switch" else 1 << 30):
		_go()
