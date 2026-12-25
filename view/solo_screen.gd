class_name SoloScreen
extends Menu.ListScreen
## Solo (the menu's Solo): things to do alone, a plain list. The fighter to play (left and right change him), then the ladder (view/ladder.gd),
## the four hordes (view/horde.gd) and the trials (view/trials.gd). A pick readies its mode and emits `play`.
## Its static half is what view/main.gd asks while a solo match runs: which mode is on (kind), the match to make
## (setup), and the hooks for its start, its events and its end. Offline only.

signal play

const SAID: PackedStringArray = ["Left and right change your fighter", "Every fighter in turn, one after the other", "One stock. Knock out a hundred as fast as you can",
	"One stock, three minutes. As many knockouts as you can", "One stock against foes who never stop coming", "You begin hurt, they begin fresh. See how long you last",
	"Set fights, each with rules of its own"]  # a line's note at the foot

static var fighter := ""  # the fighter last played here


var _roster: PackedStringArray = Ladder.roster()


func _init() -> void:
	if not fighter in _roster:
		fighter = _roster[0]
	super("SOLO", fighter)
	row("Fighter: " + FighterSelect.shown(fighter), _step.bind(1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its two arrows take the clicks
	row("Ladder", func() -> void:
		Ladder.begin(fighter, randi())
		play.emit())
	for k in Horde.MODES.size():
		row(Horde.NAMES[k], func() -> void:
			Horde.begin(Horde.MODES[k], fighter, randi())
			play.emit())
	row("Trials", func() -> void: Menu.over(self, _trials()))


## The fighter d places on in the roster.
func _step(d: int) -> void:
	fighter = _roster[posmod(_roster.find(fighter) + d, _roster.size())]
	lines[0].text = "Fighter: " + FighterSelect.shown(fighter)
	stand(fighter)
	lines[0].grab_focus.call_deferred()  # a click beside a button drops the focus
	_canvas.queue_redraw()


func draw_head(_p: int) -> void:
	_pixels(LABEL_X, mark_y, SAID[chosen], Tempest.CREAM)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	if k > 0:
		super(k, r, on)
		return
	draw_label(r, "Fighter", on, lines[0].grab_focus.call_deferred)
	draw_value(r, 240.0, FighterSelect.shown(fighter), 28, on, _step)


func step_line(k: int, d: int) -> bool:
	if k == 0:
		Tempest.Sound.play("move")
		_step(d)
	return k == 0


func _trials() -> Menu.ListScreen:
	var list := TrialList.new()
	list.play.connect(play.emit)
	return list


## The trials: a line each, its fighter and its words; a cleared one says so.
class TrialList extends Menu.ListScreen:
	signal play

	var _done: Array = Records.read()["trials"]

	func _init() -> void:
		super("TRIALS", "")
		pitch = 50.0
		for t in Trials.list():
			var id: String = t["id"]
			row("%s: %s%s" % [FighterSelect.shown(t["fighter"]), t["words"], "   (cleared)" if id in _done else ""], func() -> void:
				Trials.begin(id)
				play.emit())

	func who_of(k: int) -> String:
		return Trials.list()[k]["fighter"]

	func draw_line(k: int, r: Rect2, on: bool) -> void:
		var t: Dictionary = Trials.list()[k]
		var cleared: bool = t["id"] in _done
		_pixels(LABEL_X, r.get_center().y, FighterSelect.shown(t["fighter"]), Tempest.PLAQUE_INK if on else QUIET)
		draw_word(r, t["words"], 22, Tempest.PLAQUE_INK if on or cleared else Tempest.CREAM, 200.0, 560.0)
		if cleared:
			for ink: Array in [[1.5, UNDER], [0.0, Tempest.PLAQUE_INK]]:  # a tick in the small letters' dots
				for k in 8:
					var at := Vector2(592.0 + 1.5 * k, roundf(r.get_center().y) + 1.5 * (k if k < 3 else 4 - k))
					_canvas.draw_rect(Rect2(at, Vector2(1.5, 4.5)).grow(ink[0]), ink[1])


## "" | "ladder" | "horde" | "trial": the solo mode that is on (the match summary's "solo").
static func kind() -> String:
	return "ladder" if Ladder.on else ("horde" if Horde.on else ("trial" if Trials.on else ""))


## May he change his fighter on the results? A horde, and a ladder he has cleared: the next match is a new run. A trial
## names its fighter, and a ladder half climbed is climbed by one.
static func can_change() -> bool:
	return Horde.on or (Ladder.on and Ladder.cleared)


## The same mode again from its start, with `who`.
static func change(who: String) -> void:
	fighter = who
	if Horde.on:
		Horde.begin(Horde.mode, who, randi())
	else:
		Ladder.begin(who, randi())


static func leave() -> void:
	Ladder.on = false
	Horde.on = false
	Trials.on = false


## A solo match: each seat's fighter (the player first, the rest CPUs), the stage, each seat's stocks, and the rules
## in MatchRules.to_dict()'s spelling (core/match_rules.gd): the most stocks, the time in frames of fighting, the %
## each seat starts at, the launch rate.
static func match_of(picks: Array, stage: String, lives: Array, time := 0, start: Array = [], launch := 100) -> Dictionary:
	return {"picks": PackedStringArray(picks), "stage": stage, "lives": PackedInt32Array(lives),
			"rules": {"lives": lives.max(), "time": time, "start": start.map(func(v: Variant) -> int: return int(v)), "launch": launch}}


## The match to make now, or {} when no solo mode is on.
static func setup() -> Dictionary:
	match kind():
		"ladder":
			return Ladder.setup()
		"horde":
			return Horde.setup()
		"trial":
			return Trials.setup()
	return {}


## A new sim was made for the match: each seat's own stocks (the sim's rules know one number for all).
static func started(sim: Sim) -> void:
	var s: Dictionary = setup()
	if s.is_empty():
		return
	var lives: PackedInt32Array = s["lives"]
	for i in mini(lives.size(), sim.fighters.size()):
		sim.fighters[i].lives = lives[i]
	if Ladder.on:
		Ladder.started()
	Horde.started()


## After a step, with its events.
static func heard(sim: Sim, events: Array[Dictionary]) -> void:
	if Ladder.on:
		Ladder.heard(sim, events)
	elif Horde.on:
		Horde.heard(sim, events)


## The HUD's top right corner, or "".
static func corner() -> String:
	return Ladder.corner() if Ladder.on else (Horde.corner() if Horde.on else "")


## The match is over (view/records.gd calls this first): the ladder moves on.
static func on_match_over(summary: Dictionary) -> void:
	if Ladder.on:
		Ladder.on_match_over(summary)


## Lines for the results of the match just over.
static func notes(summary: Dictionary) -> PackedStringArray:
	match kind():
		"ladder":
			return Ladder.notes()
		"horde":
			return Horde.notes(summary)
		"trial":
			return Trials.notes(summary)
	return PackedStringArray()


## What the results' first button says: Next between the ladder's fights, else Again.
static func next_label() -> String:
	return Ladder.next_label() if Ladder.on else "Again"
