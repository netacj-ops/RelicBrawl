class_name CreditsScreen
extends MapScreen
## The credits, over the Citadel: first a film's roll in which one man did everything (the owner's joke, 2026-12-23,
## played straight), then res://CREDITS.md as it is written, plain text, all of it scrolling. The crowd and the piano samples
## ask for a credit a player can find (CC BY); the file is the one place they are kept, so nothing is typed twice.
## From the menu. Up and Down, the stick or the wheel scroll; Esc, the pad's Back or its bottom button go back.

signal back

const SHOWN := true  # false: the menu has no Credits button (the wording of CREDITS.md is the owner's)
const PATH := "res://CREDITS.md"
const STEP := 40.0  # px a press scrolls
const ROLL: Array[String] = ["Directed by", "Produced by", "Written by", "Game design", "Lead programmer", "Art director", "Animation", "Music",
	"Sound", "Stage design", "Fight choreography", "Balance", "Quality testing", "Stunts", "Catering", "Bird wrangler", "Special thanks"]
const BY := "Austin Gear"
const TRUTH := "And, truthfully"  # over the credits the licences ask for
const ROLL_PITCH := 46.0
const HEAD := 24.0  # the first line stands clear of the fade
const ROOM := Rect2(56, 76, 848, 412)  # where the words scroll, between the title and the arrow over the foot
const FADE := """
shader_type canvas_item;
varying float y;
void vertex() { y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y; }
void fragment() { COLOR.a *= smoothstep(76.0, 112.0, y) * (1.0 - smoothstep(440.0, 484.0, y)); }
"""  # the words come and go softly at both ends of ROOM

var _scroll := ScrollContainer.new()


func _init() -> void:
	super(true, "", 0.0, [880.0])
	_scroll.position = ROOM.position
	_scroll.size = ROOM.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: _canvas.queue_redraw())
	_scroll.get_v_scroll_bar().changed.connect(_canvas.queue_redraw)
	_canvas.add_child(_scroll)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	_scroll.add_child(page)
	var soft := ShaderMaterial.new()
	soft.shader = Transition.shader(FADE)
	var roll := Control.new()
	roll.material = soft
	roll.custom_minimum_size = Vector2(ROOM.size.x, HEAD + ROLL.size() * ROLL_PITCH + 130.0)
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roll.draw.connect(_draw_roll.bind(roll))
	page.add_child(roll)
	var words := Label.new()
	words.material = soft
	words.text = plain(FileAccess.get_file_as_string(PATH)).trim_prefix("Credits\n\n")  # the title says it
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(ROOM.size.x - 88.0, 0)  # clear of the fire
	words.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_theme_font_override("font", Tempest.crisp())
	words.add_theme_font_size_override("font_size", 18)
	words.add_theme_color_override("font_color", Tempest.CREAM)
	words.add_theme_color_override("font_shadow_color", UNDER)
	page.add_child(words)


## Two columns that meet in the middle: what was done, and who did it.
func _draw_roll(roll: Control) -> void:
	var mid: float = ROOM.size.x / 2.0
	for i in ROLL.size():
		var y: float = HEAD + ROLL_PITCH * (i + 0.5)
		PixelLetters.say(roll, mid - 18.0 - _width(ROLL[i]), y, ROLL[i], QUIET)
		Tempest.carve(roll, Vector2(mid + 18.0 + _wide(BY, 32) / 2.0, y + 1.0), BY.to_upper(), 32, Tempest.PLAQUE_INK, UNDER)
	var under: float = HEAD + ROLL.size() * ROLL_PITCH + 68.0
	Tempest.carve(roll, Vector2(mid, under), TRUTH.to_upper(), 32, Tempest.PLAQUE_INK, UNDER)
	roll.draw_rect(Rect2(mid - 60.0, under + 26.0, 120, 1), Tempest.GOLD)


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
