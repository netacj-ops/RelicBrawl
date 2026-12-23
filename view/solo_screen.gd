class_name SoloScreen
extends Menu.ListScreen
## Solo (the menu's Solo): things to do alone, a plain list. The fighter to play, then the ladder (view/ladder.gd),
## the four hordes (view/horde.gd) and the trials (view/trials.gd). A pick readies its mode and emits `play`.
## Its static half is what view/main.gd asks while a solo match runs: which mode is on (kind), the match to make
## (setup), and the hooks for its start, its events and its end. Offline only.

signal play

static var fighter := ""  # the fighter last played here


func _init() -> void:
	super("SOLO")
	var roster: PackedStringArray = Ladder.roster()
	if not fighter in roster:
		fighter = roster[0]
	var who: Button = row("Fighter: " + FighterSelect.shown(fighter))
	who.pressed.connect(func() -> void:
		fighter = roster[(roster.find(fighter) + 1) % roster.size()]
		who.text = "Fighter: " + FighterSelect.shown(fighter))
	row("Ladder", func() -> void:
		Ladder.begin(fighter, randi())
		play.emit())
	for k in Horde.MODES.size():
		row(Horde.NAMES[k], func() -> void:
			Horde.begin(Horde.MODES[k], fighter, randi())
			play.emit())
	row("Trials", func() -> void: Menu.over(self, _trials()))
	row("Back", back.emit)


## The trials' list: a row each, its fighter and its words; a cleared one says so.
func _trials() -> Menu.ListScreen:
	var list := Menu.ListScreen.new("TRIALS")
	var done: Array = Records.read()["trials"]
	for t in Trials.list():
		var id: String = t["id"]
		list.row("%s: %s%s" % [FighterSelect.shown(t["fighter"]), t["words"], "   (cleared)" if id in done else ""], func() -> void:
			Trials.begin(id)
			play.emit())
	list.row("Back", list.back.emit)
	return list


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
