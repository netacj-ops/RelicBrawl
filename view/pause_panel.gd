class_name PausePanel
extends Menu.ListScreen
## The pause (MVP §2.5): Esc or the pad's Start during a local fight. The match rules' look (view/map_screen.gd) over the
## held fight, which stands dark on the left under the lines and lighter on the right; the HUD's cards stay lit (`lit`).
## Resume, Restart, Change fighters, Controls, Menu (a second press confirms: the fight is lost), the music and effects
## volumes and full screen. Esc or Start resume too. A pad's right button confirms; its bottom button goes back: to
## Resume, and there it resumes (the owner's rule, 2026-12-23: Nintendo's buttons on every screen).
## While Controls is chosen, a controls card for each person playing, from view/bindings.gd
## (decision 153): with three or four the pauser's, and left and right show the others'. The fight waits while it is open
## (view/main.gd). Buttons confirm on their release, so the confirming press never reaches the fight.

signal resume
signal restart
signal fighters
signal controls
signal menu
signal moves  # view/moves_screen.gd, on the fighter of whoever paused
signal camera  # the held fight looked over (FightCamera.Look; view/main.gd _pause_camera)
signal volume_changed(bus: String, linear: float)  # for saving with the options (the MU stream's buses)

const KEYBOARD := -2  # paused with Esc: a keyboard, but nobody knows which player's
const BUSES: PackedStringArray = ["Music", "SFX"]
const MENU_SURE := "Leave? Press again"  # fits the column: the panel does not jump wider (menus-music review #6)
const RESTART_SURE := "Restart? Press again"  # Restart loses the fight too (menus-music review #7)
const CARDS := true  # decision 153's controls cards (false: none)
const CAMERA := true  # the Camera button (false: none)
const CARD_ACTIONS: PackedStringArray = ["jump", "attack", "smash", "special", "shield", "grab"]
const SLIDER_X := 160.0
const CARD_AT := Vector2(436, 112)
const CARD_STEP := 262.0
const CARD_BAND := 410.0  # how wide the band is beside the cards
const DARK := 0.64  # the shade under the lines
const LIGHT := 0.38  # and on the right, over the fight
const DIM := 0.76  # everywhere while the cards show

var _menu_button: Button
var _restart_button: Button
var sliders: Array[HSlider] = []  # one a bus in BUSES
var lit: Array[Rect2] = []  # what the shade leaves out: the HUD's cards (view/main.gd _open_pause)
var _controls_button: Button
var _resume_button: Button
var _cards: Array[Label] = []
var _card := 0  # the one shown when there are more than two
var pauser := -1  # the player whose Start or Esc alone resumes (_input); -1 = anyone's, KEYBOARD = Esc only


## `by`: the player who paused, -1 if not known. `people`: the players a person plays (no CPU), each gets a card.
func _init(by := -1, people: Array = []) -> void:
	super("PAUSED", "", "")
	pitch = 37.0
	if by >= 0:
		besides = PackedStringArray(["by %s" % PlayerNames.shown(by)])
	_resume_button = row("Resume", resume.emit)
	_restart_button = row("Restart", _ask.bind("Restart", RESTART_SURE, restart))
	row("Change fighters", fighters.emit)
	if CAMERA:
		row("Camera", camera.emit)
	_controls_button = row("Controls", controls.emit)
	row("Moves", moves.emit)
	_menu_button = row("Menu", _ask.bind("Menu", MENU_SURE, menu))
	for pair: Array in [[_restart_button, "Restart"], [_menu_button, "Menu"]]:  # the ask ends when the focus leaves
		var b: Button = pair[0]
		b.focus_exited.connect(func() -> void:
			b.text = pair[1]
			_canvas.queue_redraw())
	for bus in BUSES:
		sliders.append(add_slider("Music" if bus == "Music" else "Effects", bus, set_volume, SLIDER_X))
	add_full_screen()
	if CARDS:
		_add_cards(people, by)


func cards_shown() -> bool:
	return not _cards.is_empty() and lines[chosen] == _controls_button


func rect_of(k: int) -> Rect2:
	var r: Rect2 = super(k)
	if lines[k] == _controls_button and not _cards.is_empty():
		r.size.x = CARD_BAND
	return r


func _choose(k: int) -> void:
	super(k)
	_show_cards()


func step_line(k: int, d: int) -> bool:
	if lines[k] == _controls_button and _cards.size() > 2:
		_card = posmod(_card + d, _cards.size())
		_show_cards()
		Tempest.Sound.play("move")
		return true
	return super(k, d)


func _draw_screen() -> void:
	_shade()
	draw_scene(title, besides[0] if not besides.is_empty() else "")
	for k in lines.size():
		draw_line(k, rect_of(k), k == chosen)
	if cards_shown() and _cards.size() > 2:
		draw_hints([["D-pad" if Menu.on_pad else "Left, right", "%d of %d" % [_card + 1, _cards.size()]]], CARD_AT.x + 5.0, CARD_AT.y - 4.0)
	var ok: Array = [button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "confirm"]
	var go: Array = [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back" if Menu.on_pad else "resume", resume.emit]
	var wide: float = 22.0 + 24.0
	for h: Array in [ok, go]:
		wide += _width(h[0]) + _width(h[1]) + 12.0
	draw_hints([ok, go], StageView.SCREEN.x - wide, 45.0)


## The shade over the fight, in upright strips so the cards of the HUD stay out of it.
func _shade() -> void:
	var edges := PackedFloat32Array([0.0, StageView.SCREEN.x])
	for x in range(480, 680, 8):
		edges.append(x)
	for r in lit:
		edges.append_array([r.position.x, r.end.x])
	edges.sort()
	for i in edges.size() - 1:
		var mid: float = (edges[i] + edges[i + 1]) / 2.0
		var dark: float = DIM if cards_shown() else lerpf(DARK, LIGHT, clampf((mid - 480.0) / 200.0, 0.0, 1.0))
		var ends: float = StageView.SCREEN.y
		for r in lit:
			if r.position.x < mid and mid < r.end.x:
				ends = minf(ends, r.position.y)
				_canvas.draw_rect(Rect2(edges[i], r.end.y, edges[i + 1] - edges[i], maxf(StageView.SCREEN.y - r.end.y, 0.0)), Color(Tempest.INK, dark))
		_canvas.draw_rect(Rect2(edges[i], 0, edges[i + 1] - edges[i], ends), Color(Tempest.INK, dark))


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var s: HSlider = slider_of(k)
	if s == null:
		draw_word(r, lines[k].text, 23, Tempest.PLAQUE_INK if on else Tempest.CREAM)
		return
	draw_label(r, lines[k].text, on, lines[k].grab_focus.call_deferred)
	draw_level(r, SLIDER_X, s.value)


## The sound and screen settings of the sound test: a Music and an Effects slider, each `wide` px at least, and full
## screen. `changed(place, bus)` hears a slider move. Returns the sliders, one a bus in BUSES.
static func add_sound(box: Container, changed: Callable, wide := 160) -> Array[HSlider]:
	var made: Array[HSlider] = []
	for bus in BUSES:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "Music" if bus == "Music" else "Effects"
		label.custom_minimum_size = Vector2(70, 0)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # level with its track (menus-music review #9)
		row.add_child(label)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(wide, 0)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_entered.connect(label.add_theme_color_override.bind("font_color", Tempest.GOLD))  # the focused slider's row shows
		s.focus_exited.connect(label.remove_theme_color_override.bind("font_color"))
		var i: int = AudioServer.get_bus_index(bus)
		s.value = sqrt(db_to_linear(AudioServer.get_bus_volume_db(i))) if i >= 0 else 1.0  # its place (Music.to_db())
		s.value_changed.connect(changed.bind(bus))
		row.add_child(s)
		box.add_child(row)
		made.append(s)
	Menu.add_button(box, "Full screen (F11)", func() -> void:
		var w := box.get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN)
	return made


## Player `p`'s controls card: his name and device, then a line an action. His pad if he has one, else his keyboard;
## empty for a player with neither.
static func card_lines(p: int) -> PackedStringArray:
	var pad: bool = InputReader.has_pad(p)
	if not pad and p >= Bindings.KEYBOARDS:
		return PackedStringArray()
	var dev: Dictionary = Bindings.device(p, "pad" if pad else "keys")
	var b: Dictionary = dev.binds
	var lines := PackedStringArray(["%s  (%s)" % [PlayerNames.shown(p), "pad" if pad else "keyboard %d" % (p + 1)]])
	lines.append("Move  " + ("left stick" if pad else Bindings.codes_name(b.left + b.right + b.up + b.down, " ")))
	var stick: String = {"smash": "smash", "tilt": "attack", "special": "special"}.get(str(dev.get("right_stick", "smash")), "smash")
	for action in CARD_ACTIONS:
		var codes: Array = b[action] + (b.up if action == "jump" and dev.tap_jump and not pad else [])
		var shown := Bindings.codes_name(codes, " / ", InputReader.seats[p] if pad else -1)
		if pad and action == stick:  # the row the right stick's mode plays (decision 159)
			shown = "right stick" if codes.is_empty() else shown + " / right stick"
		lines.append("%s  %s" % [Bindings.action_name(action), shown])
	return lines


## A card a person, in the body letters: two side by side; of more, one at a time, the pauser's first.
func _add_cards(people: Array, by: int) -> void:
	for p: int in people:
		var said := card_lines(p)
		if said.is_empty():
			continue
		var card := Label.new()
		card.name = "Card%d" % (p + 1)
		card.text = "\n".join(said)
		card.add_theme_font_override("font", Tempest.BODY)
		card.add_theme_font_size_override("font_size", 18)
		card.add_theme_color_override("font_color", Tempest.CREAM)
		card.add_theme_color_override("font_shadow_color", UNDER)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(card)
		if p == by:
			_card = _cards.size()
		_cards.append(card)
	_show_cards()


func _show_cards() -> void:
	for i in _cards.size():
		var one: bool = _cards.size() > 2
		_cards[i].visible = cards_shown() and (not one or i == _card)
		_cards[i].position = CARD_AT + Vector2(0.0 if one else CARD_STEP * i, 14.0 if one else 0.0)
	_canvas.queue_redraw()


## Bus `bus` at the slider's place `linear` (0-1); a bus not there yet (before the music stream's bus layout) is left alone.
func set_volume(linear: float, bus: String) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, Music.to_db(linear))
		AudioServer.set_bus_mute(i, linear <= 0.0)
	if bus == "SFX":
		Tempest.Sound.play("move")  # the effects' level is heard as it moves (menus-music review #10)
	volume_changed.emit(bus, linear)


## Menu and Restart end the fight: the first press asks, the second does it.
func _ask(text: String, sure: String, done: Signal) -> void:
	var b: Button = _menu_button if text == "Menu" else _restart_button
	if b.text == sure:
		done.emit()
	else:
		b.text = sure
		_canvas.queue_redraw()
		Tempest.Sound.play("back")


## Whether Start on pad `device` (-1: Esc on the keyboard) may resume a fight that player `by` paused: only his own
## device. Anyone's when nobody is known to have paused, or when he has no device left (his pad came out). The
## Resume button, by mouse or by a confirm, always works: nobody is locked in.
static func may_resume(by: int, device: int) -> bool:
	if by == KEYBOARD:
		return device < 0
	if by < 0:
		return true
	if InputReader.has_pad(by):
		return device == InputReader.seats[by]
	return device < 0 or by >= Bindings.KEYBOARDS


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	seen(event)
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var start: bool = pad != null and pad.button_index == JOY_BUTTON_START
	if start or (key != null and key.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and may_resume(pauser, pad.device if start else -1):
			Tempest.Sound.play("back")
			resume.emit()
		return
	var d: int = side(event)
	if d != 0 and lines[chosen].has_focus() and step_line(chosen, d):
		get_viewport().set_input_as_handled()
		return
	if Menu.refocus(event, get_viewport(), _first):
		return
	Menu.wasd(event, get_viewport())
	_armed = Menu.pad_confirm(event, get_viewport(), _armed, _resume_button)
	clicked(event)
