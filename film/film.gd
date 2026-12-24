extends SceneTree
# The Knight's movement before and after, for ci_film.sh: the same presses on both. All scenes "before", then all "after",
# each half the same length, so cut.sh can lay the halves over each other. Commit: one with knight_movement.patch in it.
const S := Fighter.State
const J := InputFrame.JUMP
const SCENES := [
	["One short dash, let go", 170, [[10, 0, 0], [2, 127, 0], [40, 0, 0], [2, -127, 0], [40, 0, 0]]],
	["Run, let go", 130, [[10, 0, 0], [26, 127, 0], [44, 0, 0]]],
	["Run, turn round, run back", 150, [[10, 0, 0], [22, 127, 0], [36, -127, 0], [30, 0, 0]]],
	["Dash left and right", 220, [[10, 0, 0], [5, 127, 0], [8, -127, 0], [8, 127, 0], [8, -127, 0], [8, 127, 0], [8, -127, 0], [30, 0, 0]]],
	["Walk, turn, walk", 200, [[10, 0, 0], [30, 80, 0], [30, -80, 0], [16, 0, 0]]],
	["Jump, land, dash", 170, [[10, 0, 0], [8, 90, J], [32, 90, 0], [4, 0, 0], [14, 127, 0], [36, 0, 0]]],
]
var game: Node
var own := {}  # his drawings as they are now: the game keeps the picture of a fighter from one scene to the next
var label := Label.new()
var dir: String = (get_script() as Script).resource_path.get_base_dir()


func _init() -> void:
	_run()


func _run() -> void:
	Engine.max_fps = 0
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load(dir.path_join("film_main.gd")))
	game.last_path = ""  # the owner's own picks stay as they are
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 60
	root.add_child(layer)
	label.add_theme_font_override("font", Tempest.BODY)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 6)
	label.position = Vector2(24, 120)
	layer.add_child(label)
	for i in 30:
		await process_frame
	FramePlayer.warm("knight")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("before.json")))
	for before: bool in [true, false]:
		print("HALF %s from %d" % ["before" if before else "after", Engine.get_frames_drawn()])
		for c: Array in SCENES:
			await _scene(c, old if before else {})
	print("END %d" % Engine.get_frames_drawn())
	quit()


func _scene(c: Array, old: Dictionary) -> void:
	game.plan = []
	game.count = 2
	game.picks = PackedStringArray(["knight", "gladiator", "gladiator", "gladiator"])
	game.lives_arg = 3
	game._seed_given = true
	game.seed_value = 1
	game._set_stage("montsaintmichel")
	game._show_fighters()
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._entrance = false
	var f: Fighter = sim.fighters[0]
	for key: String in old.get("tuning", {}):
		f._t.set(key, int(old.tuning[key]))
	if own.is_empty():
		own = game.frames[0].anims
	var anims: Dictionary = own.duplicate()
	if not old.is_empty():
		anims.merge(old.anims, true)
		anims.erase("dash_stop")
	game.frames[0].anims = anims
	for i in 2:
		var g: Fighter = sim.fighters[i]
		g.x = (int(c[1]) if i == 0 else 350) * Fighter.SUB
		g.y = sim.stage.floor_y
		g.vx = 0
		g.vy = 0
		g.ground = 0
		g.state = S.IDLE
		g.state_frame = 0
		g.facing = 1 if i == 0 else -1
	game.camera.reset(sim)
	game._look()
	game._ticks = game.HINT_FRAMES
	label.text = "%s: %s" % ["BEFORE" if not old.is_empty() else "AFTER", c[0]]
	var plan: Array = c[2].duplicate(true)
	var steps := 0
	for p: Array in plan:
		steps += int(p[0])
	game.plan = plan
	var moved := -1
	var from: int = f.x
	for i in steps:
		await process_frame
		if moved < 0 and f.x != from:
			moved = i
	print("%s | %d steps, first moved on %d, ends in %s with vx %d" % [label.text, steps, moved, S.keys()[f.state], f.vx])
