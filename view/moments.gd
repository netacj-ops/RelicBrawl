class_name Moments
extends RefCounted
## The match's big moments, each with a sound of its own that grows with what hangs on it (the owner, 2026-12-23: "More dynamic
## audio for wins, matches beginning, things important things happening in the game"). The takes are art/sfx/own/big_<name>_<k>.wav,
## there only in an export as the fighters' own are (view/sfx.gd OWN). Without a name's files play() is false and today's sound
## stays; Sfx.ui() asks here first, so the count, GO, GAME, the versus slam and the results need no other call.
## Effects owns one (Effects.moments) and view/main.gd feeds it each step; at most one moment a step, the first of ORDER.

const ON := true  # the switch: false, and the game sounds as before
## dB over Sfx.UI_DB, the one table of levels: each file is as loud as it can be, so these are what big.py prints for the level wanted at the ear.
const DB := {"versus_slam": 9.0, "count_3": 2.5, "count_2": 2.0, "count_1": 3.0, "count_go": 7.0, "count_go_last": 5.5,
		"mood_crowd": -3.0, "mood_wind": -3.0, "mood_storm": -3.0, "first": 2.5, "danger": 8.0, "heart": -3.5, "last_stock": 0.0, "comeback": -3.0,
		"double": 8.5, "lead": -2.5, "sudden": 3.5, "shield_break": 2.0, "counter": -7.0, "aura": -3.0,
		"game": 5.5, "results_reveal": 3.0, "tally": -4.5, "record": -10.0, "draw": -5.0, "win": 0.0, "rematch": -1.0, "ready": 3.0, "pick": -0.5, "join": -7.5,
		"glass": 10.5, "decisive": 4.5}  # the last two: the rare finisher's, the wet blow on the screen, then, after a hush, its words
const ORDER: PackedStringArray = ["double", "comeback", "last_stock", "lead", "shield_break", "danger", "counter", "aura", "first"]
const DIPS: PackedStringArray = ["double", "comeback", "last_stock", "lead", "shield_break", "danger"]  # the music steps back a little for these
const VOICES := 6
const PITCH := 0.01  # ± a play's pitch: some are tuned to the music
const LEVEL_DB := 0.7
const STORMS: PackedStringArray = ["swamp", "causeway", "harlech"]  # the maps with rain; the Colosseum has its crowd, the rest the wind
const DANGER_KB := 120  # launched this hard ...
const DANGER_PCT := 100000  # ... at this damage: it may well kill
const EVERY := 90  # frames between two of the same small moment
const TOGETHER := 20  # frames: two knockouts this near are a double
const BEHIND := 2  # stocks he was behind before he drew level: a comeback
const HEART_PCT := 100000  # a duel's last stock, hurt this much, beats
const HEART_EVERY := 66

static var last := ""  # the last one started (tests)
static var _takes := {}  # name -> its streams
static var _had := {}  # name -> the take it last had
static var _voices: Array[AudioStreamPlayer] = []
static var _next := 0

var quiet := false  # behind the versus screen or a menu: nothing in the fight is heard
var _wait: Array[Dictionary] = []  # online, events whose frame is not confirmed yet
var _at := {}  # name -> the frame it last came
var _ko_at := -1000
var _ko_who := -1
var _worst := PackedInt32Array()  # each fighter's most stocks behind
var _leader := -1
var _auras := {}  # fighter -> the lives he had when his aura came: once a life
var _aura_from := {}  # fighter -> the frame he was first seen with it: online it counts once that is confirmed, a rollback may take it back


## Reads every take once, with the fight's own sounds, so none stops the game at its first play.
func _init() -> void:
	for name: String in DB if ON else {}:
		if not name in ["win", "pick"]:
			takes(name)
	for who in Sfx.FIGHTERS if ON else PackedStringArray():
		takes("win_" + who)
		takes("pick_" + who)
	Announcer.warm()


## Plays a moment's sound; false when it has no files. Any screen can call it, as Sfx.ui().
static func _t_play(name: String, db := 0.0) -> bool:
	if not ON or not Sfx.UI_SOUNDS:
		return false
	var a := takes(name)
	var tree := Engine.get_main_loop() as SceneTree
	if a.is_empty() or tree == null:
		return false
	if _voices.is_empty() or not is_instance_valid(_voices[0]):
		_voices.clear()
		for k in VOICES:
			var made := AudioStreamPlayer.new()
			made.bus = &"SFX"
			made.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			made.process_mode = Node.PROCESS_MODE_ALWAYS
			tree.root.add_child.call_deferred(made)
			_voices.append(made)
	for k in VOICES:  # a free voice first, else the oldest
		if not _voices[_next].playing:
			break
		_next = (_next + 1) % VOICES
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	var take := Sfx.pick(randi() & 0xffff, a.size(), int(_had.get(name, -1)))
	_had[name] = take
	p.stream = a[take]
	p.pitch_scale = 1.0 + randf_range(-PITCH, PITCH)
	p.volume_db = Sfx.UI_DB + float(DB.get(name, DB.get(name.get_slice("_", 0), 0.0))) + db + randf_range(-LEVEL_DB, LEVEL_DB)
	last = name
	if name in DIPS or name.begins_with("win_"):
		Music.dip()
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()
	return true


static func _t_takes(name: String) -> Array:
	if not _takes.has(name):
		var file := name.replace("_3", "_three").replace("_2", "_two").replace("_1", "_one")  # tools/art/sfx/own_sounds.sh takes no digit but the take's
		_takes[name] = range(Sfx.TAKES).map(func(k: int) -> String: return "%sbig_%s_%d.wav" % [Sfx.OWN_DIR, file, k]) \
				.filter(func(path: String) -> bool: return ResourceLoader.exists(path)).map(func(path: String) -> AudioStream: return preload("res://view/_probe.gd").got(path))
	return _takes[name]


## The map's own air as a match opens.
static func mood(stage: String) -> String:
	return "mood_crowd" if stage == "colosseum" else ("mood_storm" if stage in STORMS else "mood_wind")


func clear() -> void:
	_wait.clear()
	_at.clear()
	_worst.clear()
	_auras.clear()
	_aura_from.clear()
	_leader = -1
	_ko_at = -1000


## Online: the keys of events a rollback showed but did not make again.
func withdraw(keys: Array) -> void:
	_wait = _wait.filter(func(e: Dictionary) -> bool: return not keys.has(e.key))


## Once a sim step, after Effects.step(): this step's events (online each once) and the sim after it.
func _t_heard(events: Array[Dictionary], sim: Sim, stage: String, confirmed := FightCamera.OFFLINE) -> void:
	var now: Array[Dictionary] = []
	for e in _wait:  # one step after its frame was confirmed: the rollback that confirmed it may have withdrawn it
		if e.ok:
			now.append(e.e)
	_wait = _wait.filter(func(e: Dictionary) -> bool: return not e.ok)
	for e in _wait:
		e.ok = int(e.e.get("f", 0)) <= confirmed
	for e in events:
		if e.get("key") == null or e.type == "ko":  # offline, or a KO: that comes once confirmed
			now.append(e)
		else:
			_wait.append({"e": e, "key": e.key, "ok": false})
	if quiet:
		return
	if not _at.has("mood") and sim.start_left > 0:
		_at["mood"] = sim.frame
		play(mood(stage))
	var found := {}
	for e in now:
		_event(e, sim, found)
	if sim.winner() != -1:  # the end has its own
		return
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.lives <= 0 or not Combat.aura(f.percent, f._t):
			_aura_from.erase(i)
		elif int(_auras.get(i, -1)) != f.lives and int(_aura_from.get_or_add(i, sim.frame)) <= confirmed:
			_auras[i] = f.lives
			found["aura"] = true
	if found.has("line_next"):
		Sfx.ui("line_next")  # art/sfx/ui, with its level in the file
	for name in ORDER:
		if found.has(name):
			if sim.frame - int(_at.get(name, -EVERY)) >= EVERY:
				_at[name] = sim.frame
				play(name)
			break
	if found.has("first"):  # only ever the first, even when a bigger one was heard instead
		_at["first"] = sim.frame
	if _beats(sim) and sim.frame - int(_at.get("heart", -HEART_EVERY)) >= HEART_EVERY:
		_at["heart"] = sim.frame
		play("heart")


func _event(e: Dictionary, sim: Sim, found: Dictionary) -> void:
	match String(e.type):
		"hit":
			if int(e.get("damage", 0)) > 0 and not _at.has("first"):
				found["first"] = true
			var t: int = int(e.target)
			if int(e.get("kb", 0)) >= DANGER_KB and t < sim.fighters.size() and sim.fighters[t].percent >= DANGER_PCT:
				found["danger"] = true
		"shield_break", "counter":
			found[e.type] = true
		"next":  # the next of a Blood Oath line steps in
			found["line_next"] = true
		"ko":
			_ko(e, sim, found)


func _ko(e: Dictionary, sim: Sim, found: Dictionary) -> void:
	var who: int = int(e.player)
	var by: int = int(e.get("attacker", -1))
	if who != _ko_who and sim.frame - _ko_at <= TOGETHER:
		found["double"] = true
	_ko_at = sim.frame
	_ko_who = who
	if sim.rules.mode == MatchRules.Mode.TIME:
		var top: int = -1
		var best := -(1 << 30)
		for i in sim.score.size():
			if sim.score[i] > best:
				best = sim.score[i]
				top = i
			elif sim.score[i] == best:
				top = -1  # shared: nobody leads
		if top >= 0:
			if _leader >= 0 and top != _leader:
				found["lead"] = true
			_leader = top
		return
	if sim.start_lives > 1 and sim.fighters[who].lives == 1:
		found["last_stock"] = true
	_worst.resize(sim.fighters.size())
	var most: int = 0
	for f: Fighter in sim.fighters:
		most = maxi(most, f.lives)
	for i in _worst.size():
		_worst[i] = maxi(_worst[i], most - sim.fighters[i].lives)
	if by >= 0 and by < _worst.size() and _worst[by] >= BEHIND and sim.fighters[by].lives == most:
		found["comeback"] = true
		_worst[by] = 0


## A duel in which somebody hurt fights on his last stock.
static func _beats(sim: Sim) -> bool:
	var left: Array = sim.fighters.filter(func(f: Fighter) -> bool: return f.lives > 0)
	return left.size() == 2 and sim.start_lives > 1 and sim.rules.mode != MatchRules.Mode.TIME \
			and left.any(func(f: Fighter) -> bool: return f.lives == 1 and f.percent >= HEART_PCT)


func heard(events: Array[Dictionary], sim: Sim, stage: String, confirmed := FightCamera.OFFLINE) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_heard(events, sim, stage, confirmed)
	preload("res://view/_probe.gd").add("moments.heard", Time.get_ticks_usec() - _t0)


static func play(name: String, db := 0.0) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_play(name, db)
	preload("res://view/_probe.gd").add("moments.play", Time.get_ticks_usec() - _t0)
	return _r


static func takes(name: String) -> Array:
	var _t0 := Time.get_ticks_usec()
	var _r: Array = _t_takes(name)
	preload("res://view/_probe.gd").add("moments.takes", Time.get_ticks_usec() - _t0)
	return _r
