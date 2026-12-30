extends SceneTree
# Each state of view/status_glow.gd and view/status_cues.gd once, named on screen. Prints every sound started (S lines).
const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
var game: Node
var sim: Sim
var a: Fighter
var b: Fighter
var label := Label.new()
var clock := 0
var starts := {}
var pressed := false
var mid := 0
var floor_y := 0
func _init() -> void:
	_run()
func pk(buttons: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(buttons, x, y, c)
func place(f: Fighter, x: int, face: int, up := 0) -> void:
	f.spawn(0, 0)
	f.lives = 3
	f.x = mid + x * SUB
	f.y = floor_y - up * SUB
	f.facing = face
	f.invincibility = 0
	f.invuln = 0
	f.doomed = 0
	f.shield_hp = f._t.shield_max
	f.dodge_stale = 0
	if up == 0:
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
func step(ia: int, ib: int) -> void:
	await physics_frame
	game.inputs[0] = ia
	game.inputs[1] = ib
	sim.step(game.inputs)
	game._after_step()
	var snd: Sfx = game.effects.sound
	for v in snd._voices.size():
		var key: int = snd._when[v]
		if starts.get(v, 0) != key and snd._voices[v].stream != null:
			print("S %d %s %.4f %.2f %.3f" % [Engine.get_frames_drawn(), snd._voices[v].stream.resource_path, snd._voices[v].pitch_scale, snd._base[v], snd._panners[v].pan])
		starts[v] = key
	game.paused = true
	game._physics_process(0.0)
	game.paused = false
	game.hud.hint = false
func scene(title: String, frames: int, setup: Callable, feed: Callable) -> void:
	place(a, -60, 1)
	place(b, 60, -1)
	setup.call()
	pressed = false
	label.text = title
	var seen := {}
	var kinds := {}
	game.effects.clear()
	for k in frames:
		var i: Array = feed.call(k)
		await step(i[0], i[1])
		for f: Fighter in [a, b]:
			var l: Dictionary = StatusGlow.look(f, game.effects.status.full_at(sim.fighters.find(f), f))
			if not l.is_empty():
				seen["%d %s" % [sim.fighters.find(f), l.what]] = int(seen.get("%d %s" % [sim.fighters.find(f), l.what], 0)) + 1
		for x: Dictionary in game.effects._fx:
			kinds[x.kind] = true
		for e: Dictionary in sim.events:
			kinds["EV " + str(e.type)] = true
		if k == frames / 3 or k == frames / 2:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://_res://_film/out/stills/%02d_%s_%d.png" % [clock, title.to_lower().replace(" ", "_").replace(":", "").replace(",", ""), k])
	print("SCENE %s | %s | %s" % [title, seen, kinds.keys()])
	clock += 1
func _run() -> void:
	seed(3)
	DirAccess.make_dir_recursive_absolute("res://_res://_film/out/stills")
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	game.picks[0] = "knight"
	game.picks[1] = "chief"
	game._set_stage("colosseum")
	game._restart()
	for k in 5: await process_frame
	game.set_physics_process(false)
	sim = game.sim
	sim.start_left = 0
	a = sim.fighters[0]
	b = sim.fighters[1]
	mid = (sim.stage.floor_left + sim.stage.floor_right) / 2
	floor_y = sim.stage.floor_y
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.position = Vector2(24, 16)
	layer.add_child(label)
	var none := func() -> void: pass
	var smash: int = pk(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var guard: int = pk(InputFrame.SHIELD)
	await scene("Armour is on", 85, none, func(k: int) -> Array: return [smash if k == 5 else N, N])
	await scene("Armour takes a hit", 100, func() -> void:
		place(a, -13, 1)
		place(b, 13, -1), func(k: int) -> Array: return [smash if k == 5 else N, pk(InputFrame.ATTACK) if k == 21 else N])
	await scene("Spot dodge", 60, none, func(k: int) -> Array: return [N if k < 5 else (guard if k < 15 else (pk(InputFrame.SHIELD, 0, 127) if k < 19 else N)), N])
	await scene("Roll", 75, none, func(k: int) -> Array: return [N if k < 5 else (guard if k < 15 else (pk(InputFrame.SHIELD, 127) if k < 19 else N)), N])
	await scene("Tired roll, after five", 75, none, func(k: int) -> Array:
		if k == 14:
			a.dodge_stale = 5
		return [N if k < 5 else (guard if k < 15 else (pk(InputFrame.SHIELD, 127) if k < 19 else N)), N])
	await scene("Air dodge", 70, func() -> void: place(a, -70, 1, 80), func(k: int) -> Array: return [pk(InputFrame.SHIELD, 127) if k > 2 and k < 6 else N, N])
	await scene("An attack passes a dodge", 90, func() -> void:
		place(a, -18, 1)
		place(b, 18, -1), func(k: int) -> Array: return [smash if k == 5 else N, N if k < 14 else (guard if k < 24 else (pk(InputFrame.SHIELD, 0, 127) if k < 28 else N))])
	await scene("Safe on the ledge", 100, func() -> void:
		a.spawn(0, 0)
		a.x = sim.stage.floor_left - 14 * SUB
		a.y = floor_y + 20 * SUB
		a.facing = 1, func(_k: int) -> Array: return [N, N])
	await scene("Safe after coming back", 120, func() -> void: a.invincibility = 100, func(_k: int) -> Array: return [N, N])
	await scene("Perfect shield", 90, func() -> void:
		place(a, -18, 1)
		place(b, 18, -1), func(k: int) -> Array: return [smash if k == 5 else N, guard if k > 8 and k < 29 else N])
	await scene("Shield about to break", 130, func() -> void: a.shield_hp = a._t.shield_max * 45 / 100, func(k: int) -> Array: return [guard if k > 5 else N, N])
	await scene("Shield break", 130, func() -> void:
		place(a, -18, 1)
		place(b, 18, -1)
		b.shield_hp = b._t.shield_max * 20 / 100, func(k: int) -> Array: return [smash if k == 5 else N, guard if k > 12 and k < 40 else N])
	await scene("Dizzy", 100, func() -> void:
		b._enter(S.DIZZY)
		b.stun = 3000, func(_k: int) -> Array: return [N, N])
	await scene("Smash charge, then full", 120, none, func(k: int) -> Array: return [smash if k >= 5 and k < 85 else N, N])
	await scene("Special charge, then full", 170, none, func(k: int) -> Array: return [pk(InputFrame.SPECIAL) if k >= 5 and k < 125 else N, N])
	await scene("Counter stance", 70, none, func(k: int) -> Array: return [N, pk(InputFrame.SPECIAL, 0, 127) if k > 5 and k < 9 else N])
	await scene("Counter struck", 110, func() -> void:
		place(a, -18, 1)
		place(b, 18, -1), func(k: int) -> Array: return [smash if k == 5 else N, pk(InputFrame.SPECIAL, 0, 127) if k > 18 and k < 22 else N])
	var falls := func() -> void:
		place(b, 20, -1, 90)
		b.state = S.TUMBLE
		b.vy = 600
	await scene("Tech", 90, falls, func(_k: int) -> Array:
		var now: bool = not pressed and b.y > floor_y - 22 * SUB
		pressed = pressed or now
		return [N, guard if now else N])
	await scene("Missed tech", 90, falls, func(_k: int) -> Array: return [N, N])
	var above := func() -> void:
		place(b, 0, -1)
		place(a, 0, 1, 90)
	await scene("Footstool", 90, above, func(_k: int) -> Array:
		var now: bool = not pressed and a.y > floor_y - 46 * SUB
		pressed = pressed or now
		return [pk(InputFrame.JUMP) if now else N, N])
	await scene("Double jump, fast fall", 90, none, func(k: int) -> Array: return [N, pk(InputFrame.JUMP) if (k > 4 and k < 12) or (k > 24 and k < 28) else (pk(0, 0, 127) if k > 52 and k < 60 else N)])
	await scene("Spike", 100, func() -> void:
		place(a, 0, 1, 130)
		place(b, 4, -1, 100), func(k: int) -> Array: return [pk(InputFrame.ATTACK, 0, 127) if k > 0 and k < 3 else N, N])
	await scene("Strong sweet spot", 100, func() -> void:
		place(a, -26, 1)
		place(b, 26, -1)
		b.percent = 60000, func(k: int) -> Array: return [smash if k == 5 else N, N])
	await scene("Helpless fall", 60, func() -> void:
		place(a, -30, 1, 100)
		a._enter(S.HELPLESS), func(_k: int) -> Array: return [N, N])
	await scene("A launch that will finish", 110, func() -> void:
		place(a, -26, 1)
		place(b, 26, -1)
		b.percent = 160000, func(k: int) -> Array: return [smash if k == 5 else N, N])
	quit()
