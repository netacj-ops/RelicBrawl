class_name PixelLetters
## The small letters of every menu and the signs of its buttons (the owner, 2026-12-25: "Dig deep on making the UI nice"): solid
## strokes two dots wide with a thin dark edge, 10 dots high, a dot 1.5 view px: whole pixels at 720p and 1080p.
## A sign is a key's cap or a pad's round button in dark iron with a gold edge. Drawn by tools/art/ui/menu_kit.py.

const TEX: Texture2D = preload("res://art/ui/menu/letters.png")
const DOT := 1.5
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.':,/%+()\"=&<>←→↑↓✚×○□△"
const WIDE := "66666666266586666666668666636666666662422236763356655888888888"  # each letter's dots
const SPACE := 4
const GAP := 1
const CELL := 12
const HIGH := 14  # a sign's dots
const EDGE := Color("140c0c")
const IRON := Color("2e2526")
const IRON_LOW := Color("1f1819")
const GOLD := Color("c89548")
const GOLD_LIT := Color("f0cf86")
const GOLD_LOW := Color("7d5426")
const KEY := Color("fce5ac")
const ROUND := [5, 9, 11, 12, 13, 14, 14, 14, 14, 13, 12, 11, 9, 5]  # a round button's rows
const SHOWN := {"Left, right": ["←", "→"], "Up, down": ["↑", "↓"], "D-pad": ["✚"], "Cross": ["×"], "Circle": ["○"], "Square": ["□"], "Triangle": ["△"],
	"L bumper R bumper": ["LB", "RB"], "L bumper": ["LB"], "R bumper": ["RB"], "L trigger": ["LT"], "R trigger": ["RT"], "L1 R1": ["L1", "R1"], "Q E": ["Q", "E"]}  # a hint's button: its signs; any other is one sign
const PLACES := {"Top button": 0, "Left button": 1, "Right button": 2, "Bottom button": 3}  # a pad nobody knows: which of the four


static func _dots(text: String) -> int:
	var n := 0
	for ch in text:
		var k: int = LETTERS.find(ch)
		n += (int(WIDE[k]) + GAP) if k >= 0 else SPACE + GAP
	return maxi(n - GAP, 0)


static func wide(text: String) -> float:
	return _dots(text.to_upper()) * DOT


## `text` from x on, its middle on y; returns where it ends.
static func say(on: CanvasItem, x: float, y: float, text: String, ink: Color, under := EDGE) -> float:
	var words := text.to_upper()
	var from := Vector2(snappedf(x, DOT), snappedf(y - 5.0 * DOT, DOT))
	for row in [1, 0]:  # the edges first: none lies on the next letter
		var at := from
		for ch in words:
			var k: int = LETTERS.find(ch)
			if k >= 0:
				var w: int = int(WIDE[k])
				on.draw_texture_rect_region(TEX, Rect2(at - Vector2(DOT, DOT), Vector2(w + 2, CELL) * DOT), Rect2(k * CELL, row * CELL, w + 2, CELL), Color(under, under.a * ink.a) if row == 1 else ink)
				at.x += (w + GAP) * DOT
			else:
				at.x += (SPACE + GAP) * DOT
	return x + wide(text)


## `text` in rows no wider than `room`.
static func wrap(text: String, room: float) -> PackedStringArray:
	var rows := PackedStringArray()
	for part in text.replace(" · ", ", ").replace(";", ",").split("\n"):
		var row := ""
		for word in part.split(" ", false):
			if row != "" and wide(row + " " + word) > room:
				rows.append(row)
				row = ""
			row += word if row == "" else " " + word
		rows.append(row)
	return rows


static func _signs(button: String) -> Array:
	return SHOWN.get(button, [button])


## One letter or shape on a pad is a round button.
static func _round(sign: String) -> bool:
	return sign in PLACES or sign in "×○□△✚" or (Menu.on_pad and sign.length() == 1)


static func _sign_dots(sign: String) -> int:
	return HIGH if _round(sign) else maxi(_dots(sign.to_upper()) + 8, HIGH)


## How wide the signs of `button` are, as a hint names it.
static func sign_wide(button: String) -> float:
	var n := -2
	for s: String in _signs(button):
		n += _sign_dots(s) + 2
	return n * DOT


## The signs of `button` from x on, their middle on y; returns where they end.
static func sign(on: CanvasItem, x: float, y: float, button: String) -> float:
	var at := Vector2(snappedf(x, DOT), snappedf(y - HIGH / 2.0 * DOT, DOT))
	for s: String in _signs(button):
		var w: int = _sign_dots(s)
		if _round(s):
			_disc(on, at)
		else:
			_cap(on, at, w)
		if s in PLACES:
			for i in 4:
				var o: Vector2 = [Vector2(6, 3), Vector2(3, 6), Vector2(9, 6), Vector2(6, 9)][i]
				_rect(on, at, Rect2(o, Vector2(2, 2)), KEY if i == PLACES[s] else GOLD_LOW)
		else:
			say(on, at.x + (w - _dots(s.to_upper())) * DOT / 2.0, y - (0.0 if _round(s) else DOT), s, KEY, Color.TRANSPARENT)
		at.x += (w + 2) * DOT
	return at.x - 2.0 * DOT


static func _rect(on: CanvasItem, at: Vector2, r: Rect2, ink: Color) -> void:
	on.draw_rect(Rect2(at + r.position * DOT, r.size * DOT), ink)


## A key: the cap, and under it the lower edge of its front.
static func _cap(on: CanvasItem, at: Vector2, w: int) -> void:
	at.y -= DOT
	_rect(on, at, Rect2(0, -1, w, HIGH + 3), EDGE)
	_rect(on, at, Rect2(-1, 0, w + 2, HIGH + 1), EDGE)
	_rect(on, at, Rect2(1, 0, w - 2, HIGH + 1), GOLD_LOW)
	_rect(on, at, Rect2(0, 1, w, HIGH - 1), GOLD_LOW)
	_rect(on, at, Rect2(0, 1, w, HIGH - 3), GOLD)
	_rect(on, at, Rect2(1, 0, w - 2, 1), GOLD_LIT)
	_rect(on, at, Rect2(1, 1, w - 2, HIGH - 2), IRON)
	_rect(on, at, Rect2(1, HIGH - 4, w - 2, 3), IRON_LOW)


static func _disc(on: CanvasItem, at: Vector2) -> void:
	for y in HIGH:
		var w: int = ROUND[y]
		_rect(on, at, Rect2((HIGH - w) / 2.0 - 1.0, y - 0.5, w + 2, 2), EDGE)
	for y in HIGH:
		var w: int = ROUND[y]
		var x: float = floorf((HIGH - w) / 2.0)
		_rect(on, at, Rect2(x, y, HIGH - 2.0 * x, 1), GOLD_LIT if y < 3 else GOLD if y < 10 else GOLD_LOW)
		if y > 0 and y < HIGH - 1:
			var in_x: float = floorf((HIGH - mini(ROUND[y - 1], ROUND[y + 1])) / 2.0) if y < 3 or y > 10 else x
			in_x = maxf(in_x, x + 1.0)
			_rect(on, at, Rect2(in_x, y, HIGH - 2.0 * in_x, 1), IRON if y < 9 else IRON_LOW)
