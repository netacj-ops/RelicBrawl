class_name PausePanel
extends CanvasLayer
## The pause panel (MVP §2.5): Esc or the pad's Start during a local fight. Who paused; Resume, Restart, Change
## fighters, Controls, Menu (a second press confirms: the fight is lost); the music and effects volumes. Esc or Start
## resume too. The fight waits while it is open (view/main.gd). Buttons confirm on their release, so the confirming
## press never reaches the fight.

signal resume
signal restart
signal fighters
signal controls
signal menu
signal volume_changed(bus: String, linear: float)  # for saving with the options (the MU stream's buses)

const BUSES: PackedStringArray = ["Music", "SFX"]
const MENU_SURE := "Menu: press again to leave the fight"

var _armed: BaseButton = null
var _menu_button: Button
var sliders: Array[HSlider] = []  # one a bus in BUSES


## `by`: the player who paused, -1 if not known.
func _init(by := -1) -> void:
	var box: VBoxContainer = Menu.panel(self, "PAUSED", 32)
	if by >= 0:
		var who := Label.new()
		who.text = "Paused by %s" % PlayerNames.shown(by)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		who.add_theme_color_override("font_color", Tempest.MUTED)
		box.add_child(who)
	var first: Button = Menu.add_button(box, "Resume", resume.emit)
	Menu.add_button(box, "Restart", restart.emit)
	Menu.add_button(box, "Change fighters", fighters.emit)
	Menu.add_button(box, "Controls", controls.emit)
	_menu_button = Menu.add_button(box, "Menu", _ask_menu)
	for bus in BUSES:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "Music" if bus == "Music" else "Effects"
		label.custom_minimum_size = Vector2(70, 0)
		row.add_child(label)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(160, 0)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var i: int = AudioServer.get_bus_index(bus)
		s.value = db_to_linear(AudioServer.get_bus_volume_db(i)) if i >= 0 else 1.0
		s.value_changed.connect(set_volume.bind(bus))
		row.add_child(s)
		box.add_child(row)
		sliders.append(s)
	first.grab_focus.call_deferred()


## Bus `bus` at `linear` (0-1); a bus not there yet (before the music stream's bus layout) is left alone.
func set_volume(linear: float, bus: String) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.001)))
		AudioServer.set_bus_mute(i, linear <= 0.0)
	volume_changed.emit(bus, linear)


## Menu ends the fight: the first press asks, the second leaves.
func _ask_menu() -> void:
	if _menu_button.text == MENU_SURE:
		menu.emit()
	else:
		_menu_button.text = MENU_SURE
		Tempest.Sound.play("back")


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index == JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			resume.emit()
		return
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)
