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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/anc3"))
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
		["sword", 200, 244, 40, [[1, 10, 10, _in(SM)], [0, 16, 16, _in(SP, 0, 127)]], 115, "knight"],
		["jab", 220, 246, 30, [[0, 10, 10, _in(SP, 0, 127)], [1, 20, 20, _in(A)]], 105, "gladiator"],
		["ledge", -14, 22, 60, [[0, 2, 2, _in(SP, 0, 127)], [1, 2, 2, _in(A, -60)]], 115, "knight"],
		["axe", 130, 330, 20, [[0, 10, 10, _in(SP)]], 90, "knight"],
		["uair", 200, 300, 0, [[0, 8, 12, _in(J)], [0, 26, 27, _in(A, 0, -60)]], 80, "knight"]]:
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
	game.plan = c[4]
	print("SCENE %s from %d" % [c[0], Engine.get_process_frames()])
	for n in int(c[5]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		if c[0] != "warm":
			if paused or game.sim != sim: print("SCENE SPOILED: a menu or another match at picture %d" % shot)
			root.get_texture().get_image().save_jpg("res://_film/out/anc3/%05d.jpg" % shot, 0.95)
			shot += 1
	print("SCENE %s: he %d at %d, foe %d %% at %d" % [c[0], sim.fighters[0].state, sim.fighters[0].x / 256, sim.fighters[1].percent / 1000, sim.fighters[1].x / 256])
