class_name PausePanel
extends CanvasLayer
## The pause panel (MVP §2.5): Esc or the pad's Start during a local fight. Who paused; Resume, Restart, Change
## fighters, Controls, Menu (a second press confirms: the fight is lost); the music and effects volumes and full screen (add_sound()). Esc or Start
## resume too; a pad's bottom button goes back to Resume, and there resumes (Menu.pad_confirm). A controls card for each person playing,
## from view/bindings.gd, beside the column (decision 153). The fight waits while it is open (view/main.gd). Buttons confirm on their release, so the confirming
## press never reaches the fight.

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
const KEYS_HINT := "Arrows: choose      Enter: confirm      Esc: resume"
const PAD_HINT := "Stick: choose   Right button: confirm   Bottom button: back"  # with the cards beside it the column has 436 px

var _armed: BaseButton = null
var box: VBoxContainer  # the column: training puts its rows in it (view/training.gd)
var _menu_button: Button
var _resume_button: Button
var _restart_button: Button
var sliders: Array[HSlider] = []  # one a bus in BUSES
var pauser := -1  # the player whose Start or Esc alone resumes (_input); -1 = anyone's, KEYBOARD = Esc only


## `by`: the player who paused, -1 if not known. `people`: the players a person plays (no CPU), each gets a card.
func _init(by := -1, people: Array = []) -> void:
	add_child(Transition.Calm.new())  # the frozen fight, drained a little, under the shade
	box = Menu.panel(self, "PAUSED", 32)
	if by >= 0:
		var who := Label.new()
		who.text = "Paused by %s" % PlayerNames.shown(by)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		who.add_theme_color_override("font_color", Tempest.MUTED)
		box.add_child(who)
	var first: Button = Menu.add_button(box, "Resume", resume.emit)
	_resume_button = first
	_restart_button = Menu.add_button(box, "Restart", _ask.bind("Restart", RESTART_SURE, restart))
	var others := HBoxContainer.new()  # Camera beside it: no line more, and the next row has no room for a fourth
	box.add_child(others)
	Menu.add_button(others, "Change fighters", fighters.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if CAMERA:
		Menu.add_button(others, "Camera", camera.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var help := HBoxContainer.new()  # several to a row: the column stays on the screen
	box.add_child(help)
	Menu.add_button(help, "Controls", controls.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Menu.add_button(help, "Moves", moves.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_button = Menu.add_button(box, "Menu", _ask.bind("Menu", MENU_SURE, menu))
	for pair: Array in [[_restart_button, "Restart"], [_menu_button, "Menu"]]:  # the ask ends when the focus leaves
		var b: Button = pair[0]
		b.focus_exited.connect(func() -> void: b.text = pair[1])
	sliders = add_sound(box, set_volume)
	var full: Node = box.get_child(-1)  # full screen into the row of two: with training's rows the column ran off the screen
	box.remove_child(full)
	help.add_child(full)
	box.add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))  # on the panel: the HUD's cards are along the foot, its keys along the top
	(box.get_parent().get_parent() as Control).offset_bottom = 0.0  # so no line to keep clear of
	if CARDS:
		_add_cards(people)
	first.grab_focus.call_deferred()


## The sound and screen settings, the same on the pause panel and the controls screen (which the menu and, online, F8
## open): a Music and an Effects slider, each `wide` px at least, and full screen. `changed(place, bus)` hears a slider
## move. Returns the sliders, one a bus in BUSES.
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


## The cards down the screen's sides: players 1 and 3 on the left, 2 and 4 on the right, clear of the centre column.
func _add_cards(people: Array) -> void:
	for side in 2:
		var column := VBoxContainer.new()
		column.set_anchors_preset(Control.PRESET_LEFT_WIDE if side == 0 else Control.PRESET_RIGHT_WIDE)
		column.offset_left = 16.0 if side == 0 else -262.0
		column.offset_right = 262.0 if side == 0 else -16.0
		column.offset_top = 70.0
		column.add_theme_constant_override("separation", 12)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(column)
		for p: int in people:
			var lines := card_lines(p)
			if p % 2 != side or lines.is_empty():
				continue
			var card := Label.new()
			card.name = "Card%d" % (p + 1)
			card.text = "\n".join(lines)
			card.add_theme_font_size_override("font_size", 13)
			card.add_theme_color_override("font_color", Tempest.CREAM)
			var frame := PanelContainer.new()  # the theme's panel, as the centre column's
			frame.add_child(card)
			column.add_child(frame)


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
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var start: bool = pad != null and pad.button_index == JOY_BUTTON_START
	if start or (key != null and key.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and may_resume(pauser, pad.device if start else -1):
			Tempest.Sound.play("back")
			resume.emit()
		return
	Menu.wasd(event, get_viewport())
	_armed = Menu.pad_confirm(event, get_viewport(), _armed, _resume_button)
