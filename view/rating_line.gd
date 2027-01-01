class_name RatingLine
extends Control
## The ratings after a fight for rating, on the results under the two rows: a bronze line from the present rank's sign to the next one's for
## each player, mine the larger, and an ember that runs on it from the old number to the new one. It shows the room's word only
## (Rated.result). Any button ends it at once; with reduced motion the numbers just stand there.

const LEFT := 84.0
const RIGHT := 536.0
const ROWS: Array[float] = [391.0, 434.0]  # the two lines' heights, mine first
const HOLD := 25  # ticks the old number stands
const RUN := {"ranked": 90, "duel": 150}
const SHORT := 36  # a later ranked fight of the same day
const HALT := 20  # at the line's end, when a rank is crossed
const NOTCH := 10  # MMR from one notch to the next
const LATE := 2400  # ticks without the room's word
const BRONZE := Color("7d5426")
const BRONZE_LOW := Color("3a2618")
const HOT := Color("e0813a")
const ASH := Color("77706c")

static var _day := ""  # of the last ranked one shown, this visit


## One player's line.
class Lane:
	var who := ""
	var from := 0
	var now := 0
	var at := 0.0  # what the marker stands at
	var rank := 0
	var clock := 0.0  # ticks of its run that are done
	var halt := 0  # ticks it still stands at a line's end
	var struck := 99  # ticks since a sign was struck
	var fell := false
	var notch := 0

	func _init(name: String, old: int, new: int) -> void:
		who = name
		from = old
		now = new
		at = old
		rank = Rank.of(old)
		notch = old / NOTCH

	func x() -> float:
		var low: float = Rank.begins(rank)
		return roundf(lerpf(LEFT, RIGHT, clampf((at - low) / (Rank.begins(rank + 1) - low), 0.0, 1.0)))

	func moved() -> int:
		return now - from


var _kind := ""
var _won := -2  # -2: the room has not said yet; -1: no contest
var _sides: Array[Lane] = []
var _run := 90
var _ticks := 0.0
var _told := 0.0
var _seed := 1
var _bits: Array = []  # what drifts: [place, speed, ticks left, ink, where it flies to or null]
var _voice := AudioStreamPlayer.new()


func _init(kind: String, me: String, foe: String, mine: int, his: int) -> void:
	_kind = kind
	size = StageView.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sides = [Lane.new(me, mine, mine), Lane.new(foe, his, his)]
	_voice.bus = &"SFX"
	_voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_voice)


## The room's word: Rated.result.
func take(r: Dictionary) -> void:
	_won = r.won
	_sides = [Lane.new(_sides[0].who, r.from, r.now), Lane.new(_sides[1].who, r.foe_from, r.foe_now)]
	_run = RUN[_kind]
	var today: String = Time.get_date_string_from_system()
	if _kind == "ranked":
		_run = SHORT if _day == today else _run
		_day = today
	_told = _ticks
	if Transition.reduced or _won < 0:
		finish()
	queue_redraw()


func done() -> bool:
	return _won > -2 and _sides.all(func(s: Lane) -> bool: return s.at == s.now and s.halt == 0)


## Both at their new numbers, at once.
func finish() -> void:
	for s in _sides:
		s.at = s.now
		s.rank = Rank.of(s.now)
		s.clock = _run
		s.halt = 0
		s.struck = 99
	_bits.clear()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _won > -2 and not done() and is_visible_in_tree() and event.is_pressed() and not event.is_echo() \
			and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		finish()
		get_viewport().set_input_as_handled()  # this press ends it and does nothing else


func _process(delta: float) -> void:
	_ticks += delta * 60.0
	for s in _sides:
		s.struck += int(ceilf(delta * 60.0))
	if _won > -2:
		if _ticks - _told > HOLD * (2 if _kind == "duel" else 1) and not done():
			for s in _sides:
				_step(s, delta * 60.0)
	for b: Array in _bits:
		b[2] -= delta * 60.0
		if b[4] != null:
			b[0] = (b[0] as Vector2).lerp(b[4], minf(0.09 * delta * 60.0, 1.0))
		else:
			b[0] += b[1] * delta * 60.0
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] > 0.0)
	queue_redraw()
	if done() and _bits.is_empty() and _sides.all(func(s: Lane) -> bool: return s.struck >= 20):
		set_process(false)


func _step(s: Lane, ticks: float) -> void:
	if s.halt > 0:
		s.halt = maxi(s.halt - int(ceilf(ticks)), 0)
		if s.halt == 0:  # the line starts anew under the next sign
			s.rank += signi(s.moved())
			s.struck = 0
			_sound("stock_pop", 0.55 if s.moved() > 0 else 0.42, -6.0)
			for k in 8:
				_bit(Vector2(LEFT - 20.0, _y(s)), Vector2(_chance(-0.7, 0.7), _chance(-0.5, 0.1)), 26.0, ASH)
		return
	s.clock = minf(s.clock + ticks, _run)
	var u: float = s.clock / _run
	var to: float = lerpf(s.from, s.now, u * u * u * (u * (u * 6.0 - 15.0) + 10.0))  # starts slowly, runs, settles
	var up: bool = s.moved() > 0
	var end: float = Rank.begins(s.rank + 1) if up else Rank.begins(s.rank)
	if Rank.of(s.now) != s.rank and ((up and to >= end) or (not up and to < end)):
		s.at = end
		s.halt = HALT
		return
	s.at = to if s.clock < _run else float(s.now)
	var n: int = int(s.at) / NOTCH
	if n != s.notch:
		s.notch = n
		if s == _sides[0]:
			_sound("menu_move", 1.0 + 0.25 * u if up else 0.9 - 0.25 * u, -8.0)
	var here := Vector2(s.x(), _y(s))
	if s.clock < _run and _chance(0.0, 1.0) < 0.35:
		if up:
			_bit(here, Vector2(_chance(-0.5, 0.1), _chance(-0.7, -0.2)), 28.0, HOT)
		else:
			_bit(here + Vector2(_chance(0.0, 14.0), 3.0), Vector2(0.0, _chance(0.15, 0.4)), 34.0, ASH)
			if _kind == "duel":  # what one loses flows across to the other
				var other: Lane = _sides[1] if s == _sides[0] else _sides[0]
				_bits.append([here, Vector2.ZERO, 46.0, HOT, Vector2(other.x(), _y(other))])


func _y(s: Lane) -> float:
	return ROWS[_sides.find(s)]


func _bit(at: Vector2, speed: Vector2, life: float, ink: Color) -> void:
	_bits.append([at, speed, life, ink, null])


## Its own dice: a film of it is the same every time.
func _chance(low: float, high: float) -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF
	return lerpf(low, high, float(_seed >> 8 & 0xFFFF) / 65535.0)


func _sound(name: String, pitch: float, db: float) -> void:
	if not Sfx.UI_SOUNDS or not is_inside_tree() or (_voice.playing and name == "menu_move" and _voice.get_playback_position() < 0.04):
		return
	_voice.stream = Sfx.ui_stream(name)
	_voice.pitch_scale = pitch
	_voice.volume_db = db
	_voice.play()


func _draw() -> void:
	if _won == -2:
		CloseView.say(self, LEFT, 365.0, "The result is being counted" if _ticks < LATE else "No word from the room: your profile will show it", Tempest.CREAM)
	elif _kind == "duel" and _won >= 0 and _ticks - _told <= HOLD * 2 and not done():
		CloseView.say(self, LEFT, 365.0, "Honor Duel: %d at stake" % absi(_sides[0].moved()), Tempest.PLAQUE_INK)
	else:
		_say_number(_sides[0], 365.0)
	for s in _sides:
		_draw_line(s)
	for b: Array in _bits:
		draw_rect(Rect2((b[0] as Vector2).round(), Vector2(2, 2)), Color(b[3], clampf(b[2] / 16.0, 0.0, 1.0)))


## The number over the marker and beside it what came or went.
func _say_number(s: Lane, y: float) -> void:
	var words: String = str(roundi(s.at))
	var more: String = "no contest" if _won < 0 else "%s%d" % ["+" if s.moved() >= 0 else "-", absi(s.moved())]
	var wide: float = PixelLetters.wide(words)
	var x: float = clampf(s.x() - wide / 2.0, LEFT, RIGHT - wide - PixelLetters.wide(more) - 12.0)
	CloseView.say(self, x, y, words, Tempest.PLAQUE_INK)
	CloseView.say(self, x + wide + 12.0, y, more, Tempest.CREAM if _won < 0 or s.moved() >= 0 else CloseView.QUIET)


func _draw_line(s: Lane) -> void:
	var mine: bool = s == _sides[0]
	var y: float = _y(s)
	var tall: float = 5.0 if mine else 3.0
	var dot: float = 2.0 if mine else 1.5
	draw_rect(Rect2(LEFT, y - 1.0, RIGHT - LEFT, tall + 2.0), Color("140c0c"))
	draw_rect(Rect2(LEFT, y, RIGHT - LEFT, tall), BRONZE_LOW)
	draw_rect(Rect2(LEFT, y, RIGHT - LEFT, 1), BRONZE)
	var low: int = Rank.begins(s.rank)
	var high: int = Rank.begins(s.rank + 1)
	var x: float = s.x()
	var old: float = lerpf(LEFT, RIGHT, clampf(float(s.from - low) / (high - low), 0.0, 1.0))
	draw_rect(Rect2(LEFT, y + 1.0, minf(x, old) - LEFT, tall - 1.0), BRONZE)
	if s.moved() > 0:
		draw_rect(Rect2(old, y + 1.0, x - old, tall - 1.0), HOT)
	elif s.moved() < 0:
		draw_rect(Rect2(x, y + 1.0, old - x, tall - 1.0), ASH)
	for v in range(low, high, NOTCH):
		var at: float = roundf(lerpf(LEFT, RIGHT, float(v - low) / (high - low)))
		draw_rect(Rect2(at, y, 1, tall if v % 50 == 0 else tall - 2.0), Color("140c0c"))
	if s.struck < 6 and s.moved() > 0:  # the seal comes down from above
		Rank.draw(self, s.rank, Vector2(LEFT - 20.0, y + 2.0 - (6 - s.struck) * 3.0), dot)
	else:
		Rank.draw(self, s.rank, Vector2(LEFT - 20.0, y + 2.0), dot)
	if s.halt > 0 and s.moved() < 0:  # the rank that goes cracks and goes dark
		Rank.draw(self, s.rank, Vector2(LEFT - 20.0, y + 2.0), dot, true)
		for k in 9:
			draw_rect(Rect2(LEFT - 20.0 + [0, 2, 1, 3, 1, -1, 1, 0, -2][k], y - 7.0 + k * 2.0, 2, 2), Color("140c0c"))
	if s.rank + 1 < Rank.ALL.size():
		Rank.draw(self, s.rank + 1, Vector2(RIGHT + 20.0, y + 2.0), dot, s.at < high)
	var under: float = y + tall + 3.0
	CloseView.say(self, LEFT, under, Rank.ALL[s.rank][0] if mine else "%s   %s" % [s.who, Rank.ALL[s.rank][0]], Tempest.CREAM if mine else CloseView.QUIET)
	if mine and s.rank + 1 < Rank.ALL.size():
		var next: String = Rank.ALL[s.rank + 1][0]
		CloseView.say(self, RIGHT - PixelLetters.wide(next), under, next, CloseView.QUIET)
	elif not mine:
		var words: String = str(roundi(s.at)) + ("" if _won < 0 else "   %s%d" % ["+" if s.moved() >= 0 else "-", absi(s.moved())])
		CloseView.say(self, RIGHT - PixelLetters.wide(words), under, words, CloseView.QUIET)
	draw_rect(Rect2(x - 3.0, y - 4.0, 7, tall + 8.0), Color("140c0c"))  # the ember
	draw_rect(Rect2(x - 2.0, y - 3.0, 5, tall + 6.0), HOT)
	draw_rect(Rect2(x - 1.0, y - 1.0, 3, tall + 2.0), Color("ffd98a"))
