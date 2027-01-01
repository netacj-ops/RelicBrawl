class_name VersusScreen
extends CanvasLayer
## The versus splash, between the stage select and the fight: the menus' storm and fire (view/menu_storm.gd), the fighters on its
## wet stones, over each his name in his player's colour above a thin blade that shoots out, VS between. No cards and no frames (the owner). View only: view/main.gd opens it, `done` closes it, and any press says done.
## Offline the fight waits under it; online the match runs on under it and it goes before the count ends.

signal done

const TIME := 210  # ticks it stays with no press
const NAME_Y := 212.0  # the row the names stand on: over the longest sword
const CROWD := 5  # from six fighters on every other name stands higher, so each has two places' room
const HIGH_Y := 148.0
const LIT := 24  # the first blade shoots out as the transition clears; the others STAGGER after each other
const STAGGER := 6
const SLAM := 48  # VS lands, after the last blade
const CPU_SEAL := Color(0.44, 0.42, 0.47)  # the select's grey coin
const TIP_SIZE := 2  # the tip's letters, in whole pixels of the 5 x 7 face: the game's only teaching text (1: as small as it was)
const TIPS_FILE := "res://content/tips.json"  # {"general": [], "fighters": {id: []}, "stages": {id: []}}
const OWN_TIPS := 6  # times in 10 the tip is about a fighter or the stage of this match, when the file has one
const TIP_ROOM := 72  # letters a tip may have: with its TIP word it fits the screen at TIP_SIZE

static var _tips := {}

var _seats: Array[Dictionary] = []  # {fighter, colour, cpu, words, x}
var _tip := ""
var _t := 0
var wait := Ticker.new(Vector2(StageView.SCREEN.x / 2.0, 488.0))  # while the fighters are still being read (view/main.gd)
var _over := Node2D.new()  # the blades, the coins and the small words
var _vs: Label
var _fighters: Array[FramePlayer] = []


## `seats`: one {fighter, colour, cpu, words, alt} a player, in seat order; `words` is his name or his CPU level,
## `card` (may be missing) his player card, up to four players' over their fighters, `alt` the second cloth of a fighter picked twice (main.gd, alt_swap).
func _init(stage_id: String, seats: Array[Dictionary]) -> void:
	layer = 10
	_seats = seats
	_tip = tip_for(seats.map(func(s: Dictionary) -> String: return s.fighter), stage_id).to_upper()
	var storm := MenuStorm.new([320.0, 640.0] if seats.size() == 3 else [480.0])  # clear of whoever stands in the middle
	add_child(storm)
	for i in seats.size():
		seats[i].x = 290.0 + 380.0 * i if seats.size() == 2 else StageView.SCREEN.x * (i + 0.5) / seats.size()
		var f := MenuStorm.man(self, seats[i].fighter, seats[i].x, seats[i].x > StageView.SCREEN.x / 2.0, seats[i].x > StageView.SCREEN.x / 2.0)  # they face each other, the fire between them
		f.set_alt(seats[i].get("alt", {}))
		_fighters.append(f)
	add_child(storm.front)
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.draw.connect(_draw_over)
	add_child(_over)
	add_child(CloseView.word(String(StageView.info(stage_id).get("name", stage_id)).to_upper(), 36, "metal", MapScreen.LABEL_X, 61.0))
	for i in seats.size():
		var name: Label = CloseView.word(FighterSelect.shown(seats[i].fighter).to_upper(), _size(i), "cream", seats[i].x, _name_y(i), true)
		CloseView.tint(name, seats[i].colour)
		add_child(name)
		if seats.size() <= 4 and not seats[i].get("card", {}).is_empty():
			var room := Vector2(320, 80) if seats.size() == 2 else Vector2(StageView.SCREEN.x / seats.size() - 14.0, PlayerCard.SMALL.y)
			var card := PlayerCard.new(seats[i].card, seats[i].words, room, seats[i].colour, false)
			card.position = Vector2(roundf(seats[i].x - room.x / 2.0), 82 if seats.size() == 2 else 70)
			add_child(card)
			seats[i].words = ""  # it says his name
	_vs = CloseView.word("VS", 52, "metal", StageView.SCREEN.x / 2.0, NAME_Y + 6.0 if seats.size() == 2 else 146.0 if seats.size() <= CROWD else 112.0, true)
	_vs.set_meta("top", _vs.position.y)
	add_child(_vs)
	wait.centred = true
	add_child(wait)
	_show()


## content/tips.json, read once. A file that cannot be read leaves one general tip, so there is always one to show.
static func tips() -> Dictionary:
	if _tips.is_empty():
		var json := JSON.new()
		var got: Variant = json.data if json.parse(FileAccess.get_file_as_string(TIPS_FILE)) == OK else null
		_tips = {"general": ["Tap down in the air to fall faster."], "fighters": {}, "stages": {}}
		for part: String in _tips:
			if got is Dictionary and typeof(got.get(part)) == typeof(_tips[part]) and not got[part].is_empty():
				_tips[part] = got[part]
	return _tips


## A tip for a match of these fighters on this stage: OWN_TIPS times in 10 one of theirs or the stage's, else a general one.
static func tip_for(fighters: Array, stage_id: String) -> String:
	var all: Dictionary = tips()
	var own: Array = []
	var seen := {}
	for id: String in fighters:
		if not seen.has(id) and all.fighters.get(id) is Array:
			own.append_array(all.fighters[id])
		seen[id] = true
	if all.stages.get(stage_id) is Array:
		own.append_array(all.stages[stage_id])
	var from: Array = own if not own.is_empty() and randi() % 10 < OWN_TIPS else all.general
	return String(from[randi() % from.size()])


func _physics_process(_delta: float) -> void:
	_t += 1
	if _t == SLAM:
		Sfx.ui("versus_slam")
	_show()
	if _t == TIME:
		done.emit()


func _show() -> void:
	for i in _fighters.size():
		Poses.answer(_fighters[i], _t - SLAM - i * STAGGER, _t + i * 11)  # out of step with each other; from the slam each answers once
	_vs.visible = _t >= SLAM
	var rise: Array = Tempest.Motion.RISE[8]  # it settles from 8 px low on held drawings
	_vs.position.y = _vs.get_meta("top") + rise[clampi((_t - SLAM) / Tempest.Motion.TICKS, 0, rise.size() - 1)]
	_over.queue_redraw()


func _draw_over() -> void:
	for i in _seats.size():
		_draw_band(i)
	var x: float = roundf((StageView.SCREEN.x - MapScreen._width("Tip " + _tip)) / 2.0)
	CloseView.say(_over, x, 519.0, "Tip", Tempest.PLAQUE_INK)
	CloseView.say(_over, x + 24.0 * TIP_SIZE, 519.0, _tip, CloseView.QUIET)


## His own words, "" for an unnamed player's "P2": it is already on his coin.
func _said(s: Dictionary, i: int) -> String:
	return "" if s.words == _tag(s, i) else String(s.words)


func _tag(s: Dictionary, i: int) -> String:
	return "cpu" if s.cpu else "P%d" % (i + 1)


## The row his name stands on.
func _name_y(i: int) -> float:
	return HIGH_Y if _seats.size() > CROWD and i % 2 == 0 else NAME_Y


## How large his fighter's name is cut: never into his neighbour's room.
func _size(i: int) -> int:
	var n: int = _seats.size()
	var size: int = 34 if n < 4 else 30 if n <= CROWD else 24
	var room: float = 300.0 if n < 4 else 212.0 if n == 4 else StageView.SCREEN.x / n * (1.0 if n <= CROWD else 2.0) - 28.0
	if n > CROWD:
		room = minf(room, 2.0 * minf(_seats[i].x, StageView.SCREEN.x - _seats[i].x) - 12.0)  # the outer ones stay on the screen
	while CloseView.wide(FighterSelect.shown(_seats[i].fighter).to_upper(), size) > room:
		size -= 1
	return size


## His blade under his name, out from its middle, and under it his coin and his own name or level.
func _draw_band(i: int) -> void:
	var s: Dictionary = _seats[i]
	var half: float = roundf(CloseView.wide(FighterSelect.shown(s.fighter).to_upper(), _size(i)) / 2.0 + 14.0)
	var out: int = clampi(_t - LIT - i * STAGGER, 0, MapScreen.SLIDE)
	if out > 0:
		half = roundf(half * out / MapScreen.SLIDE)
		CloseView.edge(_over, s.x - half, s.x + half, _name_y(i) + 9.0)
	var words: String = _said(s, i)
	var wide: float = 24.0 + (8.0 + MapScreen._width(words) if words != "" else 0.0)
	var at := Vector2(roundf(s.x - wide / 2.0) + 12.0, _name_y(i) + 28.0)
	CloseView.say(_over, at.x + 20.0, at.y - 7.0, words, CloseView.QUIET)
	var face: Color = CPU_SEAL if s.cpu else s.colour
	_over.draw_texture(Tempest.piece("coin_face_11"), at - Vector2(12, 12), face)
	_over.draw_texture(Tempest.piece("coin_rim_11"), at - Vector2(12, 12))
	var pale: bool = face.get_luminance() > 0.5  # cream would not read on a light coin
	Tempest.pixels(_over, at, _tag(s, i), Tempest.PLAQUE_SHADE if pale else Tempest.CREAM, face if pale else face.darkened(0.6))


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if key != null and key.physical_keycode == KEY_F11:
		return  # full screen, main.gd's
	if key == null and pad == null and not event is InputEventMouseButton:
		return
	if pad == null or pad.device in InputReader.seats:  # a new pad's first press goes on to main.gd, which seats it
		get_viewport().set_input_as_handled()
		done.emit()
	else:
		done.emit.call_deferred()  # still open while main.gd takes the press, so a Start does not also pause
