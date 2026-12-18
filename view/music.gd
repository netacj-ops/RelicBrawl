class_name Music
extends Node
## The owner's music (decision 126): title_theme on the title and the menus, match_battle from GO, match_last_stock
## once any fighter is on his last life, silence at GAME. The tracks (art/music/*.ogg) are loops made by
## tools/art/music/make_loops.py. One player lives under the tree's root, so it plays on across a scene reload
## (main.gd _leave()); view/main.gd calls follow() every tick. The track is read from the sim's own state (start_wait,
## lives, winner()), never from events, and online a change waits until the frame that asked for it is confirmed, so
## a rollback that takes a KO back never flaps the music.
## Volumes (decision 127): the "Music" and "SFX" buses (default_bus_layout.tres, no effects on them), set by the
## pause panel's sliders through set_volume() and kept in user://audio.json.

const DIR := "res://art/music/"
const TITLE := "title_theme"
const BATTLE := "match_battle"
const LAST := "match_last_stock"
const MENUS: PackedStringArray = ["title", "menu", "fighters", "stages"]  # main.gd _top_screen() names with the title theme
const BUSES: PackedStringArray = ["Music", "SFX"]
const LEVEL_DB := -12.0  # the tracks are mastered loud; under the fight's sounds
const FADE_IN := 0.3  # s: GO lands on the battle track at once
const FADE_OUT := 1.5  # s
const VERSION := 1

static var path := "user://audio.json"  # tests point it elsewhere
static var _volumes: Dictionary = {}  # bus -> linear 0..1; {} until loaded
static var _player: Music = null

var now := ""  # the track playing or fading in; "" = silence
var _want := ""  # the track the state asks for, and the sim frame it first did
var _want_from := 0
var _decks: Array[AudioStreamPlayer] = []  # two, to crossfade
var _gain := PackedFloat32Array([0.0, 0.0])
var _target := PackedFloat32Array([0.0, 0.0])
var _on := 0  # the deck playing `now`


## The track for this screen and state; `held`: what plays now, kept on the controls screen (from the menu or a fight).
static func track(screen: String, sim: Sim, held: String) -> String:
	if screen in MENUS:
		return TITLE
	if screen == "controls" or sim == null:
		return held
	if sim.winner() != -1:
		return ""  # GAME, and the results after it
	var last := false
	for f: Fighter in sim.fighters:
		if f.start_wait > 0:
			return ""  # before GO
		last = last or f.lives == 1
	return LAST if last else BATTLE


## Every tick, from view/main.gd. `settled`: the newest sim frame no rollback can change (offline, sim.frame).
static func follow(screen: String, sim: Sim, settled: int) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = Music.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	_player.show_state(screen, sim, settled)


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


func show_state(screen: String, sim: Sim, settled: int) -> void:
	var want := track(screen, sim, now)
	var frame: int = sim.frame if sim != null else 0
	if want != _want or frame < _want_from:  # a new wish, or a new match
		_want = want
		_want_from = frame
	if _want != now and (screen in MENUS or _want_from <= settled):
		play(_want)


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
	for k in _decks.size():
		var rate: float = delta / (FADE_IN if _target[k] > _gain[k] else FADE_OUT)
		_gain[k] = move_toward(_gain[k], _target[k], rate)
		_decks[k].volume_db = LEVEL_DB + linear_to_db(maxf(_gain[k], 0.0001))
		if _gain[k] <= 0.0 and _decks[k].playing:
			_decks[k].stop()


## A bus's volume, 0 (off) to 1 (full), as saved.
static func get_volume(bus: String) -> float:
	apply_volumes()
	return float(_volumes.get(bus, 1.0))


## Sets a bus's volume, 0 to 1, and saves it. The pause panel's sliders call this.
static func set_volume(bus: String, linear: float) -> void:
	apply_volumes()
	_volumes[bus] = clampf(linear, 0.0, 1.0)
	_apply(bus)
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
