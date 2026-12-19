class_name Music
extends Node
## The owner's music (2026-12-18: "Just make the swamp song the main title and have it keep playing."): one track,
## art/music/theme.ogg (made by tools/art/music/make_loops.py), plays from the title on and keeps playing, looping,
## through the menus, the fighter select and the matches, without restarting or switching. One player lives under the
## tree's root, so it plays on across a scene reload (main.gd _leave()); view/main.gd and the title call follow().
## Volumes (decision 127): the "Music" and "SFX" buses (default_bus_layout.tres, no effects on them), set by the
## pause panel's sliders through set_volume() and kept in user://audio.json.

const DIR := "res://art/music/"
const THEME := "theme"
const BUSES: PackedStringArray = ["Music", "SFX"]
const LEVEL_DB := -12.0  # the tracks are mastered loud; under the fight's sounds
const FADE_IN := 0.3  # s
const FADE_OUT := 1.5  # s
const KO_DUCK_DB := -10.0  # a KO dips the music under its blast. The adaptive music.gd has its own: take that file whole
const KO_HOLD := 0.5  # s at the bottom
const KO_BACK := 1.0  # s to come back
const VERSION := 1

static var path := "user://audio.json"  # tests point it elsewhere
static var unsaved := false  # a volume set with keep false, not yet written
static var _volumes: Dictionary = {}  # bus -> linear 0..1; {} until loaded
static var _player: Music = null

var now := ""  # the track playing or fading in; "" = silence
var _decks: Array[AudioStreamPlayer] = []  # two, to crossfade
var _gain := PackedFloat32Array([0.0, 0.0])
var _target := PackedFloat32Array([0.0, 0.0])
var _on := 0  # the deck playing `now`
var _lives := -1  # stocks left in the fight, to hear a KO; -1 = no fight
var _since_ko := 99.0  # s


static func follow(screen: String, sim: Sim, settled: int) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = Music.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	_player.play(THEME)
	var lives := -1
	if sim != null and screen == "fight":
		lives = 0
		for f: Fighter in sim.fighters:
			lives += maxi(f.lives, 0)
	if lives >= 0 and lives < _player._lives:
		_player._since_ko = 0.0
	_player._lives = lives


func _init() -> void:
	apply_volumes()
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Music"
		add_child(p)
		_decks.append(p)


func _ready() -> void:
	var id := now  # asked for before the player was in the tree
	now = ""
	play(id)


## Crossfades to this track ("" fades out).
func play(id: String) -> void:
	if id == now:
		return
	now = id
	_target[_on] = 0.0
	if id == "" or not is_inside_tree():
		return
	_on = 1 - _on
	_decks[_on].stream = load(DIR + id + ".ogg")  # imported with loop on
	_decks[_on].play()
	_gain[_on] = 0.0
	_target[_on] = 1.0


func _process(delta: float) -> void:
	_since_ko += delta
	var duck := KO_DUCK_DB * clampf(1.0 - (_since_ko - KO_HOLD) / KO_BACK, 0.0, 1.0)
	for k in _decks.size():
		var rate: float = delta / (FADE_IN if _target[k] > _gain[k] else FADE_OUT)
		_gain[k] = move_toward(_gain[k], _target[k], rate)
		_decks[k].volume_db = LEVEL_DB + duck + linear_to_db(maxf(_gain[k], 0.0001))
		if _gain[k] <= 0.0 and _decks[k].playing:
			_decks[k].stop()


## A bus's volume, 0 (off) to 1 (full), as saved.
static func get_volume(bus: String) -> float:
	apply_volumes()
	return float(_volumes.get(bus, 1.0))


## Sets a bus's volume, 0 to 1, and saves it. The pause panel's sliders call this.
static func set_volume(bus: String, linear: float, keep := true) -> void:
	apply_volumes()
	_volumes[bus] = clampf(linear, 0.0, 1.0)
	_apply(bus)
	if keep:
		save()
	else:
		unsaved = true


## Writes the volumes to `path`. The pause panel's drag saves once, when the panel closes (on the web each write syncs).
static func save() -> void:
	unsaved = false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": VERSION, "volumes": _volumes}))


## Loads the saved volumes once (no file or a bad one: full) and sets the buses. Sfx and the player call it.
static func apply_volumes() -> void:
	if not _volumes.is_empty():
		return
	for bus: String in BUSES:
		_volumes[bus] = 1.0
	var json := JSON.new()
	if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary \
			and json.data.get("version") == float(VERSION) and json.data.get("volumes") is Dictionary:
		for bus: String in BUSES:
			var v: Variant = json.data.volumes.get(bus)
			if v is float:
				_volumes[bus] = clampf(v, 0.0, 1.0)
	for bus: String in BUSES:
		_apply(bus)


static func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(_volumes[bus]), 0.0001)))
		AudioServer.set_bus_mute(i, float(_volumes[bus]) <= 0.0)
