class_name SoloScreen
extends Menu.ListScreen
## Conquest (the menu's Conquest): the fighter to play (left and right change him), Start, and his best run. The run is view/ladder.gd's;
## in the code and in the records it is the ladder. Start readies it and emits `play`.
## Its static half is what view/main.gd asks while a solo match runs: whether one is on (kind), the match to make
## (setup), and the hooks for its start, its events and its end. Offline only.

signal play

const SAID: PackedStringArray = ["Left and right change your fighter", "Every fighter in turn, one after the other"]  # a line's note at the foot
const BEST := {"Best time": 250.0, "Stocks lost": 290.0}  # the rows of the chosen fighter's best run

static var fighter := ""  # the fighter last played here


var _roster: PackedStringArray = Ladder.roster()


func _init() -> void:
	Packs.hurry(TowerScreen.PACK)
	if not fighter in _roster:
		fighter = _roster[0]
	super("CONQUEST", fighter)
	row("Fighter: " + FighterSelect.shown(fighter), _step.bind(1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its two arrows take the clicks
	row("Start", func() -> void:
		Ladder.begin(fighter, randi())
		play.emit())


## The fighter d places on in the roster.
func _step(d: int) -> void:
	fighter = _roster[posmod(_roster.find(fighter) + d, _roster.size())]
	lines[0].text = "Fighter: " + FighterSelect.shown(fighter)
	stand(fighter)
	lines[0].grab_focus.call_deferred()  # a click beside a button drops the focus
	_canvas.queue_redraw()


func draw_head(_p: int) -> void:
	_pixels(LABEL_X, mark_y, SAID[chosen], Tempest.CREAM)
	var best: Array = best_of(fighter)
	for i in BEST.size():
		_pixels(LABEL_X, BEST.values()[i], BEST.keys()[i], QUIET)
		_carve(240.0, BEST.values()[i], best[i], 24, Tempest.CREAM)


## The best run with `who`, in BEST's order; dashes before he has cleared one.
static func best_of(who: String) -> Array:
	var best: Variant = Records.read()["ladder"].get(who)
	return ["-", "-"] if best == null else [Records.clock(int(best["frames"])), str(int(best["stocks_lost"]))]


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


## "", "ladder", "spar" (view/squire_keep.gd) or "climb" (view/squire_climb.gd): the solo mode that is on (the match summary's "solo").
static func kind() -> String:
	return "ladder" if Ladder.on else ("spar" if SquireKeep.spar else ("climb" if SquireClimb.on else ""))


## May he change his fighter on the results? Only once the ladder is cleared: the next match is a new run, and one
## half climbed is climbed by one.
static func can_change() -> bool:
	return Ladder.on and Ladder.cleared


## A new run with `who`.
static func change(who: String) -> void:
	fighter = who
	Ladder.begin(who, randi())


static func leave() -> void:
	Ladder.on = false
	SquireKeep.spar = false
	if SquireClimb.on:
		SquireClimb.now.leave()


## The match to make now, or {} when no solo mode is on: each seat's fighter (the player first, the rest CPUs), the
## stage and each seat's stocks.
static func setup() -> Dictionary:
	return Ladder.setup() if Ladder.on else (SquireKeep.setup() if SquireKeep.spar else (SquireClimb.now.setup() if SquireClimb.on else {}))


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


## After a step, with its events.
static func heard(sim: Sim, events: Array[Dictionary]) -> void:
	if Ladder.on:
		Ladder.heard(sim, events)


## The HUD's top right corner, or "".
static func corner() -> String:
	if SquireClimb.on:
		return "%s, level %d" % [SquireClimb.whose(SquireClimb.now.foe), SquireClimb.now.foe.level]
	return Ladder.corner() if Ladder.on else ("Your Squire, level %d" % SquireKeep.mine().level() if SquireKeep.spar else "")


## The match is over (view/records.gd calls this first): the ladder moves on.
static func on_match_over(summary: Dictionary) -> void:
	if Ladder.on:
		Ladder.on_match_over(summary)
	elif SquireClimb.on:
		SquireClimb.now.finish(int(summary.get("winner", -1)) == 0)


## Lines for the results of the match just over.
static func notes(_summary: Dictionary) -> PackedStringArray:
	return Ladder.notes() if Ladder.on else PackedStringArray([" "] if SquireClimb.on else [])  # the climb's comes with the server's answer (main.gd _solo_results)


## What the results' first button says: Next between the ladder's fights, else Again.
static func next_label() -> String:
	return Ladder.next_label() if Ladder.on else ("Next" if SquireClimb.on else "Again")
