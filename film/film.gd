extends SceneTree
# the wind on eleven maps, 2 s each at the first gust's height (match frames 225 to 345), two computer fighters. The film itself (--write-movie) is the picture;
# SCENE lines say where each map begins in it, cut.sh takes the loading between them out. Game arguments: cpu=1,2 players=2 lives=3
const MAPS := ["steppe", "hotgates", "citadel", "cloudstep", "oldstones", "temple", "castle", "pyramid", "fjord", "swamp", "causeway"]
func _init() -> void:
	_run()
func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.gui_disable_input = true
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for i in 5: await process_frame
	game.picks[0] = "gladiator"; game.picks[1] = "ronin"
	FighterSelect.levels[0] = 6; FighterSelect.levels[1] = 6
	game._seed_given = true
	game.seed_value = 5
	for id: String in MAPS:
		game._set_stage(id)
		game._restart()
		for i in 40:  # the fighters' pictures load, one a frame
			await process_frame
			if game._warming.is_empty(): break
		while game.sim.frame < 222: game._advance()  # no pictures of the countdown
		while game.sim.frame < 225: await process_frame
		print("SCENE %s %d" % [id, Engine.get_process_frames()])
		while game.sim.frame < 347: await process_frame
	quit()
