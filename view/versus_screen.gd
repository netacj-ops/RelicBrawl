class_name VersusScreen
extends CanvasLayer
## The versus splash, between the stage select and the fight: the stage about to be fought on, sunk to dusk, with each
## fighter standing on its floor in his own light (Tempest.field), his name on a plaque at his feet, and VS between.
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
const TIP_Y := 521.0 - 9.0 * (TIP_SIZE - 1)  # its middle: clear of the screen's foot
const TIPS_FILE := "res://content/tips.json"  # {"general": [], "fighters": {id: []}, "stages": {id: []}}
const OWN_TIPS := 6  # times in 10 the tip is about a fighter or the stage of this match, when the file has one
const TIP_ROOM := 72  # letters a tip may have: with its TIP word it fits the screen at TIP_SIZE

static var _tips := {}

var _seats: Array[Dictionary] = []  # {fighter, colour, cpu, words, x}
var _title := ""
var _tip := ""
var _t := 0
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
	Tempest.carve(_over, Vector2(mid, 30), _title, 22, Tempest.PLAQUE_INK, UNDER)
	var rule := Rect2(mid - _title.length() * 6, 47, _title.length() * 12, 1)
	_over.draw_rect(Rect2(rule.position + Vector2(1, 1), rule.size), UNDER)
	_over.draw_rect(rule, Tempest.GOLD)
	for i in _seats.size():
		_draw_plaque(i)
	if _t >= SLAM:  # it settles from 8 px low on held drawings; over the line when a fighter stands in the middle
		var rise: Array = Tempest.Motion.RISE[8]
		var low: int = rise[mini((_t - SLAM) / Tempest.Motion.TICKS, rise.size() - 1)]
		Tempest.carve(_over, Vector2(mid, (300 if _seats.size() == 2 else 92) + low), "VS", 30, Tempest.PLAQUE_INK, UNDER)
	var w: float = Tempest.pixels(_over, Vector2(mid + 14 * TIP_SIZE, TIP_Y), _tip, Tempest.CREAM, UNDER, TIP_SIZE)
	Tempest.pixels(_over, Vector2(mid - 8 * TIP_SIZE - w / 2.0, TIP_Y), "TIP", Tempest.GOLD, UNDER, TIP_SIZE)


## Seat i's plaque: his fighter's name, his coin on its left end, his own name or level under it.
func _draw_plaque(i: int) -> void:
	var s: Dictionary = _seats[i]
	var r := Rect2(s.x - 75, FEET + 22, 150, 22)
	Tempest.plaque(_over, r, true)
	Tempest.carve(_over, r.get_center() + Vector2(4, 0), FighterSelect.shown(s.fighter).to_upper(), 15, Tempest.PLAQUE_INK, Tempest.PLAQUE_SHADE)
	var at := Vector2(r.position.x, r.get_center().y)
	var face: Color = CPU_SEAL if s.cpu else s.colour
	_over.draw_texture(Tempest.piece("coin_face_11"), at - Vector2(12, 12), face)
	_over.draw_texture(Tempest.piece("coin_rim_11"), at - Vector2(12, 12))
	var tag: String = "cpu" if s.cpu else "P%d" % (i + 1)
	var pale: bool = face.get_luminance() > 0.5  # cream would not read on a light coin
	Tempest.pixels(_over, at, tag, Tempest.PLAQUE_SHADE if pale else Tempest.CREAM, face if pale else face.darkened(0.6))
	if s.words != tag:  # an unnamed player's "P2" is already on his coin
		Tempest.pixels(_over, Vector2(s.x, r.end.y + 8), String(s.words).to_upper(), Tempest.CREAM, UNDER)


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
