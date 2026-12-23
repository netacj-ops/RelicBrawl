extends SceneTree
# The finishing blow, round 4: a duel with the results, two last lives in a crowd, the Shinobi as winner and as loser. Presses only; the hits are the sim's own.
var game: Node
var shot := 0
const S := Fighter.State
func _init() -> void:
	_run()
func _run() -> void:
	Finisher.on = true
	Finisher.force = true
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/FINISH"))
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load((get_script() as Script).resource_path.get_base_dir().path_join("film_main.gd")))
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for i in 30: await process_frame
	var right: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var left: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT)
	var up: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	var walk := func(x: int) -> int: return InputFrame.pack(0, x, 0)
	# [map, fighters, x from the middle, facing, %, rules, presses, frames, colours]
	var scenes: Array = [
		["colosseum", ["knight", "huscarl"], [-15, 15], [1, -1], [0, 260], 0, [[0, 20, 23, right]], 345, [-1, -1]],
		["montsaintmichel", ["knight", "huscarl", "chief", "shinobi"], [40, 70, -75, -105], [1, -1, -1, 1], [0, 250, 260, 0], 0,
			[[0, 20, 23, right], [2, 14, 17, left], [3, 14, 40, InputFrame.pack(InputFrame.SHIELD, 0, 0)], [3, 78, 81, right], [0, 110, 175, walk.call(-60)], [3, 150, 215, walk.call(60)], [0, 215, 218, left], [3, 222, 225, InputFrame.pack(InputFrame.JUMP, 0, 0)]], 300, [-1, -1, -1, 3]],
		["colosseum", ["shinobi", "monk"], [-22, 22], [1, -1], [0, 300], 0, [[0, 20, 23, right]], 190, [1, -1]],
		["montsaintmichel", ["huscarl", "shinobi"], [-16, 16], [1, -1], [0, 149], 1, [[0, 20, 23, right]], 170, [-1, 2]]]
	for c: Array in scenes:
		await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	var n: int = c[1].size()
	game.count = n
	game.picks = PackedStringArray(c[1] + ["monk", "chief", "knight"].slice(0, 4 - n))
	game.rules.mode = MatchRules.Mode.STAMINA if c[5] == 1 else MatchRules.Mode.STOCK
	FighterSelect.alts = PackedInt32Array(c[8])
	game.lives_arg = 1
	game._seed_given = true
	game.seed_value = 7
	game._set_stage(c[0])
	game._show_fighters()
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	for i in n:
		var f: Fighter = sim.fighters[i]
		f.x = int(c[2][i]) * Fighter.SUB + (sim.stage.floor_left + sim.stage.floor_right) / 2; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0; f.facing = c[3][i]
		f.percent = int(c[4][i]) * 1000
	game.camera.reset(game.sim); game._look()
	game._ticks = game.HINT_FRAMES
	for w in ["knight", "huscarl", "chief", "monk", "shinobi"]: FramePlayer.warm(w)
	for i in 8: await process_frame
	game.plan = c[6]
	var seen := PackedStringArray()
	for i in int(c[7]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if root.size != Vector2i(1280, 720): root.borderless = true; root.size = Vector2i(1280, 720)
		await RenderingServer.frame_post_draw
		if i >= 12:
			root.get_texture().get_image().save_jpg("res://_film/out/FINISH/%05d.jpg" % shot, 0.95)
			shot += 1
		for one: Finisher in [game.finisher] + game.finisher.others.values():
			if not one._show.is_empty():
				var line := "%s of %d by %d, open %d, burst %d" % ["the last" if one.boss == null else "beside", one._show.who, one._show.by, one._show.open, one._show.burst]
				if not seen.has(line): seen.append(line)
		if sim.winner() != -1 and not Array(seen).any(func(s: String) -> bool: return s.begins_with("won")): seen.append("won at %d, picture %d" % [sim.frame, shot])
	print("SCENE %s until picture %d | %s | physics us, frames, most moving, most draw calls: %s" % [c[0], shot, " | ".join(seen), game.most]); game.most = {}
