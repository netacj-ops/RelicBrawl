class_name VersusScreen
extends CanvasLayer
## The versus splash, between the stage select and the fight: the stage about to be fought on, sunk to dusk, with each
## fighter standing on its floor in his own light (Tempest.field), his name on a plaque at his feet, and VS between.
## No cards and no frames (the owner). View only: view/main.gd opens it, `done` closes it, and any press says done.
## Offline the fight waits under it; online the match runs on under it and it goes before the count ends.

signal done

const TIME := 210  # ticks it stays with no press
const DUSK := 0.54  # one flat step down on the stage, so the fighters and the words lead
const DARKER := {"fjord": 0.48, "temple": 0.41, "swamp": 0.46}  # pale art: its own step, so every word stays at 4.5:1 or more
const FEET := 410.0
const LIT := 24  # the first light comes up as the transition clears; the others STAGGER after each other
const STAGGER := 6
const SLAM := 48  # VS lands, after the last light
const UNDER := Tempest.UNDER
const TIPS: PackedStringArray = ["TAP DOWN IN THE AIR TO FALL FASTER.", "PRESS TWO JUMP BUTTONS AT ONCE FOR A SHORT HOP.",
	"LET GO OF SHIELD JUST BEFORE A HIT TO PARRY IT.", "A MOVE USED AGAIN AND AGAIN GETS WEAKER.",
	"CROUCH TO TAKE LESS KNOCKBACK.", "DODGE TOO OFTEN AND YOUR DODGES GET SLOWER."]

var _seats: Array[Dictionary] = []  # {fighter, colour, cpu, words, x}
var _title := ""
var _tip: String = TIPS[randi() % TIPS.size()]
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
	set_scene(_stage, stage_id)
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


## `stage` as the scene behind a line of fighters, here and on the results: sunk to dusk, its floor at FEET.
static func set_scene(stage: StageView, stage_id: String) -> void:
	stage.show_stage(stage_id)
	stage.scale = Vector2(2, 2)  # the fighters' own pixel size
	stage.position = Vector2(-StageView.SCREEN.x / 2.0, FEET - float(StageView.info(stage_id).geometry.main[1]) * 4.0)  # its painted floor (sim px, 2 to a StageView px) under their feet
	var dusk: float = DARKER.get(stage_id, DUSK)
	stage.modulate = Color(dusk, dusk, dusk)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
		_fighters[i].play("idle", _t + i * 11)  # out of step with each other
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
	var w: float = Tempest.pixels(_over, Vector2(mid + 14, 521), _tip, Tempest.CREAM, UNDER)
	Tempest.pixels(_over, Vector2(mid - 8 - w / 2.0, 521), "TIP", Tempest.GOLD, UNDER)


## Seat i's plaque: his fighter's name, his coin on its left end, his own name or level under it.
func _draw_plaque(i: int) -> void:
	var s: Dictionary = _seats[i]
	var tag: String = "cpu" if s.cpu else "P%d" % (i + 1)
	Tempest.nameplate(_over, Vector2(s.x, FEET), s.fighter, s.colour, tag)
	if s.words != tag:  # an unnamed player's "P2" is already on his coin
		Tempest.pixels(_over, Vector2(s.x, FEET + 52), String(s.words).to_upper(), Tempest.CREAM, UNDER)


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
