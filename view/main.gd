extends Node2D
## M1 test scene: runs the Sim at a fixed 60 Hz and draws it: the stage as boxes, fighters as drawn animation
## frames (view/frame_player.gd), or the paper doll (view/doll.gd) for a move that has no drawn frames yet. F1 toggles the training overlay with hurtboxes (PLAN §12.5, COMBAT.md §5), F11 fullscreen.
## Keyboard: WASD, Space jump, L shield, Shift walk.

const PLAYERS := 4
const PLAYER_COLOURS: Array[Color] = [Color("d94040"), Color("4070d9"), Color("e0c030"), Color("40b050")]  # PLAN §2.1
const SCREEN := Vector2(480, 270)  # world size in sim pixels
const VIEW_SCALE := 2.0  # the 960x540 view draws the world x2 and the doll art at its native size (PLAN §2.2)
const WARRIOR := "gladiator"  # until loadouts exist (M6)
## Fighter state -> animation (art/anims; attacks arrive with M2). AIR picks jump or fall by the fall speed.
const ANIMS: Dictionary = {Fighter.State.IDLE: "idle", Fighter.State.WALK: "walk", Fighter.State.DASH: "run", Fighter.State.RUN: "run",
	Fighter.State.RUN_TURN: "skid", Fighter.State.CROUCH: "crouch", Fighter.State.JUMPSQUAT: "jumpsquat", Fighter.State.LANDING: "land",
	Fighter.State.TRUMPED: "tumble", Fighter.State.LEDGE_HANG: "ledge_hang", Fighter.State.LEDGE_CLIMB: "ledge_climb",
	Fighter.State.LEDGE_ROLL: "ledge_roll", Fighter.State.LEDGE_JUMP: "jump", Fighter.State.RESPAWN: "idle"}

var sim := Sim.new(PLAYERS, 12345, 99)
var inputs := PackedInt32Array()
var debug_visible := true
var players: Array[DollPlayer] = []
var frames: Array[FramePlayer] = []


func _ready() -> void:
	inputs.resize(PLAYERS)
	for i in PLAYERS:
		var player := DollPlayer.new(WARRIOR)
		player.doll.z_index = Doll.Z_SPAN * (i + 1)
		add_child(player.doll)
		players.append(player)
		var drawn := FramePlayer.new(WARRIOR)
		drawn.z_index = Doll.Z_SPAN * (i + 1)
		add_child(drawn)
		frames.append(drawn)
	_place_dolls()


func _physics_process(_delta: float) -> void:
	for i in PLAYERS:
		inputs[i] = InputReader.read(i)
	sim.step(inputs)
	_place_dolls()
	queue_redraw()


func _place_dolls() -> void:
	var sub := float(Fighter.SUB)
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var anim: String = ("jump" if f.vy < 0 else "fall") if f.state == Fighter.State.AIR else ANIMS.get(f.state, "idle")
		var drawn := frames[i]
		drawn.position = Vector2(f.x / sub, f.y / sub) * VIEW_SCALE
		var has_frames := drawn.play(anim, f.state_frame)
		var doll := players[i].doll
		for node: Node2D in [drawn, doll]:
			node.position = Vector2(f.x / sub, f.y / sub) * VIEW_SCALE
			node.scale.x = f.facing
			node.modulate.a = 0.45 if f.intangible() and (sim.frame / 3) % 2 == 0 else 1.0
		drawn.visible = has_frames and f.state != Fighter.State.OUT
		doll.visible = not has_frames and f.state != Fighter.State.OUT
		if not has_frames:
			players[i].show(anim, f.state_frame)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			debug_visible = not debug_visible
		elif event.physical_keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(VIEW_SCALE, VIEW_SCALE))  # everything below in world pixels
	var st: Stage = sim.stage
	var sub := float(Fighter.SUB)
	draw_rect(Rect2(st.floor_left / sub, st.floor_y / sub, (st.floor_right - st.floor_left) / sub, (st.floor_bottom - st.floor_y) / sub), Color("6b5a44"))
	draw_rect(Rect2(st.floor_left / sub, st.floor_y / sub, (st.floor_right - st.floor_left) / sub, 2), Color("a08a68"))
	for p in st.platforms:
		draw_rect(Rect2(p.x / sub, p.z / sub, (p.y - p.x) / sub, 3), Color("8a7558"))
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.state == Fighter.State.OUT:
			continue
		var feet := Vector2(f.x / sub, f.y / sub)
		if f.state == Fighter.State.RESPAWN:
			draw_rect(Rect2(feet.x - 12, feet.y, 24, 3), Color("d8d8d8"))
		draw_rect(Rect2(feet.x - 6, feet.y - 1, 12, 1), PLAYER_COLOURS[i])  # who is who, under the feet
		if debug_visible:  # hurtbox
			draw_rect(Rect2(feet.x - Fighter.WIDTH_PX / 2.0, feet.y - Fighter.HEIGHT_PX, Fighter.WIDTH_PX, Fighter.HEIGHT_PX), PLAYER_COLOURS[i], false, 0.5)
		var centre := feet - Vector2(0, Fighter.HEIGHT_PX / 2.0)
		if not Rect2(Vector2.ZERO, SCREEN).has_point(centre):  # off screen: marker at the edge (PLAN §3.1)
			draw_circle(centre.clamp(Vector2(5, 5), SCREEN - Vector2(5, 5)), 4, PLAYER_COLOURS[i])
	if debug_visible:
		_draw_debug()


func _draw_debug() -> void:
	var font: Font = ThemeDB.fallback_font
	var lines: PackedStringArray = ["frame %d  checksum %08x  (F1 hides)" % [sim.frame, sim.checksum()]]
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		lines.append("P%d %-8s %-11s %3d  x %4d y %4d  vx %5.2f vy %5.2f" % [i + 1, InputReader.device_name(i),
			Fighter.State.keys()[f.state], f.state_frame, f.x / Fighter.SUB, f.y / Fighter.SUB,
			f.vx / float(Fighter.SUB), f.vy / float(Fighter.SUB)])
	for n in lines.size():
		draw_string(font, Vector2(4, 10 + n * 9), lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.85))
