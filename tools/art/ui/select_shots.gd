extends SceneTree
## Screenshots of the fighter select in its states, for design review (needs a renderer):
##   godot --path . -s res://tools/art/ui/select_shots.gd -- out=C:/some/folder
## choosing (a chip down, one in hand, a CPU), soon (a chip refused on a relief), ready (the banner), two seats.

const N := InputFrame.NEUTRAL
var out := "user://select_shots"
var cpu: Array[bool] = [false, false, true]
var screen: FighterSelect


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _open() -> void:
	if screen != null:
		screen.free()
	screen = FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "ronin", "gladiator"]), func() -> Array[bool]: return cpu)
	screen.colours = [Color("d23c3c"), Color("3c6ee0"), Color("e0b83c"), Color("3cae5a")]
	root.add_child(screen)
	screen.set_physics_process(false)  # this script is the players


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		screen._physics_process(1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _tap(p: int, input: int) -> void:
	screen.feed(p, input)
	screen.feed(p, N)


func _run() -> void:
	await process_frame
	_open()
	_tap(0, N | InputFrame.ATTACK)
	_tap(1, InputFrame.pack(0, 127, 0))
	await _shot("1_choosing")
	_tap(1, InputFrame.pack(0, 127, 0))
	_tap(1, InputFrame.pack(0, 127, 0))
	_tap(1, InputFrame.pack(0, 127, 0))
	_tap(1, N | InputFrame.ATTACK)
	await _shot("2_soon", 24)
	_tap(1, InputFrame.pack(0, -127, 0))
	_tap(1, InputFrame.pack(0, -127, 0))
	_tap(1, InputFrame.pack(0, -127, 0))
	_tap(1, N | InputFrame.ATTACK)
	for k in 6:  # the drop and the banner's sweep, 3 frames apart
		await _shot("m_%d" % k, 3)
	await _shot("3_ready", 50)
	cpu = [false, true]
	_open()
	await _shot("4_two_seats")
	cpu = [false, false, true, true]
	_open()
	screen.slots = 8  # eight seats, four seated
	_tap(0, N | InputFrame.ATTACK)
	await _shot("5_eight_seats")
	cpu = [false, false, true]
	_open()  # the field snapping on as a chip drops: every frame of it
	await _shot("f_00", 20)
	_tap(1, InputFrame.pack(0, 127, 0))
	await _shot("f_01", 12)
	_tap(1, N | InputFrame.ATTACK)
	for k in 60:
		await _shot("f_%02d" % (k + 2), 2)
	quit()
