extends SceneTree
# the way in from the main menu, two people choosing with a CPU beside them, a colour, all ready, on to the stage select
const N := InputFrame.NEUTRAL
var game: Node
var s: FighterSelect
var at := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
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
func glide(to_ids: Array, frames: int) -> void:
	var from := at.duplicate()
	for i in frames:
		for p in to_ids.size():
			if to_ids[p] != "" and not s.picked[p]:
				var u: float = smoothstep(0.0, 1.0, (i + 1.0) / frames)
				at[p] = (from[p] as Vector2).lerp(_face(to_ids[p]), u) + Vector2(0, -10.0 * sin(u * PI))
				s.hold(p, at[p])
		await physics_frame
func join(n: int) -> void:
	s.seats.emit(n)
	await wait(3)
	at[n - 1] = s._free[n - 1]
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
	for p in 3:
		game.human_seats.append(p + 1)
	await wait(2)
	if game.title != null:
		game.title.start.emit()
	await wait(110)
	await still("0_menu")
	game._want = 1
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
	at[0] = s._free[0]
	await wait(50)
	await still("1_open")
	await glide(["knight"], 34)
	await join(2)
	await wait(6)
	await still("2_duck")
	await wait(6)
	await still("2_joining")
	await glide(["shinobi", "huscarl"], 36)
	await join(3)
	await glide(["", "", "jaguar"], 36)
	await wait(10)
	await still("2_hover")
	press(1, InputFrame.ATTACK)
	await wait(9)
	await still("4_landed")
	await join(4)
	await glide(["hoplite", "", "monk", "medjay"], 40)
	press(0, InputFrame.ATTACK)
	await wait(8)
	await still("5_soon")
	await wait(20)
	press(2, InputFrame.ATTACK)
	await glide(["knight", "", "", "ronin"], 30)
	press(3, InputFrame.ATTACK)
	await wait(14)
	press(0, InputFrame.ATTACK)
	await wait(6)
	await still("6_ribbon")
	await wait(50)
	press(1, InputFrame.SPECIAL)
	await wait(24)
	await glide(["", "gladiator"], 34)
	press(1, InputFrame.ATTACK)
	await wait(40)
	for k in 2:
		s.step_colour(0, 1)
		await wait(22)
	s.step_colour(1, 1)
	await wait(80)
	await still("7_all_ready")
	press(0, InputFrame.ATTACK)
	await wait(7)
	await still("8_lit")
	await wait(110)
	await still("9_stages")
	quit()
