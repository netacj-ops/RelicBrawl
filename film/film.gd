extends SceneTree
## Stills: the Squire page with a Squire, with another fighter on show, without one; the Profile page.
var game: Node

func _init() -> void:
	_run()

func _save(name: String) -> void:
	for k in 90:
		await process_frame
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	DrawSize.low = false
	for k in 30:
		await process_frame
	game._open_menu()
	var s := SquireScreen.new()
	Menu.over(game.menu, s)
	while s._who != "knight":
		s._step(1)
		await process_frame
	s._take()
	await _save("1_still_learning")
	var q: Squire = SquireKeep.mine()
	q.learned = 700
	for k in 14:
		q.count_fight(k % 3 != 0, ["ronin"] if k % 2 == 0 else ["monk"])
	q._style[16 * Squire.ACTS + Squire.Act.SSPECIAL] = 30
	q._style[28 * Squire.ACTS + Squire.Act.ROLL_OUT] = 20
	s._deal()
	s._again(1)
	await _save("2_full")
	quit()
