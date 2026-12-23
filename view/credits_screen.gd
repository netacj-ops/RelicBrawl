class_name CreditsScreen
extends MapScreen
## The credits: res://CREDITS.md as it is written, plain text that scrolls, over the Citadel. The crowd and the piano samples
## ask for a credit a player can find (CC BY); the file is the one place they are kept, so nothing is typed twice.
## From the menu. Up and Down, the stick or the wheel scroll; Esc, the pad's Back or its bottom button go back.

signal back

const SHOWN := true  # false: the menu has no Credits button (the wording of CREDITS.md is the owner's)
const PATH := "res://CREDITS.md"
const STEP := 40.0  # px a press scrolls
const ROOM := Rect2(56, 84, 848, 396)  # where the words scroll, between the title and the arrow over the foot

var _scroll := ScrollContainer.new()


func _init() -> void:
	super("citadel", "", Vector2.ZERO)
	_scroll.position = ROOM.position
	_scroll.size = ROOM.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: _canvas.queue_redraw())
	_scroll.get_v_scroll_bar().changed.connect(_canvas.queue_redraw)
	_canvas.add_child(_scroll)
	var words := Label.new()
	words.text = plain(FileAccess.get_file_as_string(PATH)).trim_prefix("Credits\n\n")  # the title says it
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(ROOM.size.x, 0)
	words.add_theme_font_override("font", Tempest.BODY)
	words.add_theme_font_size_override("font_size", 21)
	words.add_theme_color_override("font_color", Tempest.CREAM)
	words.add_theme_color_override("font_shadow_color", UNDER)
	_scroll.add_child(words)


func _draw_screen() -> void:
	draw_scene("CREDITS")
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	if bar.value + bar.page < bar.max_value - 1.0:  # there is more below
		draw_arrow_down()
	draw_foot([["D-pad" if Menu.on_pad else "Up, down", "read on"], [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back]])


func _go_back() -> void:
	Tempest.Sound.play("back")
	back.emit()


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
	seen(event)
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press Back twice
		if event.is_pressed() and not event.is_echo():
			_go_back()
		return
	for pair: Array in [[&"ui_up", -STEP], [&"ui_down", STEP]]:
		if event.is_action_pressed(pair[0], true):
			get_viewport().set_input_as_handled()
			_scroll.scroll_vertical += int(pair[1])
			return
	clicked(event)
