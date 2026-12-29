extends SceneTree
# the camp quietly, one player and a CPU, then four
func _init() -> void:
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func still(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await wait(2)
	if game.title != null:
		game.title.start.emit()
	await wait(60)
	game._want = 1
	game.picks[0] = "shinobi"
	game.picks[1] = "chief"
	game.menu.local.emit()
	for i in 200:
		if game.ruler != null:
			break
		await physics_frame
	await wait(30)
	game.ruler.done.emit()
	for i in 200:
		if game.chooser != null:
			break
		await physics_frame
	print("CAMP frame %d tick %d" % [Engine.get_process_frames(), game.chooser._scene._t])
	for k in 4:
		await wait(110)
		await still("two_%d" % k)
	print("JOIN frame %d tick %d" % [Engine.get_process_frames(), game.chooser._scene._t])
	game.chooser.add_cpu()
	game.chooser.add_cpu()
	for k in 5:
		await wait(110)
		await still("four_%d" % k)
	game.chooser.drop(0)
	await wait(100)
	await still("picked")
	print("END frame %d tick %d" % [Engine.get_process_frames(), game.chooser._scene._t])
	quit()
