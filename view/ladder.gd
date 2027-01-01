class_name Ladder
extends RefCounted
## The ladder, Conquest on the screen (the menu's Conquest): the player's fighter meets every other fighter once, in the roster's order, then
## his own fighter in another colour. Two stocks each, the last foe three; stages drawn without repeats; the CPU as it
## is in any fight. Its state is the fight's index, the stocks lost and the frames fought. A lost fight is fought
## again. view/solo_screen.gd hands it the match's start, its events and its end; offline only.

const LIVES := 2
const LAST := 3  # the last foe's stocks: his own fighter

static var on := false
static var fighter := ""
static var foes := PackedStringArray()
static var stages := PackedStringArray()
static var index := 0  # the fight he is on
static var lost := 0  # stocks lost in the whole run, lost fights too
static var kos := 0  # the foes' stocks, lost fights too
static var frames := 0
static var cleared := false
static var _here := 0  # frames of the fight that runs, 0 once it is over
static var _lost_here := 0  # stocks lost in it
static var _next := false  # the last fight was won and another waits: the results say Next
static var _seed := 0


## Every fighter that can be picked, in the fighter select's order.
static func roster() -> PackedStringArray:
	var known: PackedStringArray = Sim.fighter_list()
	var out := PackedStringArray()
	for id in FighterSelect.GRID:
		if id in known:
			out.append(id)
	for id in known:
		if not id in out:
			out.append(id)
	return out


## `list` in an order drawn from `rng`.
static func shuffled(list: PackedStringArray, rng: RandomNumberGenerator) -> PackedStringArray:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: String = out[i]
		out[i] = out[j]
		out[j] = held
	return out


## A new run with `who`; `seed_value` draws the stages.
static func begin(who: String, seed_value: int) -> void:
	SoloScreen.leave()
	on = true
	fighter = who
	_seed = seed_value
	foes = PackedStringArray()
	for id in roster():
		if id != who:
			foes.append(id)
	foes.append(who)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	stages = shuffled(StageView.IDS, rng)
	index = 0
	lost = 0
	kos = 0
	frames = 0
	cleared = false
	_here = 0
	_lost_here = 0
	_next = false


## The fight he is on (SoloScreen.setup). After a cleared run: a new one with the same fighter.
static func setup() -> Dictionary:
	if cleared:
		begin(fighter, _seed + 1)
	# shortcut: more foes than stages repeats stages from the first, draw again per lap if the roster outgrows the maps
	return {"picks": PackedStringArray([fighter, foes[index]]), "stage": stages[index % stages.size()],
			"lives": PackedInt32Array([LIVES, LAST if index == foes.size() - 1 else LIVES])}


## A fight begins. One still running was started again from the pause: its time counts, and it costs a stock at least,
## so a restart before a fall gives no better run.
static func started() -> void:
	if _here > 0:
		frames += _here
		lost += 1 if _lost_here == 0 else 0
	_here = 0
	_lost_here = 0


static func heard(sim: Sim, events: Array[Dictionary]) -> void:
	for e in events:
		if e.get("type") == "ko" and e.get("player") == 0:
			lost += 1
			_lost_here += 1
		elif e.get("type") == "ko":
			kos += 1
	if sim.winner() == -1:  # the results' frames are not the fight's
		_here = maxi(sim.frame - (Sim.START_COUNT - Sim.GO_FRAMES), 0)  # without the countdown, as the summary's frames


static func on_match_over(summary: Dictionary) -> void:
	_here = 0
	_lost_here = 0
	frames += int(summary.get("frames", 0))
	var won: bool = int(summary.get("winner", -1)) == 0
	if won:
		index += 1
		cleared = index >= foes.size()
	_next = won and not cleared


## The last fight was won and the next waits a floor higher: the tower climbs to it (view/tower_screen.gd).
static func climbs() -> bool:
	return on and _next


static func next_label() -> String:
	return "Next" if _next else "Again"


static func corner() -> String:
	return "Conquest %d of %d" % [mini(index + 1, foes.size()), foes.size()]


static func notes() -> PackedStringArray:
	if cleared:
		return PackedStringArray(["Conquest cleared", "Fights won %d   Stocks lost %d   Time %s" % [foes.size(), lost, Records.clock(frames)]])
	return PackedStringArray(["Conquest: %d of %d won" % [index, foes.size()]])
