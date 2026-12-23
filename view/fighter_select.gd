class_name FighterSelect
extends CanvasLayer
## Fighter select, before the stage select, on the Causeway stage (the owner: "a smash like character selector with 16
## spaces", "Make it where u move a chip around the selection like smash", "just use the 3d causeway map for the select").
## GRID is the roster, afloat in the sky with no frames: two rows of ten busts (it began as 16 spaces; the 2026-12-21 redesigns made 20 fighters), and Random beside them. All are in full
## colour (the owner: "Put them in full color"); one in content/fighters can be picked, one not in the game yet says "SOON"
## under a chip and refuses it; an empty
## name is a "?". Each player moves his own chip (a coin in his colour): keys step it tile to tile, a stick
## or the mouse moves it freely. Attack drops it on a fighter (never on one not in the game yet, or a block), Special lifts it again
## (or, with nothing picked, goes back). His fighter stands on the causeway in a glow of his colour (Tempest.field): dim until he has dropped.
## When everyone has dropped, READY TO FIGHT sweeps across; Attack, Enter, Start or a click on it goes on.
## Names (view/player_names.gd): with his chip down, up and down step through the saved names; a click types one.
## A name brings its own controls along, if it has them (view/bindings.gd).
## Colours: with his chip down, left and right step through his fighter's own (main.gd alt_count), past any that
## another seat on the same fighter holds; a chip that drops takes the first one free. His figure wears it at once.
## CPU seats (offline): a click on an empty seat, or anybody's Grab, adds one; the X on the last seat, or Grab
## while editing it, takes it away. Anybody's Shield steps through the CPU seats, his own chip waiting where it is (an
## added seat is his to edit at once): left and right (stick, d-pad or keys) change that CPU's fighter, up and down his
## level, Attack his colour, Special lets go. A click on a CPU's chip lifts it for the mouse; a click on a fighter drops it.
## The scene is the stage itself (StageView); the art is art/ui/arena (tools/art/ui/causeway_art.py, arena_art.py); the style's rules are docs/ui_arena_style.md.
## Motion (the owner: "use the pixleFX skill so it's pixel type transitions"): real pixelfx frames (art/ui/arena/fx,
## tools/art/ui/arena_fx.py) for the dust, the chip's glint and the embers; everything else moves in whole pixels on
## held frames (STEP), with no fades and no easing between pixels.

signal chosen(picks: PackedStringArray)
signal back
signal seat_toggled(p: int)  # keyboard 2's Attack, or a click on a seat's seal: CPU <-> person (attack audit #32)
signal seat_freed(p: int)  # nobody is at seat p: the CPU's (_free_idle)
signal seats(n: int)  # the players wanted now: a CPU seat added or taken away; view/main.gd sets its count

const RANDOM := "random"
## The roster, row by row; "" is a sealed slot, as is any place left over. To grow it: add the id here (and its shown
## name to NAMES) and, when both rows are full, one to COLS; up to 14 columns fit the screen. A long name wants short
## neighbours (tests/view/test_fighter_select.gd checks). The 8-player screen adds its seat row under this and changes nothing here.
const GRID: Array[String] = ["gladiator", "ronin", "knight", "hoplite", "huscarl", "celtic_champion", "shinobi", "horse_archer", "jaguar", "medjay",
	"immortal", "iklwa", "chief", "hussar", "monk", "bestiarii", "han_vanguard", "napoleonic", "pirate", "hero_of_rome"]
## The names players see (the owner: "Give them all cool names like that"), on every screen, through shown(). A fighter not
## listed shows his id. Change one here and nowhere else.
const NAMES := {"hoplite": "Spartan", "huscarl": "Jarl", "celtic_champion": "Highlander", "horse_archer": "Khan", "iklwa": "Impi",
	"chief": "Warchief", "monk": "Shaolin", "bestiarii": "Beastmaster", "han_vanguard": "Vanguard", "pirate": "Corsair",
	"napoleonic": "Grenadier", "hero_of_rome": "Hero of Rome"}
const IN_PROGRESS: Array[String] = ["knight"]  # he can be picked, but his walk, run and in-betweens are not final
const COLS := 10
const TILE := 64.0
const GAP := 6.0
const GRID_AT := Vector2((960 - (COLS + 1) * 62) / 2, 46)  # the columns and Random, in the middle of the screen
const SLOT := Vector2(62, 52)  # a fighter's place in the sky: his 40 px bust, his name under it
const FACE := 40.0
const RANDOM_SLOT := 2 * COLS  # the medallion at the roster's right
const WALL := Rect2(GRID_AT.x - 12, 40, (COLS + 1) * 62 + 23, 116)  # the roster's band of sky: where a free chip may go
const SEAT_SLOTS := 4  # the seats along the causeway; 8 stand closer, at the game's own size (SEAT_W)
const SEAT_W := {4: 216.0, 8: 108.0}  # a seat's share of the causeway
const SEAT_GAP := {4: 0.0, 8: 0.0}
const SEAT_X := 48.0
const SEAT_Y := 170.0
const SEAT_H := 290.0
const STAGE := "causeway"  # the scene is the real stage, as in a fight (the owner: "just use the 3d causeway map for the select")
const FEET_Y := 400.0  # its floor: where the fighters stand
const BANNER := Rect2(265, 6, 430, 30)  # over the title: READY TO FIGHT covers no tile and no seat
const ART := "res://art/ui/arena/%s.png"
## Painted pieces that have no code-drawn twin: shown only when art/ui/painted/select_<name>.png exists.
const STEP := 2  # game frames a held frame of motion lasts: 30 a second
const SHAKE := [3, -3, 2, -2, 1, -1]  # a refused chip's head-shake, a STEP each
const PIXELS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.' cpu:,/"  # font_5x7.png's letters, 6 px apart; cpu are 3 px wide
const REPEAT := Vector2i(24, 6)  # frames a held direction waits before it repeats, and then between steps
const PUSH := 64  # the stick steps a snapping chip once each time it is pushed past this
const DEAD := 24  # a free chip ignores a stick inside this
const SPEED := 7.0  # a free chip's pixels a frame at full stick: the wall in 1.7 s
const MIN_SEATS := 2
const MOUSE_RESTS := 180  # frames without the mouse after which it steers nobody's chip (_idle)
const PLAQUE_INK := Color("fadc96")
const PLAQUE_SHADE := Color("28180c")
const CPU_GREY := Color(0.44, 0.42, 0.47)
const ARROWS := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}  # player 1's too, while seat 2 is no person's
const REAL_BUTTONS := true  # the foot's hints name the keys, or the pad buttons, of the device last used (false: "Attack", "Special", as before)
const KEYS2_HINT := true  # under a CPU in seat 2: how a second person at the keyboard takes the seat (false: no line)

var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]  # the game's (view/main.gd)
var players: Callable  # () -> Array[bool]: one entry per player in the fight, true = the CPU plays him
var online := false  # only player 1 picks here (view/main.gd): nobody can join the empty seats, so they stay blank
var cursor := PackedInt32Array([0, 0, 0, 0])  # each player's fighter: an index into _ids
var picked: Array[bool] = [false, false, false, false]
var _picked_at := PackedInt32Array([-1, -1, -1, -1])  # the frame each chip was dropped by hand, -1 = not on this screen
var _ids := Sim.fighter_list()
var _grid: Array[String] = []  # GRID, with any fighter it does not name put in a sealed slot
var _cpu: Array[bool] = []
var _focus: Array[int] = [-1, -1, -1, -1]  # the CPU seat each player edits by pad or keys (Shield steps it), -1 none
var _held: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]  # the way each player pushes, stick, d-pad or keys
var _held_for := PackedInt32Array([0, 0, 0, 0])  # and for how many frames
static var levels: Array[int] = [9, 9, 9, 9]  # each seat's CPU level, 1-9 (Bot.think's level); a click on it steps it
static var alts := PackedInt32Array([-1, -1, -1, -1])  # each seat's colour, 0 = as drawn; -1 = none picked, dealt out in the fight (main.gd alt_of)
static var _game: Variant = null  # view/main.gd, for its alt_look() and alt_count(); loaded when first needed, as main.gd names this class
var _worn := PackedInt32Array([-2, -2, -2, -2])  # the colour each seat's figure wears now
var _last := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
var _previews: Array[FramePlayer] = [null, null, null, null]
var _stage := StageView.new()  # the causeway, under everything: its sky, its rain, its span
var _clips: Array[Control] = []  # one a seat: his figure's parent
var _edit: LineEdit = null  # typing a name; the player it is for is _edit_for
var _edit_for := -1
var _canvas := Control.new()
var _head := FontVariation.new()  # Cinzel bold with hard edges: no half tones beside the pixel art
var _fx: Dictionary = {}  # art/ui/arena/fx/fx.json: the pixelfx strips
var _plays: Array = []  # effects playing now: [name, where, the frame it began, cells to play, on the canvas]
var slots := SEAT_SLOTS  # the seats drawn: 4, or 8
var _seen: Array[String] = ["", "", "", ""]  # the fighter last shown in each seat: a new one raises dust
var _t := 0  # frames since the screen opened
static var _tex: Dictionary = {}  # art/ui/arena pieces by name; kept for the run (some 30 small files), as reading them again stopped the web's music
static var _crisp: FontFile = null  # Cinzel with hard edges, kept too: the copy takes 40 ms
var _at := PackedInt32Array([0, 0, 0, 0])  # the slot each chip is over: a place in _grid, RANDOM_SLOT, or -1 off the tiles
var _free: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where a held chip is
var _coins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where each chip is drawn now
var _glide: Array[bool] = [false, false, false, false]  # a key step: the held chip glides; the stick or the mouse: it follows
var _dropped := PackedInt32Array([-99, -99, -99, -99])  # the frame each chip last dropped: its ring
var _refused := PackedInt32Array([-99, -99, -99, -99])  # the frame a drop was refused: the chip shakes its head
var _was_picked: Array[bool] = [false, false, false, false]
var _no_pad := PackedInt32Array([-999, -999, -999, -999])  # the frame a click asked a seat with no device to join
var _asked := PackedInt32Array([-999, -999, -999, -999])  # the frame somebody wanted to go on while this seat had no pick
var _played: Array[bool] = [false, false]  # each keyboard: one of its keys was pressed on this screen
var _moused := -999  # the frame the mouse last steered player 1's chip
var _cpu_added := -1  # the player whose Grab asked for a CPU seat: he edits it once it is there (_refresh)
var _mouse_cpu := -1  # the CPU seat whose chip the mouse has lifted
var _ready_at := -1  # the frame everyone was ready: the banner's sweep
var _figures := Control.new()  # the fighters, over their glows and under their plaques
var _top := Control.new()  # the plaques, the names, the chips and the banner


## `picks`: the fighters picked last time, so the chips start there.
func _init(picks: PackedStringArray, players_now: Callable) -> void:
	layer = 10
	players = players_now
	_grid = GRID.duplicate()
	_grid.resize(RANDOM_SLOT)
	while warm_next():
		pass
	_head.base_font = _crisp
	_head.variation_opentype = {2003265652: 700}  # "wght"
	_fx = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/arena/fx/fx.json")).fx
	for id in _ids:  # a fighter the table does not name yet still gets a tile
		if not id in _grid and "" in _grid:
			_grid[_grid.find("")] = id
	_ids.append(RANDOM)
	for id in _grid:
		if id != "" and not _tex.has("slot_" + id) and _art("slot_" + id) != null:
			_tex["slot_" + id] = _art("slot_" + id)
	for p in 4:
		cursor[p] = maxi(_ids.find(picks[p]), 0)
		_at[p] = _slot_of(cursor[p])
		_free[p] = _slot(_at[p]).get_center()
		_coins[p] = _coin_at(p)
		_last[p] = InputReader.read(p)  # a button still held from the last screen is no fresh press
	_stage.show_stage(STAGE)
	add_child(_stage)
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	add_child(Tempest.Embers.new())
	_figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figures)
	for p in 4:
		var clip := Control.new()  # the fighters stand in the open: nothing cuts them
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_figures.add_child(clip)
		_clips.append(clip)
	_top.size = StageView.SCREEN
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_refresh()


## Reads the next of the screen's fonts and pictures not read yet, one a call, so the title and the menu can spread them
## over their frames (view/main.gd _process): in one block as the select opened, the web's music stopped for 0.3 s.
## False once all are read.
static func warm_next() -> bool:
	if _crisp == null:
		_crisp = Tempest.CINZEL.duplicate()
		_crisp.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_crisp.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		return true
	for name: String in ["gate_dust", "chip_drop"]:
		if not _tex.has(name):
			_tex[name] = load("res://art/ui/arena/fx/%s.png" % name)
			return true
	for name: String in ["font_5x7", "coin_rim_8", "coin_rim_11", "coin_face_8", "coin_face_11", "title", "medallion"] + GRID.map(func(id: String) -> String: return "slot_" + id):
		if not _tex.has(name) and (Tempest.has_file(ART % name) or Tempest.has_file("res://art/ui/painted/select_%s.png" % name)):
			_tex[name] = _art(name)
			return true
	return false


func _physics_process(_delta: float) -> void:
	_t += 1
	_stage.at_frame(_t)  # its rain falls
	for p in 4:  # a held chip follows its player; a dropped one goes to its dock in three held steps
		var to := _coin_at(p)
		if to == _free[p] and (p == _mouse_cpu or not _glide[p]):
			_coins[p] = to.round()  # steered by the stick or the mouse: no lag behind the hand (select-sound review #9)
		elif _t % STEP == 0:
			_coins[p] = to if _coins[p].distance_to(to) < 6.0 else (_coins[p] + (to - _coins[p]) * 0.5).round()
		var on: bool = p < _cpu.size() and picked[p]
		if on and not _was_picked[p]:
			_dropped[p] = _t
			if not _cpu[p]:
				play("chip_drop", _coin_at(p), -1, false)
				play("gate_dust", _feet(p) + Vector2(0, 2), -1, true)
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
	if not online:  # online every pad is player 1's
		for k in Bindings.KEYBOARDS:
			if _played[k]:  # keys of the fight before say nothing about who is here now
				InputReader.split(k)  # a keyboard and a pad both steering one seat are two people: the pad takes the next seat
	for p in _cpu.size():
		if p >= _cpu.size():
			break  # an empty seat went as somebody went on (_free_idle)
		if not _cpu[p]:
			feed(p, _device(p))
		elif p < Bindings.KEYBOARDS and not InputReader.has_pad(p):  # a keyboard seat the CPU holds: Attack takes it
			var used: int = InputReader.keys_used[p]
			var input: int = InputReader.read(p)
			InputReader.keys_used[p] = used  # nobody's keyboard until then: player 1 steps with its arrows, and a pad may still sit here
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
				cursor[p] = _any()  # a fighter, not Random: his card shows whom he plays
				_at[p] = _slot_of(cursor[p])
				_free[p] = _slot(_at[p]).get_center()  # a person taking the seat later holds the chip there, not on Random
			elif p < _cpu.size():  # a pad took a CPU's seat: the button that seated it is no fresh press (audit #29)
				_last[p] = InputReader.read(p)
				_at[p] = _slot_of(cursor[p])
				_free[p] = _slot(_at[p]).get_center()
	if _mouse_cpu >= now.size() or (_mouse_cpu >= 0 and not now[_mouse_cpu]):
		_mouse_cpu = -1  # the lifted chip's seat is gone or a person's now: the mouse lets go of it
	if _cpu_added >= 0 and now.size() > _cpu.size() and now[-1]:
		_focus[_cpu_added] = now.size() - 1
	_cpu_added = -1
	_cpu = now.duplicate()  # its own copy: a players() that hands back one array it grows would hide the change
	_show()


## Starts a pixelfx strip at `at` (its anchor goes there): all of it, or its first `cells`; under the fighters
## (on the canvas) or over the fighters.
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
static func _art(name: String) -> Texture2D:
	var twin: Texture2D = load(ART % name) if Tempest.has_file(ART % name) else null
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


## Player p's input now. With one seat (online, solo) every pad is his, as in the fight: a pad may sit in seat 2 (decision 156).
func _device(p: int) -> int:
	return InputReader.read_online() if online else InputReader.read(p)


## One player's input for this frame (an InputFrame int).
func feed(p: int, input: int) -> void:
	var was: int = _last[p]
	_last[p] = input
	if _edit_cpu(p, input, was):
		_show()
		return
	var free: bool = _focus[p] < 0 and not picked[p] and not snaps(p)  # his stick carries his chip
	var push := Vector2i.ZERO if free else _pushed(input)
	if push != Vector2i.ZERO and push != _pushed(was):
		_nudge(p, push)
	if free:
		var to := Vector2(InputFrame.stick_x(input), InputFrame.stick_y(input))
		if maxf(absf(to.x), absf(to.y)) > DEAD:
			hold(p, (_free[p] + (to / 127.0).limit_length(1.0) * SPEED).clamp(WALL.position, WALL.end))
	_repeat(p, push if push != Vector2i.ZERO else _dpad(p))
	if _focus[p] >= 0:
		_show()
		return  # Attack and Special were the CPU's (_edit_cpu)
	if InputFrame.pressed(input, was, InputFrame.ATTACK):
		if picked[p]:
			go_on(p)
		else:
			drop(p)
	elif picked[p] and InputReader.has_pad(p) and InputFrame.pressed(input, was, InputFrame.JUMP):
		edit_name(p, true)
	elif picked[p] and not InputReader.has_pad(p) and InputFrame.pressed(was, input, InputFrame.TAUNT):
		edit_name(p)  # as the key comes up: held, it would type itself
	elif InputFrame.pressed(input, was, InputFrame.SPECIAL):
		Tempest.Sound.play("back")
		if picked[p]:
			picked[p] = false
			Sfx.ui("chip_lift")
		else:
			back.emit()
	_show()


## The way an input's stick is pushed, one step's worth: its larger axis.
static func _pushed(input: int) -> Vector2i:
	var x: int = InputFrame.stick_x(input)
	var y: int = InputFrame.stick_y(input)
	if maxi(absi(x), absi(y)) <= PUSH:
		return Vector2i.ZERO
	return Vector2i(signi(x), 0) if absi(x) >= absi(y) else Vector2i(0, signi(y))


## The d-pad direction player p holds: _input takes its press, this its repeat.
func _dpad(p: int) -> Vector2i:
	for device: int in (InputReader.seats if online else InputReader.seats.slice(p, p + 1)):
		for b: int in StageSelect.PAD_MOVES:
			if device >= 0 and Input.is_joy_button_pressed(device, b as JoyButton):
				return StageSelect.PAD_MOVES[b]
	return Vector2i.ZERO


## A direction held on steps again and again (REPEAT).
func _repeat(p: int, d: Vector2i) -> void:
	_held_for[p] = _held_for[p] + 1 if d == _held[p] and d != Vector2i.ZERO else 0
	_held[p] = d
	if _held_for[p] >= REPEAT.x and (_held_for[p] - REPEAT.x) % REPEAT.y == 0:
		_nudge(p, d)


## One step of player p's stick, d-pad or keys: the CPU he edits (his fighter, his level), else his own chip in the hand
## (a tile), or down (his colour, his name).
func _nudge(p: int, d: Vector2i) -> void:
	var c: int = _focus[p]
	if c >= 0 and c < _cpu.size() and _cpu[c]:
		if d.x != 0:
			move(c, d.x)
			if _ids[cursor[c]] == RANDOM:
				move(c, d.x)
		else:
			levels[c] = clampi(levels[c] - d.y, 1, 9)  # up raises it
			Tempest.Sound.play("move")
	elif not picked[p]:
		step(p, d.x, d.y)
	elif d.x != 0:
		step_colour(p, d.x)
	else:
		PlayerNames.cycle(p, d.y)
		_last[p] = _device(p)  # his own controls from here on: the key still held is no fresh press in them


## Player p's held chip goes to `at`: the tile under it is his fighter, if it is one he can play.
func hold(p: int, at: Vector2) -> void:
	_free[p] = at
	_glide[p] = false
	var s := _slot_at(at)
	if s != _at[p] and s >= 0:
		Tempest.Sound.play("move")
	_at[p] = s
	if _id_at(s) >= 0:
		cursor[p] = _id_at(s)


## A snapping chip steps one tile: along the row and on to Random at its end, or between the two rows.
func step(p: int, dx: int, dy: int) -> void:
	var s: int = _at[p] if _at[p] >= 0 else _slot_of(cursor[p])
	if s == RANDOM_SLOT:
		if dx != 0:
			s = int(_free[p].y > GRID_AT.y + SLOT.y) * COLS + (COLS - 1 if dx < 0 else 0)
	else:
		var col: int = s % COLS + dx
		s = RANDOM_SLOT if col < 0 or col >= COLS else posmod(s / COLS + dy, 2) * COLS + col
	var at := _slot(s).get_center()
	if s == RANDOM_SLOT:  # he stays level with the row he came from, so left takes him back to it
		at.y = _free[p].y
	hold(p, at)
	_glide[p] = true  # a whole tile: the gold frame moves at once, the chip glides after it


## Player p's chip drops where it is: on a fighter (or Random) it picks him; on one not in the game yet, or a block, it will not go down.
func drop(p: int) -> bool:
	if _id_at(_at[p]) >= 0:
		Packs.want(_ids[_id_at(_at[p])])  # one still downloading is fetched next
	if _id_at(_at[p]) < 0 or Packs.missing(_ids[_id_at(_at[p])]):  # or still downloading (view/packs.gd)
		_refused[p] = _t
		if Sfx.UI_SOUNDS:
			Sfx.ui("chip_blocked")  # it will not go down there
		else:
			Tempest.Sound.play("back")
		return false
	cursor[p] = _id_at(_at[p])
	picked[p] = true
	_settle(p)
	_picked_at[p] = _t  # his fighter answers the pick (view/poses.gd)
	Sfx.ui("ready" if all_ready() else "chip_drop")  # the last chip down: ready to fight
	if _ids[cursor[p]] != RANDOM:  # Random keeps its secret
		Moments.play("pick_" + _ids[cursor[p]])
	Tempest.Sound.play("click")
	return true


## True if another seat whose chip is down on seat p's fighter holds colour `c`. A CPU's colour holds nothing
## against a person: he takes it, and the CPU moves to a free one (_show).
func _colour_held(p: int, c: int) -> bool:
	for q in _cpu.size():
		if q != p and picked[q] and (_cpu[p] or not _cpu[q]) and cursor[q] == cursor[p] and alts[q] == c:
			return true
	return false


static func _main() -> Variant:
	if _game == null:
		_game = load("res://view/main.gd")
	return _game


## How many colours the fighter under seat p's chip has.
func _colours(p: int) -> int:
	return _main().alt_count(_ids[cursor[p]])


## Seat p's colour is one nobody else on his fighter holds: his own if it is free, else the first free. Random has
## none until the confirm deals the fighters out.
func _settle(p: int) -> void:
	if _ids[cursor[p]] == RANDOM:
		alts[p] = -1
	elif alts[p] < 0 or alts[p] >= _colours(p) or _colour_held(p, alts[p]):
		for c in _colours(p):
			if not _colour_held(p, c):
				alts[p] = c
				break


## Left or right on a dropped chip: his fighter's next colour that is free.
func step_colour(p: int, d: int) -> void:
	if alts[p] < 0:
		return
	for k in range(1, _colours(p)):
		var c: int = posmod(alts[p] + d * k, _colours(p))
		if not _colour_held(p, c):
			alts[p] = c
			Tempest.Sound.play("move")
			return


## The next fighter for seat p (a CPU's, by the stick or a click): his chip goes with it.
func move(p: int, dx: int) -> void:
	cursor[p] = posmod(cursor[p] + dx, _ids.size())
	_at[p] = _slot_of(cursor[p])
	_free[p] = _slot(_at[p]).get_center()
	Tempest.Sound.play("move")
	_show()


## The buttons a person works the CPU seats with, his own chip in the hand or down: Shield goes to the next CPU seat,
## and past the last one back to his chip; Grab adds a CPU, his to edit at once. On the last CPU seat Grab takes it away
## (can_remove); on any, Attack gives it its next colour, Special lets go; the directions are _nudge's. True when a button was used.
func _edit_cpu(p: int, input: int, was: int) -> bool:
	if _focus[p] >= 0 and (_focus[p] >= _cpu.size() or not _cpu[_focus[p]]):
		_focus[p] = -1  # the seat is gone, or a person's now
	if online:
		return false
	var c: int = _focus[p]
	if InputFrame.pressed(input, was, InputFrame.GRAB):
		if c >= 0 and can_remove(c):
			_focus[p] = -1
			remove_cpu()
		elif _cpu.size() < SEAT_SLOTS:
			add_cpu()
			_cpu_added = p
		return true
	if InputFrame.pressed(input, was, InputFrame.SHIELD):
		_focus[p] = _cpu.find(true, c + 1)
		Tempest.Sound.play("move" if _focus[p] >= 0 else "back")
		return true
	if c >= 0 and InputFrame.pressed(input, was, InputFrame.SPECIAL):
		_focus[p] = -1
		Tempest.Sound.play("back")
		return true
	if c >= 0 and InputFrame.pressed(input, was, InputFrame.ATTACK):
		step_colour(c, 1)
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


## Player p, his chip down, wants to go on: a pad's player does not wait for a keyboard nobody is at; anybody else still
## to pick is asked to.
func go_on(p: int) -> void:
	if InputReader.has_pad(p) and _only_idle():
		_free_idle()
	if all_ready():
		confirm()
	else:
		ask()


## The seats that hold everybody up react: the chip shakes its head, the words stand over the fighter.
func ask() -> void:
	for q in _cpu.size():
		if not picked[q]:
			_asked[q] = _t
			_refused[q] = _t
	if Sfx.UI_SOUNDS:
		Sfx.ui("chip_blocked")
	else:
		Tempest.Sound.play("back")


## True if seat q waits for a person at a keyboard who gave no sign on this screen.
func _idle(q: int) -> bool:
	return q < Bindings.KEYBOARDS and not online and not _cpu[q] and not InputReader.has_pad(q) and not _played[q] \
			and (q > 0 or _t - _moused >= MOUSE_RESTS)


func _only_idle() -> bool:
	return range(_cpu.size()).all(func(q: int) -> bool: return picked[q] or _idle(q))


## Nobody is at the keyboards still to pick: seat 2 is the CPU's, and seat 1, always a person's, the last pad's.
func _free_idle() -> void:
	for q in range(mini(_cpu.size(), Bindings.KEYBOARDS) - 1, -1, -1):
		if picked[q]:
			continue
		var from: int = q
		if q == 0:
			from = range(_cpu.size()).filter(InputReader.has_pad).max()
			InputReader.move(from, 0)
			cursor[0] = cursor[from]
			_at[0] = _at[from]
			_free[0] = _free[from]
			_last[0] = _last[from]
			_focus[0] = -1
			picked[0] = true
			alts[0] = alts[from]
			alts[from] = -1
		seat_freed.emit(from)
		_refresh()
		if can_remove(from):
			seats.emit(from)  # it was there for his pad only
			_refresh()
		elif not _cpu[from]:
			drop(from)  # the CPU is off (F6): this one stands still, and needs a fighter all the same


## Every player's fighter, Random settled now: the same names for the sim and the view.
func confirm() -> void:
	Tempest.Sound.play("click")
	var out := PackedStringArray()
	for p in _cpu.size():
		var id: String = _ids[cursor[p]]
		out.append(id if id != RANDOM else _ids[_any()])
	for p in range(out.size(), alts.size()):
		alts[p] = -1  # an empty seat has none
	for p in out.size():  # Random's fighter is known now: he takes the first colour free on it
		var free: Array = range(_main().alt_count(out[p])).filter(func(c: int) -> bool:
			return not range(out.size()).any(func(q: int) -> bool: return q != p and out[q] == out[p] and alts[q] == c))
		if alts[p] < 0 and not free.is_empty():
			alts[p] = free[0]
	PlayerNames.save_file()
	chosen.emit(out)


## Types player p's name in a box over his card: Enter keeps it, Esc or a click elsewhere drops it. With `by_pad` he picks
## its letters (Menu.Letters).
func edit_name(p: int, by_pad := false) -> void:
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
		_last[p] = _device(p)  # as after cycle(): Enter is still held
		_close_edit())
	add_child(_edit)
	if by_pad:
		var letters := Menu.Letters.new(_edit)
		letters.back.connect(_close_edit)
		Menu.over(self, letters)
		return
	_edit.focus_exited.connect(_close_edit.call_deferred)
	_edit.grab_focus()
	_edit.select_all()


func _close_edit() -> void:
	if _edit_for >= 0:
		_last[_edit_for] = _device(_edit_for)  # the button that closed it is no fresh press here
	if _edit != null:
		_edit.queue_free()
	_edit = null
	_edit_for = -1
	_show()


func _input(event: InputEvent) -> void:
	Menu.saw(event)  # the foot's hints follow the device last used
	var key := event as InputEventKey
	if _edit != null:
		if key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close_edit()
		return  # the name box takes the keys and its own clicks
	if key != null and key.pressed and not key.echo:
		for k in Bindings.KEYBOARDS:
			var code := "key:%d" % key.physical_keycode
			_played[k] = _played[k] or Bindings.device(k, "keys").binds.values().any(func(codes: Array) -> bool: return code in codes)
		if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and all_ready():
			get_viewport().set_input_as_handled()
			confirm()
		elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			get_viewport().set_input_as_handled()  # keyboard 1's Attack is the mouse, which this screen keeps: Enter picks (audit #31)
			_played[0] = true
			InputReader.keys_used[0] = Engine.get_process_frames()  # somebody is at keyboard 1: a pad pressed beside it is a second person (split())
			if _focus[0] >= 0:
				_focus[0] = -1  # the CPU's seat first: back to his own chip
			else:
				drop(0)
			_show()
		elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not _cpu.is_empty():
			get_viewport().set_input_as_handled()
			ask()
		elif key.physical_keycode in ARROWS and not _cpu.is_empty() and not _cpu[0] and (_cpu.size() < 2 or _cpu[1]):
			var d: Vector2i = ARROWS[key.physical_keycode]  # the menu before said "Arrows": they are keyboard 2's, whose seat is the CPU's
			_played[0] = true
			InputReader.keys_used[0] = Engine.get_process_frames()  # as Enter above
			_nudge(0, d)
			_show()
		elif key.physical_keycode == KEY_ESCAPE:
			Tempest.Sound.play("back")
			get_viewport().set_input_as_handled()
			if _focus[0] >= 0:
				_focus[0] = -1
			else:
				back.emit()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed and button.button_index == JOY_BUTTON_START \
			and button.device in InputReader.seats:  # a pad not yet seated is joining, not confirming (audit #30)
		get_viewport().set_input_as_handled()  # else the fight that starts now takes this Start for a pause
		go_on(0 if online else InputReader.seats.find(button.device))
		return
	if button != null and button.pressed and button.button_index in StageSelect.PAD_MOVES:  # the d-pad steps, as on the stage select
		var p: int = InputReader.seats.find(button.device)
		if online and p > 0:
			p = 0
		if p >= 0 and p < _cpu.size() and not _cpu[p]:
			_nudge(p, StageSelect.PAD_MOVES[button.button_index])
			_show()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and WALL.has_point(motion.position):  # the mouse carries player 1's chip, or the CPU chip it lifted
		if _mouse_cpu >= 0 and _mouse_cpu < _cpu.size() and _cpu[_mouse_cpu]:
			_free[_mouse_cpu] = motion.position
			_at[_mouse_cpu] = _slot_at(motion.position)
		elif not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			hold(0, motion.position)
			_moused = _t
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
		var picking: bool = not _cpu.is_empty() and not _cpu[0] and not picked[0]
		for p in _cpu.size():  # a click on a CPU's chip lifts it, but player 1's own pick comes first: the chip sits on the bust
			if _cpu[p] and not picking and _coins[p].distance_to(click.position) < 12.0:
				_mouse_cpu = p
				_free[p] = click.position
				Tempest.Sound.play("click")
				_show()
				return
		if s >= 0 and not _cpu.is_empty() and not _cpu[0]:
			picked[0] = false
			hold(0, click.position)
			drop(0)
		for p in range(_cpu.size(), slots):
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
					move(p, 1)  # a CPU's seat cycles the fighters
		_show()


## A fighter at random, as a place in _ids: one whose files are here (view/packs.gd), unless none is yet.
func _any() -> int:
	var here: Array = range(_ids.size() - 1).filter(func(k: int) -> bool: return not Packs.missing(_ids[k]))
	return here.pick_random() if not here.is_empty() else randi() % (_ids.size() - 1)


func _show() -> void:
	for p in 4:
		var want: String = _ids[cursor[p]] if p < _cpu.size() and _ids[cursor[p]] != RANDOM else ""
		if Packs.missing(want):
			if _cpu[p] and Array(_ids).any(func(id: String) -> bool: return id != RANDOM and not Packs.missing(id))  # a packed array has no any():
				cursor[p] = _any()  # a CPU does not wait: he plays one who is here
				want = _ids[cursor[p]]
			else:
				Packs.want(want)  # the one a player points at is fetched next
				want = ""  # nobody stands in his place: his tile says he is loading
		if _previews[p] != null and (want == "" or _previews[p].warrior != want):
			_previews[p].queue_free()
			_previews[p] = null
		if p < _cpu.size() and _cpu[p]:
			_settle(p)  # a CPU's fighter may have changed under him, or a person's chip came down on it
		if want != "" and _previews[p] == null:
			_worn[p] = -2
			_previews[p] = FramePlayer.new(want)
			_previews[p].set_light({})  # the shader, unlit: it swaps the colours
			_previews[p].scale = Vector2(2, 2) if slots <= 4 else Vector2(1, 1)  # whole pixels; eight stand at the game's own size
			_clips[p].add_child(_previews[p])
		if want != _seen[p]:  # a new fighter in the seat: dust at his feet
			if want != "" and _t > 0:
				play("gate_dust", _feet(p) + Vector2(0, 2), -1, true)
			_seen[p] = want
		_clips[p].position = Vector2.ZERO
		_clips[p].size = StageView.SCREEN
		if _previews[p] != null:
			_previews[p].scale = Vector2(2, 2) if slots <= 4 else Vector2(1, 1)
			_previews[p].position = _feet(p) - Vector2(4, 0)
			var wear: int = alts[p] if picked[p] or _cpu[p] else -1  # in the hand he is as drawn
			if wear != _worn[p]:
				_worn[p] = wear
				_previews[p].set_alt(_main().alt_look(want, wear))
			Poses.answer(_previews[p], _t - _picked_at[p] if picked[p] and _picked_at[p] >= 0 else -1, _t)
			_previews[p].modulate = Color(0.96, 0.93, 0.92) if picked[p] else Color(0.78, 0.75, 0.8)  # in shade until his chip is down
	_canvas.queue_redraw()
	_top.queue_redraw()


## Slot n in the sky: a place in _grid across the two rows, RANDOM_SLOT the medallion at the right.
func _slot(n: int) -> Rect2:
	if n == RANDOM_SLOT:
		return Rect2(GRID_AT + Vector2(COLS * SLOT.x, 0), Vector2(SLOT.x, 2 * SLOT.y))
	return Rect2(GRID_AT + Vector2(n % COLS, n / COLS) * SLOT, SLOT)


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


## Where player p's chip belongs: in his hand while he chooses, along his tile's foot once it is down.
func _coin_at(p: int) -> Vector2:
	var cpu: bool = p < _cpu.size() and _cpu[p]
	if (not cpu and not picked[p]) or p == _mouse_cpu:
		return _free[p]
	var i := 0  # his place among the chips down on this tile
	for q in p:
		if q < _cpu.size() and cursor[q] == cursor[p] and (picked[q] or _cpu[q]) and q != _mouse_cpu:
			i += 1
	var n := 0  # all the chips down on it: they fan out from its middle
	for q in _cpu.size():
		if cursor[q] == cursor[p] and (picked[q] or _cpu[q]) and q != _mouse_cpu:
			n += 1
	var r := _tile(cursor[p])  # docked in a row across the bust's chest: the face and the name stay clear
	var apart: float = minf(19.0, (SLOT.x - 19.0) / maxi(n - 1, 1))  # a coin is 19 px: side by side, and four just fit
	return r.position + Vector2(roundf(SLOT.x / 2.0 + (i - (n - 1) / 2.0) * apart), 31)


## Seat p's share of the deck, between the pillars: where he stands, his circle, his plaque.
func _card(p: int) -> Rect2:
	var w: float = SEAT_W[slots]
	return Rect2(SEAT_X + p * w, SEAT_Y, w, SEAT_H)


## Where seat p's fighter stands on the deck.
func _feet(p: int) -> Vector2:
	return Vector2(_card(p).get_center().x, FEET_Y)


## The air over seat p's place, where his fighter stands.
func _niche(p: int) -> Rect2:
	var r := _card(p)
	return Rect2(r.position.x + 8, 220, r.size.x - 16, 180)


## The plaque under seat p's feet, on the causeway's wall: his fighter's name.
func _plaque(p: int) -> Rect2:
	var size := Vector2(150, 22) if slots <= 4 else Vector2(92, 18)
	return Rect2(Vector2(_card(p).get_center().x - size.x / 2.0, 416), size)


## Seat p's X, on the end of his plaque: a click takes the seat away.
func _remove_rect(p: int) -> Rect2:
	var pl := _plaque(p)
	return Rect2(Vector2(pl.end.x + 3, pl.get_center().y - 7), Vector2(14, 14))


## Seat p's CPU level, on the line under his plaque: a click steps it.
func _level_rect(p: int) -> Rect2:
	return _name_rect(p)


## Seat p's seal (P2 or CPU) on the end of his plaque: a click switches the seat between CPU and person.
func _chip(p: int) -> Rect2:
	var pl := _plaque(p)
	return Rect2(Vector2(pl.position.x - 13, pl.get_center().y - 13), Vector2(26, 26))


## Where a person's name (or a CPU's level) sits, on the line under his plaque: a click there types it.
func _name_rect(p: int) -> Rect2:
	var pl := _plaque(p)
	return Rect2(Vector2(pl.get_center().x - 2, pl.end.y + 1), Vector2(pl.size.x / 2.0 + 2, 14))


## The name players see for a fighter's id.
static func shown(id: String) -> String:
	return NAMES.get(id, id.capitalize())


func _name(k: int) -> String:
	return shown(_ids[k])


## Over the stage (_stage: the causeway's own layers, as in a fight): the roster afloat in the sky, then each seat's
## shadow, colour and field under his fighter.
func _draw_screen() -> void:
	_canvas.draw_texture(_tex.title, BANNER.position)
	for n in RANDOM_SLOT + 1:
		_draw_tile(n)
	for p in slots:
		_draw_niche(p)
	_draw_plays(_canvas, true)
	_canvas.draw_rect(Rect2(0, 521, StageView.SCREEN.x, 19), Color(Tempest.INK, 0.6))  # the hints' strip, the sea showing through
	var hints: Array = hint_rows()
	var x: float = 0.0
	for pass_no in 2:  # measure, then draw: each button's word on a small bronze plate, what it does beside it
		for h in hints:
			var key: String = h[0].to_upper()
			var what: String = h[1].to_upper()
			if pass_no == 1:
				var plate := Rect2(x, 525, key.length() * 6 + 5, 11)
				_canvas.draw_rect(plate, Color("785024"))
				_frame(_canvas, plate, Color("543618"))
				_pixels(_canvas, plate.get_center(), key, PLAQUE_INK, PLAQUE_SHADE)
				_pixels(_canvas, Vector2(x + key.length() * 6 + 11 + what.length() * 3, 530.5), what, Color("ddd0bc"), Color("0c0808"))
			x += key.length() * 6 + 11 + what.length() * 6 + 14
		if pass_no == 0:
			x = roundf((StageView.SCREEN.x - (x - 14)) / 2.0)


## The foot's hints, each [the button, what it does]: keyboard 1's own keys, or once a gamepad is used (Menu.on_pad) a
## pad's buttons, the first input of each action; an action with no input has no hint. Keyboard 1's Attack is the
## mouse, which this screen keeps for the chip: Enter or a click drops it. Online only player 1 picks, and what
## comes next is the room, not the stage select.
## While his chip is down: what his left, right, up and down do now; on a CPU's seat, what they do there. A pad's hints are
## those of the player who used it last (_me).
## shortcut: five hints with long key names can pass the screen's edges; drop the last hint if a layout ever does.
func hint_rows() -> Array:
	var go: String = "go on" if online else "choose a stage"
	if not REAL_BUTTONS:
		if all_ready():
			return [["Attack, Enter or Start", go]]
		var plain: Array = [["Move", "your chip"], ["Attack", "drop it"], ["Special", "lift it, or back"], ["Shield", "change the CPU"], ["Grab", "add a CPU"]]
		return plain.slice(0, 3) if online else plain
	var pad: bool = Menu.on_pad
	var me: int = _me()
	var b: Dictionary = Bindings.device(me, "pad" if pad else "keys").binds
	var joy: int = InputReader.seats[me] if pad else -1  # his pad's own button names (Bindings.face_name)
	var attack: String = _first(b.attack, not pad, joy)
	var sides: String = "Left, right" if pad else Bindings.codes_name(b.left + b.right, " ")
	var heights: String = "Up, down" if pad else Bindings.codes_name(b.up + b.down, " ")
	var add: Array = [_first(b.grab, not pad, joy), "add a CPU"] if _cpu.size() < SEAT_SLOTS else ["", ""]
	if _focus[me] >= 0:
		return [[sides, "fighter"], [heights, "level"], [attack, "colour"], [_first(b.shield, not pad, joy), "next CPU"],
			[add[0], "take him away"] if can_remove(_focus[me]) else add, [_first(b.special, not pad, joy), "done"]].filter(func(row: Array) -> bool: return row[0] != "")
	var rows: Array = [[("Start or " + attack if attack != "" else "Start") if pad else "Enter", go]] if all_ready() or (pad and me < _cpu.size() and picked[me] and _only_idle()) else []
	if me < _cpu.size() and not _cpu[me] and picked[me]:
		rows.append_array([[sides, "colour"], [heights, "name"], [_first(b.special, not pad, joy), "lift it"]])
	elif not all_ready():
		rows.append(["Stick or d-pad" if pad else Bindings.codes_name(b.up + b.left + b.down + b.right, " ") + " or mouse", "your chip"])
		if pad:
			rows.append_array([[attack, "drop it"], [_first(b.special, false, joy), "lift it, or back"]])
		else:
			var back: String = _first(b.special, true)
			rows.append_array([[(attack + " or " if attack != "" else "") + "Enter or click", "drop it"], [(back + " or " if back != "" else "") + "Esc", "lift it, or back"]])
	if not online:  # everyone ready too: with one person and a CPU that is as soon as his chip is down
		if true in _cpu:
			rows.append([_first(b.shield, not pad, joy), "change the CPU"])
		rows.append(add)
	return rows.filter(func(row: Array) -> bool: return row[0] != "")


## The player whose controls the hints name: the one whose pad was used last, or player 1 (at the keyboard, or alone).
func _me() -> int:
	return maxi(InputReader.seats.find(Menu.last_pad), 0) if Menu.on_pad and Menu.last_pad >= 0 and not online else 0


## The name of the first of these codes (`keys_only`: the first key, as the mouse is the chip's here), or "".
static func _first(codes: Array, keys_only := false, joy := -1) -> String:
	for code: String in codes:
		if not keys_only or code.begins_with("key:"):
			return Bindings.code_name(code, joy)
	return ""


## Slot n in the panel: a fighter's bust cut out on the stone, in full colour, in the game or not yet;
## a blind "?" where nobody is yet; Random a struck medallion. No frames: the name under a held chip turns gold.
func _draw_tile(n: int) -> void:
	var r := _slot(n)
	var id: String = RANDOM if n == RANDOM_SLOT else _grid[n]
	var k: int = _id_at(n)
	var held := false  # a person's chip is over it, still in his hand
	for p in _cpu.size():
		held = held or (_at[p] == n and not _cpu[p] and not picked[p])
	var foot := Vector2(r.get_center().x, r.position.y + FACE + 5) if n != RANDOM_SLOT else Vector2(r.get_center().x, r.position.y + 78)
	if n == RANDOM_SLOT:
		var at := Vector2(r.get_center().x - 24, r.position.y + 20)
		_canvas.draw_texture(_tex.medallion, at)
		_carve(_canvas, at + Vector2(24, 22), "?", 24, Color("e3d3a0"), Color("1e0a0c"))
		_pixels(_canvas, foot, "RANDOM", Tempest.GOLD if held else PLAQUE_INK, Color("0c0808"))
		return
	var face := Vector2(r.position.x + (SLOT.x - FACE) / 2.0, r.position.y)
	if id == "":
		_carve(_canvas, face + Vector2(FACE / 2.0, FACE / 2.0 + 2), "?", 24, Color("aa9c96"), Color("0c0808"))
		return
	var art: String = "slot_" + id
	if _tex.has(art):
		_canvas.draw_texture(_tex[art], face)
	var ink: Color = PLAQUE_INK if k >= 0 and not Packs.missing(id) else Color("c4bcb2")  # dim while he is not in the game, or not here yet
	var soon: bool = held and k < 0  # not in the game yet: the word stands in for his name
	_pixels(_canvas, foot, "SOON" if soon else shown(id).to_upper(), Tempest.CREAM if soon else (Tempest.GOLD if held else ink), Color("0c0808"))
	if k >= 0 and Packs.missing(id):
		_pixels(_canvas, foot - Vector2(0, 49), "LOADING %d" % Packs.part(PackedStringArray([id])), Tempest.CREAM, Color("0c0808"))
	elif k >= 0 and id in IN_PROGRESS:
		_pixels(_canvas, foot - Vector2(0, 49), "IN PROGRESS", Tempest.CREAM, Color("0c0808"))
	if held and k >= 0 and not Packs.missing(id):  # gold only where the chip can drop: a rule under his name
		_canvas.draw_rect(Rect2(r.position.x + 6, r.end.y - 1, SLOT.x - 12, 1), Tempest.GOLD)


## Seat p's colour, or pale steel for a CPU.
func _light(p: int) -> Color:
	return Tempest.CPU_LIGHT if _cpu[p] else colours[p]


## Under seat p's fighter (Tempest.field): his shadow, his colour on the wet stone, the field's film: dim while his
## chip is in hand, snapping on when it drops.
func _draw_niche(p: int) -> void:
	if p >= _cpu.size():
		return
	Tempest.field(_canvas, _feet(p), _light(p), _t, _t - _dropped[p] if picked[p] else -1, slots <= 4)
	if _ids[cursor[p]] == RANDOM:
		_carve(_canvas, _niche(p).get_center() + Vector2(0, 30), "?", 64 if slots <= 4 else 44, Color("e3d3a0"), Color("0c0808"))


func _draw_top() -> void:
	for p in _cpu.size():  # the fields' rims and lights, in front of the fighters
		Tempest.field(_top, _feet(p), _light(p), _t, _t - _dropped[p] if picked[p] else -1, slots <= 4, true)
	for p in slots:
		_draw_gate(p)
	for p in range(_cpu.size() - 1, -1, -1):  # the chips, P1 on top
		_coin(p)
	_draw_plays(_top, false)
	if _ready_at >= 0:
		_banner(float(_t - _ready_at) / 60.0)


## Seat p's own things, over his fighter: the plaque at his feet with his fighter's name and his seal on its end,
## READY or PICKING under it beside his own name or level, the X beside it. An empty seat asks to be joined.
func _draw_gate(p: int) -> void:
	var r := _card(p)
	var n := _niche(p)
	var wide: bool = slots <= 4
	if p >= _cpu.size():
		if online:
			return
		if p > _cpu.size() and not wide:
			return  # eight seats: only the next one asks
		var at := _feet(p) - Vector2(0, 62 if wide else 40)  # over his empty place
		var size: int = 20 if wide else 12
		_carve(_top, at + Vector2(0, -14 if wide else -8), "PRESS A BUTTON", size, Color("e0d4c2"), Color("0c0808"))
		_carve(_top, at + Vector2(0, 12 if wide else 8), "TO JOIN", size, Color("e0d4c2"), Color("0c0808"))
		if wide:
			var key: String = _first(Bindings.device(_me(), "pad").binds.grab, false, InputReader.seats[_me()]) if Menu.on_pad else "click"
			_pixels(_top, at + Vector2(0, 34), ("OR %s: ADD A CPU" % key).to_upper(), Color("e8dcc8"), Color("0c0808"))
		return
	var colour: Color = colours[p] if not _cpu[p] else CPU_GREY
	var pl := _plaque(p)
	Tempest.plaque(_top, pl, picked[p])  # bronze once he is ready, bare stone while he chooses
	var title: String = _name(cursor[p]).to_upper()
	var size: int = 15 if wide else 11
	_carve(_top, pl.get_center() + Vector2(4, 0), title, size, PLAQUE_INK if picked[p] else Color("d2c6b2"), PLAQUE_SHADE if picked[p] else Color("0c0808"))
	var chip := _chip(p)  # his seal: the same minted coin as his chip on the wall
	var corner := chip.get_center() - Vector2(12, 12)
	_top.draw_texture(_tex.coin_face_11, corner, colour)
	_top.draw_texture(_tex.coin_rim_11, corner)
	_pixels(_top, chip.get_center(), "cpu" if _cpu[p] else "P%d" % (p + 1), Tempest.CREAM, colour.darkened(0.6))
	for q in _cpu.size():  # a player editing this CPU seat: his colour round the plaque
		if _focus[q] == p:
			_frame(_top, pl.grow(2), colours[q])
			_frame(_top, pl.grow(3), colours[q])
	if can_remove(p):  # the X that takes the last CPU seat away
		var xr := _remove_rect(p)
		_carve(_top, xr.get_center(), "X", 11, Color("e0d4c2"), Color("0c0808"))
	var words := ""  # beside the tag: a CPU's level (a click steps it), or a person's own name
	if _cpu[p]:
		words = "LV %d" % levels[p]
	elif p != _edit_for and PlayerNames.list[p] != "":
		words = PlayerNames.shown(p).to_upper()
	var line: float = pl.end.y + 8
	var word: String = "READY" if picked[p] else "PICKING"  # gold once his chip is down
	var wx: float = roundf(pl.get_center().x - (29 if words != "" else 0))
	_pixels(_top, Vector2(wx, line + 0.5), word, Tempest.GOLD if picked[p] else Color("c8bca8"), Color("0c0808"))
	if words != "":
		_pixels(_top, Vector2(_name_rect(p).get_center().x, line + 0.5), words.left(int(_name_rect(p).size.x / 6.0)), Tempest.CREAM, Color("180e0c"))
	var edited: bool = p in _focus  # a CPU somebody changes now
	if (picked[p] and not _cpu[p] or edited) and alts[p] >= 0:  # his fighter's colour: left and right step it, a CPU's Attack
		var write := ""  # what writes his name
		if not edited and p == _me():
			write = _first(Bindings.device(p, "pad").binds.jump, false, InputReader.seats[p]) if Menu.on_pad else _first(Bindings.device(p, "keys").binds.taunt, true)
		_pixels(_top, Vector2(pl.get_center().x, line + 12.5), ("COLOUR %d / %d" % [alts[p] + 1, _colours(p)] + ("   %s: NAME" % write if write != "" else "")).to_upper(), Color("c8bca8"), Color("0c0808"))
	var change: String = _first(Bindings.device(_me(), "pad").binds.shield, false, InputReader.seats[_me()]) if Menu.on_pad else ""
	if wide and _cpu[p] and not edited and not online and change != "":  # how a pad changes him, said where he stands
		_pixels(_top, Vector2(pl.get_center().x, line + 12.5), ("%s: CHANGE" % change).to_upper(), Color("c8bca8"), Color("0c0808"))
	elif not edited and KEYS2_HINT and wide and p == 1 and _cpu[p] and not online and not InputReader.has_pad(p):  # nothing said how a friend at the same keyboard gets in
		var take: Array = Bindings.device(p, "keys").binds.attack
		if not take.is_empty():
			_pixels(_top, Vector2(pl.get_center().x, line + 12.5), ("KEYBOARD 2: %s TO PLAY" % Bindings.codes_name(take, " OR ")).to_upper(), Color("c8bca8"), Color("0c0808"))
	if _t - _asked[p] < 90 and not picked[p]:  # somebody wants to go on: his pick is missing
		_top.draw_rect(Rect2(n.position.x + 6, n.get_center().y - 30, n.size.x - 12, 44), Color(Tempest.INK, 0.9))
		_pixels(_top, n.get_center() + Vector2(0, -14), "P%d: PICK" % (p + 1), Tempest.GOLD, Color("0c0808"))
		_pixels(_top, n.get_center() + Vector2(0, -2), "A FIGHTER", Tempest.GOLD, Color("0c0808"))
	elif _t - _no_pad[p] < 150:  # a click on a seal with no device for the seat: how to join instead
		_top.draw_rect(Rect2(n.position.x + 6, n.get_center().y - 30, n.size.x - 12, 44), Color(Tempest.INK, 0.9))
		_pixels(_top, n.get_center() + Vector2(0, -14), "PRESS A GAMEPAD", Tempest.CREAM, Color("0c0808"))
		_pixels(_top, n.get_center() + Vector2(0, -2), "BUTTON TO JOIN", Tempest.CREAM, Color("0c0808"))


## Player p's chip: a minted coin, his colour as its enamel, his number struck in. In his hand it is larger, casts a
## shadow and bobs a pixel; dropped it lies flat on the tile, with one thin ring going out.
func _coin(p: int) -> void:
	var down: bool = (picked[p] or _cpu[p]) and p != _mouse_cpu
	var colour: Color = colours[p] if not _cpu[p] else CPU_GREY
	var size: int = 8 if down else 11
	var at: Vector2 = _coins[p].round()
	if not down:
		at += Vector2(-18, -12)  # drawn up and left of its point, so the face it is over stays in view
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


## READY TO FIGHT: a crimson cloth unrolls over the title a fold at a time, then the words are there.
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


## A 1 px outline on r's edge, as draw_rect(r, ink, false, 1.0) but from filled rects, which batch: that one builds and
## uploads a new mesh each redraw, 100 a frame here, and held the web build at 20 fps on this screen (play audit #5).
static func _frame(on: CanvasItem, r: Rect2, ink: Color) -> void:
	for side: Rect2 in [Rect2(-0.5, -0.5, r.size.x + 1, 1), Rect2(-0.5, r.size.y - 0.5, r.size.x + 1, 1),
			Rect2(-0.5, 0.5, 1, r.size.y - 1), Rect2(r.size.x - 0.5, 0.5, 1, r.size.y - 1)]:
		on.draw_rect(Rect2(r.position + side.position, side.size), ink)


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
