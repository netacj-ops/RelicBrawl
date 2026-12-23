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
	for d in ["SMOKE", "DARK"]: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/" + d))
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
	var SP := InputFrame.SPECIAL
	for c: Array in [  # name, his x, the Knight's x, the Knight's %, presses, frames, stage
		["warm", 200, 300, 0, [[0, 0, 0, _in(0)]], 40, "montsaintmichel"],
		["mv_run", 110, 400, 0, [[0, 14, 44, _in(0, 48)], [0, 50, 82, _in(0, 127)], [0, 82, 112, _in(0, -127)], [0, 118, 126, _in(0, 127)]], 150, "montsaintmichel"],
		["mv_jump", 110, 400, 0, [[0, 10, 24, _in(0, 127)], [0, 24, 32, _in(J, 100)], [0, 33, 52, _in(0, 60)], [0, 54, 60, _in(J, 60)], [0, 61, 70, _in(0, -60)]], 135, "montsaintmichel"],
		["mv_dodge", 180, 400, 0, [[0, 10, 12, _in(SH, 0, 100)], [0, 50, 52, _in(SH, 127)], [0, 95, 97, _in(SH, -127)]], 145, "montsaintmichel"],
		["mv_run", 110, 400, 0, [[0, 14, 44, _in(0, 48)], [0, 50, 82, _in(0, 127)], [0, 82, 112, _in(0, -127)], [0, 118, 126, _in(0, 127)]], 150, "causeway"],
		["mv_jump", 110, 400, 0, [[0, 10, 24, _in(0, 127)], [0, 24, 32, _in(J, 100)], [0, 33, 52, _in(0, 60)], [0, 54, 60, _in(J, 60)], [0, 61, 70, _in(0, -60)]], 135, "causeway"],
		["mv_dodge", 180, 400, 0, [[0, 10, 12, _in(SH, 0, 100)], [0, 50, 52, _in(SH, 127)], [0, 95, 97, _in(SH, -127)]], 145, "causeway"]]:
		await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["shinobi", "knight", "ronin", "chief"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage(c[6])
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
			root.get_texture().get_image().save_jpg("res://_film/out/%s/%05d.jpg" % ["DARK" if c[6] != "montsaintmichel" else "SMOKE", shot], 0.95)
			shot += 1
	print("SCENE %s: he %d at %d, foe %d %% at %d" % [c[0], sim.fighters[0].state, sim.fighters[0].x / 256, sim.fighters[1].percent / 1000, sim.fighters[1].x / 256])
