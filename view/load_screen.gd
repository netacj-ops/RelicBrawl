class_name LoadScreen
extends CanvasLayer
## The loading screen inside the game, the same picture as the web page's (tools/net/web_shell.html; the owner, 2026-12-23: "the one
## with the chain on the knight. Use that"): the Shinobi's chain round the Knight's sword glows link by link. The glow is the share
## of the fighters' files that has been read. Its places are the page's, in the game's 960 x 540.

const DIR := "res://art/ui/loader/"
const CHAIN_AT := Rect2(230, 170, 550, 160)
const WIDE: Array[int] = [84, 54, 80, 72, 80, 72, 82, 72, 78, 82, 96]  # the numerals' own widths in the sheet's 130 px cells, % last
const SIZE := 0.62
const EMBERS := [[-14, -46, 0, 0, 0.1], [10, -62, 2, -3, 0.5], [-26, -34, -4, 2, 0.8], [-6, -74, 1, 1, 1.1],
	[18, -40, 3, 0, 1.3], [-34, -58, -6, 0, 0.3], [4, -30, 0, 3, 0.95], [-18, -84, -2, -2, 0.65]]  # [how far it flies, from where, seconds ahead]
const DARK := Color("150b0d")

var _art := {}  # its pictures: read when it is needed, not at the game's start
var share := 0.0  # never goes back, never full before the end
var wait := Ticker.new(Vector2(480, 408))
var _who := {}
var _all := 1
var _tip := ""
var _t := 0.0
var _scene := Node2D.new()
var _back := Node2D.new()
var _rain := [CloseView.Rain.new(), CloseView.Rain.new()]
var _front := Node2D.new()
var _text := Node2D.new()


func _init(fighters: PackedStringArray, stage_id: String) -> void:
	layer = 10
	for n: String in ["scene", "men", "chain", "hot", "name", "digits"]:
		_art[n] = load(DIR + n + ".webp")
	for id in fighters:
		_who[id] = true
	_all = _left() + 1
	_tip = VersusScreen.tip_for(_who.keys(), stage_id)
	_rain[0].depth = TitleRain.Depth.FAR
	_rain[1].lands = false
	for part: Node2D in [_scene, _back, _rain[0], _rain[1], _front, _text]:
		add_child(part)
	_scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for part: Node2D in [_back, _front]:
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # drawn at twice the size
	_scene.draw.connect(func() -> void: _scene.draw_texture(_art.scene, Vector2.ZERO))
	_back.draw.connect(_draw_back)
	_front.draw.connect(_draw_front)
	_text.draw.connect(_draw_text)
	wait.centred = true
	wait.say("Loading the fighters")
	add_child(wait)


func _left() -> int:
	var n := 0
	for id: String in _who:
		n += FramePlayer.left(id)
	return n


## Something was read: how much of it all is in now.
func read() -> void:
	share = maxf(share, 1.0 - float(_left() + 1) / _all)
	_front.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	for r: TitleRain in _rain:
		r.at(int(_t * 60.0))
	_back.queue_redraw()


## Nothing here to press: a skipped splash's second press must not reach the fight. F11 is main.gd's.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_pressed() and (key == null or key.physical_keycode != KEY_F11):
		get_viewport().set_input_as_handled()


func _draw_back() -> void:
	_back.draw_texture_rect(_art.men, Rect2(0, 140, 960, 365), false)
	_back.draw_texture_rect(_art.chain, CHAIN_AT, false)
	var lit := Vector2(CHAIN_AT.size.x * share, CHAIN_AT.size.y)
	_back.draw_texture_rect_region(_art.hot, Rect2(CHAIN_AT.position, lit), Rect2(Vector2.ZERO, lit * 2.0))
	var head := Vector2(CHAIN_AT.position.x + lit.x, 263.0 + 28.0 * share - 90.0 * share * share)  # where the glow has got to on the hanging chain
	for k in EMBERS.size():
		var e: Array = EMBERS[k]
		var life: float = fposmod(_t + e[4], 1.5) / 1.5
		var red: bool = k % 3 == 2
		var fades: float = 1.0 - 0.2 * life / 0.7 if life < 0.7 else 0.8 * (1.0 - life) / 0.3
		_back.draw_rect(Rect2((head + Vector2(e[2], e[3]) + Vector2(e[0], e[1]) * life).round(), Vector2(3, 3) if red else Vector2(2, 2)), Color(Color("ff7c33") if red else Color("ffc46a"), fades))
	_back.draw_polygon(PackedVector2Array([Vector2(0, 410), Vector2(960, 410), Vector2(960, 497), Vector2(0, 497)]),
		PackedColorArray([Color(DARK, 0.0), Color(DARK, 0.0), Color(DARK, 0.78), Color(DARK, 0.78)]))
	_back.draw_rect(Rect2(0, 497, 960, 43), Color(DARK, 0.78))


func _draw_front() -> void:
	_front.draw_texture_rect(_art.name, Rect2(180, 65, 600, 115), false)
	var cells: Array[int] = []
	for d in str(int(share * 100.0)):
		cells.append(int(d))
	cells.append(10)
	var wide := 0.0
	for c in cells:
		wide += WIDE[c] * SIZE
	var x: float = 480.0 - wide / 2.0
	for c in cells:
		_front.draw_texture_rect_region(_art.digits, Rect2(x, 300, WIDE[c] * SIZE, 160.0 * SIZE), Rect2(c * 130 + 65 - WIDE[c] / 2.0, 0, WIDE[c], 160))
		x += WIDE[c] * SIZE


func _draw_text() -> void:
	var x: float = roundf(480.0 - MapScreen._width("Tip " + _tip) / 2.0)
	CloseView.say(_text, x, 519.0, "Tip", Tempest.PLAQUE_INK)
	CloseView.say(_text, x + 48.0, 519.0, _tip, CloseView.QUIET)
