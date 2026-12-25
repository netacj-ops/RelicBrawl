extends SceneTree
# the way in from the main menu, two people choosing with a CPU beside them, a colour, all ready, on to the stage select
const N := InputFrame.NEUTRAL
var game: Node
var s: FighterSelect
var at := [Vector2.ZERO, Vector2.ZERO]
func _init() -> void:
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func still(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("FILM: %s at %d, picture %s" % [name, Engine.get_process_frames(), root.get_texture().get_size()])
# both hands at once, each eased like a thumb on a stick
func glide(to0: String, to1: String, frames: int) -> void:
	var from := at.duplicate()
	var to := [_face(to0) if to0 != "" else at[0], _face(to1) if to1 != "" else at[1]]
	for i in frames:
		for p in 2:
			if to[p] != from[p] and not s.picked[p]:
				var u: float = smoothstep(0.0, 1.0, (i + 1.0) / frames)
				at[p] = (from[p] as Vector2).lerp(to[p], u) + Vector2(0, -10.0 * sin(u * PI))
				s.hold(p, at[p])
		await physics_frame
func _face(id: String) -> Vector2:
	return s._slot(s._grid.find(id)).get_center()
func press(p: int, button: int) -> void:
	s.feed(p, N | button)
	s.feed(p, N)
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.human_seats.append(1)
	await wait(2)
	if game.title != null:
		game.title.start.emit()
	await wait(110)
	await still("0_menu")
	game._want = 3
	game.menu.local.emit()
	for i in 200:
		if game.ruler != null:
			break
		await physics_frame
	await wait(70)
	game.ruler.done.emit()
	for i in 200:
		if game.chooser != null:
			break
		await physics_frame
	s = game.chooser
	await wait(3)
	for p in 2:
		at[p] = s._free[p]
	await wait(50)
	await still("1_open")
	await glide("knight", "huscarl", 40)
	await wait(8)
	await glide("shinobi", "chief", 36)
	await still("2_hover")
	await glide("jaguar", "monk", 40)
	press(1, InputFrame.ATTACK)
	await wait(5)
	await still("3_falling")
	await wait(4)
	await still("4_landed")
	await glide("hoplite", "", 40)
	await wait(24)
	await still("5_soon")
	press(0, InputFrame.ATTACK)
	await wait(26)
	await glide("knight", "", 26)
	press(0, InputFrame.ATTACK)
	await wait(60)
	await still("6_ready")
	press(1, InputFrame.SPECIAL)
	await wait(30)
	await glide("", "gladiator", 34)
	press(1, InputFrame.ATTACK)
	await wait(40)
	for k in 2:
		s.step_colour(0, 1)
		await wait(26)
	s.step_colour(1, 1)
	await wait(100)
	await still("7_all_ready")
	press(0, InputFrame.ATTACK)
	await wait(110)
	await still("8_stages")
	quit()
