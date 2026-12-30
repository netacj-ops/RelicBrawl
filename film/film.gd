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
	await fight()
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
	await up_to(1, ["ronin"])
	await wait(60)
	await still("select_hand")
	var r := "ronin"
	var all := {1: [r], 2: [r, r], 3: [r, "knight", r], 4: [r, r, "huscarl", "pirate"], 5: ["knight", r, "monk", "medjay", r], 6: ["pirate", "huscarl", r, r, "chief", "shinobi"],
			7: [r, "chief", r, "jaguar", "medjay", r, "celtic_champion"], 8: ["knight", r, r, "jaguar", "chief", r, r, r]}
	for n in range(1, 9):
		await up_to(n, all[n])
		s.drop(0)
		await wait(130)
		await still("camp_%d" % n)
	quit()

func fight() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	await wait(3)
	game._close_menu()
	game.count = 4
	game._want = 4
	for i in 4:
		game.picks[i] = "ronin"
		FighterSelect.alts[i] = 0
	for k in 2:
		for i in 4:
			FighterSelect.alts[i] = i + k * 4
		game._restart()
		game._ticks = 99999
		if k == 0:
			await wait(12)
			await still("fight_entrance")
		await wait(300)
		await still("fight_%d" % k)
	game.sim.fighters[1].lives = 1
	game.sim.fighters[2].percent = 150000
	await wait(30)
	await still("fight_hurt")
	for w in 2:
		for i in 4:
			game.sim.fighters[i].lives = 2 if i == w else 0
		game._told = {}
		game._open_results()
		for n: int in [70, 60, 250]:
			await wait(n)
			await still("win_%d_%d" % [w, n])
		game.results.queue_free()
		game.results = null
		await wait(3)
	game.queue_free()
	await wait(5)
	FighterSelect.alts.fill(-1)
