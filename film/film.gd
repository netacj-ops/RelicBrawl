extends SceneTree
## Which part of a screen's first drawing is dear: its items come into view one a frame, each frame's drawing is timed.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var drew := 0
var last := 0.0


func _init() -> void:
	RenderingServer.frame_pre_draw.connect(func() -> void: drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: last = (Time.get_ticks_usec() - drew) / 1000.0)
	_run()


func _all(n: Node, out: Array) -> void:
	if n is CanvasItem:
		out.append(n)
	for c in n.get_children(true):
		_all(c, out)


func _open(name: String, act: Callable, of: Callable) -> void:
	for i in 10:
		await process_frame
	act.call()
	var on: Node = of.call()
	var items: Array = []
	_all(on, items)
	var was: Dictionary = {}
	for c: CanvasItem in items:
		was[c] = c.visibility_layer
		c.visibility_layer = 1 << 19
	print("WHO %s: fresh %d" % [name, Transition.fresh.size()])
	Transition.fresh.clear()
	var sum := 0.0
	var held: Array = []
	for k in 6:
		await RenderingServer.frame_post_draw
		if k == 0:
			var cloud: Node = Transition.current if is_instance_valid(Transition.current) else null
			if cloud != null:
				var parts: Array = []
				_all(cloud, parts)
				print("WHO %s: transition kind %d with %d items, shot %s" % [name, cloud.kind, parts.size(), cloud.shot])
				if name in ["rules", "camp"]:
					for c: CanvasItem in parts:
						was[c] = c.visibility_layer
						c.visibility_layer = 1 << 19
					items = parts + items
		held.append(snappedf(last, 0.1))
	print("WHO %s: first frames %s" % [name, held])
	print("WHO %s: %d items, the first frame without them %.1f" % [name, items.size(), last])
	var before: float = last
	for c: Variant in items:
		if not is_instance_valid(c):
			continue
		c.visibility_layer = was[c]
		c.queue_redraw()
		await RenderingServer.frame_post_draw
		if last > before + 12.0:
			sum += last - before
			var m: Material = c.material
			var code := ""
			if m is ShaderMaterial and m.shader != null:
				code = m.shader.resource_path if m.shader.resource_path != "" else m.shader.code.substr(0, 90).replace("\n", " ")
			elif m != null:
				code = m.get_class() + (" blend %d" % m.blend_mode if m is CanvasItemMaterial else "")
			var g: Script = c.get_script()
			print("WHO   +%.0f %s [%s %s] filter %d clip %s | %s" % [last - before, on.get_path_to(c), c.get_class(), g.resource_path if g != null else "", c.texture_filter, c.clip_children, code])
			await RenderingServer.frame_post_draw
		before = last
	print("WHO %s: found %.0f ms" % [name, sum])


func _run() -> void:
	Menu.web = true
	Menu.online = true
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game._want = 4
	for i in 400:
		await process_frame
	await _open("menu", func() -> void: game.title.start.emit(), func() -> Node: return game.menu)
	for i in 60:
		await process_frame
	await _open("rules", func() -> void: game.menu.local.emit(), func() -> Node: return game.ruler)
	await _open("camp", func() -> void: game.ruler.done.emit(), func() -> Node: return game.chooser)
	await _open("stage", func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)), func() -> Node: return game.picker)
	for i in 200:
		await process_frame
	await _open("versus", func() -> void: game.picker.chosen.emit("temple"), func() -> Node: return game.versus)
	for i in 100:
		await process_frame
	await _open("fight", func() -> void: game._end_versus(), func() -> Node: return game)
	game.cpu_args.assign([0, 1, 2, 3])
	await _open("pause", func() -> void: game._open_pause(0), func() -> Node: return game.pause)
	quit()
