extends SceneTree
# The finishing blow, two scenes: the Knight cuts the Jarl across, then down the middle. Presses only; the hits are the sim's own.
var game: Node
var shot := 0
const S := Fighter.State
func _init() -> void:
	_run()
func _run() -> void:
	Finisher.on = true
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/FINISH"))
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load((get_script() as Script).resource_path.get_base_dir().path_join("film_main.gd")))
	game.last_path = ""
	root.add_child(game)
	for f in DirAccess.get_files_at("res://art/sfx/own"):  # not in git: only this film's
		if f.begins_with("finish_") and f.ends_with(".wav"):
			var slot: String = f.get_basename().rsplit("_", true, 1)[0]
			var all: Array = game.effects.sound.takes.get_or_add(slot, [])
			all.append(load("res://art/sfx/own/" + f))
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for i in 30: await process_frame
	var side: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var up: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	for c: Array in [["colosseum", side, [-15, 15], 260, 190], ["montsaintmichel", up, [-14, 14], 300, 190, ["knight", "chief"]], ["colosseum", InputFrame.pack(InputFrame.SPECIAL, 0, 127), [-4, 4], 260, 190], ["montsaintmichel", side, [-22, 22], 280, 190, ["huscarl", "knight"]], ["colosseum", up, [-9, 9], 320, 190, ["huscarl", "monk"]]]:
		await _scene(c)
	quit()
func _setup(sim: Sim, c: Array) -> void:
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = int(c[2][i]) * Fighter.SUB + (sim.stage.floor_left + sim.stage.floor_right) / 2; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = int(c[3]) * 1000
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray((c[5] if c.size() > 5 else ["knight", "huscarl"]) + ["monk", "chief"])
	game.rules.mode = 0
	game.lives_arg = 1
	game._seed_given = true
	game.seed_value = 7
	game._set_stage(c[0])
	game._show_fighters()
	game._restart()
	_setup(game.sim, c)
	game.camera.reset(game.sim); game._look()
	game._ticks = game.HINT_FRAMES
	for w in ["knight", "huscarl", "chief", "monk"]: FramePlayer.warm(w)
	for i in 8: await process_frame
	game.plan = [c[1]]
	var seen := ""
	for i in int(c[4]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if OS.has_environment("CI") and root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		if i >= 15:
			if OS.has_environment("CI"): root.get_texture().get_image().save_jpg("res://_film/out/FINISH/%05d.jpg" % shot, 0.95)
			shot += 1
		if not game.finisher._show.is_empty() and seen == "":
			seen = "show at %d, open %d, burst %d, across %s" % [game.sim.frame, game.finisher._show.open, game.finisher._show.burst, game.finisher._show.across]
		if game.sim.winner() != -1 and not seen.contains("won"): seen += " won at %d" % game.sim.frame
	print("SCENE %s | %s | physics us, frames, most moving, most draw calls: %s" % [c[0], seen, game.most]); game.most = {}
