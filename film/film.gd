extends SceneTree
var game: Node
var label := Label.new()
var shot := 0
const S := Fighter.State
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)
func _run() -> void:
	Engine.max_fps = 0
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""  # the owner's own picks stay as they are
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new(); layer.layer = 60; root.add_child(layer)
	label.add_theme_font_override("font", Tempest.BODY); label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); label.add_theme_constant_override("outline_size", 5)
	label.position = Vector2(24, 16); layer.add_child(label)
	for i in 30: await process_frame
	var B: int = InputFrame.SPECIAL
	var A: int = InputFrame.ATTACK
	game.draw_size._slow = 9.0  # filming is slow; keep the full picture
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute("res://_film/out/knight")
	for c: Array in [  # title, foe, his x, the foe's x, the foe's %, presses, frames
		["", "chief", 175, 285, 0, [[25, 125, _in(0, 62)]], 125],
		["", "chief", 215, 252, 0, [[8, 30, _in(B, 127)]], 75]]:
		await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["knight", c[1], "ronin", "chief"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage("colosseum")
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000  # the key help is over
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = int(c[2 + i]) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = int(c[4]) * 1000
	label.text = c[0]
	game.plan = c[5]
	for n in int(c[6]):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://_film/out/knight/%05d.jpg" % shot, 0.94)
		shot += 1
	print("SCENE %s: he %d, foe %d %%" % [c[0], sim.fighters[0].state, sim.fighters[1].percent / 1000])
