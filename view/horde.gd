class_name Horde
extends RefCounted
## The horde (the menu's Solo): one player with one stock against three CPUs with 99, who come back until the mode
## ends. KOs are counted from the "ko" events credited to him and stand top right. Hundred ends at GOAL KOs and the
## result is the time; Three minutes ends on the clock and the result is the KOs; Endless and Merciless end when he
## falls. The sim only ends a match with one fighter left, so the view ends this one by taking the CPUs' stocks away
## (heard): offline only, as training's damage is. view/solo_screen.gd hands it the events.

const MODES: PackedStringArray = ["hundred", "three", "endless", "merciless"]  # the keys of the records
const NAMES: PackedStringArray = ["Hundred", "Three minutes", "Endless", "Merciless"]
const GOAL := 100
const TIME := 10800  # Three minutes, in frames of fighting
const FOES := 3
const FOE_LIVES := 99
const FOE_START := 150  # % the CPUs start at
const OWN_START := 60  # Merciless: the CPUs start at 0 %, he at this

static var on := false
static var mode := "hundred"
static var fighter := ""
static var foes := PackedStringArray()
static var stage := ""
static var kos := 0
static var ended := false  # the match is decided: nothing more is counted, refilled or taken


static func begin(which: String, who: String, seed_value: int) -> void:
	SoloScreen.leave()
	on = true
	mode = which if which in MODES else MODES[0]
	fighter = who
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var others := PackedStringArray()
	for id in Ladder.roster():
		if id != who:
			others.append(id)
	if others.is_empty():
		others.append(who)
	others = Ladder.shuffled(others, rng)
	foes = PackedStringArray()
	for i in FOES:
		foes.append(others[i % others.size()])
	stage = StageView.IDS[rng.randi_range(0, StageView.IDS.size() - 1)]
	started()


## A new match: nothing counted yet.
static func started() -> void:
	kos = 0
	ended = false


static func setup() -> Dictionary:
	var picks: Array = [fighter]
	picks.append_array(Array(foes))
	return SoloScreen.match_of(picks, stage, [1, FOE_LIVES, FOE_LIVES, FOE_LIVES], TIME if mode == "three" else 0,
			[OWN_START, 0, 0, 0] if mode == "merciless" else [0, FOE_START, FOE_START, FOE_START])


## After a step: his KOs, and the end. He has fallen: one CPU is left, and wins. The goal or the clock is reached: no
## CPU is left, and he wins. The game steps on through the GAME beat and the results: what is decided stays (ended).
static func heard(sim: Sim, events: Array[Dictionary]) -> void:
	if ended:
		return
	for e in events:
		if e.get("type") == "ko" and e.get("attacker") == 0 and e.get("player") != 0:
			kos += 1
	var fallen: bool = sim.fighters[0].lives <= 0
	ended = fallen or (mode == "hundred" and kos >= GOAL) or sim.timed_out()
	if ended:
		for i in range(2 if fallen else 1, sim.fighters.size()):
			sim.fighters[i].lives = 0
	else:
		for i in range(1, sim.fighters.size()):
			sim.fighters[i].lives = FOE_LIVES  # they never run out, so Endless ends only when he falls


## The heading of a run that ended with his fall: its KOs. "" when he stood to the end (w: the sim's winner).
static func heading(w: int) -> String:
	return "%d KO%s" % [kos, "" if kos == 1 else "S"] if on and w > 0 else ""


static func corner() -> String:
	return "KOs %d" % kos


static func notes(summary: Dictionary) -> PackedStringArray:
	var title: String = NAMES[MODES.find(mode)]
	if mode == "hundred" and kos >= GOAL:
		return PackedStringArray(["%s: %d KOs in %s" % [title, GOAL, Records.clock(int(summary.get("frames", 0)))]])
	return PackedStringArray(["%s: %d KOs" % [title, kos]])
