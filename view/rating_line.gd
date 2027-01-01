class_name RatingLine
extends Control
## The ratings after a fight for rating, on the results under the two rows: a bronze line from the present rank's sign to the next one's for
## each player, mine the larger, and an ember that runs on it from the old number to the new one. It shows the room's word only
## (Rated.result). Any button ends it at once; with reduced motion the numbers just stand there.

const LEFT := 108.0
const RIGHT := 520.0
const ROWS: Array[float] = [366.0, 419.0]  # the two lines' heights, mine first
const TALL: Array[float] = [10.0, 3.0]
const SIGNS: Array[int] = [Rank.LARGE, Rank.SMALL]
const ASIDE: Array[float] = [36.0, 24.0]  # from a line's end to its sign's middle
const LAND := 5  # ticks a struck sign comes down
const STRUCK := 35  # till then it stands large over the line
const SETTLED := 47  # and then it lies at its end
const HOLD := 25  # ticks the old number stands
const RUN := {"ranked": 90, "duel": 150}
const SHORT := 36  # a later ranked fight of the same day
const HALT := 20  # at the line's end, when a rank is reached
const BREAK := 40  # and when one is lost: its sign breaks
const QUIETLY := 20  # the lower one's sign comes up
const NOTCH := 10  # MMR from one notch to the next
const LATE := 2400  # ticks without the room's word
const BRONZE := Color("7d5426")
const BRONZE_LOW := Color("3a2618")
const GOLD := Color("c48f42")  # what he had already
const HOT := Color("f08a34")
const LIGHT := Color("ffd98a")
const ASH := Color("8c8480")
const ASH_LIGHT := Color("c9c0b9")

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
	var struck := 99  # ticks since it took another sign: struck if it rose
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
var _number := CloseView.word("", 40, "metal", LEFT, 356.0)
var _gain := CloseView.word("", 24, "cream", LEFT, 356.0)
var _loss := CloseView.word("", 24, "stone", LEFT, 356.0)
var _stake := CloseView.word("", 24, "metal", LEFT, 354.0)
var _rank := CloseView.word("", 20, "cream", LEFT, 397.0)
var _next := CloseView.word("", 16, "calm", LEFT, 395.0)


func _init(kind: String, me: String, foe: String, mine: int, his: int) -> void:
	_kind = kind
	size = StageView.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sides = [Lane.new(me, mine, mine), Lane.new(foe, his, his)]
	_voice.bus = &"SFX"
	_voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_voice)
	for l: Label in [_number, _gain, _loss, _stake, _rank, _next]:
		add_child(l)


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


## And nothing of it moves any more.
func rests() -> bool:
	return done() and not is_processing()


## Both at their new numbers, at once.
func finish() -> void:
	var me: Lane = _sides[0]
	_voice.stop()
	for v: AudioStreamPlayer in Sfx._ui:  # a skipped one's are cut off, and only how it ended is heard
		if is_instance_valid(v) and ["duel_stake", "rank_up", "rank_down"].any(func(n: String) -> bool: return v.stream == Sfx.ui_stream(n)):
			v.stop()
	if me.at != me.now:
		_sound_end(me)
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
		var was: int = s.struck
		s.struck += int(ceilf(delta * 60.0))
		if s.moved() > 0 and was < LAND and s.struck >= LAND:
			_land(s)
	if _won > -2:
		if _ticks - _told > HOLD * (2 if _kind == "duel" else 1) and not done():
			if _kind == "duel" and _sides[0].clock == 0.0:
				_ui("duel_stake")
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
	if done() and _bits.is_empty() and _sides.all(func(s: Lane) -> bool: return s.struck >= SETTLED):
		set_process(false)


func _step(s: Lane, ticks: float) -> void:
	if s.halt > 0:
		s.halt = maxi(s.halt - int(ceilf(ticks)), 0)
		if s.halt == 0:  # the line starts anew under the next sign
			s.rank += signi(s.moved())
			s.struck = 0
		return
	if s.moved() > 0 and s.struck < STRUCK and s == _sides[0]:
		return  # the large sign first
	s.clock = minf(s.clock + ticks, _run)
	var u: float = s.clock / _run
	var to: float = lerpf(s.from, s.now, u * u * u * (u * (u * 6.0 - 15.0) + 10.0))  # starts slowly, runs, settles
	var up: bool = s.moved() > 0
	var end: float = Rank.begins(s.rank + 1) if up else Rank.begins(s.rank)
	if Rank.of(s.now) != s.rank and ((up and to >= end) or (not up and to < end)):
		s.at = end
		s.halt = HALT if up else BREAK
		if not up:
			_break(s)
		return
	if s.clock >= _run and s.at != s.now and s == _sides[0]:
		_sound_end(s)
	s.at = to if s.clock < _run else float(s.now)
	var n: int = int(s.at) / NOTCH
	if n != s.notch:
		s.notch = n
		if s == _sides[0]:
			_count(1.0 + 0.25 * u if up else 0.9 - 0.25 * u)
	var here := Vector2(s.x(), _y(s))
	if s.clock < _run:
		for k in 3 if s == _sides[0] else 1:
			if up:
				_bit(here - Vector2(_chance(0.0, 26.0), 0.0), Vector2(_chance(-0.6, 0.1), _chance(-1.1, -0.35)), _chance(26.0, 46.0), LIGHT if _chance(0.0, 1.0) < 0.35 else HOT)
			else:
				_bit(here + Vector2(_chance(0.0, 34.0), TALL[_sides.find(s)]), Vector2(_chance(-0.1, 0.3), _chance(0.3, 0.8)), _chance(30.0, 52.0), ASH_LIGHT if _chance(0.0, 1.0) < 0.5 else ASH)
		if not up and _kind == "duel":  # what one loses flows across to the other
			var other: Lane = _sides[1] if s == _sides[0] else _sides[0]
			_bits.append([here + Vector2(_chance(-10.0, 22.0), _chance(0.0, 16.0)), Vector2.ZERO, _chance(30.0, 50.0), LIGHT if _chance(0.0, 1.0) < 0.3 else HOT, Vector2(other.x() + _chance(-14.0, 6.0), _y(other) + _chance(-7.0, 2.0))])


## A struck sign meets the line: a dull blow, and dust to both sides.
func _land(s: Lane) -> void:
	if s != _sides[0]:
		for k in 8:
			_bit(Vector2(LEFT - ASIDE[1], _y(s)), Vector2(_chance(-0.7, 0.7), _chance(-0.5, 0.1)), 26.0, ASH)
		return
	_ui("rank_up")
	for k in 46:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		_bit(_middle() + Vector2(side * _chance(20.0, 46.0), _chance(14.0, 40.0)), Vector2(side * _chance(0.3, 1.9), _chance(-0.6, 0.15)), _chance(20.0, 44.0), ASH_LIGHT if k % 3 == 0 else ASH)


## A lost rank's sign cracks: a few crumbs fall from it.
func _break(s: Lane) -> void:
	var k: int = _sides.find(s)
	if k == 0:
		_ui("rank_down")
	for n in 12 if k == 0 else 4:
		_bit(Vector2(LEFT - ASIDE[k] + _chance(-4.0, 4.0), _y(s) + _chance(-0.3, 0.3) * SIGNS[k]), Vector2(_chance(-0.3, 0.3), _chance(0.3, 0.9)), _chance(24.0, 44.0), ASH_LIGHT if n % 3 == 0 else ASH)


func _middle() -> Vector2:
	return Vector2(roundf((LEFT + RIGHT) / 2.0), 354.0)  # twice as large it ends above the foe's line


func _y(s: Lane) -> float:
	return ROWS[_sides.find(s)]


func _bit(at: Vector2, speed: Vector2, life: float, ink: Color) -> void:
	_bits.append([at, speed, life, ink, null])


## Its own dice: a film of it is the same every time.
func _chance(low: float, high: float) -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF
	return lerpf(low, high, float(_seed >> 8 & 0xFFFF) / 65535.0)


## My number has come to its end: a new rank skipped to is the larger news.
func _sound_end(s: Lane) -> void:
	var ranks: int = 0 if _run == SHORT or (s.halt > 0 and s.moved() < 0) else Rank.of(s.now) - s.rank  # a sign already breaking was heard
	Sfx.ui("rank_up" if ranks > 0 else "rank_down" if ranks < 0 else "rating_up_end" if s.moved() > 0 else "rating_down_end")


## The short version tells only its end.
func _ui(name: String) -> void:
	if _run != SHORT:
		Sfx.ui(name)


## One notch of the running number, higher or lower as it goes: a voice of its own, so that it cuts nothing else off.
func _count(pitch: float) -> void:
	var s: AudioStream = Sfx.ui_stream("rating_count")
	if s == null or _run == SHORT or not Sfx.UI_SOUNDS or not is_inside_tree() or (_voice.playing and _voice.get_playback_position() < 0.04):
		return
	_voice.stream = s
	_voice.pitch_scale = pitch
	_voice.volume_db = Sfx.UI_DB
	_voice.play()


func _draw() -> void:
	var staked: bool = _kind == "duel" and _won >= 0 and _ticks - _told <= HOLD * 2 and not done()
	if _won == -2:
		CloseView.say(self, LEFT, 344.0, "The result is being counted" if _ticks < LATE else "No word from the room: your profile will show it", Tempest.CREAM)
	_put(_stake, "Honor Duel: %d at stake" % absi(_sides[0].moved()) if staked else "")
	_say_number(_sides[0], _won > -2 and not staked)
	for s in _sides:
		_draw_line(s)
	for b: Array in _bits:
		draw_rect(Rect2((b[0] as Vector2).round(), Vector2(2, 2)), Color(b[3], clampf(b[2] / 16.0, 0.0, 1.0)))
	var t: int = _sides[0].struck
	if _sides[0].moved() > 0 and t < SETTLED:  # over everything of the line, then small to its end
		var u: float = smoothstep(STRUCK, SETTLED, t)
		Rank.draw(self, _sides[0].rank, SIGNS[0], _middle().lerp(Vector2(LEFT - ASIDE[0], ROWS[0] + TALL[0] / 2.0), u), Color.WHITE, 2.0 - u + maxi(LAND - t, 0) * 0.25)


func _put(l: Label, words: String, x := LEFT) -> void:
	l.text = words.to_upper()
	l.position.x = roundf(x)


## The number over the marker and beside it what came or went.
func _say_number(s: Lane, on: bool) -> void:
	var words: String = str(roundi(s.at)) if on else ""
	var more: String = ""
	if on:
		more = "NO CONTEST" if _won < 0 else "%s%d" % ["+" if s.moved() >= 0 else "-", absi(s.moved())]
	var wide: float = CloseView.wide(words, 40) + 12.0
	var x: float = clampf(s.x() - wide / 2.0, LEFT, RIGHT - wide - CloseView.wide(more, 24))
	_put(_number, words, x)
	var lost: bool = _won >= 0 and s.moved() < 0
	_put(_gain, "" if lost else more, x + wide)
	_put(_loss, more if lost else "", x + wide)


func _draw_line(s: Lane) -> void:
	var k: int = _sides.find(s)
	var mine: bool = k == 0
	var y: float = _y(s)
	var tall: float = TALL[k]
	var mid: float = y + roundf(tall / 2.0)
	draw_rect(Rect2(LEFT - 2.0, y - 2.0, RIGHT - LEFT + 4.0, tall + 4.0), Color("140c0c"))
	draw_rect(Rect2(LEFT - 1.0, y - 1.0, RIGHT - LEFT + 2.0, tall + 2.0), BRONZE)
	draw_rect(Rect2(LEFT, y, RIGHT - LEFT, tall), Color("1c110d"))
	var low: int = Rank.begins(s.rank)
	var high: int = Rank.begins(s.rank + 1)
	var x: float = s.x()
	var old: float = roundf(lerpf(LEFT, RIGHT, clampf(float(s.from - low) / (high - low), 0.0, 1.0)))
	_fill(LEFT, minf(x, old), y, tall, GOLD)
	if s.moved() > 0:
		_fill(old, x, y, tall, HOT)
	elif s.moved() < 0:
		_fill(x, old, y, tall, Color("5d5653"))
	for v in range(low + NOTCH, high, NOTCH):
		var at: float = roundf(lerpf(LEFT, RIGHT, float(v - low) / (high - low)))
		var deep: float = tall if v % 50 == 0 else roundf(tall * 0.5)
		draw_rect(Rect2(at, y + tall - deep, 1, deep), Color("140c0c") if at < maxf(x, old) else BRONZE_LOW)
	var place := Vector2(LEFT - ASIDE[k], mid)
	if s.halt > 0 and s.moved() < 0:  # the rank that goes
		Rank.crack(self, s.rank, SIGNS[k], place, clampf(float(BREAK - s.halt) / (BREAK / 2.0), 0.0, 1.0))
	elif s.moved() < 0:
		Rank.draw(self, s.rank, SIGNS[k], place, Color(1.0, 1.0, 1.0, clampf(float(s.struck) / QUIETLY, 0.0, 1.0)))
	elif not mine:
		Rank.draw(self, s.rank, SIGNS[k], place - Vector2(0.0, maxi(LAND - s.struck, 0) * 3.0))
	elif s.struck >= SETTLED:
		Rank.draw(self, s.rank, SIGNS[k], place)
	var more: bool = s.rank + 1 < Rank.ALL.size()
	if more:
		Rank.draw(self, s.rank + 1, SIGNS[k], Vector2(RIGHT + ASIDE[k], mid), Rank.DARK if s.at < high or s.moved() < 0 else Color.WHITE)
	if mine:
		_put(_rank, Rank.ALL[s.rank][0])
		var next: String = Rank.ALL[s.rank + 1][0] if more else ""
		_put(_next, next, RIGHT - CloseView.wide(next.to_upper(), 16))
	else:
		var under: float = y + tall + 5.0
		CloseView.say(self, LEFT, under, "%s   %s" % [s.who, Rank.ALL[s.rank][0]], CloseView.QUIET)
		var words: String = str(roundi(s.at)) + ("" if _won < 0 else "   %s%d" % ["+" if s.moved() >= 0 else "-", absi(s.moved())])
		CloseView.say(self, RIGHT - PixelLetters.wide(words), under, words, CloseView.QUIET)
	var half: float = 3.0 if mine else 2.0
	draw_rect(Rect2(x - half - 1.0, y - 5.0, half * 2.0 + 3.0, tall + 10.0), Color("140c0c"))  # the ember
	draw_rect(Rect2(x - half, y - 4.0, half * 2.0 + 1.0, tall + 8.0), HOT)
	draw_rect(Rect2(x - half + 1.0, y - 2.0, half * 2.0 - 1.0, tall + 4.0), LIGHT)


## A stretch of the line in one metal, light on its upper edge, dark on its lower.
func _fill(from: float, to: float, y: float, tall: float, ink: Color) -> void:
	if to <= from:
		return
	draw_rect(Rect2(from, y, to - from, tall), ink)
	if tall > 4.0:
		draw_rect(Rect2(from, y, to - from, 2), ink.lightened(0.45))
		draw_rect(Rect2(from, y + tall - 2.0, to - from, 2), ink.darkened(0.35))
