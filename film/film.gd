extends SceneTree
# One map at the widest view with four fighters, and a moment of the fight.
const WHO := ["shinobi", "knight", "chief", "monk"]
var game: Node
var arg := {}
func _init() -> void:
	_run()
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % n)
func wait(k: int) -> void:
	for i in k: await physics_frame
func _run() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() == 2: arg[p[0]] = p[1]
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await wait(3)
	for id: String in String(arg.get("stage", "pyramid")).split(","):
		await _one(id)
	quit()
func _one(id: String) -> void:
	for i in 4: game.picks[i] = WHO[i]
	game._want = 4
	game.cpu_args.assign(range(8))
	game._set_stage(id)
	game._restart()
	game._close_menu()
	game.set_physics_process(true)
	game.sim.start_left = 0
	await wait(20)
	var at: Array = {"citadel": [360, 215, 120, 285], "steppe": [80, 200, 300, 400], "causeway": [40, 170, 300, 440], "pyramid": [110, 190, 300, 375], "temple": [120, 200, 290, 365], "castle": [369, 215, 120, 290], "hotgates": [135, 205, 275, 345], "cloudstep": [110, 205, 300, 370], "oldstones": [112, 190, 290, 372], "swamp": [105, 200, 290, 370], "fjord": [120, 200, 290, 365], "montsaintmichel": [115, 200, 295, 370], "colosseum": [153, 215, 300, 360]}.get(id, [-60, 40, 250, 420])
	for i in 4:
		game.sim.fighters[i].x = at[i] * 256
	await wait(3)
	game.camera.reset(game.sim)
	game.set_physics_process(false)
	game.camera.wander(Vector2(-1000, 0) if id == "quay" else Vector2.ZERO, 0.1)
	game._look()
	print("SPAN ", game.camera.span, " VIEW ", game.camera.view)
	await wait(4)
	await shot(id + "_wide")
	game.set_physics_process(true)
	game.camera.follow(game.sim)
	if id == "quay":
		game.sim.fighters[0].spawn(-150, 200)
		game.sim.fighters[1].spawn(-60, 200)
		await wait(6)
		await shot(id + "_past_the_edge")
	await wait(150)
	await shot(id + "_fight")
