extends SceneTree
## A Decisive Victory over Blackbeard: he is put over the top line on his last life.
var game: Node


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 90:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	game.count = 2
	game.picks[0] = "knight"
	game.picks[1] = "pirate"
	game.lives_arg = 2
	game.seed_value = 5
	game._set_stage("temple")
	game._restart()
	game._reset_view()
	Decisive.force = true
	Finisher.on = true
	while game.sim.frame < 300:
		var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
		game.sim.step(none)
		game._after_step()
	DrawSize.held = true
	DrawSize.low = false
	for f in game.sim.fighters:
		f.lives = 1
	for k in 20:
		await process_frame
	var him = game.sim.fighters[1]
	him.spawn(240, 0)
	him.state = Fighter.State.TUMBLE
	him.stun = 60
	him.state_frame = 10
	him.kb_angle = 9000
	him.kb_speed = 1600
	him.y = game.sim.stage.blast_top + 100
	var seen := -1
	for k in 330:
		await process_frame
		if not game.decisive.plays():
			continue
		var t: int = game.sim.frame - game.decisive._f
		if seen < 0:
			print("PLAYS as %s, gore %d" % [game.decisive._who, Gore.mode])
		if t >= 60 and t <= 220 and t / 6 != seen / 6:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://_film/out/stills/dv_%03d.png" % t)
		seen = maxi(t, 0)
	print("ALL DONE last frame of the show %d" % seen)
	quit()
