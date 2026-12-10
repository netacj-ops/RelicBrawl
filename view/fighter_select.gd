class_name FighterSelect
extends CanvasLayer
## Fighter select, before the stage select as on Ultimate: a tile for each fighter (content/fighters) and a Random
## tile, and a card for each player in his colour. Each person picks with his own controls (view/input_reader.gd:
## keyboard 1, keyboard 2, the gamepads in their seats): left and right move his cursor, Attack picks, Special takes
## the pick back (or, with nothing picked, goes back). When every person has picked, Attack, Enter or Start goes on.
## CPU players show Random; a click on a CPU's card cycles his fighter. The mouse also picks for player 1.
## Names (view/player_names.gd): up and down step through ready-made names; a click on a person's name types one.

signal chosen(picks: PackedStringArray)
signal back

const RANDOM := "random"
const TILE := Vector2(150, 64)
const TILES_Y := 90.0
const CARDS := Rect2(30, 160, 900, 330)
const CARD_W := 220.0  # a card's width at most: two players get two big cards in the middle, not four slots
const PUSH := 64  # the stick moves the cursor once each time it is pushed past this

var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]  # the game's (view/main.gd)
var players: Callable  # () -> Array[bool]: one entry per player in the fight, true = the CPU plays him
var cursor := PackedInt32Array([0, 0, 0, 0])  # each player's tile
var picked: Array[bool] = [false, false, false, false]
var _ids := Sim.fighter_list()
var _cpu: Array[bool] = []
var _last := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
var _previews: Array[FramePlayer] = [null, null, null, null]
var _edit: LineEdit = null  # typing a name; the player it is for is _edit_for
var _edit_for := -1
var _canvas := Control.new()
var _font: Font = Tempest.BODY
var _small: StyleBoxTexture = Tempest.frame_box(true)
var _large: StyleBoxTexture = Tempest.frame_box()
var _t := 0  # frames since the screen opened: the previews' idles and the cursor's slow breath


## `picks`: the fighters picked last time, so the cursors start there.
func _init(picks: PackedStringArray, players_now: Callable) -> void:
	layer = 10
	players = players_now
	_ids.append(RANDOM)
	for p in 4:
		cursor[p] = maxi(_ids.find(picks[p]), 0)
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	add_child(Tempest.Embers.new())
	_refresh()


func _physics_process(_delta: float) -> void:
	_t += 1
	_refresh()
	if _edit != null:
		return  # the keys are typing a name, not moving cursors
	for p in _cpu.size():
		if not _cpu[p]:
			feed(p, InputReader.read(p))


## The players now (a gamepad may join while the screen is open); a new CPU shows Random.
func _refresh() -> void:
	var now: Array[bool] = players.call()
	for p in now.size():
		if p >= _cpu.size() or now[p] != _cpu[p]:
			picked[p] = now[p]
			if now[p]:
				cursor[p] = _ids.size() - 1
	_cpu = now
	_show()


## One player's input for this frame (an InputFrame int).
func feed(p: int, input: int) -> void:
	var was: int = _last[p]
	_last[p] = input
	var x: int = InputFrame.stick_x(input)
	var x_was: int = InputFrame.stick_x(was)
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
	elif InputFrame.pressed(input, was, InputFrame.SPECIAL):
		if picked[p]:
			picked[p] = false
		else:
			back.emit()
	_show()


func move(p: int, dx: int) -> void:
	cursor[p] = posmod(cursor[p] + dx, _ids.size())
	_show()


func all_ready() -> bool:
	for p in _cpu.size():
		if not picked[p]:
			return false
	return true


## Every player's fighter, Random settled now: the same names for the sim and the view.
func confirm() -> void:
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
		elif key.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			back.emit()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed and button.button_index == JOY_BUTTON_START and all_ready():
		confirm()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var k := _tile_at(click.position)
		if k >= 0 and not _cpu.is_empty() and not _cpu[0]:
			cursor[0] = k
			picked[0] = true
		for p in _cpu.size():
			if not _cpu[p] and _name_rect(p).has_point(click.position):
				edit_name(p)
				return
			if _cpu[p] and _card(p).has_point(click.position):
				move(p, 1)
		_show()


func _show() -> void:
	for p in 4:
		var want: String = _ids[cursor[p]] if p < _cpu.size() and _ids[cursor[p]] != RANDOM else ""
		if _previews[p] != null and (want == "" or _previews[p].warrior != want):
			_previews[p].queue_free()
			_previews[p] = null
		if want != "" and _previews[p] == null:
			_previews[p] = FramePlayer.new(want)
			_previews[p].scale = Vector2(2, 2)
			add_child(_previews[p])
		if _previews[p] != null:
			var r := _card(p)
			_previews[p].position = Vector2(r.get_center().x, r.end.y - 58)
			_previews[p].play("idle", _t)
			_previews[p].modulate = Color(0.95, 0.92, 0.96) if picked[p] else Color(0.7, 0.66, 0.74)
	_canvas.queue_redraw()


func _tile(k: int) -> Rect2:
	var left: float = (StageView.SCREEN.x - _ids.size() * (TILE.x + 20) + 20) / 2.0
	return Rect2(Vector2(left + k * (TILE.x + 20), TILES_Y), TILE)


func _tile_at(p: Vector2) -> int:
	for k in _ids.size():
		if _tile(k).has_point(p):
			return k
	return -1


func _card(p: int) -> Rect2:
	var n: int = maxi(_cpu.size(), 1)
	var w: float = minf(CARDS.size.x / n, CARD_W + 24)
	var left: float = CARDS.position.x + (CARDS.size.x - n * w) / 2.0
	return Rect2(Vector2(left + p * w + 12, CARDS.position.y), Vector2(w - 24, CARDS.size.y))


## Where a person's name sits on his card: a click there types it.
func _name_rect(p: int) -> Rect2:
	var r := _card(p)
	return Rect2(r.position + Vector2(8, 54), Vector2(r.size.x - 16, 24))


func _name(k: int) -> String:
	return _ids[k].capitalize()


func _draw_screen() -> void:
	_canvas.draw_texture(Tempest.MENU_BG, Vector2.ZERO)  # the Tempest backdrop, dimmed under the choices
	_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.55))
	_canvas.draw_texture_rect(Tempest.STONE, Rect2(Vector2.ZERO, StageView.SCREEN), true, Color(1, 1, 1, 0.2))
	_centred(Vector2(StageView.SCREEN.x / 2, 44), "CHOOSE YOUR FIGHTER", 28, Tempest.GOLD.lerp(Tempest.CREAM, 0.5), Tempest.HEAD)
	_canvas.draw_texture(Tempest.DIVIDER, Vector2(StageView.SCREEN.x / 2 - Tempest.DIVIDER.get_width() / 2.0, 50))
	var breath: float = 0.75 + 0.25 * cos(_t / 60.0 * TAU / 2.4)  # the cursor's slow breath, as PRESS START
	for k in _ids.size():
		var r := _tile(k)
		var on := false
		for p in _cpu.size():
			on = on or (cursor[p] == k and not _cpu[p])
		if on:  # the cursor's tile glows, breathing
			for g in 3:
				_canvas.draw_rect(r.grow(2 + g * 2), Color(Tempest.GOLD, (0.12 - g * 0.035) * breath))
		_canvas.draw_style_box(_small, r)
		if on:
			_canvas.draw_rect(r.grow(1), Color(Tempest.GOLD, breath), false, 1.0)
		_centred(r.get_center() + Vector2(0, 7), _name(k).to_upper(), 17, Tempest.CREAM if on else Tempest.MUTED, Tempest.HEAD)
		var m := 0
		for p in _cpu.size():  # each person's marker on the tile his cursor is on: a chip in his colour
			if cursor[p] == k and not _cpu[p]:
				var at := r.position + Vector2(6 + m * 34, -17)
				_canvas.draw_rect(Rect2(at, Vector2(30, 14)), colours[p].darkened(0.15))
				_canvas.draw_string(_font, at + Vector2(6, 12), "P%d" % (p + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tempest.CREAM)
				m += 1
	for p in _cpu.size():
		var r := _card(p)
		var colour: Color = colours[p]
		_canvas.draw_style_box(_large, r)  # the filigree card
		_canvas.draw_rect(Rect2(r.position + Vector2(8, 6), Vector2(r.size.x - 16, 3)), colour.darkened(0.15))  # his colour slot
		var well := Rect2(r.position.x + 12, r.position.y + 84, r.size.x - 24, r.size.y - 144)  # the portrait's sunk well
		_canvas.draw_rect(well, Color(0, 0, 0, 0.28))
		_canvas.draw_rect(Rect2(well.position, Vector2(well.size.x, 1)), Color(0, 0, 0, 0.5))
		_canvas.draw_rect(Rect2(well.position + Vector2(0, well.size.y - 1), Vector2(well.size.x, 1)), Color(1, 0.94, 0.8, 0.12))
		_canvas.draw_rect(Rect2(r.position.x + 12, r.end.y - 52, r.size.x - 24, 1), Color(Tempest.BRONZE, 0.7))
		if picked[p]:
			_canvas.draw_rect(r.grow(2), Color(Tempest.GOLD, 0.9), false, 1.0)
		var who: String = "CPU" if _cpu[p] else "P%d" % (p + 1)
		_canvas.draw_string(Tempest.HEAD, r.position + Vector2(12, 28), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, colour.lightened(0.45))
		if not _cpu[p]:
			_canvas.draw_string(_font, r.position + Vector2(12, 46), InputReader.device_name(p), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 13, Tempest.MUTED)
		if not _cpu[p] and p != _edit_for:
			var nr := _name_rect(p)
			_canvas.draw_rect(nr, Color(Tempest.INK, 0.7))  # a field, like the theme's LineEdit: a bronze underline
			_canvas.draw_rect(Rect2(nr.position.x, nr.end.y - 1, nr.size.x, 1), Color(Tempest.BRONZE, 0.8))
			_canvas.draw_string(_font, nr.position + Vector2(6, 17), PlayerNames.shown(p), HORIZONTAL_ALIGNMENT_LEFT, nr.size.x - 12, 15, Tempest.CREAM)
		if _ids[cursor[p]] == RANDOM:
			_centred(r.get_center() + Vector2(0, 10), "?", 72, Tempest.MUTED, Tempest.HEAD)
		_centred(Vector2(r.get_center().x, r.end.y - 20), _name(cursor[p]).to_upper(), 22, Tempest.CREAM, Tempest.HEAD)
		if picked[p] and not _cpu[p]:
			_centred(Vector2(r.end.x - 44, r.position.y + 28), "READY", 13, Tempest.GOLD, Tempest.HEAD)
	var line := "Left / right: fighter     Up / down or a click: name     Attack: pick     Special: back     Click a CPU to change him"
	if all_ready():
		line = "Everyone is ready:  Attack, Enter or Start to choose a stage"
	_centred(Vector2(StageView.SCREEN.x / 2, 522), line, 15, Tempest.MUTED)


func _centred(at: Vector2, text: String, size: int, colour := Tempest.CREAM, font: Font = null) -> void:
	var f: Font = font if font != null else _font
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_string(f, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
