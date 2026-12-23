extends SceneTree
var game: Node
var shot := 0
const S := Fighter.State
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(b, x, y, c)
func _run() -> void:
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/one"))
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""
	root.gui_disable_input = true  # the owner's own game may be running: his controller must not reach this one
	Rumble._loaded = true; Rumble.on = false
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for i in 30: await process_frame
	var SM := InputFrame.SMASH
	var A := InputFrame.ATTACK
	var J := InputFrame.JUMP
	var SP := InputFrame.SPECIAL
	for c: Array in [  # name, his x, the foe's x, the foe's %, presses, frames, the foe
		["warm", 200, 300, 0, [[0, 0, 0, _in(0)]], 40, "knight"],
		["stand", 130, 40, 0, [[0, 10, 40, _in(SP)]], 112, "knight"],
		["walk", 130, 40, 0, [[0, 10, 40, _in(SP)], [0, 66, 124, _in(0, 62)]], 112, "knight"],
		["run", 130, 40, 0, [[0, 10, 40, _in(SP)], [0, 70, 124, _in(0, 127)]], 112, "knight"],
		["jump", 130, 40, 0, [[0, 10, 40, _in(SP)], [0, 72, 80, _in(J)]], 112, "knight"],
		["fsmash", 200, 236, 0, [[0, 10, 10, _in(SM, 0, 0, 4)]], 60, "knight"],
		["usmash", 200, 214, 0, [[0, 10, 10, _in(SM, 0, 0, 1)]], 60, "knight"],
		["dsmash", 200, 230, 0, [[0, 10, 10, _in(SM, 0, 0, 2)]], 60, "knight"],
		["taunt", 200, 300, 0, [[0, 5, 5, _in(InputFrame.TAUNT)]], 75, "knight"]]:
		await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["chief", c[6], "gladiator", "ronin"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage("montsaintmichel")
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = int(c[1 + i]) * Fighter.SUB + (sim.stage.floor_right if c[0] == "ledge" else 0); f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 - 2 * i
	if c[0] == "ledge":
		sim.fighters[1].y -= 34 * Fighter.SUB; sim.fighters[1].ground = -1; sim.fighters[1].state = S.AIR
	sim.fighters[1].percent = int(c[3]) * 1000
	if c[0].ends_with("smash"): sim.fighters[0].coup = 300
	game.plan = c[4]
	print("SCENE %s from %d" % [c[0], Engine.get_process_frames()])
	for n in int(c[5]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if root.size != Vector2i(1280, 720): root.borderless = true; root.size = Vector2i(1280, 720)
		await RenderingServer.frame_post_draw
		if c[0] != "warm":
			if paused or game.sim != sim: print("SCENE SPOILED: a menu or another match at picture %d" % shot)
			root.get_texture().get_image().save_jpg("res://_film/out/one/%05d.jpg" % shot, 0.95)
			shot += 1
			var d: FramePlayer = game.frames[0]
			if d.shown[0].ends_with("_one") or sim.fighters[0].shot != 0: print("ONE %s %d: %s shot %d left %d" % [c[0], n, d.shown, sim.fighters[0].shot, sim.fighters[0].shot_left])
	print("SCENE %s: he %d at %d, foe %d %% at %d" % [c[0], sim.fighters[0].state, sim.fighters[0].x / 256, sim.fighters[1].percent / 1000, sim.fighters[1].x / 256])
