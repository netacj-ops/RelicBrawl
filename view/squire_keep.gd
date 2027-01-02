class_name SquireKeep
extends RefCounted
## The Squire of each player here (user://squire.json: name -> {"paused", "squire": Squire.to_data()}), and the fight against one's
## own (`spar`, a solo mode of view/solo_screen.gd). He learns from the first player's offline fights with that fighter, and is saved
## when a match's results open. Online he does not learn: a rollback steps a frame more than once.

const LIVES := 3

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://squire.json"  # tests point it elsewhere
static var spar := false
static var _all: Dictionary = {}  # name -> Squire
static var _read := false
static var _foe: Squire = null    # the one on the other side: as he was when the fight began


## The first player's Squire, or null: he has chosen none.
static func mine() -> Squire:
	if not _read:
		load_file()
	return _all.get(Profile.name_of())


## A new one, from level 1: whoever he had is gone.
static func choose(who: String) -> void:
	mine()
	if _all.has(Profile.name_of()) or _all.size() < Records.NAMES_MAX:
		_all[Profile.name_of()] = Squire.new(who)
		save_file()


static func load_file() -> void:
	_read = true
	_all = {}
	if path == "" or not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	var raw: Variant = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null  # parse_string would print an error
	if not raw is Dictionary:
		DirAccess.copy_absolute(path, path + ".bad")  # the next match writes over it
		return
	for name: Variant in raw:
		var one: Variant = raw[name]
		var q: Squire = Squire.from_data(one.get("squire")) if one is Dictionary else null
		if q == null:
			DirAccess.copy_absolute(path, path + ".bad")
		elif name is String and _all.size() < Records.NAMES_MAX:
			q.paused = one.get("paused") is bool and one["paused"]
			_all[name] = q


static func save_file() -> bool:
	if path == "":
		return false
	var out := {}
	for name: String in _all:
		out[name] = {"paused": _all[name].paused, "squire": _all[name].to_data()}
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)  # whole first, then in the old one's place
	if file == null:
		return false
	var whole: bool = file.store_string(JSON.stringify(out))
	file.close()
	return whole and DirAccess.rename_absolute(path + ".tmp", path) == OK


## Before a step of an offline fight, `cpu`: the first seat is not a player's.
static func watch(sim: Sim, cpu: bool) -> void:
	var q: Squire = mine()
	if not cpu and q != null and sim.who(0) == q.fighter:
		q.learn(sim, 0)


## The Squire's input in a fight against him.
static func think(sim: Sim, seat: int) -> int:
	return _foe.think(sim, seat)


static func on_match_over(summary: Dictionary) -> void:
	if str(summary.get("solo", "")) in ["replay", "training"] or mine() == null:
		return
	save_file()


## The match to make (SoloScreen.setup). He fights as he was: what he learns from it counts from the next one.
static func setup() -> Dictionary:
	_foe = Squire.from_data(mine().to_data())
	return {"picks": PackedStringArray([mine().fighter, mine().fighter]), "stage": StageView.IDS[randi() % StageView.IDS.size()], "lives": PackedInt32Array([LIVES, LIVES])}
