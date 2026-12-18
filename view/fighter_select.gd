class_name FighterSelect
extends CanvasLayer
## Fighter select, before the stage select, laid out as a roster (the owner: "the choose your fighter should look like
## the smash roster"): a row of square portrait tiles across the top (each fighter in content/fighters, locked "?"
## slots, Random at the end), each player's coin over the tile he is on (it drops when he picks), and a card for each of
## the four seats along the bottom in his colour, his fighter standing out of its frame; empty seats say "Press to
## join". When everyone has picked, READY TO FIGHT sweeps across; a click on it goes on. Each person picks with his own controls (view/input_reader.gd:
## keyboard 1, keyboard 2, the gamepads in their seats): left and right move his cursor, Attack picks, Special takes
## the pick back (or, with nothing picked, goes back). When every person has picked, Attack, Enter or Start goes on.
## CPU players show Random; a click on a CPU's card cycles his fighter. The mouse also picks for player 1.
## Names (view/player_names.gd): up and down step through ready-made names; a click on a person's name types one.
## CPU seats (offline): a click on an empty card, or a picked person's Grab, adds one; the X on the last seat, or Grab
## while editing it, takes it away (the last seat only, so a person's seat never moves; two seats at least).

signal chosen(picks: PackedStringArray)
signal back
signal seat_toggled(p: int)  # keyboard 2's Attack, or a click on a seat's chip: CPU <-> person (attack audit #32)
signal seats(n: int)  # the players wanted now: a CPU seat added or taken away; view/main.gd sets its count

const RANDOM := "random"
const SLOTS := 8  # the roster's row: the fighters, locked slots, Random last
const TILE := 92.0
const GAP := 8.0
const TILES_Y := 66.0
const CARDS := Rect2(24, 262, 912, 246)  # the four seats
const BANNER := Rect2(0, 178, 960, 52)
const PORTRAIT := "res://art/ui/portraits/%s.png"
const PUSH := 64  # the stick moves the cursor once each time it is pushed past this
const MIN_SEATS := 2

var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]  # the game's (view/main.gd)
var players: Callable  # () -> Array[bool]: one entry per player in the fight, true = the CPU plays him
var online := false  # only player 1 picks here (view/main.gd): nobody can join the empty seats, so they stay blank
var cursor := PackedInt32Array([0, 0, 0, 0])  # each player's tile
var picked: Array[bool] = [false, false, false, false]
var _ids := Sim.fighter_list()
var _cpu: Array[bool] = []
var _focus: Array[int] = [-1, -1, -1, -1]  # the CPU seat each player edits by pad or keys (Shield steps it), -1 none
static var levels: Array[int] = [9, 9, 9, 9]  # each seat's CPU level, 1-9 (Bot.think's level); a click on it steps it
var _last := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
var _previews: Array[FramePlayer] = [null, null, null, null]
var _edit: LineEdit = null  # typing a name; the player it is for is _edit_for
var _edit_for := -1
var _canvas := Control.new()
var _font: Font = Tempest.BODY
var _large: StyleBoxTexture = Tempest.frame_box()
var _outline: StyleBoxTexture = Tempest.frame_box()  # the frame alone, over the card's colour
var _t := 0  # frames since the screen opened: the previews' idles and the cursor's slow breath
var _portraits: Array[Texture2D] = []
var _coins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where each coin is drawn now
var _dropped := PackedInt32Array([-99, -99, -99, -99])  # the frame each coin last dropped: its ring
var _was_picked: Array[bool] = [false, false, false, false]
var _no_pad := PackedInt32Array([-999, -999, -999, -999])  # the frame a click asked a seat with no device to join
var _ready_at := -1  # the frame everyone was ready: the banner's sweep
var _figures := Node2D.new()  # the card renders, under the banner
var _top := Control.new()  # the names, the coins and the banner, over the renders


## `picks`: the fighters picked last time, so the cursors start there.
func _init(picks: PackedStringArray, players_now: Callable) -> void:
	layer = 10
	players = players_now
	_ids.append(RANDOM)
	for p in 4:
		cursor[p] = maxi(_ids.find(picks[p]), 0)
		_coins[p] = _coin_at(p)
		_last[p] = InputReader.read(p)  # a button still held from the last screen is no fresh press
	for id in _ids:
		_portraits.append(load(PORTRAIT % id) if ResourceLoader.exists(PORTRAIT % id) else null)
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	add_child(Tempest.Embers.new())
	add_child(_figures)
	_top.size = StageView.SCREEN
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	_outline.texture = Tempest.FRAME_O
	add_child(_top)
	_refresh()


func _physics_process(_delta: float) -> void:
	_t += 1
	for p in 4:  # the coins glide to their tiles; a pick drops them
		_coins[p] = _coins[p].lerp(_coin_at(p), 0.35)
		var on: bool = p < _cpu.size() and picked[p]
		if on and not _was_picked[p]:
			_dropped[p] = _t
		_was_picked[p] = on
	var ready := all_ready()
	if ready and _ready_at < 0:
		_ready_at = _t
	elif not ready:
		_ready_at = -1
	_refresh()
	if _edit != null:
		return  # the keys are typing a name, not moving cursors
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
			elif p < _cpu.size():  # a pad took a CPU's seat: the button that seated it is no fresh press (audit #29)
				_last[p] = InputReader.read(p)
	_cpu = now.duplicate()  # its own copy: a players() that hands back one array it grows would hide the change
	_show()


## One player's input for this frame (an InputFrame int).
func feed(p: int, input: int) -> void:
	var was: int = _last[p]
	_last[p] = input
	var x: int = InputFrame.stick_x(input)
	var x_was: int = InputFrame.stick_x(was)
	if _edit_cpu(p, input, was):
		_show()
		return
	if not picked[p] and absi(x) > PUSH and (absi(x_was) <= PUSH or signi(x) != signi(x_was)):
		move(p, 1 if x > 0 else -1)
	var y: int = InputFrame.stick_y(input)
	var y_was: int = InputFrame.stick_y(was)
	if not picked[p] and absi(y) > PUSH and absi(x) <= PUSH and (absi(y_was) <= PUSH or signi(y) != signi(y_was)):
		PlayerNames.cycle(p, 1 if y > 0 else -1)
	if InputFrame.pressed(input, was, InputFrame.ATTACK):
		if picked[p] and all_ready():
			confirm()
		else:
			picked[p] = true
		Tempest.Sound.play("click")
	elif InputFrame.pressed(input, was, InputFrame.SPECIAL):
		Tempest.Sound.play("back")
		if picked[p]:
			picked[p] = false
		else:
			back.emit()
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


func move(p: int, dx: int) -> void:
	cursor[p] = posmod(cursor[p] + dx, _ids.size())
	Tempest.Sound.play("click")
	_show()


## A CPU in the first empty seat (offline, up to four).
func add_cpu() -> void:
	if online or _cpu.size() >= 4:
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
			picked[0] = true
			Tempest.Sound.play("click")
			_show()
		elif key.physical_keycode == KEY_ESCAPE:
			Tempest.Sound.play("back")
			get_viewport().set_input_as_handled()
			back.emit()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed and button.button_index == JOY_BUTTON_START and all_ready() 			and button.device in InputReader.seats:  # a pad not yet seated is joining, not confirming (audit #30)
		confirm()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if all_ready() and BANNER.has_point(click.position):
			confirm()
			return
		var k := _tile_at(click.position)
		if k >= 0 and not _cpu.is_empty() and not _cpu[0]:
			cursor[0] = k
			picked[0] = true
		for p in range(_cpu.size(), 4):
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
					move(p, 1)  # a CPU's card cycles the fighters
		_show()


func _show() -> void:
	for p in 4:
		var want: String = _ids[cursor[p]] if p < _cpu.size() and _ids[cursor[p]] != RANDOM else ""
		if _previews[p] != null and (want == "" or _previews[p].warrior != want):
			_previews[p].queue_free()
			_previews[p] = null
		if want != "" and _previews[p] == null:
			_previews[p] = FramePlayer.new(want)
			_previews[p].scale = Vector2(3, 3)  # big, his head standing out over the card's top edge
			_figures.add_child(_previews[p])
		if _previews[p] != null:
			var r := _card(p)
			_previews[p].position = Vector2(r.get_center().x - 6, r.end.y - 66)
			_previews[p].play("idle", _t)
			_previews[p].modulate = Color(0.95, 0.92, 0.96) if picked[p] else Color(0.7, 0.66, 0.74)
	_canvas.queue_redraw()
	_top.queue_redraw()


## Fighter k's tile: the fighters from the left, Random in the last slot.
func _tile(k: int) -> Rect2:
	return _slot(SLOTS - 1 if _ids[k] == RANDOM else k)


func _slot(n: int) -> Rect2:
	var left: float = (StageView.SCREEN.x - SLOTS * (TILE + GAP) + GAP) / 2.0
	return Rect2(Vector2(left + n * (TILE + GAP), TILES_Y), Vector2(TILE, TILE))


## Where player p's coin rests: a corner of his tile, so four coins on one tile do not hide each other.
func _coin_at(p: int) -> Vector2:
	var r := _tile(cursor[p])
	return r.position + Vector2(22 + (p % 2) * 48, 54 - (p / 2) * 32)  # over the lower corners, the face clear


func _tile_at(p: Vector2) -> int:
	for k in _ids.size():
		if _tile(k).has_point(p):
			return k
	return -1


## Seat p's card: always four along the bottom, as on the roster screen.
func _card(p: int) -> Rect2:
	var w: float = CARDS.size.x / 4.0
	return Rect2(Vector2(CARDS.position.x + p * w + 6, CARDS.position.y), Vector2(w - 12, CARDS.size.y))


## Seat p's X: a click takes the seat away.
func _remove_rect(p: int) -> Rect2:
	var r := _card(p)
	return Rect2(Vector2(r.end.x - 30, r.position.y + 10), Vector2(20, 20))


## Seat p's CPU level box, under his chip.
func _level_rect(p: int) -> Rect2:
	return Rect2(_chip(p).position + Vector2(0, 24), Vector2(46, 18))


## Seat p's chip (P2 or CPU) on his card.
func _chip(p: int) -> Rect2:
	return Rect2(_card(p).position + Vector2(10, 10), Vector2(46, 20))


## Where a person's name sits on his card: a click there types it.
func _name_rect(p: int) -> Rect2:
	var r := _card(p)
	return Rect2(Vector2(r.position.x + 14, r.end.y - 32), Vector2(r.size.x - 28, 22))


func _name(k: int) -> String:
	return _ids[k].capitalize()


func _draw_screen() -> void:
	_canvas.draw_texture(Tempest.MENU_BG, Vector2.ZERO)  # the Tempest backdrop, dimmed under the choices
	_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.58))
	_canvas.draw_texture_rect(Tempest.STONE, Rect2(Vector2.ZERO, StageView.SCREEN), true, Color(1, 1, 1, 0.2))
	_centred(Vector2(StageView.SCREEN.x / 2, 34), "CHOOSE YOUR FIGHTER", 24, Tempest.GOLD.lerp(Tempest.CREAM, 0.5), Tempest.HEAD)
	_canvas.draw_texture(Tempest.DIVIDER, Vector2(StageView.SCREEN.x / 2 - Tempest.DIVIDER.get_width() / 2.0, 40))
	var breath: float = 0.75 + 0.25 * cos(_t / 60.0 * TAU / 2.4)  # the hovered tile's slow breath, as PRESS START
	for n in SLOTS:
		var k: int = n if n < _ids.size() - 1 else (_ids.size() - 1 if n == SLOTS - 1 else -1)
		var r := _slot(n)
		if k < 0:  # a locked slot: dark stone, a faint "?"
			_canvas.draw_rect(r, Color(Tempest.INK, 0.85))
			_canvas.draw_texture_rect(Tempest.STONE, r, true, Color(1, 1, 1, 0.35))
			_canvas.draw_rect(r, Color(Tempest.BRONZE, 0.3), false, 1.0)
			_centred(r.get_center() + Vector2(0, 12), "?", 34, Color(Tempest.MUTED, 0.25), Tempest.HEAD)
			continue
		var on := false
		for p in _cpu.size():
			on = on or (cursor[p] == k and not _cpu[p] and not picked[p])
		if on:  # the hovered tile lifts and glows
			r.position.y -= 4
			for g in 3:
				_canvas.draw_rect(r.grow(2 + g * 2), Color(Tempest.GOLD, (0.13 - g * 0.035) * breath))
		_canvas.draw_rect(Rect2(r.position + Vector2(0, 6 if on else 3), r.size), Color(0, 0, 0, 0.45))  # its shadow
		if _portraits[k] != null:
			_canvas.draw_texture_rect(_portraits[k], r, false, Color.WHITE if on else Color(0.78, 0.74, 0.8))
		else:  # Random: a gilt "?" on plum
			_canvas.draw_rect(r, Color(0.16, 0.11, 0.15))
			_centred(r.get_center() + Vector2(0, 12), "?", 50, Tempest.GOLD if on else Tempest.MUTED, Tempest.HEAD)
		var plate := Rect2(r.position.x, r.end.y - 20, r.size.x, 20)  # the name plate along the foot
		_canvas.draw_rect(plate, Color(Tempest.INK, 0.82))
		_canvas.draw_rect(Rect2(plate.position, Vector2(plate.size.x, 1)), Color(Tempest.BRONZE, 0.7))
		_centred(plate.get_center() + Vector2(0, 5), _name(k).to_upper(), 13, Tempest.CREAM if on else Tempest.MUTED, Tempest.HEAD)
		_frame_over(r, on, breath)
	for p in 4:
		_draw_card(p)
	var line := "Move: fighter     Up / down or a click: name     Attack: pick     Special: back     Shield or a click: change a CPU"
	if not online:  # one line across the screen: the shorter words, and the CPU seats
		line = "Move: fighter   Up / down: name   Attack: pick   Special: back   Shield: change a CPU   Grab: add or remove one"
	if all_ready():
		line = "Attack, Enter, Start or a click on the banner: choose a stage"
	_centred(Vector2(StageView.SCREEN.x / 2, 530), line, 14, Tempest.MUTED)


## A tile's bronze edge: lit along the top, gold while someone is on it, small gilt studs at the corners.
func _frame_over(r: Rect2, on: bool, breath: float) -> void:
	_canvas.draw_rect(r.grow(1), Color(Tempest.GOLD, breath) if on else Color(Tempest.BRONZE, 0.85), false, 2.0)
	_canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color(1, 0.94, 0.8, 0.35))
	for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		_canvas.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Tempest.GOLD if on else Tempest.BRONZE)


## Seat p's card: his colour behind his fighter, CPU or HMN; the names go on _top, over the render.
func _draw_card(p: int) -> void:
	var r := _card(p)
	if p >= _cpu.size():  # an empty seat
		_canvas.draw_rect(r, Color(Tempest.INK, 0.6))
		_canvas.draw_texture_rect(Tempest.STONE, r, true, Color(1, 1, 1, 0.25))
		_canvas.draw_rect(r, Color(Tempest.BRONZE, 0.35), false, 1.0)
		if online:
			return
		var a: float = 0.45 + 0.25 * sin(_t / 60.0 * TAU / 2.0)
		_centred(r.get_center() + Vector2(0, -2), "PRESS", 18, Color(Tempest.MUTED, a), Tempest.HEAD)
		_centred(r.get_center() + Vector2(0, 20), "TO JOIN", 18, Color(Tempest.MUTED, a), Tempest.HEAD)
		_centred(r.get_center() + Vector2(0, 54), "or click: add a CPU", 14, Color(Tempest.MUTED, a))
		return
	var colour: Color = colours[p] if not _cpu[p] else Color(0.45, 0.42, 0.48)
	var steps := 16
	for k in steps:  # his colour, deep at the top, into ink at the foot
		var y0: float = r.position.y + r.size.y * k / steps
		var c: Color = colour.darkened(0.5).lerp(Tempest.INK, float(k) / steps * 0.85)
		_canvas.draw_rect(Rect2(r.position.x, y0, r.size.x, r.size.y / steps + 1), Color(c, 0.92))
	for k in 5:  # faint diagonal bands, the card's grain
		var x0: float = r.position.x + 10 + k * 44
		var top: float = r.position.y + 40
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0, r.end.y - 8), Vector2(x0 + 16, r.end.y - 8),
			Vector2(minf(x0 + 96, r.end.x - 8), top), Vector2(minf(x0 + 80, r.end.x - 8), top)]), Color(1, 1, 1, 0.03))
	_canvas.draw_style_box(_outline, r)
	if picked[p] and not _cpu[p]:
		_canvas.draw_rect(r.grow(2), Color(Tempest.GOLD, 0.9), false, 1.0)
	if _ids[cursor[p]] == RANDOM:
		_centred(r.get_center() + Vector2(0, -6), "?", 80, Color(Tempest.CREAM, 0.5), Tempest.HEAD)
	var plate := Rect2(r.position.x + 6, r.end.y - 76, r.size.x - 12, 70)  # the name: a dark plate over his feet
	_canvas.draw_rect(plate, Color(Tempest.INK, 0.72))
	_canvas.draw_rect(Rect2(plate.position, Vector2(plate.size.x, 1)), Color(Tempest.BRONZE, 0.8))


func _draw_top() -> void:
	for p in _cpu.size():  # the fighter's name in gilt and the person's tag, over the render's feet
		var r := _card(p)
		var colour: Color = colours[p] if not _cpu[p] else Color(0.45, 0.42, 0.48)
		var chip := _chip(p)  # P1 or CPU: a click switches seats 2-4 between CPU and person
		_top.draw_rect(chip, colour.darkened(0.15))
		_top.draw_rect(chip, Color(1, 1, 1, 0.25), false, 1.0)
		_centred_on(_top, chip.get_center() + Vector2(0, 6), "CPU" if _cpu[p] else "P%d" % (p + 1), 14, Tempest.CREAM, Tempest.HEAD, false)
		_centred_on(_top, Vector2(r.get_center().x, r.end.y - 42), _name(cursor[p]).to_upper(), 26, Tempest.GOLD.lerp(Tempest.CREAM, 0.35), Tempest.HEAD, true)
		for q in _cpu.size():  # a player editing this CPU seat: his colour round the card
			if _focus[q] == p:
				_top.draw_rect(r.grow(2), colours[q], false, 3.0)
		if can_remove(p):  # the X that takes the last CPU seat away
			var xr := _remove_rect(p)
			_top.draw_rect(xr, Color(Tempest.INK, 0.75))
			_top.draw_rect(xr, Color(Tempest.BRONZE, 0.8), false, 1.0)
			_centred_on(_top, xr.get_center() + Vector2(0, 5), "X", 13, Tempest.CREAM, Tempest.HEAD, false)
		if _cpu[p]:  # his level, Ultimate's "LV 9"; a click steps it
			var lr := _level_rect(p)
			_top.draw_rect(lr, Color(Tempest.INK, 0.75))
			_top.draw_rect(lr, Color(Tempest.BRONZE, 0.8), false, 1.0)
			_centred_on(_top, lr.get_center() + Vector2(0, 5), "LV %d" % levels[p], 13, Tempest.CREAM, Tempest.HEAD, false)
		if not _cpu[p] and p != _edit_for:
			var nr := _name_rect(p)
			_top.draw_rect(Rect2(nr.position.x, nr.end.y - 1, nr.size.x, 1), Color(Tempest.BRONZE, 0.6))
			_centred_on(_top, nr.get_center() + Vector2(0, 5), PlayerNames.shown(p), 15, Tempest.CREAM, _font, false)
		if picked[p] and not _cpu[p]:
			_centred_on(_top, Vector2(r.end.x - 34, r.position.y + 26), "READY", 13, Tempest.GOLD, Tempest.HEAD, false)
		if _t - _no_pad[p] < 150:  # a click on a chip with no device for the seat: how to join instead
			_top.draw_rect(Rect2(r.position.x + 6, r.get_center().y - 30, r.size.x - 12, 44), Color(Tempest.INK, 0.85))
			_centred_on(_top, r.get_center() + Vector2(0, -10), "Press a gamepad", 15, Tempest.CREAM, _font, false)
			_centred_on(_top, r.get_center() + Vector2(0, 8), "button to join", 15, Tempest.CREAM, _font, false)
	for p in range(_cpu.size() - 1, -1, -1):  # the coins, P1 on top
		_coin(p)
	if _ready_at >= 0:
		_banner(float(_t - _ready_at) / 60.0)


## Player p's coin: his colour in a bronze rim. It floats over the tile while he chooses and drops when he picks,
## with a ring going out.
func _coin(p: int) -> void:
	var at: Vector2 = _coins[p]
	var down: bool = picked[p]
	var lift: float = 0.0 if down else 7.0 + 2.0 * sin(_t / 60.0 * TAU / 1.6 + p)
	var colour: Color = colours[p] if not _cpu[p] else Color(0.55, 0.52, 0.58)
	_top.draw_circle(at + Vector2(2, 3), 15.0 if down else 11.0, Color(0, 0, 0, 0.45 if down else 0.3))  # its shadow
	var c := at - Vector2(0, lift)
	_top.draw_circle(c, 16.0, Color(0.16, 0.1, 0.06))
	_top.draw_circle(c, 14.5, Tempest.BRONZE)
	_top.draw_circle(c, 12.0, colour.darkened(0.25))
	_top.draw_circle(c - Vector2(0, 1), 10.5, colour)
	_top.draw_arc(c, 13.2, PI * 1.1, PI * 1.6, 8, Color(1, 0.95, 0.8, 0.7), 1.5)  # the rim's light
	var tag: String = "CPU" if _cpu[p] else "P%d" % (p + 1)
	_centred_on(_top, c + Vector2(0, 5), tag, 13 if tag.length() < 3 else 10, Color.WHITE, Tempest.HEAD, true)
	var since: int = _t - _dropped[p]
	if down and since < 24:
		var k: float = since / 24.0
		_top.draw_arc(at, 16.0 + 18.0 * k, 0.0, TAU, 24, Color(colour.lightened(0.4), 0.8 * (1.0 - k)), 2.0)


## READY TO FIGHT: a band sweeps in from the left, a light passes along it now and then, the words in gilt between
## the flourishes.
func _banner(s: float) -> void:
	var w: float = BANNER.size.x * clampf(s / 0.28, 0.0, 1.0)
	var band := Rect2(BANNER.position, Vector2(w, BANNER.size.y))
	_top.draw_rect(Rect2(band.position - Vector2(0, 4), band.size + Vector2(0, 8)), Color(0, 0, 0, 0.35))
	_top.draw_rect(band, Color(0.42, 0.11, 0.08, 0.94))
	_top.draw_rect(Rect2(band.position + Vector2(0, 6), Vector2(w, band.size.y - 12)), Color(0.56, 0.17, 0.1, 0.9))
	for y in [band.position.y, band.end.y - 2]:  # gilt rules top and foot
		_top.draw_rect(Rect2(band.position.x, y, w, 2), Tempest.GOLD)
	var sweep: float = fmod(s, 2.6) / 0.7
	if sweep < 1.0:
		var x: float = lerpf(-80.0, BANNER.size.x + 80.0, sweep)
		for k in 6:
			var half: float = 50.0 - k * 8.0
			var left: float = maxf(x - half, 0.0)
			var a := Rect2(left, band.position.y + 2, minf(x + half, w) - left, band.size.y - 4)
			if a.size.x > 0:
				_top.draw_rect(a, Color(1, 0.9, 0.7, 0.035))
	if s < 0.18:
		return
	var a2: float = clampf((s - 0.18) / 0.2, 0.0, 1.0)
	var mid := BANNER.get_center()
	var dw: float = Tempest.DIVIDER.get_width()
	var dy: float = mid.y - Tempest.DIVIDER.get_height() / 2.0
	var text_w: float = Tempest.HEAD.get_string_size("READY TO FIGHT", HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_top.draw_texture(Tempest.DIVIDER, Vector2(mid.x - text_w / 2 - dw - 12, dy), Color(1, 1, 1, a2))
	_top.draw_texture(Tempest.DIVIDER, Vector2(mid.x + text_w / 2 + 12, dy), Color(1, 1, 1, a2))
	var grow: float = 1.0 + 0.25 * (1.0 - a2)  # the words settle in from a little larger
	_centred_on(_top, mid + Vector2(0, 12 * grow), "READY TO FIGHT", roundi(34 * grow), Color(Tempest.GOLD.lerp(Color.WHITE, 0.3), a2), Tempest.HEAD, true)


func _centred_on(on: CanvasItem, at: Vector2, text: String, size: int, colour: Color, font: Font, shadow: bool) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if shadow:
		on.draw_string(font, at - Vector2(w / 2.0, -2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7 * colour.a))
	on.draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _centred(at: Vector2, text: String, size: int, colour := Tempest.CREAM, font: Font = null) -> void:
	var f: Font = font if font != null else _font
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_string(f, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
