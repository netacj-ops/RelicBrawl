extends SceneTree
# The real match screen, stepped by hand; one picture a sim frame. args after --: out=<dir> stage=<id> picks=a,b foe=c beats=all|a,b: every fighter picked is filmed now and new
const SUB := 256
var kv := {"stage": "fjord", "picks": "huscarl", "foe": "knight", "beats": "all"}
var game: Node
var n := 0
var dir := ""
const S := InputFrame.SPECIAL
const A := InputFrame.ATTACK
# [frames before, [ [frames, buttons, x, y], ...], frames after, gap to the foe, height above the floor, facing, x off the middle]
var beats := {  # and: the foe's height, the foe's own plan
	"knight_up": [8, [[3, S, 0, -90]], 70, 40, 0, 1, -20],
	"knight_smash": [8, [[3, InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT]], 60, 70, 0, 1, -20],
	"monk_side": [8, [[3, S, 90, 0]], 55, 90, 0, 1, -40],
	"monk_up": [8, [[3, S, 0, -90]], 70, 120, 0, 1, -20],
	"monk_slide": [8, [[3, S, 0, 90], [9, 0, 0, 0], [3, S, 0, 0]], 55, 170, 0, 1, -70],
	"monk_dive": [8, [[3, S, 0, 90]], 45, 170, 90, 1, -60],
	"chief_up": [8, [[3, S, 0, -90]], 85, 120, 0, 1, -40],
	"jarl_up": [8, [[3, S, 0, -90]], 80, 120, 0, 1, -40],
	"jarl_side": [8, [[3, S, 90, 0]], 100, 150, 0, 1, -110],
	"knight_cleave": [8, [[3, S, 0, -90], [32, 0, 0, 0], [3, A, 0, 0]], 55, 60, 0, 1, -20],
	"knight_crash": [8, [[3, S, 0, 90]], 80, 90, 0, 1, -20],
	"knight_plunge": [8, [[3, S, 0, 90]], 55, 90, 70, 1, -20],
	"jarl_down": [8, [[3, S, 0, 90]], 70, 26, 0, 1, 0],
	"jarl_down_left": [8, [[3, S, 0, 90]], 110, 26, 0, -1, 0],
	"jarl_heave": [8, [[3, S, 0, 90]], 60, 22, 90, 1, 0, 90],
	"jarl_snatch": [8, [[3, S, 0, 90]], 80, 34, 0, 1, 0, 0, [[4, 0, 0, 0], [3, A, 0, 0]]],
}
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	create_timer(600.0).timeout.connect(quit)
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
	game.draw_size._slow = 9.0  # filming is slow; keep the full picture
	var names := {"huscarl": "jarl", "chief": "chief", "monk": "monk", "knight": "knight"}
	for who: String in kv.picks.split(","):
		game.set_physics_process(true)
		game.picks[0] = who
		game.picks[1] = kv.foe if who != kv.foe else "huscarl"
		game._want = 2
		game._set_stage(kv.stage)
		game._restart()
		for i in 150:
			await process_frame
		game._close_menu()
		game._restart()
		game.set_physics_process(false)
		game.set_process_input(false)
		game.set_process_unhandled_input(false)
		root.size = Vector2i(1920, 1080)
		for k in ["title", "menu", "chooser", "picker", "versus"]:
			if game.get(k) != null:
				game.get(k).queue_free()
				game.set(k, null)
		while game.sim.start_left > 0 or game.sim.frame < 30:
			_tick(InputFrame.NEUTRAL)
			await process_frame
		var moving: Node2D = game.effects.moving
		for look: String in kv.get("looks", "now,new").split(","):
			moving.take(data.moves if look == "new" else _old(data.moves), true)
			dir = kv.out + "/" + who + "_" + look
			DirAccess.make_dir_recursive_absolute(dir)
			n = 0
			for name: String in beats:
				if not name.begins_with(names[who]) or (kv.beats != "all" and not name in kv.beats.split(",")):
					continue
				await _beat(name)
			print("FILM ", dir, " ", n)
	quit()
func _tick(first: int, second := InputFrame.NEUTRAL) -> void:
	if game.menu != null:  # the owner's pad or a lost focus paused it
		game._close_menu()
	for i in game.count:
		game.inputs[i] = first if i == 0 else second if i == 1 else InputFrame.NEUTRAL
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
	var up: int = b[7] if b.size() > 7 else 0
	_put(1, mid + b[3] * b[5], up, -b[5])
	game.effects.clear()
	for k in 50:  # the camera settles; nobody moves
		if b[4] > 0:
			_put(0, mid, b[4], b[5])
			if up > 0:
				_put(1, mid + b[3] * b[5], up, -b[5])
		_tick(InputFrame.NEUTRAL)
		if k % 10 == 0:
			await process_frame
	var plan := []
	for k in int(b[0]):
		plan.append(InputFrame.NEUTRAL)
	for p: Array in b[1]:
		for k in int(p[0]):
			plan.append(InputFrame.pack(p[1], p[2], p[3], p[4] if p.size() > 4 else 0))
	for k in int(b[2]):
		plan.append(InputFrame.NEUTRAL)
	print("BEAT ", name, " ", n, " ", dir)
	var foe := []
	for k in int(b[0]):
		foe.append(InputFrame.NEUTRAL)
	for p: Array in b[8] if b.size() > 8 else []:
		for k in int(p[0]):
			foe.append(InputFrame.pack(p[1], p[2], p[3], 0))
	for k in plan.size():
		_tick(plan[k], foe[k] if k < foe.size() else InputFrame.NEUTRAL)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [dir, n], 0.94)
		n += 1

## The same moves without the layers of this part.
func _old(moves: Dictionary) -> Dictionary:
	var out := {}
	for m: String in moves:
		var part2: bool = m.get_slice("/", 1) in ["cleave", "cleave_land", "crash", "lift", "heave", "snatch"] or m == "huscarl/dspecial"
		out[m] = moves[m].filter(func(r: Dictionary) -> bool: return part2 or not (r.sheet.begins_with("shed") or r.sheet.begins_with("chips")))
	return out
