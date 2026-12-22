class_name CreditsScreen
extends CanvasLayer
## The credits: res://CREDITS.md as it is written, plain text that scrolls, no frames. The crowd and the piano samples
## ask for a credit a player can find (CC BY); the file is the one place they are kept, so nothing is typed twice.
## From the menu. Up and Down, the stick or the wheel scroll; Esc, the pad's Back or its bottom button go back.

signal back

const SHOWN := true  # false: the menu has no Credits button (the wording of CREDITS.md is the owner's)
const PATH := "res://CREDITS.md"
const STEP := 40.0  # px a press scrolls
const KEYS_HINT := "Up, Down or the wheel: read on      Esc: back"
const PAD_HINT := "D-pad or stick: read on      Bottom button: back"

var _scroll := ScrollContainer.new()
var _armed: BaseButton = null


func _init() -> void:
	var box: VBoxContainer = Menu.panel(self, "CREDITS", 30, 0.55, true)
	_scroll.custom_minimum_size = Vector2(760, 340)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	var words := Label.new()
	words.text = plain(FileAccess.get_file_as_string(PATH)).trim_prefix("Credits\n\n")  # the panel's title says it
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(740, 0)
	words.add_theme_font_size_override("font_size", 15)
	words.add_theme_color_override("font_color", Tempest.CREAM)
	_scroll.add_child(words)
	var end := HBoxContainer.new()
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end)
	var leave: Button = Menu.add_button(end, "Back", back.emit)
	add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))
	leave.grab_focus.call_deferred()


## The file's Markdown as plain reading: no heading marks or code ticks, a link as its words alone, and the
## paragraphs' hard line breaks joined so the screen wraps them itself.
static func plain(text: String) -> String:
	var link := RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)")
	var out := PackedStringArray()
	for para in text.replace("\r", "").split("\n\n", false):
		var lines := PackedStringArray()
		for line in para.split("\n", false):
			lines.append(line.trim_prefix("# ").strip_edges())
		var list: bool = Array(lines).any(func(l: String) -> bool: return l.begins_with("- "))
		out.append(link.sub(("\n" if list else " ").join(lines).replace("`", ""), "$1", true))
	return "\n\n".join(out)


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press Back twice
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			back.emit()
		return
	for pair: Array in [[&"ui_up", -STEP], [&"ui_down", STEP]]:
		if event.is_action_pressed(pair[0], true):
			get_viewport().set_input_as_handled()
			_scroll.scroll_vertical += int(pair[1])
			return
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)
