extends SceneTree
# The win screen in the running game: two players on the Causeway (with Details), four on Mont-Saint-Michel, both at 30 pictures a second; then one still each of other maps.
var game: Node
var shot := {}
func _init() -> void:
	_run()
func _run() -> void:
	Engine.max_fps = 0
	root.gui_disable_input = true
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for i in 10:
		await process_frame
	Menu.on_pad = true
	var r: ResultsScreen = await _open("causeway", ["chief", "shinobi"], ["Player A", "Player B"], [[3, 312, 247, 1], [1, 247, 312, 3]])
	await _take("TWO", 130)
	r._details.grab_focus()
	r._details.pressed.emit()
	await _take("TWO", 40)
	await _open("montsaintmichel", ["huscarl", "knight", "monk", "chief"], ["Player A", "Player B", "Player C", "Player D"], [[3, 341, 300, 3], [2, 268, 330, 3], [4, 386, 120, 2], [1, 195, 400, 3]], 2)
	await _take("FOUR", 165)
	Menu.on_pad = false
	Engine.time_scale = 4.0  # past the reveal quickly
	for c: Array in [["temple", ["shinobi", "knight"], 0], ["quay", ["chief", "monk", "shinobi"], 0], ["swamp", ["knight", "chief"], 0]]:
		var n: Array = []
		for i in c[1].size():
			n.append([i, 100 + 57 * i, 240 - 31 * i, 3])
		await _open(c[0], c[1], ["Player A", "Player B", "Player C", "Player D"].slice(0, c[1].size()), n, c[2])
		await _take("", 28)
		await _take("STILLS", 1)
	quit()
func _open(map: String, who: Array, names: Array, numbers: Array, best := 0) -> ResultsScreen:
	game.picks = PackedStringArray((who + ["gladiator", "gladiator", "gladiator"]).slice(0, 4))
	game._want = who.size()
	game.lives_arg = 3
	game._set_stage(map)
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	sim.time_frames = 0
	sim.frame = 161 * 60 + Sim.START_COUNT - Sim.GO_FRAMES
	for i in who.size():
		var f: Fighter = sim.fighters[i]
		if i != best:
			f.lives = 0
			f.state = Fighter.State.OUT
			f.out_frame = 9000 - 100 * i
		game.stats.kos[i] = numbers[i][0]
		game.stats.dealt[i] = numbers[i][1] * 1000
		game.stats.taken[i] = numbers[i][2] * 1000
		game.stats.falls[i] = numbers[i][3]
		game.stats.ko_of[best][i] = 1 if i != best else 0
	game.hud.tags = PackedStringArray(names)
	game.hud.bots.fill(false)
	game._won_at = sim.frame
	game._open_results()
	print("FILM: %s at %d" % [map, Engine.get_process_frames()])
	return game.results
func _take(name: String, frames: int) -> void:
	if name != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/" + name))
	for n in frames:
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if root.size != Vector2i(1280, 720):
			root.borderless = true
			root.size = Vector2i(1280, 720)
		await RenderingServer.frame_post_draw
		if name != "" and n % 2 == 0:
			var k: int = shot.get(name, 0)
			root.get_texture().get_image().save_jpg("res://_film/out/%s/%05d.jpg" % [name, k], 0.95)
			shot[name] = k + 1
