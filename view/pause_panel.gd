class_name PausePanel
extends CanvasLayer
## The pause panel (MVP §2.5): Esc or the pad's Start during a local fight. Resume, Controls, Menu; Esc or Start
## resume too. The fight waits while it is open (view/main.gd). Buttons confirm on their release, so the confirming
## press never reaches the fight.

signal resume
signal controls
signal menu

var _armed: BaseButton = null


func _init() -> void:
	var box: VBoxContainer = Menu.panel(self, "PAUSED", 32)
	var first: Button = Menu.add_button(box, "Resume", resume.emit)
	Menu.add_button(box, "Controls", controls.emit)
	Menu.add_button(box, "Menu", menu.emit)
	first.grab_focus.call_deferred()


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
