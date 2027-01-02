class_name SquireKeep
extends RefCounted
## The Squire of each player here (user://squire.json: name -> {"paused", "squire": Squire.to_data()}), and the fight against one's
## own (`spar`, a solo mode of view/solo_screen.gd). Who has none gets one by himself: the fighter of the first fight he finishes, which
## he has watched already. He learns from every fight of the first player's with that fighter, and is saved when its results open or it
## is left. Online he looks at the confirmed frames alone, on a sim of his own.

const LIVES := 3
const NEWS := "squire_"  # and which of SquireCard.METALS: a new metal, among what was just won (Rarity.Won)

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://squire.json"  # tests point it elsewhere
static var spar := false
static var _all: Dictionary = {}  # name -> Squire
static var _read := false
static var _new: Squire = null    # of a player who has none, until his first fight is over
static var _news := false         # he has learned since he was saved
static var _shadow: Sim = null    # the online fight as it is certain
static var _online: Rollback = null
static var _seat := -1             # whose fight he watches now
static var _foe: Squire = null    # the one on the other side: as he was when the fight began


## The first player's Squire, or null: he has chosen none.
static func mine() -> Squire:
	if not _read:
		load_file()
	var name: String = Profile.name_of()
	if name != Records.NOBODY and not _all.has(name) and _all.has(Records.NOBODY):
		moved(Records.NOBODY, name)  # the first name he takes keeps what he had before, as Records.entry does
	return _all.get(name)


## The player `from` is called `to` from now on (Profile.rename), and keeps his Squire.
static func moved(from: String, to: String) -> void:
	if not _read:
		load_file()
	if _all.has(from):
		_all[to] = _all[from]
		_all.erase(from)
		save_file()


## A new one, from level 1: whoever he had is gone.
static func choose(who: String) -> void:
	mine()
	if _all.has(Profile.name_of()) or _all.size() < Records.NAMES_MAX:
		var new := Squire.new(who)
		var old: Squire = _all.get(Profile.name_of())
		if old != null:  # his place among the others stays his player's
			new.open = old.open
			new.rev = old.rev
			new.stood = old.stood
			new.seen = old.seen
		_all[Profile.name_of()] = new
		save_file()


## `q` from his player's other device takes this one's place; who calls it saves.
static func take(q: Squire) -> void:
	_all[Profile.name_of()] = q


## A fight is watched now.
static func busy() -> bool:
	return _seat >= 0


static func load_file() -> void:
	_read = true
	_all = {}
	_new = null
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
			q.open = not (one.get("open") is bool) or one["open"]
			q.rev = MatchRules._int(one.get("rev"), 0, 0, 1 << 31)
			q.sent = MatchRules._int(one.get("sent"), 0, 0, 1 << 32)
			var seen: Variant = one.get("seen")
			for id: Variant in seen.keys().slice(0, 100) if seen is Dictionary else []:
				if str(id).is_valid_int():
					q.seen[int(id)] = MatchRules._int(seen[id], 1, 1, 1 << 30)
			var stood: Variant = one.get("stood")
			if stood is Array and stood.size() == 3:
				q.stood = Vector3i(MatchRules._int(stood[0], 0, 0, 1 << 30), MatchRules._int(stood[1], 0, 0, 1 << 30), MatchRules._int(stood[2], 0, 0, 1 << 30))
			_all[name] = q


static func save_file() -> bool:
	_news = false
	if path == "":
		return false
	var out := {}
	for name: String in _all:
		var q: Squire = _all[name]
		out[name] = {"paused": q.paused, "squire": q.to_data(), "open": q.open, "rev": q.rev, "sent": q.sent, "stood": [q.stood.x, q.stood.y, q.stood.z], "seen": q.seen}
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)  # whole first, then in the old one's place
	if file == null:
		return false
	var whole: bool = file.store_string(JSON.stringify(out))
	file.close()
	return whole and DirAccess.rename_absolute(path + ".tmp", path) == OK


## Before a step of an offline fight: what the player at `seat` does. view/main.gd asks it for no CPU's seat and no replay.
static func watch(sim: Sim, seat := 0) -> void:
	var q: Squire = mine()
	if q == null:
		if _new == null or (sim.frame <= Sim.START_COUNT and _new.fighter != sim.who(seat)):
			_new = Squire.new(sim.who(seat))
		q = _new
	if sim.who(seat) == q.fighter and not q.paused:
		q.learn(sim, seat)
		if spar and _online == null and _foe != null:  # his own choices teach him what works: no style, no level, and not before the next fight
			_foe._book = q
			_foe.learn(sim, 1 - seat, true)
		_seat = seat
		_news = _news or q != _new


## After a tick of an online fight: the frames that are certain by now, each once. The session's sim is only read.
static func watch_online(s: Rollback) -> void:
	if s != _online:
		_online = s
		_shadow = Sim.new(s.sim.fighters.size(), 1, s.sim.start_lives, s.sim.tuning, s.sim.moves, s.sim.fighter_names, s.sim.stage.id, s.sim.time_frames, s.sim.rules)
		_shadow.frame = -1
	var to: int = mini(s.confirmed() + 1, s.sim.frame - 1)
	if s._dirty >= 0:
		to = mini(to, s._dirty)
	for f in range(maxi(_shadow.frame + 1, s.sim.frame - Rollback.RING), to + 1):
		_shadow.load_state(s._states[f % Rollback.RING])
		watch(_shadow, s.local)


## The fight is left, or the window: nothing he has learned is lost.
static func leave() -> void:
	_online = null
	_shadow = null
	_seat = -1
	if _news:
		save_file()


## The Squire's input in a fight against him.
static func think(sim: Sim, seat: int) -> int:
	return (SquireClimb.now.table if SquireClimb.on else _foe).think(sim, seat)


static func on_match_over(summary: Dictionary) -> void:
	if str(summary.get("solo", "")) == "replay":
		return
	if mine() == null and _new != null and _new.learned > 0 and _all.size() < Records.NAMES_MAX:
		_all[Profile.name_of()] = _new
		_news = true
	_new = null
	var q: Squire = mine()
	var seats: Array = summary.get("seats", [])
	if q != null and _seat >= 0 and _seat < seats.size() and seats[_seat]["fighter"] == q.fighter and str(summary.get("solo", "")) != "training":
		q.count_fight(seats[_seat]["won"], seats.filter(func(s: Dictionary) -> bool: return not s["won"]).map(func(s: Dictionary) -> String: return s["fighter"]))
		_news = true
		if SquireCard.metal(q.level()) > SquireCard.metal(q.told):
			Records.gained.append(NEWS + str(SquireCard.metal(q.level())))
		q.told = q.level()
	_seat = -1
	if _news:
		save_file()


## The match to make (SoloScreen.setup). He fights as he was: what he learns from it counts from the next one.
static func setup() -> Dictionary:
	_foe = Squire.from_data(mine().to_data())
	return {"picks": PackedStringArray([mine().fighter, mine().fighter]), "stage": StageView.IDS[randi() % StageView.IDS.size()], "lives": PackedInt32Array([LIVES, LIVES])}
