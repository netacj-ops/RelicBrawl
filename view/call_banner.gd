class_name CallBanner
extends CanvasLayer
## A friend calls him into a room (Friends.call_from): his card hangs down into the corner of whatever menu is open, with the key that goes there.

signal go

const SIZE := Vector2(330, 50)
const AT := Vector2(600, 14)

var code := ""
var _t := 0.0
var _hang := Control.new()


func _init(from: Dictionary) -> void:
	layer = 30  # over the menu and whatever is open on it
	code = from.code
	_hang.position = AT
	_hang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hang)
	_hang.add_child(PlayerCard.new(from.card, from.name if from.name != "" else "No name", SIZE))
	var words := Control.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.draw.connect(func() -> void:
		var x: float = PixelLetters.say(words, 22.0, SIZE.y + 9.0, "calls you to a fight", Tempest.CREAM) + 18.0
		x = PixelLetters.sign(words, x, SIZE.y + 9.0, MapScreen.button(JOY_BUTTON_X) if Menu.on_pad else "F") + 8.0
		PixelLetters.say(words, x, SIZE.y + 9.0, "join", Tempest.PLAQUE_INK))
	_hang.add_child(words)
	var b := Button.new()
	b.self_modulate.a = 0.0
	b.set_meta(CloseView.OWN_LIGHT, true)
	b.focus_mode = Control.FOCUS_NONE
	b.size = SIZE + Vector2(0, 26)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(go.emit)
	_hang.add_child(b)


func _process(delta: float) -> void:
	_t += delta * 60.0
	_hang.position.y = AT.y if Transition.reduced else roundf(AT.y - 100.0 * pow(1.0 - minf(_t / 12.0, 1.0), 2.0))
