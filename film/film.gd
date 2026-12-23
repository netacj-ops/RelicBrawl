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
	for d in ["SHINOBI", "MOVES"]: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/" + d))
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
	var SH := InputFrame.SHIELD
	for c: Array in [  # name, his x, the Knight's x, the Knight's %, presses, frames
["warm", 200, 300, 0, [[0, 0, 0, _in(0)]], 40],
		["jab", 230, 256, 10, [[0, 8, 9, _in(A)], [0, 20, 21, _in(A)], [0, 34, 35, _in(A)]], 75],
		["utilt", 230, 246, 30, [[0, 8, 9, _in(A, 0, -60)]], 75],
		["dash_attack", 130, 235, 30, [[0, 8, 30, _in(0, 127)], [0, 24, 25, _in(A, 127)]], 90],
		["fair", 196, 250, 30, [[0, 6, 7, _in(J)], [0, 12, 13, _in(A, 100)]], 75],
		["grab", 200, 246, 40, [[0, 10, 11, _in(InputFrame.GRAB)], [0, 74, 76, _in(0, 127)]], 130],
		["ftilt", 200, 238, 25, [[0, 12, 13, _in(A, 60)]], 90],
		["fsmash", 180, 264, 45, [[0, 14, 70, _in(SM, 0, 0, 4)]], 140],
		["usmash", 215, 241, 35, [[0, 14, 62, _in(SM, 0, 0, 1)], [1, 40, 62, _in(0, -60)]], 125],
		["dsmash", 225, 283, 40, [[0, 14, 64, _in(SM, 0, 0, 2)]], 125],
		["mv_ground", 110, 372, 0, [[0, 40, 100, _in(0, 48)], [0, 130, 170, _in(0, 127)], [0, 170, 205, _in(0, -127)], [0, 230, 262, _in(0, 127)]], 300],
		["mv_air", 110, 372, 0, [[0, 14, 40, _in(0, 127)], [0, 40, 50, _in(J, 127)], [0, 51, 66, _in(0, 127)], [0, 66, 72, _in(J, 80)], [0, 73, 95, _in(0, 60)], [0, 125, 133, _in(J)], [0, 142, 144, _in(SH, 90, -60)]], 200],
		["mv_dodge", 180, 372, 0, [[0, 14, 16, _in(SH, 0, 100)], [0, 60, 62, _in(SH, 127)], [0, 110, 112, _in(SH, -127)]], 165],
		["mv_utilt", 230, 246, 30, [[0, 14, 15, _in(A, 0, -60)]], 90],
		["mv_usmash", 215, 241, 35, [[0, 14, 40, _in(SM, 0, 0, 1)]], 115]]:
		await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["shinobi", "knight", "ronin", "chief"])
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
		f.x = int(c[1 + i]) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = int(c[3]) * 1000
	game.plan = c[4]
	print("SCENE %s from %d" % [c[0], Engine.get_process_frames()])
	for n in int(c[5]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		if c[0] != "warm":
			if paused or game.sim != sim: print("SCENE SPOILED: a menu or another match at picture %d" % shot)
			root.get_texture().get_image().save_jpg("res://_film/out/%s/%05d.jpg" % ["MOVES" if c[0].begins_with("mv_") else "SHINOBI", shot], 0.95)
			shot += 1
	print("SCENE %s: he %d at %d, foe %d %% at %d" % [c[0], sim.fighters[0].state, sim.fighters[0].x / 256, sim.fighters[1].percent / 1000, sim.fighters[1].x / 256])
