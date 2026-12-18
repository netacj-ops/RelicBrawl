class_name Sfx
extends Node
## The fight's sounds (fable-refine; the owner: "find much better sounds and make then dynamicly added"). Each slot has
## 3-5 recorded takes, art/sfx/<slot>_<k>.ogg (CC0, art/sfx/SOURCES.md, made by tools/art/sfx/pick_sfx.py). A play
## picks the take, a pitch and a level from a hash of the sim frame, the fighter and the slot, and never the take that
## fighter last had, so online peers hear the same, and pans it by where it happens on screen.

const DIR := "res://art/sfx/"
const SLOTS := ["whiff_light", "whiff_heavy", "hit_light", "thump", "mat_steel", "mat_bronze", "clank", "parry",
		"shield_block", "shield_break", "ko", "body_fall", "jump", "land", "grab", "throw", "footstool",
		"metal_tick", "metal_ring", "shield_clank"]
const TAKES := 5  # at most, a slot
const VOICES := 10  # sounds at once: a new one takes a free voice, else the oldest it outranks
const RANK := {"ko": 2, "parry": 2, "jump": 0, "land": 0}  # the rest are 1: a footstep never cuts a KO or a parry
const PITCH := 0.04  # ± a play's pitch
const GAIN_DB := -12.0  # the takes are full-scale, and a hit stacks the blow, the blade and a thump
const LEVEL_DB := 1.5  # ± a play's level
const PAN := 0.6  # how far left or right a sound at the screen's edge sits (1: one speaker only)
## Swords and metal under the hits (the owner: "make the hit sound effects sound like swords and metal but subtle"):
## metal_tick under a light hit, metal_ring under a strong one, shield_clank under a shield hit; effects.gd plays them
## when this is on (tools/art/sfx/make_metal_sfx.py). Off: the hits exactly as before, for an A/B.
const HIT_METAL := true
const METAL_TRIM := {"mat_steel": 2.0, "mat_bronze": 2.0, "shield_block": 1.5}  # dB these give way with the layers on: no louder hit
## The menu and match-flow sounds (the owner: "it needs dynamic sound to everything"): art/sfx/ui/<name>.ogg, made by
## tools/art/sfx/make_ui_sfx.py (drums, bronze, stone; CC0 samples and synthesis, art/sfx/ui/SOURCES.md). Sfx.ui(name)
## plays one from anywhere, at its own pitch and level each time, under the fight's hits (us.md has the levels).
const UI_SOUNDS := true  # off: no UI sound from Sfx.ui; the callers keep their old clicks
const UI_DIR := "res://art/sfx/ui/"
const UI_DB := -12.0  # the files are mixed to their place under the hits; this is the fight's GAIN_DB to match
const UI_PITCH := 0.03  # ± a UI play's pitch
const UI_LEVEL_DB := 1.0  # ± a UI play's level
const UI_VOICES := 4

static var _ui: Array[AudioStreamPlayer] = []
static var _ui_streams := {}  # name -> AudioStream, or null with no file
static var _ui_next := 0

var takes: Dictionary = {}  # slot -> Array of AudioStream; {} without art/sfx
var _voices: Array[AudioStreamPlayer] = []
var _panners: Array[AudioEffectPanner] = []
var _rank: PackedInt32Array = []  # each voice's sound's RANK
var _when: PackedInt32Array = []  # and its start, in plays: the oldest is cut first
var _plays := 0
var _last: Dictionary = {}  # "slot/fighter" -> the take he last had


func _init() -> void:
	for slot: String in SLOTS:
		var a: Array = []
		for k in TAKES:
			var path := "%s%s_%d.ogg" % [DIR, slot, k]
			if ResourceLoader.exists(path):
				a.append(load(path))
		if not a.is_empty():
			takes[slot] = a


func _ready() -> void:
	Music.apply_volumes()  # the saved volumes, before the first sound
	for k in VOICES:  # a bus each, to pan it; kept by name so a new match reuses them
		var name := "sfx%d" % k
		var bus := AudioServer.get_bus_index(name)
		if bus < 0:
			bus = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus, name)
			AudioServer.set_bus_send(bus, "SFX")  # the SFX bus: its volume is the pause panel's slider
			AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
		_panners.append(AudioServer.get_bus_effect(bus, 0))
		var p := AudioStreamPlayer.new()
		p.bus = name
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # the web default, Sample, skips bus effects: no pan
		add_child(p)
		_voices.append(p)
	_rank.resize(VOICES)
	_when.resize(VOICES)


## Take index for a play: the hash's pick, moved on one if that is the take this fighter had last (pure: tested).
static func pick(h: int, n: int, last: int) -> int:
	var k := h % n
	return (k + 1) % n if n > 1 and k == last else k


## who: the fighter it belongs to (-1: none); frame: the sim frame (-1: any take); x: -1 (left edge) to 1 (right).
func play(slot: String, who: int, frame: int, x: float, db := 0.0) -> void:
	var a: Array = takes.get(slot, [])
	if HIT_METAL:
		db -= float(METAL_TRIM.get(slot, 0.0))
	if a.is_empty() or _voices.is_empty():
		return
	var h: int = (hash([slot, who, frame]) if frame >= 0 else randi()) & 0x7fffffff  # hash() may be negative
	var key := "%s/%d" % [slot, who]
	var k := pick(h, a.size(), int(_last.get(key, -1)))
	_last[key] = k
	var v := _free(int(RANK.get(slot, 1)))
	if v < 0:  # every voice holds a sound that outranks it
		return
	var p: AudioStreamPlayer = _voices[v]
	_panners[v].pan = clampf(x, -1.0, 1.0) * PAN
	p.stream = a[k]
	p.pitch_scale = 1.0 + PITCH * (float((h >> 8) & 255) / 127.5 - 1.0)
	p.volume_db = GAIN_DB + db + LEVEL_DB * (float((h >> 16) & 255) / 127.5 - 1.0)
	p.play()


## The voice for a sound of this rank: a silent one, else the oldest whose sound it ranks at or above; -1: none.
func _free(rank: int) -> int:
	var best := -1
	for k in _voices.size():
		if not _voices[k].playing:
			best = k
			break
		if _rank[k] <= rank and (best < 0 or _when[k] < _when[best]):
			best = k
	if best >= 0:
		_plays += 1
		_rank[best] = rank
		_when[best] = _plays
	return best


## Plays art/sfx/ui/<name>.ogg on one of a few shared voices on the SFX bus (the Effects slider), made on first use
## under the tree's root, so menus with no Sfx node can call it. Local only: UI sound never needs to match online.
static func ui(name: String) -> void:
	if not UI_SOUNDS:
		return
	if not _ui_streams.has(name):
		var path := UI_DIR + name + ".ogg"
		_ui_streams[name] = load(path) if ResourceLoader.exists(path) else null
	var s: AudioStream = _ui_streams[name]
	var tree := Engine.get_main_loop() as SceneTree
	if s == null or tree == null:
		return
	if _ui.is_empty() or not is_instance_valid(_ui[0]):
		_ui.clear()
		for k in UI_VOICES:
			var made := AudioStreamPlayer.new()
			made.bus = &"SFX"
			made.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # as the fight's voices: the web's Sample type skips buses
			made.process_mode = Node.PROCESS_MODE_ALWAYS  # the pause sound plays while the game is paused
			tree.root.add_child.call_deferred(made)  # the root may be busy adding the screen that called
			_ui.append(made)
	var p: AudioStreamPlayer = _ui[_ui_next]
	_ui_next = (_ui_next + 1) % _ui.size()
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-UI_PITCH, UI_PITCH)
	p.volume_db = UI_DB + randf_range(-UI_LEVEL_DB, UI_LEVEL_DB)
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()
