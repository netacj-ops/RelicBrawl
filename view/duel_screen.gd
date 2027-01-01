class_name DuelScreen
extends Menu.ListScreen
## The page before a fight for rating (net/rated.gd): both players' cards and, under each, what he wins and what he loses, as the room
## said it. Nobody is drawn into one: No is chosen first, and it is the answer of whoever goes back. View only: it says the answer.

signal answered(yes: bool)

const WORDS := {"duel": "One fight, three lives. What one loses, the other takes. Leaving is losing.",
	"ranked": "One fight, three lives, no dangers of the map. Leaving is losing."}
const CARD := Vector2(426, 104)
const AT: Array[float] = [44.0, 490.0]  # the two cards, mine first
const WIN_Y := 226.0
const LOSE_Y := 266.0

var _offer: Dictionary
var _foe := ""
var _wait := Ticker.new(Vector2(LABEL_X, 440.0))


## `people`: my entry and his, [seat, name, card] each (NetGame.room_cards with the ratings on); `inks` their player colours.
func _init(offer: Dictionary, people: Array, inks: Array[Color]) -> void:
	super(Rated.NAMES[offer.kind], "", true, 0.0)
	_offer = offer
	_foe = people[1][1]
	top = 346.0
	pitch = 44.0
	for i in 2:
		var card := PlayerCard.new(people[i][2], people[i][1], CARD, inks[i])
		card.position = Vector2(AT[i], 84.0)
		add_child(card)
	add_child(_wait)
	row("No", func() -> void: _go_back())
	row("I accept", _accept)
	back.connect(func() -> void: answered.emit(false))
	Sfx.ui("duel_offer")


func _accept() -> void:
	Sfx.ui("duel_accept")
	drop()
	row("Take it back", func() -> void: _go_back())
	link()
	band_to(rect_of(0), true)
	lines[0].grab_focus()
	_wait.say("Waiting for %s" % _foe)
	answered.emit(true)


func draw_head(_p: int) -> void:
	var sides: Array = [[_offer.me, _offer.win, _offer.lose], [_offer.them, _offer.lose, _offer.win]]
	for i in 2:
		var x: float = AT[i] + 20.0
		var who: PackedStringArray = ["If you win", "If you lose"] if i == 0 else ["If %s wins" % _foe, "If %s loses" % _foe]
		for of: Array in [[who[0], WIN_Y, sides[i][1], "+"], [who[1], LOSE_Y, -sides[i][2], ""]]:
			_pixels(x, of[1], of[0], QUIET)
			var end: float = _carve(x + _width(who[1]) + 22.0, of[1], str(maxi(sides[i][0] + of[2], 0)), 30, Tempest.PLAQUE_INK if of[2] > 0 else Tempest.CREAM)
			_pixels(end + 16.0, of[1], of[3] + str(of[2]), Tempest.CREAM)
	_pixels(LABEL_X, 312.0, WORDS[_offer.kind], Tempest.CREAM)
