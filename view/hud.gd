class_name Hud
extends CanvasLayer
## The HUD (MVP §2.5, §11 Track D): a meter per fighter along the bottom, the winner banner, the key hint, the
## off-screen arrows, short messages, load errors and the F1 overlay's text. Its own CanvasLayer, so the screen
## shake never moves it. Draws in view px (960 x 540); main.gd sets the fields every frame.

const VIEW := Vector2(960, 540)
const WORLD_SCALE := 2.0  # view px per world px (main.gd VIEW_SCALE)
## The hint's second line; the first is keyboard 1's controls (Bindings.hint), the third the gamepads (pad_hint).
const DEBUG_KEYS := "F1 boxes   F2 freeze   . step   F4 tuning   F5 reload   F6 CPU   F7 players   F9 pad stick jump   F11 full screen   Esc pause   Enter restart"
const ONLINE_KEYS := "F1 boxes   F9 pad stick jump   F11 full screen   Esc leave"  # online F2, the period and F4 to F7 do nothing
const WEB_CLICK := "   (click the game first)"  # a browser sends the mouse and the pads only to a page that was clicked
const RED := Color(0.95, 0.12, 0.08)
const MAROON := Color(0.42, 0.0, 0.06)
const METER := Vector2(176, 58)
const SHAKE_FRAMES := 12
const TAG_SIZE := 11  # the name tag's font size: very small, as asked
const TAG_LIFT := 10.0  # view px from the top of his body box to the tag's point: just over the drawn head and crest

var sim: Sim
var colours: Array[Color] = []
var labels := PackedStringArray()  # "P1", "CPU FIGHT", ...
var tags := PackedStringArray()  # the name over each fighter's head (view/player_names.gd), "CPU" for a bot
var hint := false
var pad_hint := ""  # the hint's third line: who holds which gamepad, or how to join
var online := false  # the second line is ONLINE_KEYS then
var errors := PackedStringArray()
var overlay := PackedStringArray()  # the F1 text, top left
var banner := ""  # online: the lobby's, a stalled match's or the ending's lines, mid-screen
var after_win := ""  # the keys under the winner's name
var corner := ""  # online: ping and rollback, top right
var _canvas := Node2D.new()
var _font: Font = ThemeDB.fallback_font
var _message := ""
var _message_left := 0
var _seen := PackedInt32Array()  # each fighter's % last frame, to shake the meter on a hit
var _shake := PackedInt32Array()


func _init() -> void:
	layer = 5
	add_child(_canvas)
	_canvas.draw.connect(_paint)


## A line in the middle of the screen for a while, e.g. "Stick jump off" (2 s).
func show_message(text: String, frames := 120) -> void:
	_message = text
	_message_left = frames


## Once per physics frame, after the sim stepped (or not, when paused).
func tick() -> void:
	_message_left = maxi(_message_left - 1, 0)
	var n: int = sim.fighters.size()
	if _seen.size() != n:
		_seen.resize(n)
		_shake.resize(n)
		_shake.fill(0)
		for i in n:
			_seen[i] = sim.fighters[i].percent
	for i in n:
		var p: int = sim.fighters[i].percent
		_shake[i] = SHAKE_FRAMES if p > _seen[i] else maxi(_shake[i] - 1, 0)
		_seen[i] = p
	_canvas.queue_redraw()


## Forget the last match's numbers (a restart).
func reset() -> void:
	_seen.clear()


## The meter's colour: white, through red, to maroon at 300 % (Ultimate's).
static func percent_colour(percent: int) -> Color:
	var u: float = clampf(percent / 300000.0, 0.0, 1.0)
	return Color.WHITE.lerp(RED, u * 2.0) if u < 0.5 else RED.lerp(MAROON, u * 2.0 - 1.0)


## "78.9%": tenths cut, never above 999.0.
static func percent_text(percent: int) -> String:
	var p: int = mini(percent, 999000)
	return "%d.%d%%" % [p / 1000, (p / 100) % 10]


func _paint() -> void:
	if sim == null:
		return
	for i in sim.fighters.size():
		_meter(i)
	for i in sim.fighters.size():
		_tag(i)
	for i in sim.fighters.size():
		_arrow(i)  # over every meter: with 3 or 4 fighters, one falling beside a ledge has his arrow where they stand
	var top := 6.0
	if hint:
		_band(Rect2(0, 0, VIEW.x, 49))
		var lines := PackedStringArray([_keys_hint(), ONLINE_KEYS if online else DEBUG_KEYS])
		for n in lines.size():
			_text(Vector2(10, 14 + n * 15), lines[n], _fit(lines[n]), Color(1, 1, 1, 0.9))
		_text(Vector2(10, 14 + lines.size() * 15), pad_hint, _fit(pad_hint), Color(1, 0.9, 0.5, 0.9))
		top = 55.0
	if not overlay.is_empty():  # no band: respawn platforms come down behind this text
		var colour := Color.WHITE
		for n in overlay.size():
			var who: int = int(overlay[n][1]) - 1 if overlay[n].begins_with("P") else -1
			if who >= 0 and who < colours.size():
				colour = colours[who].lightened(0.55)  # a fighter's lines in his colour
			_text(Vector2(8, top + 8 + n * 13), overlay[n], 11, colour)
		top += overlay.size() * 13 + 8
	if not errors.is_empty():
		var lines := PackedStringArray(["Could not load the data files (F5 tries again):"])
		lines.append_array(errors)
		_band(Rect2(0, top, VIEW.x, lines.size() * 15 + 6), 0.7)
		for n in lines.size():
			_text(Vector2(10, top + 14 + n * 15), lines[n], 12, Color(1, 0.55, 0.45))
	if corner != "":
		_text(Vector2(VIEW.x - 8 - _font.get_string_size(corner, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, top + 8), corner, 11, Color(0.7, 1, 0.7))
	if banner != "":
		var rows: PackedStringArray = banner.split("\n")
		_band(Rect2(0, 150, VIEW.x, rows.size() * 30 + 20), 0.7)
		for n in rows.size():
			_text_centred(Vector2(VIEW.x / 2, 185 + n * 30), rows[n], 22, Color.WHITE)
	if _message_left > 0:
		_text_centred(Vector2(VIEW.x / 2, 110), _message, 20, Color.WHITE)
	var w: int = sim.winner()
	if w != -1 and banner == "":
		_band(Rect2(0, 200, VIEW.x, 100), 0.6)
		var won: String = "DRAW" if w == -2 else "PLAYER %d WINS" % (w + 1)
		_text_centred(Vector2(VIEW.x / 2, 248), won, 36, Color.WHITE if w < 0 else colours[w].lightened(0.35))
		_text_centred(Vector2(VIEW.x / 2, 284), after_win, 16, Color(0.85, 0.85, 0.85))


## Keyboard 1's controls, as they are bound now; in a browser with the mouse in them, the click it needs if it fits.
func _keys_hint() -> String:
	var line: String = Bindings.hint(0)
	var mouse: bool = "mouse:" in str(Bindings.device(0, "keys").binds)
	if OS.has_feature("web") and mouse and _font.get_string_size(line + WEB_CLICK, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x < VIEW.x - 20:
		line += WEB_CLICK
	return line


## A hint line's text size: 12, or smaller for a line the screen cannot hold (four long gamepad names).
## shortcut: never under 8, so a longer line still runs off the edge; shorten the line if pad names ever get that long.
func _fit(s: String) -> int:
	var size := 12
	while size > 8 and _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > VIEW.x - 20:
		size -= 1
	return size


func _meter(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	var n: int = sim.fighters.size()
	var centre := Vector2(VIEW.x * (i + 1) / (n + 1), VIEW.y - METER.y / 2 - 8)
	var box := Rect2(centre - METER / 2, METER)
	var out: bool = f.state == Fighter.State.OUT
	var dim: float = 0.4 if out else 1.0
	_canvas.draw_rect(box, Color(0, 0, 0, 0.55))
	_canvas.draw_rect(Rect2(box.position, Vector2(6, box.size.y)), Color(colours[i], dim))
	_text(box.position + Vector2(14, 15), labels[i] if i < labels.size() else "P%d" % (i + 1), 13, Color(colours[i].lightened(0.4), dim))
	var jiggle := Vector2.ZERO
	if _shake.size() > i and _shake[i] > 0:
		jiggle = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 3.0 * _shake[i] / SHAKE_FRAMES
	var at := box.position + Vector2(14, 48) + jiggle.round()
	if out:
		_text(at, "OUT", 30, Color(0.6, 0.6, 0.6))
	else:
		var c := percent_colour(f.percent)
		_text(at, percent_text(f.percent), 30, c, Color(1, 0.85, 0.8, 0.9) if c.get_luminance() < 0.3 else Color.BLACK)
	_lives(f.lives, box.position + Vector2(box.size.x - 12, 12), colours[i])


## Lives as icons from the right; above 5, one icon and "×N".
func _lives(lives: int, at: Vector2, colour: Color) -> void:
	var shown: int = 1 if lives > 5 else lives
	for k in shown:
		var c := at - Vector2(k * 12, 0)
		_canvas.draw_circle(c, 4.5, colour)
		_canvas.draw_arc(c, 4.5, 0.0, TAU, 12, Color(1, 1, 1, 0.8), 1.0)
	if lives > 5:
		_text(at + Vector2(-44, 5), "×%d" % lives, 13, Color.WHITE)


## Ultimate's name tag: a small plate in his colour with a point down at his head. It stays on screen near an edge;
## off screen his arrow shows instead.
func _tag(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	if i >= tags.size() or f.state == Fighter.State.OUT:
		return
	var head := Vector2(f.x, f.y - Fighter.HEIGHT) / float(Fighter.SUB) * WORLD_SCALE - Vector2(0, TAG_LIFT)
	if not Rect2(Vector2.ZERO, VIEW).has_point(head + Vector2(0, TAG_LIFT)):
		return
	var w: float = _font.get_string_size(tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x + 8.0
	var tip := Vector2(head.x, maxf(head.y, 22.0))
	var plate := Rect2(Vector2(clampf(tip.x - w / 2.0, 2.0, VIEW.x - w - 2.0), tip.y - 19.0), Vector2(w, 14))
	var colour: Color = colours[i]
	_canvas.draw_rect(plate, Color(colour.darkened(0.45), 0.85))
	_canvas.draw_rect(plate, colour, false, 1.0)
	_canvas.draw_colored_polygon(PackedVector2Array([tip - Vector2(4, 5), tip - Vector2(-4, 5), tip]), colour)
	_canvas.draw_string(_font, plate.position + Vector2(4, 11), tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, Color.WHITE)


## A fighter who is alive and off screen gets a triangle at the nearest edge, pointing at him (MVP §2.5).
func _arrow(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	if f.state == Fighter.State.OUT:
		return
	var body := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB) * WORLD_SCALE
	if Rect2(Vector2.ZERO, VIEW).has_point(body):
		return
	var edge := body.clamp(Vector2(14, 14), VIEW - Vector2(14, 14))
	var dir := (body - edge).normalized()
	var side := dir.orthogonal() * 9.0
	var tri := PackedVector2Array([edge + dir * 13.0, edge - dir * 5.0 + side, edge - dir * 5.0 - side])
	_canvas.draw_colored_polygon(tri, colours[i])
	_canvas.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 1, 1, 0.9), 1.5)


func _band(r: Rect2, alpha := 0.5) -> void:
	_canvas.draw_rect(r, Color(0, 0, 0, alpha))


## Outlined text; a dark colour (the meter near 300 %) gets a light outline so it still reads.
func _text(at: Vector2, s: String, size: int, colour: Color, outline := Color.BLACK) -> void:
	_canvas.draw_string_outline(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(outline, outline.a * colour.a))
	_canvas.draw_string(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _text_centred(at: Vector2, s: String, size: int, colour: Color) -> void:
	var w: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(at - Vector2(w / 2, 0), s, size, colour)
