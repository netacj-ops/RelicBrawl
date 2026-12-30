class_name PausePanel
extends Menu.ListScreen
## The pause (MVP §2.5): Esc or the pad's Start during a local fight. The match rules' look (view/map_screen.gd) over the
## held fight, dark all over but for whoever paused (`hero`): going on with the fight, what looks at it, and the sound at the side.
## Resume, Restart, Change fighters, Controls, Menu (a second press confirms: the fight is lost), the music and effects
## volumes and full screen. Esc or Start resume too. A pad's right button confirms; its bottom button goes back: to
## Resume, and there it resumes (the owner's rule, 2026-12-23: Nintendo's buttons on every screen).
## While Controls is chosen, a controls card for each person playing, from view/bindings.gd
## (decision 153): with three or four the pauser's, and left and right show the others'. The fight waits while it is open
## (view/main.gd). The confirming press never reaches the fight (InputReader.hush()).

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
const SIDE := Rect2(560, 292, 336, 36)  # the first line of the sound's own block, on the rows of the list beside it
const SLIDER_X := 656.0
const BLOCKS := [Vector2(100, 46), Vector2(256, 36)]  # the two on the left: where each begins, and its step
const SPOT := 92.0  # px round whoever paused that stay light
const CARD_AT := Vector2(436, 112)
const CARD_STEP := 262.0
const CARD_BAND := 410.0  # how wide the band is beside the cards
const DARK := 0.84  # the shade over the held fight
const DIM := 0.89  # while the cards show
## The shade: even, darker toward the foot for the hints, and open round whoever paused.
const SHADE := """
shader_type canvas_item;
uniform float dark;
uniform vec3 hero;  // his middle and how far the light reaches; 0: nobody
void fragment() {
	vec2 at = UV * vec2(960.0, 540.0);
	float a = mix(dark, 0.95, smoothstep(440.0, 530.0, at.y));
	if (hero.z > 0.0) {
		a *= 0.42 + 0.58 * smoothstep(0.25, 1.0, distance(at, hero.xy) / hero.z);
	}
	a = max(a, dark * (1.0 - smoothstep(330.0, 480.0, at.x)));  // the words keep their dark
	COLOR = vec4(0.075, 0.03, 0.04, a);
}
"""

var _menu_button: Button
var _restart_button: Button
var sliders: Array[HSlider] = []  # one a bus in BUSES
var hero := Vector2(-999, 0)  # the middle of whoever paused, on the screen (view/main.gd _open_pause)
var _shade := shade()
var _controls_button: Button
var _resume_button: Button
var _cards: Array[Label] = []
var _card := 0  # the one shown when there are more than two
var pauser := -1  # the player whose Start or Esc alone resumes (_input); -1 = anyone's, KEYBOARD = Esc only
var _pushed := {}  # [pad, axis] -> true: a trigger or stick held since before the panel, perhaps what opened it: no resume before it is let go


## `by`: the player who paused, -1 if not known. `people`: the players a person plays (no CPU), each gets a card.
func _init(by := -1, people: Array = []) -> void:
	super("PAUSED", "", false)
	add_child(_shade)
	move_child(_shade, 0)
	for device: int in InputReader.seats.filter(func(d: int) -> bool: return d >= 0):
		for axis in range(JOY_AXIS_RIGHT_X, JOY_AXIS_TRIGGER_RIGHT + 1):
			if absf(Input.get_joy_axis(device, axis as JoyAxis)) >= InputReader.TRIGGER:
				_pushed[[device, axis]] = true
	if by >= 0:
		besides = PackedStringArray(["by %s" % PlayerNames.shown(by)])
	_blade_low = 19.0  # as much air under the blade as between the other lines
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
		sliders.append(add_slider("Music" if bus == "Music" else "Effects", bus, set_volume, SLIDER_X - SIDE.position.x))
	add_full_screen()
	if CARDS:
		_add_cards(people, by)


## The dark over a held fight.
static func shade() -> ColorRect:
	var over := ColorRect.new()
	over.size = StageView.SCREEN
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Transition.shader(SHADE)
	m.set_shader_parameter("dark", DARK)
	over.material = m
	return over


func cards_shown() -> bool:
	return not _cards.is_empty() and lines[chosen] == _controls_button


## The line the sound's block begins with; before it the two others.
func _side() -> int:
	return lines.find(sliders[0].get_parent()) if not sliders.is_empty() else lines.size()


func rect_of(k: int) -> Rect2:
	var side: int = _side()
	if k >= side:
		return Rect2(SIDE.position + Vector2(0, (k - side) * SIDE.size.y), SIDE.size - Vector2(0, 4))
	var second: int = maxi(lines.find(_controls_button) - int(CAMERA), 0)
	var b: int = int(k >= second)
	var step: float = minf(BLOCKS[b].y, 138.0 / second) if b == 0 else minf(BLOCKS[b].y, 150.0 / (side - second))
	var r := Rect2(0, BLOCKS[b].x + step * (k - second * b), LINE_W * 0.8, step - 4.0)
	if lines[k] == _controls_button and not _cards.is_empty():
		r.size.x = CARD_BAND
	return r


## Right goes over to the sound, left from its last line back.
func link() -> void:
	super()
	var side: int = _side()
	if side >= lines.size():
		return
	for k in side:
		lines[k].focus_neighbor_right = lines[k].get_path_to(lines[side])
	lines[-1].focus_neighbor_left = lines[-1].get_path_to(lines[0])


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
	var m := _shade.material as ShaderMaterial
	m.set_shader_parameter("dark", DIM if cards_shown() else DARK)
	m.set_shader_parameter("hero", Vector3(hero.x, hero.y, 0.0 if cards_shown() else SPOT))
	draw_scene(title, besides[0] if not besides.is_empty() else "")
	for k in lines.size():
		draw_line(k, rect_of(k), k == chosen)
	if cards_shown() and _cards.size() > 2:
		draw_hints([["D-pad" if Menu.on_pad else "Left, right", "%d of %d" % [_card + 1, _cards.size()]]], CARD_AT.x + 5.0, CARD_AT.y - 4.0)
	draw_foot([[button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "confirm"], [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back" if Menu.on_pad else "resume", resume.emit]])


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var s: HSlider = slider_of(k)
	if s == null:
		if r.position.x > 0.0:
			draw_label(r, lines[k].text, on, Callable())
		else:
			draw_word(r, lines[k].text, 28 if r.position.y < BLOCKS[1].x else 21, Tempest.PLAQUE_INK if on else QUIET)
		return
	draw_label(r, lines[k].text, on, lines[k].grab_focus.call_deferred)
	draw_level(r, SLIDER_X, s.value, on)


## The sound and screen settings of the sound test: a Music and an Effects slider, each `wide` px at least, and full
## screen. `changed(place, bus)` hears a slider move. Returns the sliders, one a bus in BUSES.
static func add_sound(box: Container, changed: Callable, wide := 160) -> Array[HSlider]:
	var made: Array[HSlider] = []
	for bus in BUSES:
		var row := HBoxContainer.new()
		var label := CloseView.Small.new("Music" if bus == "Music" else "Effects", CloseView.QUIET, Vector2.ZERO)
		label.custom_minimum_size = Vector2(86, 16)
		label.add_theme_font_size_override("font_size", 8)  # its hidden words' height
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # level with its track (menus-music review #9)
		row.add_child(label)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(wide, 0)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for pair: Array in [[s.focus_entered, Tempest.PLAQUE_INK], [s.focus_exited, CloseView.QUIET]]:  # the focused slider's row shows
			pair[0].connect(func() -> void:
				label.ink = pair[1]
				label.queue_redraw())
		var i: int = AudioServer.get_bus_index(bus)
		s.value = sqrt(db_to_linear(AudioServer.get_bus_volume_db(i))) if i >= 0 else 1.0  # its place (Music.to_db())
		s.value_changed.connect(changed.bind(bus))
		row.add_child(s)
		box.add_child(row)
		made.append(s)
	Menu.add_word(box, "Full screen (F11)", func() -> void:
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
	lines.append("Move  " + Bindings.move_name(dev))
	var stick: String = {"smash": "smash", "tilt": "attack", "special": "special"}.get(dev.get("right_stick", ""), "")
	for action in CARD_ACTIONS:
		var codes: Array = b[action] + (b.up if action == "jump" and dev.tap_jump and not pad else [])
		var shown := Bindings.codes_name(codes, " / ", InputReader.seats[p] if pad else -1)
		if pad and action == stick:  # the row the right stick's mode plays (decision 159)
			shown = "right stick" if codes.is_empty() else shown + " / right stick"
		lines.append("%s  %s" % [Bindings.action_name(action), shown])
	return lines


## A person's card: the action calm, what plays it bright.
class Card:
	extends Label

	func _init() -> void:
		add_theme_color_override("font_color", Color.TRANSPARENT)
		add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		add_theme_color_override("font_outline_color", Color.TRANSPARENT)

	func _draw() -> void:
		var y := 8.0
		for row in text.split("\n"):
			var said: PackedStringArray = row.replace(" button", "").replace("right stick", "R stick").replace(" / ", "/").split("  ")
			var end: float = PixelLetters.say(self, 0.0, y, said[0], CALM if y > 8.0 else Tempest.PLAQUE_INK)
			if said.size() > 1:
				PixelLetters.say(self, end + 9.0, y, said[1], Tempest.CREAM if y > 8.0 else CALM)
			y += 20.0 if y > 8.0 else 26.0


## A card a person, in the small letters: two side by side; of more, one at a time, the pauser's first.
func _add_cards(people: Array, by: int) -> void:
	for p: int in people:
		var said := card_lines(p)
		if said.is_empty():
			continue
		var card := Card.new()
		card.name = "Card%d" % (p + 1)
		card.text = "\n".join(said)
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


## Whether player `p` bound this input to Pause. The d-pad, the left stick, the two buttons and the left mouse button that
## work this panel stay its own.
static func _pauses(p: int, event: InputEvent) -> bool:
	var pad := event as InputEventJoypadButton
	var stick := event as InputEventJoypadMotion
	var mouse := event as InputEventMouseButton
	if (pad != null and (pad.button_index in Menu.Held.DIRS or pad.button_index in [JOY_BUTTON_A, JOY_BUTTON_B])) \
			or (stick != null and stick.axis <= JOY_AXIS_LEFT_Y) or (mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT):
		return false
	return p >= 0 and Bindings.code_of(event) in Bindings.device(p, "pad" if pad != null or stick != null else "keys").binds.pause


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	seen(event)
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var stick := event as InputEventJoypadMotion
	if stick != null and not stick.is_pressed():
		_pushed.erase([stick.device, stick.axis])
	var pushed: bool = stick != null and stick.is_pressed() and not _pushed.has([stick.device, stick.axis])
	var mouse := event as InputEventMouseButton
	var clicks: bool = mouse != null and mouse.pressed  # its release is view/main.gd's (InputReader.mouse_down)
	var start: bool = (pad != null and pad.button_index == JOY_BUTTON_START) or ((pad != null or pushed) and _pauses(InputReader.seats.find(event.device), event))
	if start or ((key != null or clicks) and range(Bindings.KEYBOARDS).any(_pauses.bind(event))) or (key != null and key.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and may_resume(pauser, event.device if start else -1):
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
	Menu.pad_confirm(event, get_viewport(), _resume_button)
	clicked(event)
