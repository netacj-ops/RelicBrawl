extends SceneTree
## Every move of one fighter (who=knight) for the eye check: near camera, the move's name in the picture, the foe where the
## blow should just reach him. Saves the full picture (a film), a row of stills a move, the same with boxes where it hits,
## and a log line "D," a tick with the drawing shown and its place, for check_25dec/_work/flow.py.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const ST := Fighter.State
const COLS := 6
const CELL := Vector2i(330, 270)
const FAR := [200]
## [name, gaps, heights of him, height of the foe, his damage, longest, what must happen: "", "hit" or a state of his]
var scenes: Array = [["stand", FAR, [0], 0, [0], 190, ""], ["walk", FAR, [0], 0, [0], 175, ""], ["run_stop_turn", FAR, [0], 0, [0], 170, ""], ["turn", FAR, [0], 0, [0], 40, ""],
	["jump_double_land", FAR, [0], 0, [0], 140, ""], ["short_hop", FAR, [0], 0, [0], 60, ""], ["crouch", FAR, [0], 0, [0], 80, ""],
	["shield", FAR, [0], 0, [0], 70, ""], ["roll_f", FAR, [0], 0, [0], 70, ""], ["roll_b", FAR, [0], 0, [0], 70, ""], ["spot_dodge", FAR, [0], 0, [0], 60, ""], ["air_dodge", FAR, [60], 0, [0], 80, ""],
	["jab1_2_3", [], [0], 0, [0], 110, "hit"], ["ftilt", [], [0], 0, [0], 90, "hit"], ["utilt", [], [0], 0, [0], 90, "hit"], ["dtilt", [], [0], 0, [0], 70, "hit"], ["dash_attack", [], [0], 0, [0], 110, "hit"],
	["fsmash", [], [0], 0, [0], 110, "hit"], ["fsmash_charged", [], [0], 0, [0], 170, "hit"], ["usmash", [], [0], 0, [0], 110, "hit"], ["dsmash", [], [0], 0, [0], 110, "hit"],
	["nair", [], [30, 45], 0, [0], 90, "hit"], ["fair", [], [30, 45], 0, [0], 90, "hit"], ["bair", [-1], [30, 45], 0, [0], 90, "hit"], ["uair", [], [40], 85, [0], 90, "hit"], ["dair", [], [60, 90, 120], 0, [0], 100, "hit"],
	["nspecial", [], [0], 0, [0], 150, "hit"], ["nspecial_held", [], [0], 0, [0], 190, "hit"], ["nspecial_air", [], [50, 80], 0, [0], 130, "hit"], ["sspecial", [], [0], 0, [0], 150, "hit"], ["sspecial_air", [], [50, 80], 0, [0], 130, "hit"],
	["uspecial", [], [0], 0, [0], 170, "hit"], ["uspecial_air", [], [50, 80], 0, [0], 170, "hit"], ["dspecial", [], [0], 0, [0], 150, "hit"], ["dspecial_air", [], [50, 80, 110], 0, [0], 130, "hit"],
	["grab_miss", FAR, [0], 0, [0], 70, ""], ["grab_pummel_throw_f", [], [0], 0, [0], 150, "GRAB_HOLD"], ["throw_b", [], [0], 0, [0], 110, "GRAB_HOLD"], ["throw_u", [], [0], 0, [0], 110, "GRAB_HOLD"], ["throw_d", [], [0], 0, [0], 110, "GRAB_HOLD"],
	["ledge_climb", FAR, [0], 0, [0], 130, "LEDGE_HANG"], ["ledge_roll", FAR, [0], 0, [0], 130, "LEDGE_HANG"], ["ledge_attack", FAR, [0], 0, [0], 130, "LEDGE_HANG"], ["ledge_jump", FAR, [0], 0, [0], 130, "LEDGE_HANG"],
	["hurt_light", [], [0], 0, [0], 80, "HITSTUN"], ["hurt_tumble_getup", [], [0], 0, [30, 45, 60, 75, 90, 105], 230, "KNOCKDOWN"], ["down_roll", [], [0], 0, [30, 45, 60, 75, 90, 105], 200, "KNOCKDOWN"], ["down_attack", [], [0], 0, [30, 45, 60, 75, 90, 105], 200, "KNOCKDOWN"],
	["held_and_thrown", [], [0], 0, [20], 160, "HELD"], ["shield_struck", [], [0], 0, [0], 90, "SHIELD_STUN"], ["taunt", FAR, [0], 0, [0], 260, ""], ["win", [], [0], 0, [0], 260, "hit"],
	["sspecial_whole", FAR, [0], 0, [0], 180, ""], ["sspecial_air_whole", FAR, [90], 0, [0], 150, ""], ["dash_attack_whole", FAR, [0], 0, [0], 90, ""], ["dair_land", FAR, [70], 0, [0], 80, ""], ["jump_land", FAR, [0], 0, [0], 90, ""],
	["fsmash_at45", [45], [0], 0, [0], 90, ""], ["fsmash_at55", [55], [0], 0, [0], 90, ""]]

var game: Node
var who := "knight"
var foe := "huscarl"
var label := Label.new()
var shot := 0
var rows: Array = []

func _init() -> void:
	_run()

func _my(name: String, t: int, me: Fighter) -> int:
	var on: bool = t >= 10 and t < 13
	var early: bool = t >= 3 and t < 6
	var A := InputFrame.ATTACK
	var B := InputFrame.SPECIAL
	var hung: bool = me.state == ST.LEDGE_HANG and me.state_frame >= 45 and me.state_frame < 48
	if name.begins_with("grab") or name.begins_with("throw"):
		if on:
			return InputFrame.pack(InputFrame.GRAB, 0, 0)
		if me.state != ST.GRAB_HOLD:
			return N
		if name == "grab_pummel_throw_f" and t < 60:
			return InputFrame.pack(A, 0, 0) if t % 24 < 2 else N
		return InputFrame.pack(0, {"f": 127, "b": -127}.get(name.right(1), 0), {"u": -127, "d": 127}.get(name.right(1), 0))
	match name:
		"walk": return InputFrame.pack(0, 60, 0) if t >= 10 and t < 90 else (InputFrame.pack(0, -60, 0) if t >= 110 and t < 150 else N)
		"run_stop_turn": return InputFrame.pack(0, 127, 0) if t >= 10 and t < 50 else (InputFrame.pack(0, 127, 0) if t >= 85 and t < 105 else (InputFrame.pack(0, -127, 0) if t >= 105 and t < 135 else N))
		"turn": return InputFrame.pack(0, -45, 0) if t >= 10 and t < 12 else N
		"jump_double_land": return InputFrame.pack(InputFrame.JUMP, 40, 0) if (t >= 10 and t < 30) or (t >= 36 and t < 50) else N
		"jump_land": return InputFrame.pack(InputFrame.JUMP, 0, 0) if t >= 10 and t < 30 else N
		"short_hop": return InputFrame.pack(InputFrame.JUMP | InputFrame.JUMP_BOTH, 0, 0) if t >= 10 and t < 12 else N
		"crouch": return InputFrame.pack(0, 0, 127) if t >= 10 and t < 50 else N
		"shield": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 10 and t < 45 else N
		"shield_struck": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if t >= 1 and t < 60 else N
		"roll_f", "roll_b": return InputFrame.pack(InputFrame.SHIELD, (127 if name == "roll_f" else -127) if t >= 14 and t < 17 else 0, 0) if t >= 10 and t < 17 else N
		"spot_dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 127 if t >= 14 else 0) if t >= 10 and t < 17 else N
		"air_dodge": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if early else N
		"jab1_2_3": return InputFrame.pack(A, 0, 0) if t >= 10 and t < 60 and (t - 10) % 12 < 2 else N
		"ftilt": return InputFrame.pack(A if t >= 14 else 0, 60, 0) if t >= 8 and t < 16 else N
		"utilt": return InputFrame.pack(A, 0, -50) if on else N
		"dtilt": return InputFrame.pack(A if t >= 16 else 0, 0, 100) if t >= 8 and t < 30 else N
		"dash_attack", "dash_attack_whole": return InputFrame.pack(A if t >= 19 else 0, 127, 0) if t >= 10 and t < 22 else N
		"fsmash", "win", "fsmash_at45", "fsmash_at55": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if on else N
		"fsmash_charged": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if t >= 10 and t < 90 else N
		"usmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP) if on else N
		"dsmash": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if on else N
		"nair": return InputFrame.pack(A, 0, 0) if early else N
		"fair": return InputFrame.pack(A, 100, 0) if early else N
		"bair": return InputFrame.pack(A, -100, 0) if early else N
		"uair": return InputFrame.pack(A, 0, -100) if early else N
		"dair", "dair_land": return InputFrame.pack(A, 0, 100) if early else N
		"nspecial": return InputFrame.pack(B, 0, 0) if on else N
		"nspecial_held": return InputFrame.pack(B, 0, 0) if t >= 10 and t < 90 else N
		"nspecial_air": return InputFrame.pack(B, 0, 0) if early else N
		"sspecial", "sspecial_whole": return InputFrame.pack(B, 127, 0) if on else N
		"sspecial_air", "sspecial_air_whole": return InputFrame.pack(B, 127, 0) if early else N
		"uspecial": return InputFrame.pack(B, 0, -127) if on else N
		"uspecial_air": return InputFrame.pack(B, 0, -127) if early else N
		"dspecial": return InputFrame.pack(B, 0, 127) if on else N
		"dspecial_air": return InputFrame.pack(B, 0, 127) if early else N
		"ledge_climb": return InputFrame.pack(0, 0, -127) if hung else N
		"ledge_roll": return InputFrame.pack(InputFrame.SHIELD, 0, 0) if hung else N
		"ledge_attack": return InputFrame.pack(A, 0, 0) if hung else N
		"ledge_jump": return InputFrame.pack(InputFrame.JUMP, 0, 0) if hung else N
		"down_roll": return InputFrame.pack(0, 127, 0) if me.state == ST.KNOCKDOWN and me.state_frame > 20 and t % 6 < 3 else N
		"down_attack": return InputFrame.pack(A, 0, 0) if me.state == ST.KNOCKDOWN and me.state_frame > 20 and t % 6 < 3 else N
		"taunt": return InputFrame.pack(InputFrame.TAUNT, 0, 0) if on else N
	return N

func _his(name: String, t: int, f: Fighter) -> int:
	var on: bool = t >= 10 and t < 13
	match name:
		"hurt_light", "shield_struck": return InputFrame.pack(InputFrame.ATTACK, 0, 0) if on else N
		"hurt_tumble_getup", "down_roll", "down_attack": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if f.facing > 0 else InputFrame.C_LEFT) if on else N
		"held_and_thrown":
			if on:
				return InputFrame.pack(InputFrame.GRAB, 0, 0)
			if f.state == ST.GRAB_HOLD:
				return InputFrame.pack(InputFrame.ATTACK, 0, 0) if t < 60 and t % 24 < 2 else (InputFrame.pack(0, 127 * f.facing, 0) if t >= 60 else N)
	return N

func _row(name: String, sim: Sim, t: int) -> Array:
	return [_my(name, t, sim.fighters[0]), _his(name, t, sim.fighters[1])]

func _place(sim: Sim, c: Array, gap: int, up: int, percent: int) -> void:
	sim.start_left = 0
	var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
	for i in 2:
		var f: Fighter = sim.fighters[i]
		var high: int = [up, int(c[3])][i]
		f.spawn(0, 0)
		f.x = middle + (gap * i - gap / 2) * S
		f.y = sim.stage.floor_y - high * S
		f.ground = -1 if high > 0 else 0
		f.state = ST.AIR if high > 0 else ST.IDLE
		f.facing = 1 - 2 * i
	var me: Fighter = sim.fighters[0]
	me.percent = percent * 1000
	if gap >= 200:
		me.x = sim.stage.floor_left + 70 * S
		sim.fighters[1].x = sim.stage.floor_right - 25 * S
	if String(c[0]).begins_with("ledge"):
		me.x = sim.stage.floor_left - 14 * S
		me.y = sim.stage.floor_y + percent * S  # a look from here on: the search below gives it
		me.ground = -1
		me.state = ST.AIR
		me.percent = 0
	if c[0] == "win":
		sim.fighters[1].lives = 1
		sim.fighters[1].percent = 180000

## Whether it does what the scene is for.
func _does(c: Array, sim: Sim) -> bool:
	for t in int(c[5]):
		sim.step(PackedInt32Array(_row(c[0], sim, t)))
		if c[6] == "hit":
			for e in sim.events:
				if e.type == "hit" and int(e.target) == 1 and int(e.attacker) == 0:
					return true
		elif sim.fighters[0].state == ST[c[6]]:
			return true
	return false

func _find(c: Array) -> Array:
	var gaps: Array = c[1]
	if gaps.is_empty():
		gaps = range(100, 4, -4) if c[6] == "hit" and "special" in c[0] else range(100 if c[0] == "dash_attack" else 76, 4, -3)
	elif gaps == [-1]:
		gaps = range(-60, -4, 3)
	var wounds: Array = range(-10, 60, 5) if String(c[0]).begins_with("ledge") else c[4]
	if c[6] == "":
		return [gaps[0], c[2][0], c[4][0], false]
	for percent: int in wounds:
		for gap: int in gaps:
			for up: int in c[2]:
				var probe := Sim.new(2, 3, 3, game.tuning, game.moves, PackedStringArray([who, foe]), game.stage_id, 0, game._match_rules())
				_place(probe, c, gap, up, percent)
				if _does(c, probe):
					return [gap - (3 if gap > 8 and c[6] == "hit" else 0), up, percent, true]
	return [40, c[2][0], wounds[0], false]

func _near() -> void:
	var me: Fighter = game.sim.fighters[0]
	var size := Vector2(384, 216)
	var at := Vector2(me.x, me.y) / S
	var span: Rect2 = game.camera.span
	game.camera.view = Rect2(clampf(at.x - size.x / 2, span.position.x, span.end.x - size.x), at.y - 150, size.x, size.y)
	game._look()

## The part of the picture round him: 90 x 74 world px, a little more before him.
func _cut(img: Image, face: int) -> Image:
	var me: Fighter = game.sim.fighters[0]
	var v: Rect2 = game.camera.view
	var k: float = img.get_width() / v.size.x
	var at: Vector2 = (Vector2(me.x, me.y) / S - v.position) * k
	var size := Vector2(90, 73.6) * k
	var r := Rect2i(Vector2i(at + Vector2(-size.x / 2 + 13 * face * k, -size.y + 9 * k)), Vector2i(size))
	var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGB8)
	out.blit_rect(img, r, Vector2i.ZERO)
	out.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return out

func _log(scene: String, t: int, i: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	var d: FramePlayer = game.frames[i]
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	var out: Array = ["D", scene, t, i, ST.keys()[f.state], move, f.state_frame, f.hitlag, d.shown[0] if not d.shown.is_empty() else "", d.shown[1] if not d.shown.is_empty() else -1,
		d.position.x, d.position.y, "%.2f" % d.scale.x, "%.2f" % d.scale.y, f.x, f.y, f.ground, int(d.visible), int(f.invuln > 0 or f.invincibility > 0)]
	for one: Sprite2D in [d.slash, d.back]:
		out.append("%d:%d:%d" % [int(one.region_rect.position.x), int(one.region_rect.position.y), int(one.region_rect.size.x)] if one != null and one.visible else "-")
	out.append(int(not game.sim.hitboxes(i).is_empty()))
	print(",".join(out.map(func(v: Variant) -> String: return str(v))))
	if d.back != null and d.back.visible:  # the bear: where his picture stands
		var b: Sprite2D = d.back
		print("B,%s,%d,%s,%s,%s,%s,%d,%d,%s,%s,%s" % [scene, t, b.global_position.x, b.global_position.y, b.offset.x, b.offset.y, int(b.centered), int(b.flip_h), b.global_scale.x, b.global_scale.y, str(b.region_rect).replace(",", ";")])

func _picture() -> Image:
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func _keep(img: Image) -> void:
	img.save_jpg("res://_film/out/film/%05d.jpg" % shot, 0.93)
	shot += 1

func _wide(big: bool) -> void:
	game.draw_size._slow = 9.0
	var size := Vector2i(1920, 1080) if big else Vector2i(960, 540)
	if root.size != size:
		root.borderless = true
		root.size = size

func _start(a: String, b: String) -> Sim:
	game.feed = Callable()
	game._seed_given = true
	game.seed_value = 3
	game.count = 2
	game.picks[0] = a
	game.picks[1] = b
	game._restart()
	game.hud.muted = true
	game._ticks = 99999
	game.at = 0
	return game.sim

func _scene(c: Array, nr: int) -> void:
	var name: String = c[0]
	if name.begins_with("fsmash_at"):
		who = "knight"
		foe = "celtic_champion"
	var sim := _start(who, foe)
	var found := _find(c)
	_place(sim, c, found[0], found[1], found[2])
	print("SCENE ", nr, " ", name, " gap ", found[0], " height ", found[1], " damage or depth ", found[2], " does it: ", found[3] or c[6] == "")
	label.text = name + ("" if found[3] or c[6] == "" else "  (does not reach him)")
	game.camera.reset(sim)
	game.feed = func(t: int) -> Array: return _row(name, sim, t)
	var kept: Array = []
	var quiet := 0
	var began := false
	var boxed := ""
	var face: int = sim.fighters[0].facing
	for t in int(c[5]):
		_wide(true)
		game._after = _near
		await RenderingServer.frame_post_draw
		var me: Fighter = sim.fighters[0]
		_log(name, t, 0)
		var img := _picture()
		_keep(img)
		var hits: bool = not sim.hitboxes(0).is_empty()
		var one := {t = t, shown = str(game.frames[0].shown), hits = hits, img = _cut(img, face), state = ST.keys()[me.state]}
		var areas := str(sim.hitboxes(0).map(func(b: PackedInt32Array) -> Array: return [(b[0] - me.x) / S, (b[1] - me.y) / S])) + str(game.frames[0].shown)
		if hits and areas != boxed and kept.filter(func(k: Dictionary) -> bool: return k.has("box")).size() < 18:
			boxed = areas
			var feed: Callable = game.feed
			game.feed = Callable()
			Training.boxes = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			one.box = _cut(_picture(), face)
			Training.boxes = false
			game.feed = feed
			game.over.queue_redraw()
		kept.append(one)
		began = began or me.state != ST.IDLE or c[6] == ""
		quiet = quiet + 1 if me.state == ST.IDLE and sim.fighters[1].state != ST.HELD else 0
		if began and t > 24 and quiet > 9 and name not in ["stand", "walk", "run_stop_turn", "jump_double_land", "crouch", "shield", "shield_struck", "win", "taunt", "sspecial_whole", "sspecial_air_whole", "dash_attack_whole"]:
			break
	_sheet(kept, "%02d_%s" % [nr, name], false)
	_sheet(kept.filter(func(k: Dictionary) -> bool: return k.has("box")), "%02d_%s" % [nr, name], true)

## Up to 12 stills: each new drawing once, all of them where it hits if there is room.
func _sheet(kept: Array, name: String, boxes: bool) -> void:
	var new: Array = []
	for k in kept.size():
		if boxes or k == 0 or kept[k].shown != kept[k - 1].shown or (kept[k].hits and not kept[k - 1].hits):
			new.append(kept[k])
	if new.is_empty():
		return
	var pick: Array = []
	if new.size() <= 12:
		pick = new
	else:
		var hits: Array = new.filter(func(k: Dictionary) -> bool: return k.hits).slice(0, 5)
		var rest: Array = new.filter(func(k: Dictionary) -> bool: return k not in hits)
		var room: int = 12 - hits.size()
		for n in room:
			hits.append(rest[n * (rest.size() - 1) / (room - 1)])
		hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
		pick = hits
	var sheet := Image.create(CELL.x * COLS, CELL.y * ((pick.size() + COLS - 1) / COLS), false, Image.FORMAT_RGB8)
	for n in pick.size():
		sheet.blit_rect(pick[n].box if boxes else pick[n].img, Rect2i(Vector2i.ZERO, CELL), Vector2i(n % COLS, n / COLS) * CELL)
	sheet.save_png("res://_film/out/stills/%s%s.png" % [name, "_box" if boxes else ""])
	rows.append({name = name, boxes = boxes, cells = pick.map(func(k: Dictionary) -> Array: return [k.t, k.shown, k.state, k.hits])})

func _play(name: String, a: String, b: String, ticks: int, film: bool, seed_value: int) -> void:
	var sim := _start(a, b)
	sim.start_left = 0
	label.text = ""
	for f in sim.fighters:
		f.lives = 9
	seed(seed_value)
	game._after = Callable()
	game.feed = func(_t: int) -> Array: return [Bot.think(sim, 0, game.cpu_mode, 9), Bot.think(sim, 1, game.cpu_mode, 9)]
	for t in ticks:
		_wide(film)
		await RenderingServer.frame_post_draw
		_log(name, t, 0)
		if a == b:
			_log(name, t, 1)
		if film:
			_keep(_picture())

func _run() -> void:
	seed(3)
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("who="):
			who = a.trim_prefix("who=")
		elif a.begins_with("only="):
			only = a.trim_prefix("only=").split(",")
	var git := []
	OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "diff", "-U0", "--", "*.import"], git, true)
	print("IMPORTS changed on this machine:\n", "".join(git), "\nIMPORTS end")
	foe = "huscarl" if who == "knight" else "knight"
	Finisher.on = false
	Engine.max_fps = 0
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load((get_script() as Script).resource_path.get_base_dir().path_join("film_main.gd")))
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 100
	label.position = Vector2(12, 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)
	root.add_child(layer)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DirAccess.make_dir_recursive_absolute("res://_film/out/film")
	for nr in scenes.size():
		if only.is_empty() or scenes[nr][0] in only:
			await _scene(scenes[nr], nr)
	if only.is_empty():
		await _play("cpu_film", who, foe, 900, true, 5)
		await _play("cpu_mirror", who, who, 1200, false, 6)
	var f := FileAccess.open("res://_film/out/stills/rows.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	print("DONE ", shot, " pictures")
	quit()
