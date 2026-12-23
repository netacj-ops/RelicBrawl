extends SceneTree
var game: Node
var shot := 0
var wear := 0
const S := Fighter.State
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(b, x, y, c)
func _run() -> void:
	Engine.max_fps = 0
	for d in ["SPECIALS"]: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/" + d))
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
		["sickle_air", 200, 262, 40, [[1, 11, 14, _in(J)], [0, 6, 9, _in(J)], [0, 18, 20, _in(SP, 100)]], 110, "montsaintmichel"],
		["usmash", 200, 220, 60, [[0, 14, 50, _in(SM, 0, 0, InputFrame.C_UP)]], 110, "montsaintmichel"],
		["teleport", 130, 400, 0, [[0, 14, 16, _in(SP, 0, -127)], [0, 17, 34, _in(0, 90, -90)]], 90, "montsaintmichel"],
		["teleport_side", 130, 400, 0, [[0, 14, 16, _in(SP, 0, -127)], [0, 17, 34, _in(0, 127)]], 80, "montsaintmichel"]]:
		await _scene(c)
	for alt in 6:  # his six colours: a run and a charged smash
		wear = alt
		await _scene(["colour_%d" % alt, 200, 330, 0, [[0, 2, 14, _in(0, 127)], [0, 22, 50, _in(SM, 0, 0, InputFrame.C_RIGHT)]], 70, "colosseum" if alt % 2 else "montsaintmichel"])
	var top := CanvasLayer.new(); top.layer = 100; root.add_child(top)  # the feats page, eight lines a page
	top.add_child(RecordsScreen.new(true))
	for n in 12:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://_film/out/SPECIALS/%05d.jpg" % shot, 0.95); shot += 1
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["shinobi", "knight", "ronin", "chief"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage(c[6])
	game.seed_value = 5
	FighterSelect.alts = PackedInt32Array([wear, -1, -1, -1])
	game._restart()
	print("COLOUR %d worn %d" % [wear, game.alt_of(0)])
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
			root.get_texture().get_image().save_jpg("res://_film/out/%s/%05d.jpg" % ["SPECIALS", shot], 0.95)
			shot += 1
	print("SCENE %s: he %d at %d, foe %d %% at %d" % [c[0], sim.fighters[0].state, sim.fighters[0].x / 256, sim.fighters[1].percent / 1000, sim.fighters[1].x / 256])
