extends SceneTree
# stills of the ring with one, two, four and eight; four with their other colours; the Lighting off and simple
var game: Node
var s: FighterSelect
func _init() -> void:
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func still(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("FILM: %s" % name)
func up_to(n: int, who: Array) -> void:
	while s._cpu.size() < n:
		s.seats.emit(s._cpu.size() + 1)
		await wait(3)
	for p in range(1, n):
		s.cursor[p] = s._ids.find(who[p])
	s.hold(0, s._slot(s._grid.find(who[0])).get_center())
	s._show()
	await wait(100)
func wear(dyes: Array) -> void:
	for p in dyes.size():
		var of: Array = game.ALTS[s._ids[s.cursor[p]]].dyes
		for k in of.size():
			if String(of[k]).split(" ")[0] == dyes[p]:
				FighterSelect.alts[p] = k + 1
	s._show()
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	Lighting._loaded = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await wait(2)
	if game.title != null:
		game.title.start.emit()
	await wait(110)
	game._want = 1
	game.menu.local.emit()
	for i in 200:
		if game.ruler != null:
			break
		await physics_frame
	await wait(70)
	game.ruler.done.emit()
	for i in 200:
		if game.chooser != null:
			break
		await physics_frame
	s = game.chooser
	await wait(60)
	await up_to(1, ["knight"])
	await still("one")
	await up_to(2, ["knight", "huscarl"])
	await still("two")
	await up_to(4, ["knight", "huscarl", "monk", "medjay"])
	await still("four")
	s.drop(0)
	await wait(40)
	wear(["red", "blue", "gold", "ice"])
	s._show()
	await wait(40)
	await still("four_colours")
	for mode in [Lighting.OFF, Lighting.SIMPLE]:
		Lighting.mode = mode
		await wait(20)
		await still("four_" + Lighting.NAMES[mode].to_lower())
	Lighting.mode = Lighting.FULL
	await up_to(6, ["knight", "huscarl", "monk", "medjay", "chief", "shinobi"])
	await still("six")
	await up_to(8, ["knight", "huscarl", "celtic_champion", "jaguar", "chief", "shinobi", "monk", "medjay"])
	await still("eight")
	wear(["red", "gold", "blue", "green", "white", "ice", "black", "ember"])
	await wait(40)
	await still("eight_colours")
	quit()
