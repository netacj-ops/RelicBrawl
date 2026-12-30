extends SceneTree
## The Knight's victory in the game's own drawing and light: as in the fight, and twice the size as on the win screen.


func _init() -> void:
	_run()


func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	DrawSize._slow = 9.0
	DrawSize.low = false
	Lighting._loaded = true
	Lighting.mode = 2
	game._set_stage("colosseum")
	game.hud.visible = false
	var over := CanvasLayer.new()
	over.layer = 50
	root.add_child(over)
	var men: Array[FramePlayer] = []
	for k in 2:
		var f := FramePlayer.new("knight")
		f.position = [Vector2(300, 420), Vector2(620, 470)][k]
		f.scale = Vector2.ONE * [1.0, 2.0][k]
		over.add_child(f)
		f.set_light(Lighting.of("colosseum"))
		men.append(f)
	for t in 240:
		for f in men:
			f.play("victory", mini(t, 119))
		await process_frame
	quit()
