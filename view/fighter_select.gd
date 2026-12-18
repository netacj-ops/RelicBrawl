class_name FighterSelect
extends CanvasLayer
## Fighter select, before the stage select, as an arena wall (the owner: "a smash like character selector with 16
## spaces", "Make it where u move a chip around the selection like smash", "more colisium sand greek rome theme").
## GRID is the roster: sixteen tiles, two rows of eight, and Random beside them. A fighter in content/fighters is in
## colour and can be picked; one named in GRID but not in the game yet is a bleached relief ("coming soon"); an empty
## name is a sealed block. Each player moves his own chip (a coin in his colour): keys step it tile to tile, a stick
## or the mouse moves it freely. Attack drops it on a fighter (never on a relief or a block), Special lifts it again
## (or, with nothing picked, goes back). His seat along the bottom is an arena gate with his fighter on the sand.
## When everyone has dropped, READY TO FIGHT sweeps across; Attack, Enter, Start or a click on it goes on.
## Names (view/player_names.gd): with his chip down, up and down step through ready-made names; a click types one.
## CPU seats (offline): a click on an empty gate, or a picked person's Grab, adds one; the X on the last seat, or Grab
## while editing it, takes it away. A picked person's Shield steps through the CPU seats: left and right move that
## CPU's chip, up and down his level. A click on a CPU's chip lifts it for the mouse; a click on a fighter drops it.
## The art is art/ui/arena (tools/art/ui/arena_art.py); the style's rules are docs/ui_arena_style.md.
## Motion (the owner: "use the pixleFX skill so it's pixel type transitions"): real pixelfx frames (art/ui/arena/fx,
## tools/art/ui/arena_fx.py) for the dust, the chip's glint and the embers; everything else moves in whole pixels on
## held frames (STEP), with no fades and no easing between pixels.

signal chosen(picks: PackedStringArray)
signal back
signal seat_toggled(p: int)  # keyboard 2's Attack, or a click on a seat's seal: CPU <-> person (attack audit #32)
signal seats(n: int)  # the players wanted now: a CPU seat added or taken away; view/main.gd sets its count

const RANDOM := "random"
## The roster, row by row. "" is a sealed slot. The 8-player screen adds its seat row under this and changes nothing here.
const GRID: Array[String] = ["gladiator", "ronin", "knight", "hoplite", "huscarl", "celtic_champion", "shinobi", "horse_archer",
	"jaguar", "medjay", "immortal", "iklwa", "", "", "", ""]
const SHORT := {"celtic_champion": "CELT", "horse_archer": "ARCHER"}  # names that do not fit a tile's plaque
const COLS := 8
const TILE := 64.0
const GAP := 6.0
const GRID_AT := Vector2(168, 66)
const RANDOM_SLOT := 16  # the tall tile at the wall's right
const WALL := Rect2(160, 58, 640, 150)  # where a free chip may go
const SIDES := {"side_l": Rect2(22, 56, 124, 154), "side_r": Rect2(814, 56, 124, 154)}  # painted plates beside the wall, when the art exists
const SEAT_SLOTS := 4  # the gates along the bottom; 8 uses the narrow gate (SEAT_W)
const SEAT_W := {4: 216.0, 8: 108.0}
const SEAT_GAP := {4: 16.0, 8: 6.0}
const SEAT_Y := 222.0
const SEAT_H := 290.0
const BANNER := Rect2(265, 6, 430, 32)  # over the title's lintel: READY TO FIGHT covers no tile and no seat
const ART := "res://art/ui/arena/%s.png"
## Painted pieces that have no code-drawn twin: shown only when art/ui/painted/select_<name>.png exists.
const PAINTED := ["bg", "tile_frame", "tile_frame_off", "tile_frame_on", "random_frame", "random_frame_on"]
const STEP := 2  # game frames a held frame of motion lasts: 30 a second
const SHAKE := [3, -3, 2, -2, 1, -1]  # a refused chip's head-shake, a STEP each
const PIXELS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.' cpu:,/"  # font_5x7.png's letters, 6 px apart; cpu are 3 px wide
const PUSH := 64  # the stick steps a snapping chip once each time it is pushed past this
const DEAD := 24  # a free chip ignores a stick inside this
const SPEED := 4.5  # a free chip's pixels a frame at full stick
const MIN_SEATS := 2
const PLAQUE_INK := Color("fadc96")
const PLAQUE_SHADE := Color("28180c")
const CPU_GREY := Color(0.44, 0.42, 0.47)

var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]  # the game's (view/main.gd)
var players: Callable  # () -> Array[bool]: one entry per player in the fight, true = the CPU plays him
var online := false  # only player 1 picks here (view/main.gd): nobody can join the empty seats, so they stay blank
var cursor := PackedInt32Array([0, 0, 0, 0])  # each player's fighter: an index into _ids
var picked: Array[bool] = [false, false, false, false]
var _ids := Sim.fighter_list()
var _grid: Array[String] = []  # GRID, with any fighter it does not name put in a sealed slot
var _cpu: Array[bool] = []
var _focus: Array[int] = [-1, -1, -1, -1]  # the CPU seat each player edits by pad or keys (Shield steps it), -1 none
static var levels: Array[int] = [9, 9, 9, 9]  # each seat's CPU level, 1-9 (Bot.think's level); a click on it steps it
var _last := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
var _previews: Array[FramePlayer] = [null, null, null, null]
var _clips: Array[Control] = []  # each seat's arch opening: his figure is cut to it
var _edit: LineEdit = null  # typing a name; the player it is for is _edit_for
var _edit_for := -1
var _canvas := Control.new()
var _font: Font = Tempest.BODY
var _head := FontVariation.new()  # Cinzel bold with hard edges: no half tones beside the pixel art
var _fx: Dictionary = {}  # art/ui/arena/fx/fx.json: the pixelfx strips
var _plays: Array = []  # effects playing now: [name, where, the frame it began, cells to play, on the canvas]
var _title := false  # the lintel is a painted, blank one: draw the title on it
var _seen: Array[String] = ["", "", "", ""]  # the fighter last shown in each gate: a new one raises dust
var _t := 0  # frames since the screen opened
var _tex: Dictionary = {}  # art/ui/arena pieces by name
var _at := PackedInt32Array([0, 0, 0, 0])  # the slot each chip is over: 0-15, RANDOM_SLOT, or -1 off the tiles
var _free: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where a held chip is
var _coins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where each chip is drawn now
var _dropped := PackedInt32Array([-99, -99, -99, -99])  # the frame each chip last dropped: its ring
var _refused := PackedInt32Array([-99, -99, -99, -99])  # the frame a drop was refused: the chip shakes its head
var _was_picked: Array[bool] = [false, false, false, false]
var _no_pad := PackedInt32Array([-999, -999, -999, -999])  # the frame a click asked a seat with no device to join
var _mouse_cpu := -1  # the CPU seat whose chip the mouse has lifted
var _ready_at := -1  # the frame everyone was ready: the banner's sweep
var _figures := Control.new()  # the fighters in their arches, over the sand and under the gates
var _top := Control.new()  # the gates, the names, the chips and the banner


## `picks`: the fighters picked last time, so the chips start there.
func _init(picks: PackedStringArray, players_now: Callable) -> void:
	layer = 10
	players = players_now
	_grid = GRID.duplicate()
	var crisp: FontFile = Tempest.CINZEL.duplicate()
	crisp.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	crisp.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_head.base_font = crisp
	_head.variation_opentype = {2003265652: 700}  # "wght"
	_fx = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/arena/fx/fx.json")).fx
	for extra: String in SIDES.keys() + PAINTED:
		var tex := _art(extra)
		if tex != null:
			_tex[extra] = tex
	for name in ["gate_dust", "chip_drop", "motes"]:
		_tex[name] = load("res://art/ui/arena/fx/%s.png" % name)
	for id in _ids:  # a fighter the table does not name yet still gets a tile
		if not id in _grid and "" in _grid:
			_grid[_grid.find("")] = id
	_ids.append(RANDOM)
	for name in ["font_5x7", "top", "tile_locked", "tile_random", "plaque_small", "coin_rim_11", "coin_rim_15",
			"coin_face_11", "coin_face_15", "gate_216", "gate_108", "gate_empty_216", "gate_empty_108", "sand_216",
			"sand_108", "glow_216_0", "glow_216_1", "glow_216_2", "glow_108_0", "glow_108_1", "glow_108_2"]:
		_tex[name] = _art(name)
	_title = Tempest.painted("select_top") != null  # a painted lintel is blank: the words are drawn on it
	for id in _grid:
		for kind in ["tile_", "relief_"]:
			if id != "" and _art(kind + id) != null:
				_tex[kind + id] = _art(kind + id)
	for p in 4:
		cursor[p] = maxi(_ids.find(picks[p]), 0)
		_at[p] = _slot_of(cursor[p])
		_free[p] = _slot(_at[p]).get_center()
		_coins[p] = _coin_at(p)
		_last[p] = InputReader.read(p)  # a button still held from the last screen is no fresh press
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	add_child(Tempest.Embers.new())
	_figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figures)
	for p in 4:
		var clip := Control.new()
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_figures.add_child(clip)
		_clips.append(clip)
	_top.size = StageView.SCREEN
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_refresh()


func _physics_process(_delta: float) -> void:
	_t += 1
	for p in 4:  # a held chip follows its player; a dropped one goes to its dock in three held steps
		if _t % STEP == 0:
			var to := _coin_at(p)
			_coins[p] = to if _coins[p].distance_to(to) < 6.0 else (_coins[p] + (to - _coins[p]) * 0.5).round()
		var on: bool = p < _cpu.size() and picked[p]
		if on and not _was_picked[p]:
			_dropped[p] = _t
			if not _cpu[p]:
				play("chip_drop", _coin_at(p), -1, false)
				play("gate_dust", Vector2(_niche(p).get_center().x, _niche(p).end.y - 12), -1, true)
		elif _was_picked[p] and not on and p < _cpu.size():
			play("chip_drop", _coins[p], 4, false)  # lifted: the glint's first cells
		_was_picked[p] = on
	var ready := all_ready()
	if ready and _ready_at < 0:
		_ready_at = _t
	elif not ready:
		_ready_at = -1
	_plays = _plays.filter(func(e: Array) -> bool: return _t - int(e[2]) < int(e[3]) * int(_fx[e[0]].ticks))
	_refresh()
	if _edit != null:
		return  # the keys are typing a name, not moving chips
	for p in _cpu.size():
		if not _cpu[p]:
			feed(p, InputReader.read(p))
		elif p < Bindings.KEYBOARDS and not InputReader.has_pad(p):  # a keyboard seat the CPU holds: Attack takes it
			var input: int = InputReader.read(p)
			if InputFrame.pressed(input, _last[p], InputFrame.ATTACK):
				seat_toggled.emit(p)
			_last[p] = input


## The players now (a gamepad may join while the screen is open); a new CPU gets a fighter, shown on his card.
func _refresh() -> void:
	var now: Array[bool] = players.call()
	for p in now.size():
		if p >= _cpu.size() or now[p] != _cpu[p]:
			picked[p] = now[p]
			if now[p] and (p < _cpu.size() or _ids[cursor[p]] == RANDOM):  # on reopening, a CPU keeps his last fighter
				cursor[p] = randi() % (_ids.size() - 1)  # a fighter, not Random: his card shows whom he plays
				_at[p] = _slot_of(cursor[p])
			elif p < _cpu.size():  # a pad took a CPU's seat: the button that seated it is no fresh press (audit #29)
				_last[p] = InputReader.read(p)
	_cpu = now.duplicate()  # its own copy: a players() that hands back one array it grows would hide the change
	_show()


## Starts a pixelfx strip at `at` (its anchor goes there): all of it, or its first `cells`; under the fighters
## (on the canvas) or over the gates.
func play(name: String, at: Vector2, cells: int, on_canvas: bool) -> void:
	_plays.append([name, at.round(), _t, cells if cells > 0 else int(_fx[name].frames), on_canvas])


func _draw_plays(on: CanvasItem, on_canvas: bool) -> void:
	for e in _plays:
		if e[4] != on_canvas:
			continue
		var f: Dictionary = _fx[e[0]]
		var k: int = (_t - int(e[2])) / int(f.ticks)
		var cell := Vector2(f.cell[0], f.cell[1])
		on.draw_texture_rect_region(_tex[e[0]], Rect2(Vector2(e[1]) - Vector2(f.anchor[0], f.anchor[1]), cell), Rect2(Vector2(k * cell.x, 0), cell))


## The select's piece `name`: the painted art/ui/painted/select_<name>.png when it exists and is safe, else the
## code-drawn art/ui/arena/<name>.png, else null. Same size, same place: the layout does not change.
func _art(name: String) -> Texture2D:
	var twin: Texture2D = load(ART % name) if ResourceLoader.exists(ART % name) else null
	var paint := Tempest.painted("select_" + name)
	if paint != null:
		var fault := painted_fault(name, paint, twin)
		if fault == "":
			return paint
		push_warning("select_%s.png not used: %s (cut it with tools/art/ui/painted_finish.py)" % [name, fault])
	return twin


## Why a painted piece may not stand in for its code-drawn twin, or "": it must be the twin's size and clear wherever
## the twin is clear (the gate's arch opening, the top plate's margins), and a frame must leave its tile's window
## clear, so a painted plate can never cover a fighter or a portrait.
static func painted_fault(name: String, paint: Texture2D, twin: Texture2D) -> String:
	var window := Rect2i()
	if name.contains("_frame"):
		window = Rect2i(3, 3, TILE, paint.get_height() - 6)
		if paint.get_width() != TILE + 6:
			return "a frame is %d px wide" % (TILE + 6)
	elif twin == null:
		return ""  # a backdrop or side plate: nothing shows through it
	elif paint.get_size() != twin.get_size():
		return "size %s, wants %s" % [paint.get_size(), twin.get_size()]
	var img := paint.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var mine := img.get_data()
	var theirs := PackedByteArray()
	if twin != null and window.size == Vector2i():
		var timg := twin.get_image()
		timg.convert(Image.FORMAT_RGBA8)
		theirs = timg.get_data()
	var w: int = img.get_width()
	for i in range(3, mine.size(), 4):
		if mine[i] == 0:
			continue
		var at := Vector2i((i / 4) % w, (i / 4) / w)
		if (theirs.size() > 0 and theirs[i] == 0) or (window.size != Vector2i() and window.has_point(at)):
			return "opaque at %s, inside a live area" % at
	return ""


## True if seat p's chip steps tile to tile (the keys); a pad's stick moves it freely.
func snaps(p: int) -> bool:
	return not InputReader.has_pad(p)


## One player's input for this frame (an InputFrame int).
func feed(p: int, input: int) -> void:
	var was: int = _last[p]
	_last[p] = input
	if _edit_cpu(p, input, was):
		_show()
		return
	var x: int = InputFrame.stick_x(input)
	var x_was: int = InputFrame.stick_x(was)
	var y: int = InputFrame.stick_y(input)
	var y_was: int = InputFrame.stick_y(was)
	var x_push: bool = absi(x) > PUSH and (absi(x_was) <= PUSH or signi(x) != signi(x_was))
	var y_push: bool = absi(y) > PUSH and (absi(y_was) <= PUSH or signi(y) != signi(y_was))
	if picked[p]:
		if y_push and absi(x) <= PUSH:
			PlayerNames.cycle(p, 1 if y > 0 else -1)
	elif snaps(p):
		if x_push:
			step(p, signi(x), 0)
		elif y_push:
			step(p, 0, signi(y))
	elif absi(x) > DEAD or absi(y) > DEAD:
		var push := Vector2(x, y) / 127.0
		hold(p, (_free[p] + push.limit_length(1.0) * SPEED).clamp(WALL.position, WALL.end))
	if InputFrame.pressed(input, was, InputFrame.ATTACK):
		if picked[p] and all_ready():
			confirm()
		else:
			drop(p)
	elif InputFrame.pressed(input, was, InputFrame.SPECIAL):
		Tempest.Sound.play("back")
		if picked[p]:
			picked[p] = false
			Sfx.ui("chip_lift")
		else:
			back.emit()
	_show()


## Player p's held chip goes to `at`: the tile under it is his fighter, if it is one he can play.
func hold(p: int, at: Vector2) -> void:
	_free[p] = at
	var s := _slot_at(at)
	if s != _at[p] and s >= 0:
		Tempest.Sound.play("click")
	_at[p] = s
	if _id_at(s) >= 0:
		cursor[p] = _id_at(s)


## A snapping chip steps one tile: along the row and on to Random at its end, or between the two rows.
func step(p: int, dx: int, dy: int) -> void:
	var s: int = _at[p] if _at[p] >= 0 else _slot_of(cursor[p])
	if s == RANDOM_SLOT:
		if dx != 0:
			s = int(_free[p].y > GRID_AT.y + TILE + GAP / 2.0) * COLS + (COLS - 1 if dx < 0 else 0)
	else:
		var col: int = s % COLS + dx
		s = RANDOM_SLOT if col < 0 or col >= COLS else posmod(s / COLS + dy, 2) * COLS + col
	var at := _slot(s).get_center()
	if s == RANDOM_SLOT:  # he stays level with the row he came from, so left takes him back to it
		at.y = _free[p].y
	hold(p, at)


## Player p's chip drops where it is: on a fighter (or Random) it picks him; on a relief or a block it will not go down.
func drop(p: int) -> bool:
	if _id_at(_at[p]) < 0:
		_refused[p] = _t
		if Sfx.UI_SOUNDS:
			Sfx.ui("chip_blocked")  # it will not go down there
		else:
			Tempest.Sound.play("back")
		return false
	cursor[p] = _id_at(_at[p])
	picked[p] = true
	Sfx.ui("ready" if all_ready() else "chip_drop")  # the last chip down: ready to fight
	Tempest.Sound.play("click")
	return true


## The next fighter for seat p (a CPU's, by the stick or a click): his chip goes with it.
func move(p: int, dx: int) -> void:
	cursor[p] = posmod(cursor[p] + dx, _ids.size())
	_at[p] = _slot_of(cursor[p])
	_free[p] = _slot(_at[p]).get_center()
	Tempest.Sound.play("move" if Sfx.UI_SOUNDS else "click")
	_show()


## A picked player's Shield steps through the CPU seats; on one, left and right change his fighter, up and down
## his level, Special lets go. True when the input went to a CPU seat.
func _edit_cpu(p: int, input: int, was: int) -> bool:
	if _focus[p] >= 0 and (not picked[p] or _focus[p] >= _cpu.size() or not _cpu[_focus[p]]):
		_focus[p] = -1  # unpicked, or the seat is no CPU now
	if picked[p] and InputFrame.pressed(input, was, InputFrame.GRAB):
		if _focus[p] >= 0 and can_remove(_focus[p]):
			remove_cpu()
		elif _focus[p] < 0:
			add_cpu()
		return true
	if picked[p] and InputFrame.pressed(input, was, InputFrame.SHIELD):
		var next := -1
		for k in range(_focus[p] + 1, _cpu.size()):
			if _cpu[k]:
				next = k
				break
		_focus[p] = next
		Tempest.Sound.play("click" if next >= 0 else "back")
		return true
	var c: int = _focus[p]
	if c < 0:
		return false
	if InputFrame.pressed(input, was, InputFrame.SPECIAL):
		_focus[p] = -1
		Tempest.Sound.play("back")
		return true
	var x: int = InputFrame.stick_x(input)
	var x_was: int = InputFrame.stick_x(was)
	if absi(x) > PUSH and (absi(x_was) <= PUSH or signi(x) != signi(x_was)):
		move(c, signi(x))
		if _ids[cursor[c]] == RANDOM:
			move(c, signi(x))
		return true
	var y: int = InputFrame.stick_y(input)
	var y_was: int = InputFrame.stick_y(was)
	if absi(y) > PUSH and absi(x) <= PUSH and (absi(y_was) <= PUSH or signi(y) != signi(y_was)):
		levels[c] = clampi(levels[c] + (1 if y < 0 else -1), 1, 9)  # up raises it
		Tempest.Sound.play("click")
		return true
	return false


## A CPU in the first empty seat (offline, up to four).
func add_cpu() -> void:
	if online or _cpu.size() >= SEAT_SLOTS:
		return
	Tempest.Sound.play("click")
	seats.emit(_cpu.size() + 1)


## True if seat p can go: the last seat, a CPU, with more than two seats.
func can_remove(p: int) -> bool:
	return not online and p == _cpu.size() - 1 and p >= MIN_SEATS and _cpu[p]


## The last seat goes, if it is a CPU.
func remove_cpu() -> void:
	if not can_remove(_cpu.size() - 1):
		return
	Tempest.Sound.play("back")
	seats.emit(_cpu.size() - 1)


func all_ready() -> bool:
	for p in _cpu.size():
		if not picked[p]:
			return false
	return true


## Every player's fighter, Random settled now: the same names for the sim and the view.
func confirm() -> void:
	Tempest.Sound.play("click")
	var out := PackedStringArray()
	for p in _cpu.size():
		var id: String = _ids[cursor[p]]
		out.append(id if id != RANDOM else _ids[randi() % (_ids.size() - 1)])
	PlayerNames.save_file()
	chosen.emit(out)


## Types player p's name in a box over his card: Enter keeps it, Esc or a click elsewhere drops it.
func edit_name(p: int) -> void:
	_close_edit()
	_edit_for = p
	_edit = LineEdit.new()
	_edit.max_length = PlayerNames.MAX
	_edit.text = PlayerNames.list[p]
	_edit.placeholder_text = PlayerNames.shown(p)
	_edit.position = _name_rect(p).position
	_edit.size = _name_rect(p).size
	_edit.text_submitted.connect(func(text: String) -> void:
		PlayerNames.rename(p, text)
		PlayerNames.save_file()
		_close_edit())
	_edit.focus_exited.connect(_close_edit.call_deferred)
	add_child(_edit)
	_edit.grab_focus()
	_edit.select_all()


func _close_edit() -> void:
	if _edit != null:
		_edit.queue_free()
	_edit = null
	_edit_for = -1
	_show()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _edit != null:
		if key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close_edit()
		return  # the name box takes the keys and its own clicks
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and all_ready():
			get_viewport().set_input_as_handled()
			confirm()
		elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			get_viewport().set_input_as_handled()  # keyboard 1's Attack is the mouse, which this screen keeps: Enter picks (audit #31)
			drop(0)
			_show()
		elif key.physical_keycode == KEY_ESCAPE:
			Tempest.Sound.play("back")
			get_viewport().set_input_as_handled()
			back.emit()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed and button.button_index == JOY_BUTTON_START and all_ready() \
			and button.device in InputReader.seats:  # a pad not yet seated is joining, not confirming (audit #30)
		confirm()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and WALL.has_point(motion.position):  # the mouse carries player 1's chip, or the CPU chip it lifted
		if _mouse_cpu >= 0 and _mouse_cpu < _cpu.size() and _cpu[_mouse_cpu]:
			_free[_mouse_cpu] = motion.position
			_at[_mouse_cpu] = _slot_at(motion.position)
		elif not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			hold(0, motion.position)
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if all_ready() and BANNER.has_point(click.position):
			confirm()
			return
		var s := _slot_at(click.position)
		if _mouse_cpu >= 0:  # the lifted CPU chip drops on a fighter, or goes back where it was
			var held := _mouse_cpu
			_mouse_cpu = -1
			if held < _cpu.size() and _id_at(s) >= 0 and _ids[_id_at(s)] != RANDOM:
				cursor[held] = _id_at(s)
				_dropped[held] = _t
				Tempest.Sound.play("click")
			_at[held] = _slot_of(cursor[held])
			_show()
			return
		for p in _cpu.size():  # a click on a CPU's chip lifts it
			if _cpu[p] and _coins[p].distance_to(click.position) < 12.0:
				_mouse_cpu = p
				_free[p] = click.position
				Tempest.Sound.play("click")
				_show()
				return
		if s >= 0 and not _cpu.is_empty() and not _cpu[0]:
			picked[0] = false
			hold(0, click.position)
			drop(0)
		for p in range(_cpu.size(), SEAT_SLOTS):
			if _card(p).has_point(click.position):
				add_cpu()
				return
		if can_remove(_cpu.size() - 1) and _remove_rect(_cpu.size() - 1).has_point(click.position):
			remove_cpu()
			return
		for p in _cpu.size():
			if not _cpu[p] and _name_rect(p).has_point(click.position):
				edit_name(p)
				return
			if p > 0 and _chip(p).has_point(click.position):
				if _cpu[p] and p >= Bindings.KEYBOARDS and not InputReader.has_pad(p):
					_no_pad[p] = _t  # no keyboard or pad to pick with: say so, keep the CPU
				else:
					seat_toggled.emit(p)
				return
			if _cpu[p] and _level_rect(p).has_point(click.position):
				levels[p] = levels[p] % 9 + 1
				return
			if _cpu[p] and _card(p).has_point(click.position):
				move(p, 1)
				if _ids[cursor[p]] == RANDOM:
					move(p, 1)  # a CPU's gate cycles the fighters
		_show()


func _show() -> void:
	for p in 4:
		var want: String = _ids[cursor[p]] if p < _cpu.size() and _ids[cursor[p]] != RANDOM else ""
		if _previews[p] != null and (want == "" or _previews[p].warrior != want):
			_previews[p].queue_free()
			_previews[p] = null
		if want != "" and _previews[p] == null:
			_previews[p] = FramePlayer.new(want)
			_previews[p].scale = Vector2(2, 2)  # whole pixels, the same size in the wide gate and the narrow one
			_clips[p].add_child(_previews[p])
		if want != _seen[p]:  # a new fighter in the gate: dust off the sand
			if want != "" and _t > 0:
				play("gate_dust", Vector2(_niche(p).get_center().x, _niche(p).end.y - 12), -1, true)
			_seen[p] = want
		var n := _niche(p)
		_clips[p].position = n.position
		_clips[p].size = n.size
		if _previews[p] != null:
			_previews[p].position = Vector2(n.size.x / 2.0 - 4, n.size.y - 8)
			_previews[p].play("idle", _t)
			_previews[p].modulate = Color(0.96, 0.93, 0.92) if picked[p] else Color(0.84, 0.81, 0.83)
	_canvas.queue_redraw()
	_top.queue_redraw()


## Slot n's tile on the wall: 0-15 across the two rows, RANDOM_SLOT the tall one at the right.
func _slot(n: int) -> Rect2:
	if n == RANDOM_SLOT:
		return Rect2(GRID_AT + Vector2(COLS * (TILE + GAP), 0), Vector2(TILE, 2 * TILE + GAP))
	return Rect2(GRID_AT + Vector2(n % COLS, n / COLS) * (TILE + GAP), Vector2(TILE, TILE))


## Fighter k's tile (k an index into _ids).
func _tile(k: int) -> Rect2:
	return _slot(_slot_of(k))


func _slot_of(k: int) -> int:
	return RANDOM_SLOT if _ids[k] == RANDOM else _grid.find(_ids[k])


## The slot at a point, -1 between or off the tiles.
func _slot_at(at: Vector2) -> int:
	for n in RANDOM_SLOT + 1:
		if _slot(n).has_point(at):
			return n
	return -1


## The fighter (an index into _ids) on slot s, -1 if nobody can be picked there.
func _id_at(s: int) -> int:
	if s == RANDOM_SLOT:
		return _ids.size() - 1
	return _ids.find(_grid[s]) if s >= 0 and _grid[s] != "" else -1


## The fighter at a point, -1 if none: a click there picks him.
func _tile_at(at: Vector2) -> int:
	return _id_at(_slot_at(at))


## Where player p's chip belongs: in his hand while he chooses, along his tile's foot once it is down.
func _coin_at(p: int) -> Vector2:
	var cpu: bool = p < _cpu.size() and _cpu[p]
	if (not cpu and not picked[p]) or p == _mouse_cpu:
		return _free[p]
	var i := 0  # his place among the chips down on this tile
	for q in p:
		if q < _cpu.size() and cursor[q] == cursor[p] and (picked[q] or _cpu[q]) and q != _mouse_cpu:
			i += 1
	var r := _tile(cursor[p])  # docked along the tile's top edge, clear of the face
	return Vector2(r.position.x + 11 + (i % 3) * 21, r.position.y + 5 + (i / 3) * 23)


## Seat p's gate along the bottom.
func _card(p: int) -> Rect2:
	var w: float = SEAT_W[SEAT_SLOTS]
	var gap: float = SEAT_GAP[SEAT_SLOTS]
	var left: float = (StageView.SCREEN.x - SEAT_SLOTS * w - (SEAT_SLOTS - 1) * gap) / 2.0
	return Rect2(roundf(left + p * (w + gap)), SEAT_Y, w, SEAT_H)


## The opening of seat p's arch: his colour, the sand and his fighter are inside it.
func _niche(p: int) -> Rect2:
	var r := _card(p)
	var wide: bool = r.size.x > 150
	var m: float = 24.0 if wide else 10.0
	return Rect2(r.position.x + m, r.position.y + (30.0 if wide else 26.0), r.size.x - 2 * m, SEAT_H - (108.0 if wide else 88.0))


## The bronze plaque under seat p's arch: his fighter's name.
func _plaque(p: int) -> Rect2:
	var r := _card(p)
	var n := _niche(p)
	var wide: bool = r.size.x > 150
	return Rect2(r.position.x + (14 if wide else 5), n.end.y + (12 if wide else 8), r.size.x - (28 if wide else 10), 30 if wide else 20)


## Seat p's X: a click takes the seat away.
func _remove_rect(p: int) -> Rect2:
	var r := _card(p)
	return Rect2(Vector2(r.end.x - 21, r.position.y + 7), Vector2(14, 14))


## Seat p's CPU level, on the line under his plaque: a click steps it.
func _level_rect(p: int) -> Rect2:
	return _name_rect(p)


## Seat p's seal (P2 or CPU) at his gate's corner: a click switches the seat between CPU and person.
func _chip(p: int) -> Rect2:
	var wide: bool = _card(p).size.x > 150
	var c := _card(p).position + (Vector2(24, 22) if wide else Vector2(16, 16))
	return Rect2(c - Vector2(13, 13), Vector2(26, 26))


## Where a person's name sits on his gate: a click there types it.
func _name_rect(p: int) -> Rect2:
	var pl := _plaque(p)
	if pl.size.x > 150:
		return Rect2(Vector2(pl.position.x + 34, pl.end.y + 3), Vector2(pl.size.x - 68, 20))
	return Rect2(Vector2(pl.position.x, pl.end.y + 2), Vector2(pl.size.x, 18))


func _name(k: int) -> String:
	return _ids[k].capitalize()


func _draw_screen() -> void:
	_canvas.draw_texture(Tempest.MENU_BG, Vector2.ZERO)  # the Tempest backdrop, dimmed under the wall
	_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.58))
	if _tex.has("bg"):
		_canvas.draw_texture(_tex.bg, Vector2.ZERO)
	_canvas.draw_texture(_tex.top, Vector2.ZERO)
	if _title:
		_carve(_canvas, Vector2(480, 21), "CHOOSE YOUR FIGHTER", 22, Color("340a0a"), Color("b09470"))
	for side: String in SIDES:
		if _tex.has(side):  # framed like the wall: a dark line, then dark bronze
			_canvas.draw_texture(_tex[side], SIDES[side].position)
			var edge := Rect2(SIDES[side].position + Vector2(0.5, 0.5), SIDES[side].size - Vector2(1, 1))  # on the pixel rows the wall's line uses
			_canvas.draw_rect(edge, Color("543618"), false, 1.0)
			_canvas.draw_rect(edge.grow(1), Color("120c0e"), false, 1.0)
	for n in RANDOM_SLOT + 1:
		_draw_tile(n)
	for p in SEAT_SLOTS:
		_draw_niche(p)
	var hints: Array = [["Move", "your chip"], ["Attack", "drop it"], ["Special", "lift it, or back"], ["Shield", "move a CPU's chip"], ["Grab", "add or remove a CPU"]]
	if online:
		hints = [["Move", "your chip"], ["Attack", "drop it"], ["Special", "lift it, or back"]]
	if all_ready():
		hints = [["Attack, Enter or Start", "choose a stage"]]
	var x: float = 0.0
	for pass_no in 2:  # measure, then draw: each button's word on a small bronze plate, what it does beside it
		for h in hints:
			var key: String = h[0].to_upper()
			var what: String = h[1].to_upper()
			if pass_no == 1:
				var plate := Rect2(x, 522, key.length() * 6 + 5, 11)
				_canvas.draw_rect(plate, Color("785024"))
				_canvas.draw_rect(plate, Color("543618"), false, 1.0)
				_pixels(_canvas, plate.get_center(), key, PLAQUE_INK, PLAQUE_SHADE)
				_pixels(_canvas, Vector2(x + key.length() * 6 + 11 + what.length() * 3, 527.5), what, Color("ddd0bc"), Color("0c0808"))
			x += key.length() * 6 + 11 + what.length() * 6 + 14
		if pass_no == 0:
			x = roundf((StageView.SCREEN.x - (x - 14)) / 2.0)


## Slot n on the wall: a fighter in colour, a relief, a sealed block, or Random.
func _draw_tile(n: int) -> void:
	var r := _slot(n)
	var id: String = RANDOM if n == RANDOM_SLOT else _grid[n]
	var k: int = _id_at(n)
	var held := false  # a person's chip is over it, still in his hand
	for p in _cpu.size():
		held = held or (_at[p] == n and not _cpu[p] and not picked[p])
	if id == "":
		_canvas.draw_texture(_tex.tile_locked, r.position)
		_carve(_canvas, r.get_center() - Vector2(0, 2), "?", 30, Color("151012"), Color("5e4c4e"))
	elif n == RANDOM_SLOT:
		_canvas.draw_texture(_tex.tile_random, r.position, Color(0.84, 0.84, 0.84))  # a step under the fighters' tiles
		_carve(_canvas, r.get_center() - Vector2(0, 10), "?", 46, Color("e3d3a0"), Color("1e0a0c"))
	elif k >= 0 and _tex.has("tile_" + id):
		_canvas.draw_texture(_tex["tile_" + id], r.position)
	elif _tex.has("relief_" + id):
		_canvas.draw_texture(_tex["relief_" + id], r.position)
	else:  # no art yet: bare stone
		_canvas.draw_texture(_tex.tile_locked, r.position)
	if id != "":
		var plate := Rect2(r.position.x, r.end.y - 12, TILE, 12)
		var label: String = SHORT.get(id, id.to_upper())
		if k >= 0:
			_canvas.draw_texture(_tex.plaque_small, plate.position)
			_carve(_canvas, plate.get_center(), label, 8, PLAQUE_INK, PLAQUE_SHADE)
		else:
			_canvas.draw_rect(plate, Color("241c1a"))
			_carve(_canvas, plate.get_center(), label, 8, Color("8a7e70"), Color("0c0808"))  # dim: not his turn yet
	var bronze: Color = Color("be863a") if k >= 0 else Color("5f431d")
	var deep: Color = Color("543618") if k >= 0 else Color("281e22")
	if held and (k >= 0 or n == RANDOM_SLOT):  # gold only where the chip can drop: a refusal is not a choice
		bronze = Tempest.GOLD
	var lit: bool = bronze == Tempest.GOLD
	var frame: String = ("random_frame" if n == RANDOM_SLOT else "tile_frame") + ("_on" if lit else ("_off" if k < 0 and n != RANDOM_SLOT else ""))
	if _tex.has(frame):  # a painted frame, 3 px wider than the tile on every side
		_canvas.draw_texture(_tex[frame], r.position - Vector2(3, 3))
	else:
		_canvas.draw_rect(r.grow(2), deep, false, 1.0)
		_canvas.draw_rect(r.grow(1), bronze, false, 1.0)
		for c in [r.position + Vector2(-2, -2), Vector2(r.end.x - 1, r.position.y - 2), Vector2(r.position.x - 2, r.end.y - 1), r.end - Vector2(1, 1)]:
			_canvas.draw_rect(Rect2(c, Vector2(3, 3)), bronze)
	if held:
		if k < 0 and id != "":  # not in the game yet
			var tag := Rect2(r.position.x, r.end.y - 13, TILE, 13)  # over his name, clear of the chip
			_canvas.draw_rect(tag, Color("1a1214"))
			_canvas.draw_rect(tag, Color("8c765c"), false, 1.0)
			_carve(_canvas, tag.get_center(), "SOON", 7, Tempest.CREAM, Color("0c0808"))


## Inside seat p's arch, under his fighter: his colour, the sand, the torches' glow and the dust in it.
func _draw_niche(p: int) -> void:
	if p >= _cpu.size():
		return
	var n := _niche(p)
	var w: int = int(_card(p).size.x)
	var colour: Color = colours[p] if not _cpu[p] else CPU_GREY
	var strength: float = 1.0 if picked[p] else 0.8
	_canvas.draw_rect(n, Color("463a3c"))  # light enough that the Ronin's black armour keeps its outline
	var bands := 12
	for k in bands:  # his colour, rising from the sand in whole steps
		var a: float = (0.14 + 0.26 * (k + 1.0) / bands) * strength
		var y0: float = floorf(n.position.y + n.size.y * k / bands)
		_canvas.draw_rect(Rect2(n.position.x, y0, n.size.x, floorf(n.position.y + n.size.y * (k + 1) / bands) - y0), Color(colour, a))
	var sand: Texture2D = _tex["sand_%d" % w]
	_canvas.draw_texture(sand, Vector2(n.position.x, n.end.y - sand.get_height()))
	var torch: Dictionary = _fx.torch  # the glow's strength follows a pixelfx torch, a held step at a time
	var level: int = torch.levels[(_t / int(torch.ticks) + p * 7) % torch.levels.size()]
	var glow: Texture2D = _tex["glow_%d_%d" % [w, level]]
	_canvas.draw_texture(glow, Vector2(n.position.x, n.end.y - glow.get_height()))
	var motes: Dictionary = _fx.motes  # embers adrift in the light: pixelfx's fireflies, at the sprites' 2x
	var cell := Vector2(minf(motes.cell[0], n.size.x / 2.0), motes.cell[1])
	var frame: int = (_t / int(motes.ticks) + p * 11) % int(motes.frames)
	_canvas.draw_texture_rect_region(_tex.motes, Rect2(n.position.x, n.end.y - 18 - cell.y * 2, cell.x * 2, cell.y * 2), Rect2(Vector2(frame * motes.cell[0], 0), cell))
	if _ids[cursor[p]] == RANDOM:
		_carve(_canvas, n.get_center(), "?", 64 if w > 150 else 44, Color("e3d3a0"), Color("0c0808"))
	_draw_plays(_canvas, true)


func _draw_top() -> void:
	for p in SEAT_SLOTS:
		_draw_gate(p)
	for p in range(_cpu.size() - 1, -1, -1):  # the chips, P1 on top
		_coin(p)
	_draw_plays(_top, false)
	if _ready_at >= 0:
		_banner(float(_t - _ready_at) / 60.0)


## Seat p's gate over his fighter: the stone, his fighter's name on the plaque, his own under it, his seal.
func _draw_gate(p: int) -> void:
	var r := _card(p)
	var w: int = int(r.size.x)
	var wide: bool = w > 150
	if p >= _cpu.size():  # an empty seat: dark stone, the words cut into it
		_top.draw_texture(_tex["gate_empty_%d" % w], r.position)
		if online:
			return
		var size: int = 20 if wide else 12
		_top.draw_rect(r.grow(1), Color("543618"), false, 1.0)
		_top.draw_rect(r.grow(2), Color("0e090e"), false, 1.0)
		_carve(_top, r.get_center() + Vector2(0, -14 if wide else -8), "PRESS", size, Color("c4b294"), Color("0c0808"))
		_carve(_top, r.get_center() + Vector2(0, 12 if wide else 8), "TO JOIN", size, Color("c4b294"), Color("0c0808"))
		if wide:
			_pixels(_top, r.get_center() + Vector2(0, 44), "OR CLICK: ADD A CPU", Color("a89680"), Color("0c0808"))
		return
	var colour: Color = colours[p] if not _cpu[p] else CPU_GREY
	_top.draw_texture(_tex["gate_%d" % w], r.position)
	_top.draw_rect(r.grow(1), Tempest.GOLD if picked[p] else Color("be863a"), false, 1.0)
	_top.draw_rect(r.grow(2), Color("0e090e"), false, 1.0)
	_carve(_top, _plaque(p).get_center(), _name(cursor[p]).to_upper(), 19 if wide else 11, PLAQUE_INK, PLAQUE_SHADE)
	var chip := _chip(p)  # his seal: the same minted coin as his chip on the wall
	var size: int = 15 if wide else 11
	var corner := chip.get_center() - Vector2(size + 1, size + 1)
	_top.draw_texture(_tex["coin_face_%d" % size], corner, colour)
	_top.draw_texture(_tex["coin_rim_%d" % size], corner)
	_pixels(_top, chip.get_center(), "cpu" if _cpu[p] else "P%d" % (p + 1), Tempest.CREAM, colour.darkened(0.6))
	for q in _cpu.size():  # a player editing this CPU seat: his colour round the gate
		if _focus[q] == p:
			_top.draw_rect(r.grow(3), colours[q], false, 1.0)
	if can_remove(p):  # the X that takes the last CPU seat away
		var xr := _remove_rect(p)
		_top.draw_rect(xr, Color("785024"))
		_top.draw_rect(xr, Color("543618"), false, 1.0)
		_carve(_top, xr.get_center(), "X", 9, PLAQUE_INK, PLAQUE_SHADE)
	var line := _name_rect(p)
	if _cpu[p]:  # his level, Ultimate's "LV 9"; a click steps it
		_carve(_top, line.get_center(), "LV %d" % levels[p], 11 if wide else 9, Tempest.CREAM, Color("180e0c"))
	elif p != _edit_for and PlayerNames.list[p] != "":  # his own name; his number is already on his seal
		_carve(_top, line.get_center(), PlayerNames.shown(p).to_upper(), 11 if wide else 9, Tempest.CREAM, Color("180e0c"))
	if picked[p]:
		var tag := Rect2(0, 0, 49, 13)  # a crimson tag on the seal's line
		tag.position = (Vector2(r.end.x - (56 if wide else 22), _chip(p).get_center().y + (0 if wide else 16)) - tag.size / 2.0).round()
		_top.draw_rect(tag, Tempest.CRIMSON)
		_top.draw_rect(tag, Tempest.GOLD, false, 1.0)
		_pixels(_top, tag.get_center(), "READY", PLAQUE_INK, Color("28080a"))
	if _t - _no_pad[p] < 150:  # a click on a seal with no device for the seat: how to join instead
		_top.draw_rect(Rect2(r.position.x + 6, r.get_center().y - 30, r.size.x - 12, 44), Color(Tempest.INK, 0.9))
		_pixels(_top, r.get_center() + Vector2(0, -14), "PRESS A GAMEPAD", Tempest.CREAM, Color("0c0808"))
		_pixels(_top, r.get_center() + Vector2(0, -2), "BUTTON TO JOIN", Tempest.CREAM, Color("0c0808"))


## Player p's chip: a minted coin, his colour as its enamel, his number struck in. In his hand it is larger, casts a
## shadow and bobs a pixel; dropped it lies flat on the tile, with one thin ring going out.
func _coin(p: int) -> void:
	var down: bool = (picked[p] or _cpu[p]) and p != _mouse_cpu
	var colour: Color = colours[p] if not _cpu[p] else CPU_GREY
	var size: int = 11 if down else 15
	var at: Vector2 = _coins[p].round()
	if not down:
		at += Vector2(-8, -8)  # drawn up and left of its point, so the face it is over stays in view
		at.y += float((_t / 30 + p) % 2)  # in the hand it rides a pixel up and down, a held half second each
		var no: int = (_t - _refused[p]) / STEP
		if no < SHAKE.size():  # a drop refused: it shakes its head in whole pixels
			at.x += SHAKE[no]
	var rim: Texture2D = _tex["coin_rim_%d" % size]
	var face: Texture2D = _tex["coin_face_%d" % size]
	var corner := at - Vector2(size + 1, size + 1)
	if not down:
		_top.draw_texture(face, corner + Vector2(3, 8), Color(0, 0, 0, 0.45))
		_top.draw_texture(rim, corner + Vector2(3, 8), Color(0, 0, 0, 0.45))
	_top.draw_texture(face, corner, colour)
	_top.draw_texture(rim, corner)
	_pixels(_top, at, "cpu" if _cpu[p] else "P%d" % (p + 1), Tempest.CREAM, colour.darkened(0.6))


## READY TO FIGHT: a crimson cloth unrolls over the title's lintel a fold at a time, then the words are there.
## It covers no tile and no seat.
func _banner(s: float) -> void:
	var folds: int = mini(int(s * 60.0) / STEP, 10)  # ten folds of 43 px, one a held frame
	var w: float = minf(folds * 43.0, BANNER.size.x)
	var band := Rect2(BANNER.position, Vector2(w, BANNER.size.y))
	_top.draw_rect(band, Color("62141a"))
	_top.draw_rect(Rect2(band.position + Vector2(0, 3), Vector2(w, band.size.y - 6)), Color("7c1c20"))
	for y in range(int(band.position.y) + 4, int(band.end.y) - 3, 2):  # the weave: every other thread a tone down
		_top.draw_rect(Rect2(band.position.x, y, w, 1), Color("761a1e"))
	for x in range(43, int(w), 43):  # the cloth's folds
		_top.draw_rect(Rect2(band.position.x + x, band.position.y + 3, 1, band.size.y - 6), Color("6c181c"))
	if folds < 10:  # the roll still to come: a lit edge, its core, its shadow on the stone
		_top.draw_rect(Rect2(band.end.x - 5, band.position.y - 1, 5, band.size.y + 2), Color("62141a"))
		_top.draw_rect(Rect2(band.end.x - 4, band.position.y - 1, 2, band.size.y + 2), Color("a02c2c"))
		_top.draw_rect(Rect2(band.end.x, band.position.y + 1, 2, band.size.y), Color(0, 0, 0, 0.35))
	for y in [band.position.y + 1, band.end.y - 2]:  # gilt rules top and foot
		_top.draw_rect(Rect2(band.position.x, y, w, 1), Tempest.GOLD)
	if folds >= 10:
		_carve(_top, BANNER.get_center(), "READY TO FIGHT", 22, Color("f0d080"), Color("28080a"))


## Letters cut into stone or bronze, centred on `at`: the ink, and the same letters a pixel down and right.
func _carve(on: CanvasItem, at: Vector2, text: String, size: int, ink: Color, under: Color) -> void:
	if size < 12:  # small letters are the 5 x 7 pixel face: Cinzel falls apart under 12 px
		_pixels(on, at, text, ink, under)
		return
	var font: Font = _head
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := Vector2(roundf(at.x - w / 2.0), roundf(at.y + (font.get_ascent(size) - font.get_descent(size)) / 2.0))
	on.draw_string(font, from + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, under)
	on.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## Small letters in the 5 x 7 pixel face, centred on `at`, with the same letters a pixel down and right under them.
## A letter the face does not have leaves a gap.
func _pixels(on: CanvasItem, at: Vector2, text: String, ink: Color, under: Color) -> void:
	var widths := PackedInt32Array()
	var total := -1
	for ch in text:
		widths.append(4 if ch in "cpu" else 6)
		total += widths[-1]
	var x: float = roundf(at.x - total / 2.0)
	var y: float = roundf(at.y - 3.5)
	for i in text.length():
		var k: int = PIXELS.find(text[i])
		if k >= 0:
			var src := Rect2(k * 6, 0, 5, 7)
			on.draw_texture_rect_region(_tex.font_5x7, Rect2(x + 1, y + 1, 5, 7), src, under)
			on.draw_texture_rect_region(_tex.font_5x7, Rect2(x, y, 5, 7), src, ink)
		x += widths[i]


func _centred_on(on: CanvasItem, at: Vector2, text: String, size: int, colour: Color, font: Font, shadow: bool) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if shadow:
		on.draw_string(font, at - Vector2(w / 2.0, -2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7 * colour.a))
	on.draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _centred(at: Vector2, text: String, size: int, colour := Tempest.CREAM, font: Font = null) -> void:
	var f: Font = font if font != null else _font
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_string(f, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
