class_name VersusScreen
extends CanvasLayer
## The versus splash, between the stage select and the fight: the stage about to be fought on, sunk to dusk, with each
## fighter standing on its floor in his own light (Tempest.field), the names on bronze bands from both edges and VS between.
## No cards and no frames (the owner). View only: view/main.gd opens it, `done` closes it, and any press says done.
## Offline the fight waits under it; online the match runs on under it and it goes before the count ends.

signal done

const TIME := 210  # ticks it stays with no press
const DUSK := 0.54  # one flat step down on the stage, so the fighters and the words lead
const DARKER := {"fjord": 0.43, "temple": 0.41, "swamp": 0.42,
	"cloudstep": 0.43, "steppe": 0.50, "oldstones": 0.46, "quay": 0.47, "montsaintmichel": 0.43}  # pale art: its own step, so every word stays at 4.5:1 or more
const FEET := 410.0
const LIT := 24  # the first light comes up as the transition clears; the others STAGGER after each other
const STAGGER := 6
const SLAM := 48  # VS lands, after the last light
const CPU_SEAL := Color(0.44, 0.42, 0.47)  # the select's grey coin
const UNDER := Color("0c0808")
const TIP_SIZE := 2  # the tip's letters, in whole pixels of the 5 x 7 face: the game's only teaching text (1: as small as it was)
const TIPS_FILE := "res://content/tips.json"  # {"general": [], "fighters": {id: []}, "stages": {id: []}}
const OWN_TIPS := 6  # times in 10 the tip is about a fighter or the stage of this match, when the file has one
const TIP_ROOM := 72  # letters a tip may have: with its TIP word it fits the screen at TIP_SIZE

static var _tips := {}

var _seats: Array[Dictionary] = []  # {fighter, colour, cpu, words, x}
var _title := ""
var _tip := ""
var _t := 0
var wait := Ticker.new(Vector2(StageView.SCREEN.x / 2.0, 488.0))  # while the fighters are still being read (view/main.gd)
var _stage := StageView.new()
var _under := Node2D.new()  # the lights, under the fighters
var _over := Node2D.new()  # the motes, the plaques and the words
var _fighters: Array[FramePlayer] = []


## `seats`: one {fighter, colour, cpu, words, alt} a player, in seat order; `words` is his name or his CPU level,
## `alt` the second cloth of a fighter picked twice (main.gd, alt_swap).
func _init(stage_id: String, seats: Array[Dictionary]) -> void:
	layer = 10
	_title = String(StageView.info(stage_id).get("name", stage_id)).to_upper()
	_seats = seats
	_tip = tip_for(seats.map(func(s: Dictionary) -> String: return s.fighter), stage_id).to_upper()
	_stage.show_stage(stage_id)
	_stage.scale = Vector2(2, 2)  # the fighters' own pixel size
	_stage.position = Vector2(-StageView.SCREEN.x / 2.0, FEET - float(StageView.info(stage_id).geometry.main[1]) * 4.0)  # its painted floor (sim px, 2 to a StageView px) under their feet
	var dusk: float = DARKER.get(stage_id, DUSK)
	_stage.modulate = Color(dusk, dusk, dusk)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_stage)
	_under.draw.connect(_draw_lights.bind(false))
	add_child(_under)
	for i in seats.size():
		seats[i].x = 290.0 + 380.0 * i if seats.size() == 2 else StageView.SCREEN.x * (i + 0.5) / seats.size()
		var f := FramePlayer.new(seats[i].fighter)
		f.position = Vector2(seats[i].x, FEET)
		f.scale = Vector2(2 if seats[i].x <= StageView.SCREEN.x / 2.0 else -2, 2)  # they face each other
		add_child(f)
		f.set_light({})
		f.set_alt(seats[i].get("alt", {}))
		_fighters.append(f)
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_under.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.draw.connect(_draw_over)
	add_child(_over)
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
	_stage.at_frame(_t)
	for i in _fighters.size():
		Poses.answer(_fighters[i], _t - SLAM - i * STAGGER, _t + i * 11)  # out of step with each other; from the slam each answers once
	_under.queue_redraw()
	_over.queue_redraw()


func _draw_lights(front: bool) -> void:
	for i in _seats.size():
		var colour: Color = Tempest.CPU_LIGHT if _seats[i].cpu else _seats[i].colour
		Tempest.field(_over if front else _under, Vector2(_seats[i].x, FEET), colour, _t, maxi(_t - LIT - i * STAGGER, -1), true, front)


func _draw_over() -> void:
	_draw_lights(true)
	var mid: float = StageView.SCREEN.x / 2.0
	Tempest.carve(_over, Vector2(MapScreen.LABEL_X + _wide(_title, 34) / 2.0, 49), _title, 34, Tempest.PLAQUE_INK, UNDER)
	for i in _seats.size():
		_draw_band(i)
	if _t >= SLAM:  # it settles from 8 px low on held drawings; over the line when a fighter stands in the middle
		var rise: Array = Tempest.Motion.RISE[8]
		var low: int = rise[mini((_t - SLAM) / Tempest.Motion.TICKS, rise.size() - 1)]
		Tempest.carve(_over, Vector2(mid, (124 if _seats.size() == 2 else 142) + low), "VS", 52, Tempest.PLAQUE_INK, UNDER)
	_over.draw_rect(MapScreen.FOOT, Color(Tempest.INK, 0.88))
	var y: float = MapScreen.FOOT.get_center().y
	var w: float = Tempest.pixels(_over, Vector2(mid + 14 * TIP_SIZE, y), _tip, Tempest.CREAM, UNDER, TIP_SIZE)
	_over.draw_rect(Rect2(mid - 16.5 * TIP_SIZE - w / 2.0 - 6.0, y - 10.0, 17 * TIP_SIZE + 12, 20), Tempest.PLAQUE)
	Tempest.pixels(_over, Vector2(mid - 8 * TIP_SIZE - w / 2.0, y), "TIP", Tempest.PLAQUE_INK, UNDER, TIP_SIZE)


static func _wide(text: String, size: int) -> float:
	return Tempest.crisp().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Seat i's band, in from the left edge for the first half of the seats and from the right for the others.
func band(i: int) -> Rect2:
	var n: int = _seats.size()
	if n == 2:
		return Rect2(0 if i == 0 else 560, 96, 400, 56)
	var left: bool = i < 2
	return Rect2(0 if left else 560, 84 + (i if left else i - 2) * 62 + (31 if n == 3 and not left else 0), 400, 54)


## On his band: his coin at the screen's edge, his fighter's name, and his own name or level at the inner end, under the
## fighter's when both are too long for one line.
func _draw_band(i: int) -> void:
	var s: Dictionary = _seats[i]
	var r: Rect2 = band(i)
	var left: bool = r.position.x == 0.0
	_over.draw_rect(r, Tempest.PLAQUE)
	_over.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, 1)), Color("a07238"))
	for line: Array in [[r.position.y - 1.0, MapScreen.DARK_LINE], [r.position.y, Tempest.GOLD], [r.end.y - 1.0, Tempest.GOLD], [r.end.y, MapScreen.DARK_LINE]]:
		_over.draw_rect(Rect2(r.position.x, line[0], r.size.x, 1), line[1])
	var y: float = r.get_center().y
	var tag: String = "cpu" if s.cpu else "P%d" % (i + 1)
	var words: String = "" if s.words == tag else String(s.words).to_upper()  # an unnamed player's "P2" is already on his coin
	var said: float = words.length() * 12.0
	var name: String = FighterSelect.shown(s.fighter).to_upper()
	var two: bool = words != "" and _wide(name, 34) + said + 16.0 > 312.0
	var size: int = 26 if two else 34
	var half: float = _wide(name, size) / 2.0
	Tempest.carve(_over, Vector2(64.0 + half if left else 896.0 - half, y - (10.0 if two else -1.0)), name, size, Tempest.PLAQUE_INK, Tempest.PLAQUE_SHADE)
	if two:
		Tempest.pixels(_over, Vector2(64.0 + said / 2.0 if left else 896.0 - said / 2.0, y + 15.0), words, Tempest.CREAM, UNDER, 2)
	elif words != "":
		Tempest.pixels(_over, Vector2(376.0 - said / 2.0 if left else 584.0 + said / 2.0, y), words, Tempest.CREAM, UNDER, 2)
	var at := Vector2(36 if left else 924, y)
	var face: Color = CPU_SEAL if s.cpu else s.colour
	_over.draw_texture(Tempest.piece("coin_face_11"), at - Vector2(12, 12), face)
	_over.draw_texture(Tempest.piece("coin_rim_11"), at - Vector2(12, 12))
	var pale: bool = face.get_luminance() > 0.5  # cream would not read on a light coin
	Tempest.pixels(_over, at, tag, Tempest.PLAQUE_SHADE if pale else Tempest.CREAM, face if pale else face.darkened(0.6))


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
