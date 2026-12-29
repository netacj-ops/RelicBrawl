extends SceneTree
## The dear first drawing of the rules and the camp, taken apart: one part a time, in the web's way of reading.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var from := 0
var drew := 0
var row := [0.0, 0.0]


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: row = [snappedf((drew - from) / 1000.0, 0.1), snappedf((Time.get_ticks_usec() - drew) / 1000.0, 0.1)])
	_run()


func _part(name: String, make: Callable, stay := false) -> void:
	for i in 6:
		await process_frame
	var usual: Array = row.duplicate()
	var n: Variant = make.call()
	if n is CanvasLayer:
		n.set_process_input(false)
	if n is Node and not n.is_inside_tree():
		game.add_child(n)
	var out: Array = []
	for k in 3:
		await RenderingServer.frame_post_draw
		out.append(row.duplicate())
	print("PART %-30s usual %s | [script, draw] %s" % [name, usual, out])
	if n is Node and not stay and is_instance_valid(n):
		n.queue_free()


func _run() -> void:
	Ahead.alone = true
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
	game.title.start.emit()
	for i in 100:
		await process_frame
	game.menu.visible = false
	await _part("nothing", func() -> Variant: return null)
	await _part("puff", func() -> Variant: return Transition.play(game, Transition.Kind.PUFF), true)
	await _part("drift", func() -> Variant: return Transition.play(game, Transition.Kind.DRIFT), true)
	await _part("music of the select", func() -> Variant: Music.follow("select", null, 0); return null)
	await _part("ribbon", func() -> Variant:
		var l := CanvasLayer.new()
		l.layer = 50
		l.add_child(MenuFx.Ribbon.new(Rect2(42, 446, 444, 42), "FIGHT"))
		return l)
	await _part("storm", func() -> Variant:
		var l := CanvasLayer.new()
		l.layer = 50
		l.add_child(MenuStorm.new([760.0]))
		return l)
	await _part("two fighters", func() -> Variant:
		var l := CanvasLayer.new()
		l.layer = 50
		for w in ["knight", "shinobi"]:
			var f := FramePlayer.new(w)
			f.set_light(StageView.info("fjord").get("light", {}))
			f.position = Vector2(300, 400)
			l.add_child(f)
			f.play("idle", 0.0)
		return l)
	await _part("plain map screen", func() -> Variant: return MapScreen.new(true, "", 0.0))
	await _part("rules", func() -> Variant: return RulesScreen.new(MatchRules.new(), 3, PackedStringArray(["knight", "shinobi"])))
	await _part("rules again", func() -> Variant: return RulesScreen.new(MatchRules.new(), 3, PackedStringArray(["knight", "shinobi"])))
	while FighterSelect.warm_next():
		pass
	await _part("camp pictures read", func() -> Variant: return null)
	await _part("camp pictures touched", func() -> Variant:
		for t: Variant in FighterSelect._tex.values() + Seated.pictures.values():
			if t is Texture2D:
				Transition.read(t)
		return null)
	for i in 30:
		await process_frame
	await _part("camp scene", func() -> Variant:
		var l := CanvasLayer.new()
		l.layer = 50
		l.add_child(SelectScene.new(FighterSelect._tex))
		return l)
	var who := func() -> Array[bool]: return [false, true, true, true] as Array[bool]
	await _part("camp", func() -> Variant: return FighterSelect.new(PackedStringArray(WHO), who))
	await _part("camp again", func() -> Variant: return FighterSelect.new(PackedStringArray(WHO), who))
	quit()
