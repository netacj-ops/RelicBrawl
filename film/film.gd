extends SceneTree
## Stills: the menu, the select, the profile page, its challenges, a lobby with four cards, the versus screen for two and four.
const OUT := "res://_film/out/stills"


class Wire:
	extends Transport
	func peers() -> PackedInt32Array:
		return PackedInt32Array([1, 2, 3])


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	AudioServer.set_bus_mute(0, true)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	root.gui_disable_input = true
	_run()


func _shot(name: String) -> void:
	for i in 70:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])


func _screen(s: CanvasLayer, name: String) -> void:
	root.add_child(s)
	await _shot(name)
	s.queue_free()
	await process_frame


func _run() -> void:
	await process_frame
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for i in 60:
		await process_frame
	game.hide()
	var l := CanvasLayer.new()
	l.layer = 60
	root.add_child(l)
	var ids: Array = Profile.CARDS.keys()
	for i in 10:
		var c := PlayerCard.new({"card": ids[[0, 2, 3, 5, 6, 9, 11, 13, 15, 20][i]], "title": "", "fighter": ["knight", "monk", "ronin"][i % 3], "alt": i % 4, "wins": 12, "kos": 30}, "WOLF%d" % i, Vector2(452, 98))
		c.position = Vector2(16 + i % 2 * 470, 8 + i / 2 * 104)
		l.add_child(c)
	await _shot("cards")
	quit()
