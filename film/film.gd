extends SceneTree
## The time to paint a whole standing fight and have the picture, per map, with Lighting Full, Simple and Off in turns; on a commit
## without Lighting just the fight. REF is one fixed picture that no commit changes, to compare two machines by. After speed/paint/film.gd.
const WHO: Array[String] = ["knight", "medjay"]
const MAPS: Array[String] = ["castle", "causeway", "citadel", "cloudstep", "colosseum", "fjord", "hotgates", "montsaintmichel", "oldstones", "pyramid", "quay", "steppe", "swamp", "temple"]
const TURNS := 5
const DRAWS := 10
var game: Node
var light: GDScript = null
var ref := CanvasLayer.new()


func _initialize() -> void:
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _paint(into: Array) -> void:
	for t in DRAWS:
		await process_frame
		var from := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		root.get_texture().get_image()
		if t >= 2:
			into.append((Time.get_ticks_usec() - from) / 1000.0)


func _mid(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


func _run() -> void:
	await process_frame
	if ResourceLoader.exists("res://view/lighting.gd"):
		var s: GDScript = load("res://view/lighting.gd")
		if "set_mode" in s.get_script_method_list().map(func(m: Dictionary) -> String: return m.name):
			light = s
			light.set("path", "")
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment() { float a = 0.0; for (int i = 0; i < 24; i++) { a += sin(UV.x * float(i) + a) * cos(UV.y * float(i)); } COLOR = vec4(fract(a), UV, 1.0); }"
	var rect := ColorRect.new()
	rect.size = Vector2(960, 540)
	rect.material = ShaderMaterial.new()
	rect.material.shader = shader
	ref.layer = 120
	ref.add_child(rect)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	root.add_child(ref)
	ref.visible = false
	await _wait(60)
	game._open_menu()
	await _wait(20)
	game.picks[0] = WHO[0]
	game.picks[1] = WHO[1]
	game._want = 2
	game.menu.local.emit()
	await _wait(20)
	game.ruler.done.emit()
	await _wait(20)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _wait(20)
	game.picker.chosen.emit(MAPS[0])
	await _wait(20)
	game._end_versus()
	for i in 1500:
		await process_frame
		if game.versus == null and game.loader == null:
			break
	game.cpu_args.clear()
	if not 1 in game.human_seats:
		game.human_seats.append(1)
	print("SIZE ", root.get_texture().get_size(), " lighting ", light != null, " cpu ", OS.get_processor_name())
	var modes: Array = [2, 1, 0] if light != null else [-1]
	for id in MAPS:
		game.picks[0] = WHO[0]
		game.picks[1] = WHO[1]
		game._set_stage(id)
		game._restart()
		await _wait(20)
		game.sim.start_left = mini(game.sim.start_left, 5)
		await _wait(70)
		var ms := {}
		for turn in TURNS:
			for m: int in modes:
				if light != null:
					light.call("set_mode", m)
				await _wait(3)
				await _paint(ms.get_or_add(m, []))
			ref.visible = true
			game.visible = false
			await _paint(ms.get_or_add("ref", []))
			ref.visible = false
			game.visible = true
		var line := "PAINT %-16s" % id
		for m in modes:
			line += " %s %.2f" % [{2: "full", 1: "simple", 0: "off", -1: "old"}[m], _mid(ms[m])]
		print(line + " ref %.2f low %s top %s" % [_mid(ms.ref), DrawSize.low, game._top_screen()])
	print("ALL DONE")
	quit()
