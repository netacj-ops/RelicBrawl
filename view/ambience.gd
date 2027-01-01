class_name Ambience
extends Node
## Each map's own air (the owner, 2026-12-23: "Some maps need ambient sounds like crickets or something something.", "Whistling
## winds, stuff like that."): one quiet loop, art/sfx/own/air_<map>_0.ogg, and now and then a single far sound over it, a gull or
## an owl, air_<map>_call_<k>.ogg. Read with their map only, there only in an export (view/sfx.gd OWN), and a map without files is
## silent. view/main.gd owns one. It is heard while the fight steps, so a menu, a pause and the versus screen fade it out.

const ON := true  # the switch: false, and the game sounds as before
const BED_DB := -21.0  # every file is cut to the same loudness: this lays the loop under the music
const CALL_DB := -19.0
const DUCK_DB := -7.0  # under a knockout or a very heavy blow
const DUCK_S := 0.9
const HELD_S := 0.25  # this long without a step and it fades out
const FADE_IN := 0.6  # of the whole, a second
const FADE_OUT := 1.6
const CALL_S := Vector2(9.0, 24.0)  # seconds between two calls
const TAKES := 5

var _bed := AudioStreamPlayer.new()
var _call := AudioStreamPlayer.new()
var _calls: Array[AudioStream] = []
var _dice := RandomNumberGenerator.new()  # its own: the match's random numbers are never touched
var _level := 0.0  # 0 to 1
var _held := 0.0
var _duck := 0.0
var _wait := 0.0
var _last := -1


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # it fades out under a pause too
	_dice.randomize()
	for p: AudioStreamPlayer in [_bed, _call]:
		p.bus = &"SFX"
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # the web's Sample path cannot fade a loop smoothly
		add_child(p)


## Reads this map's files and lets the last map's go.
func show_map(id: String) -> void:
	_bed.stop()
	_call.stop()
	_bed.stream = null
	_call.stream = null
	_calls.clear()
	_level = 0.0
	_last = -1
	_wait = _dice.randf_range(CALL_S.x, CALL_S.y)
	if not ON:
		return
	var bed := "%sair_%s_0.ogg" % [Sfx.OWN_DIR, id]
	if ResourceLoader.exists(bed):
		_bed.stream = load(bed)
		if _bed.stream is AudioStreamOggVorbis:
			(_bed.stream as AudioStreamOggVorbis).loop = true
	for k in TAKES:
		var path := "%sair_%s_call_%d.ogg" % [Sfx.OWN_DIR, id, k]
		if ResourceLoader.exists(path):
			_calls.append(load(path))


## Once a fight step. quiet: something covers the fight.
func _t_step(events: Array[Dictionary], quiet: bool) -> void:
	if quiet:
		return
	_held = HELD_S
	for e in events:
		if e.type == "ko" or (e.type == "hit" and int(e.get("kb", 0)) >= Moments.DANGER_KB):
			_duck = DUCK_S


func _process(delta: float) -> void:
	if _bed.stream == null and _calls.is_empty():
		return
	_held = maxf(_held - delta, 0.0)
	_duck = maxf(_duck - delta, 0.0)
	_level = move_toward(_level, 1.0 if _held > 0.0 else 0.0, delta * (FADE_IN if _held > 0.0 else FADE_OUT))
	if _level <= 0.0:
		_bed.stop()
		_call.stop()
		return
	if _bed.stream != null and not _bed.playing:
		_bed.play(_dice.randf() * _bed.stream.get_length())  # no two matches open on the same gust
	var under: float = linear_to_db(_level) + DUCK_DB * clampf(_duck / 0.4, 0.0, 1.0)
	_bed.volume_db = BED_DB + under
	_call.volume_db = CALL_DB + under
	_wait -= delta
	if _wait <= 0.0:
		_wait = _dice.randf_range(CALL_S.x, CALL_S.y)
		if not _calls.is_empty():
			_last = Sfx.pick(_dice.randi() & 0xffff, _calls.size(), _last)
			_call.stream = _calls[_last]
			_call.play()


func step(events: Array[Dictionary], quiet: bool) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(events, quiet)
	preload("res://view/_probe.gd").add("ambience.step", Time.get_ticks_usec() - _t0)
