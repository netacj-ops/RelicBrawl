extends SceneTree
# The real match screen, stepped by hand; one picture a sim frame. args after --: out=<dir> stage=<id> picks=a,b foe=c beats=all|a,b: every fighter picked is filmed now and new
const SUB := 256
var kv := {"stage": "fjord", "picks": "huscarl", "foe": "knight", "beats": "all"}
var game: Node
var n := 0
var dir := ""
const A := InputFrame.ATTACK
const M := InputFrame.SMASH
# [frames before, [ [frames, buttons, x, y], ...], frames after, gap to the foe, height above the floor, facing, x off the middle]
var beats := {
	"jab": [2, [[2, A, 0, 0], [7, 0, 0, 0], [2, A, 0, 0], [5, 0, 0, 0], [2, A, 0, 0], [5, 0, 0, 0], [2, A, 0, 0], [5, 0, 0, 0], [2, A, 0, 0]], 12, 170, 0, 1, -30],
	"ftilt": [2, [[2, A, 60, 0]], 24, 170, 0, 1, -30],
	"utilt": [2, [[2, A, 0, -60]], 22, 170, 0, 1, -30],
	"dtilt": [2, [[4, 0, 0, 60], [2, A, 0, 60]], 22, 170, 0, 1, -30],
	"dash": [2, [[14, 0, 127, 0], [2, A, 70, 0]], 30, 230, 0, 1, -90],
	"fsmash": [2, [[2, M, 127, 0]], 42, 170, 0, 1, -30],
	"usmash": [2, [[2, M, 0, -127]], 34, 170, 0, 1, -30],
	"dsmash": [2, [[2, M, 0, 127]], 42, 170, 0, 1, -30],
	"nair": [1, [[2, A, 0, 0]], 34, 170, 70, 1, -30],
	"fair": [1, [[2, A, 60, 0]], 24, 170, 70, 1, -30],
	"bair": [1, [[2, A, -60, 0]], 24, 170, 70, 1, -30],
	"uair": [1, [[2, A, 0, -60]], 28, 170, 70, 1, -30],
	"dair": [1, [[2, A, 0, 60]], 50, 170, 45, 1, -30],
}
func _init() -> void:
	_save720()
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	create_timer(280.0).timeout.connect(quit)
	root.gui_disable_input = true
	Rumble._loaded = true
	Rumble.on = false
	_run()
func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	await process_frame
	if game.title != null:
		game.title.start.emit()
	await process_frame
	game._close_menu()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move_fx.json"))
	var names := {"huscarl": "jarl", "chief": "chief", "monk": "monk", "knight": "knight"}
	for who: String in kv.picks.split(","):
		game.set_physics_process(true)
		game.picks[0] = who
		game.picks[1] = kv.foe if who != kv.foe else "huscarl"
		game._want = 2
		game._set_stage(kv.stage)
		game._restart()
		for i in 30:
			await process_frame
		game._close_menu()
		game._restart()
		game.set_physics_process(false)
		game.set_process_input(false)
		game.set_process_unhandled_input(false)
		game.set_process_unhandled_key_input(false)
		for k in ["title", "menu", "chooser", "picker", "versus"]:
			if game.get(k) != null:
				game.get(k).queue_free()
				game.set(k, null)
		while game.sim.start_left > 0 or game.sim.frame < 30:
			_tick(InputFrame.NEUTRAL)
			await process_frame
		var moving: Node2D = game.effects.moving
		for look: String in kv.get("looks", "old,new").split(","):
			moving.take(data.moves if look == "new" else _base(data.moves), true)
			dir = "" + who + "_" + look
			n = 0
			for name: String in beats:
				if (kv.beats != "all" and not name in kv.beats.split(",")):
					continue
				await _beat(name)
			print("FILM ", dir, " ", n)
	quit()
func _base(moves: Dictionary) -> Dictionary:  # without this part's entries
	var out := {}
	for m: String in moves:
		if not moves[m].any(func(r: Dictionary) -> bool: return r.sheet.begins_with("hit_")):
			out[m] = moves[m]
	return out
func _tick(first: int) -> void:
	if game.menu != null:  # the owner's pad or a lost focus paused it
		game._close_menu()
	for i in game.count:
		game.inputs[i] = first if i == 0 else InputFrame.NEUTRAL
	game.sim.step(game.inputs)
	game._ticks = 9999  # past the key help of a fight's first seconds
	game._after_step()
	game.stage.at_frame(game.sim.frame)
	for i in 4:
		game._place(i)
	game.hud.tick()
	game.queue_redraw()
	game.over.queue_redraw()
func _put(i: int, x: int, up: int, facing: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	f.spawn(x, game.sim.stage.floor_y / SUB - up)
	f.lives = 3
	f.ground = 0 if up == 0 else -1
	f.facing = facing
	f.percent = 30000 if i == 1 else 0
	f.invuln = 0
	f.invincibility = 0
	f.state = Fighter.State.IDLE if up == 0 else Fighter.State.AIR
	f.state_frame = 0
func _beat(name: String) -> void:
	var b: Array = beats[name]
	var st: Stage = game.sim.stage
	var mid: int = (st.floor_left + st.floor_right) / 2 / SUB + int(b[6])
	_put(0, mid, b[4], b[5])
	_put(1, mid + b[3] * b[5], 0, -b[5])
	game.effects.clear()
	for k in 50:  # the camera settles; nobody moves
		if b[4] > 0:
			_put(0, mid, b[4], b[5])
		_tick(InputFrame.NEUTRAL)
		if k % 10 == 0:
			await process_frame
	var plan := []
	for k in int(b[0]):
		plan.append(InputFrame.NEUTRAL)
	for p: Array in b[1]:
		for k in int(p[0]):
			plan.append(InputFrame.pack(p[1], p[2], p[3], 0))
	for k in int(b[2]):
		plan.append(InputFrame.NEUTRAL)
	print("BEAT ", name, " ", n, " ", dir)
	var doing := []
	var first := -1
	for p: int in plan:
		_tick(p)
		var f: Fighter = game.sim.fighters[0]
		doing.append(game.effects._doing(f) if game.effects._doing(f) != "" else Fighter.State.keys()[f.state])
		if first < 0:
			first = Engine.get_process_frames()
		await process_frame
		n += 1
	print("DID ", dir.get_file(), " ", name, " ", first, " ", first + plan.size(), " ", " ".join(PackedStringArray(doing)))

func _save720() -> void:
	var to := "res://_film/out/CJ"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	await process_frame
	print("SAVED720 from %d" % Engine.get_process_frames())
	while true:
		DrawSize._slow = 9.0
		if root.size != Vector2i(1280, 720): root.borderless = true; root.size = Vector2i(1280, 720)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(to + "/%05d.jpg" % Engine.get_process_frames(), 0.95)
