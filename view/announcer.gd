class_name Announcer
extends RefCounted
## The announcer (the owner, 2026-12-23): one line at a time, few of them: "Fight" at GO, "<name> wins" and "Perfect" at the
## results, "Decisive victory" with the rare finisher's words. The takes are art/sfx/own/say_<line>_0.wav, there only in an export
## as the fighters' sounds are; without them he is silent. His own volume is on the options (view/controls_screen.gd): all the
## way down is off.

const ON := true  # the switch: false, and nobody speaks
const BUS := &"Announcer"
const DB := -11.0  # his words over the music and beside GAME
const STALE_MS := 2500  # a line that had to wait longer is not said any more

static var last := ""  # the last line started (tests)
static var _takes := {}  # line -> its stream, null = none
static var _voice: AudioStreamPlayer = null
static var _wait: Array = []  # [line, when asked]: said one after the other


## Reads his lines with the fight's own sounds (view/moments.gd), so none stops the game when it is said.
static func warm() -> void:
	for line in PackedStringArray(["fight", "perfect", "decisive", "team_a", "team_b"]):
		has(line)
	for who in Sfx.FIGHTERS:
		has("win_" + who)


static func has(line: String) -> bool:
	if not _takes.has(line):
		var path := "%ssay_%s_0.wav" % [Sfx.OWN_DIR, line]
		_takes[line] = preload("res://view/_probe.gd").got(path) if ResourceLoader.exists(path) else null
	return _takes[line] != null


## Says a line, or lets it wait for the end of the one being said. False when there is no such line, or he is off.
static func _t_say(line: String) -> bool:
	if not ON or Music.get_volume(BUS) <= 0.0 or not has(line):
		return false
	if _speaks():
		_wait.append([line, Time.get_ticks_msec()])
	else:
		_start(line)
	return true


## A new fight, or back to the menu: what still waits is not said.
static func clear() -> void:
	_wait.clear()


static func _speaks() -> bool:
	return is_instance_valid(_voice) and (_voice.playing or not _voice.is_inside_tree())


static func _start(line: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not is_instance_valid(_voice):
		_voice = AudioStreamPlayer.new()
		_voice.bus = BUS
		_voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		_voice.process_mode = Node.PROCESS_MODE_ALWAYS
		_voice.volume_db = DB
		_voice.finished.connect(_next)
		tree.root.add_child.call_deferred(_voice)
	last = line
	_voice.stream = _takes[line]
	Music.under(_voice.stream.get_length())
	if _voice.is_inside_tree():
		_voice.play()
	else:
		_voice.play.call_deferred()


static func _next() -> void:
	while not _wait.is_empty():
		var one: Array = _wait.pop_front()
		if Time.get_ticks_msec() - int(one[1]) <= STALE_MS:
			_start(one[0])
			return


## The winner's lines at the results, as his screen comes up. `spotless`: he lost no life and took no damage.
static func _t_results(fighter: String, team: int, spotless: bool) -> void:
	say("win_" + fighter if team < 0 else "team_" + "ab"[team])
	if spotless:
		say("perfect")


static func results(fighter: String, team: int, spotless: bool) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_results(fighter, team, spotless)
	preload("res://view/_probe.gd").add("announcer.results", Time.get_ticks_usec() - _t0)


static func say(line: String) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_say(line)
	preload("res://view/_probe.gd").add("announcer.say", Time.get_ticks_usec() - _t0)
	return _r
