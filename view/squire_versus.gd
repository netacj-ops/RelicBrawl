class_name SquireVersus
extends CanvasLayer
## Before a fight of Squire Conquest: his own Squire's card and the foe's, VS between, and over each whose he is. In the versus splash's place (view/main.gd).

signal done

const TALL := 372.0
const SIDES: Array[float] = [250.0, 710.0]
const FOOT := 498.0
const SLAM := 26
const TIME := 420

var wait := Ticker.new(Vector2(StageView.SCREEN.x / 2.0, 516.0))  # while the fighters are still being read (view/main.gd)
var _t := 0
var _cards: Array[SquireCard] = []
var _vs: Label


## `sides`: his and the foe's: {squire, name, look, colour, card, whose, record, says (SquireCard)}.
func _init(stage_id: String, sides: Array) -> void:
	layer = 10
	var storm := MenuStorm.new([480.0])
	add_child(storm)
	add_child(storm.front)
	add_child(CloseView.word(String(StageView.info(stage_id).get("name", stage_id)).to_upper(), 30, "metal", MapScreen.LABEL_X, 44.0))
	for i in 2:
		var s: Dictionary = sides[i]
		var card := SquireCard.new(s.squire, s.name, s.look, TALL, s.record)
		card.position = Vector2(roundf(SIDES[i] - card.size.x / 2.0), FOOT - TALL)
		card.says = s.says
		_cards.append(card)
		add_child(card)
		if s.name != "" and not s.card.is_empty():
			var his := PlayerCard.new(s.card, s.name, PlayerCard.MIDDLE, s.colour, false)
			his.position = Vector2(roundf(SIDES[i] - PlayerCard.MIDDLE.x / 2.0), 62.0)
			add_child(his)
		else:
			var words := Node2D.new()
			words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			words.draw.connect(func() -> void: CloseView.say(words, SIDES[i] - MapScreen._width(s.whose) / 2.0, 90.0, s.whose, Tempest.CREAM))
			add_child(words)
	_vs = CloseView.word("VS", 52, "metal", StageView.SCREEN.x / 2.0, 330.0, true)
	_vs.hide()
	add_child(_vs)
	wait.centred = true
	add_child(wait)


func _physics_process(_delta: float) -> void:
	_t += 1
	if _t == SLAM:
		_vs.show()
		Sfx.ui("versus_slam")
	elif _t == TIME:
		done.emit()
	if not Transition.reduced and _t <= SLAM:  # they slide in from their sides
		for i in 2:
			_cards[i].position.x = roundf(SIDES[i] - _cards[i].size.x / 2.0 + (-1.0 if i == 0 else 1.0) * 420.0 * pow(1.0 - minf(_t / 20.0, 1.0), 2.0))


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	if event is InputEventKey and event.physical_keycode == KEY_F11:
		return  # full screen, main.gd's
	if not event is InputEventJoypadButton or event.device in InputReader.seats:  # a new pad's first press goes on to main.gd, which seats it
		get_viewport().set_input_as_handled()
		done.emit()
	else:
		done.emit.call_deferred()
