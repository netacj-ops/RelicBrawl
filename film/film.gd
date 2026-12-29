extends SceneTree
# the way in from the main menu, two people choosing with a CPU beside them, a colour, all ready, on to the stage select
const N := InputFrame.NEUTRAL
var game: Node
var s: FighterSelect
var at := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
func _init() -> void:
	_run()
var heard := {}
func listen() -> void:
	for p: AudioStreamPlayer in root.find_children("*", "AudioStreamPlayer", true, false):
		var beds: bool = p.get_parent() is CampSound
		if beds and p.stream == null:
			if Engine.get_process_frames() % 6 == 0 and p.get_index() < 2:
				print("BED %d %d %.2f" % [Engine.get_process_frames(), p.get_index(), p.volume_db])
			continue
		var on: float = p.get_playback_position() if p.playing else -1.0
		if on >= 0.0 and (not heard.has(p) or float(heard[p]) < 0.0 or on < float(heard[p])):
			print("SND %d %.3f %.2f %.3f %s %s" % [Engine.get_process_frames(), on, p.volume_db, p.pitch_scale, p.bus, p.stream.resource_path])
		heard[p] = on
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
func breath(name: String, frames: int) -> void:
	var low := false
	var high := false
	for i in frames:
		await process_frame
		var b: float = s._scene.hearth.breath()
		if b < -0.98 and not low:
			low = true
			await still(name + "_low")
		if b > 0.98 and not high:
			high = true
			await still(name + "_high")
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await wait(2)
	if game.title != null:
		game.title.start.emit()
	await wait(110)
	await still("menu")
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
	print("FILM: START at %d" % Engine.get_process_frames())
	await wait(60)
	process_frame.connect(func() -> void:
		Menu.on_pad = pad
		Menu.last_pad = 0 if pad else -1
		InputReader.seats[0] = 0 if pad else -1)
	await join(2)
	await glide(["celtic_champion"], 6)
	await wait(120)
	await still("two")
	game.human_seats.append(1)
	await join(3)
	await join(4)
	s.cursor[2] = s._ids.find("huscarl")
	s.cursor[3] = s._ids.find("medjay")
	s._show()
	await glide(["knight", "monk"], 12)
	await wait(120)
	await still("four")
	press(0, InputFrame.ATTACK)
	press(1, InputFrame.ATTACK)
	await wait(60)
	for p in 4:
		for k in p % 3 + 1:
			s.step_colour(p, 1)
	s._show()
	await wait(90)
	await still("four_colours")
	press(0, InputFrame.SPECIAL)
	press(1, InputFrame.SPECIAL)
	await glide(["chief", "shinobi"], 12)
	s.cursor[2] = s._ids.find("jaguar")
	s.cursor[3] = s._ids.find("celtic_champion")
	s._show()
	await wait(20)
	press(0, InputFrame.ATTACK)
	press(1, InputFrame.ATTACK)
	await wait(120)
	await still("four_b")
	quit()
var pad := false
func both(name: String) -> void:
	for on: bool in [false, true]:
		pad = on
		await wait(20)
		await still(name + ("_pad" if on else "_key"))
