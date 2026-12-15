class_name Sfx
extends Node
## The fight's sounds (fable-refine; the owner: "find much better sounds and make then dynamicly added"). Each slot has
## 3-5 recorded takes, art/sfx/<slot>_<k>.ogg (CC0, art/sfx/SOURCES.md, made by tools/art/sfx/pick_sfx.py). A play
## picks the take, a pitch and a level from a hash of the sim frame, the fighter and the slot, and never the take that
## fighter last had, so online peers hear the same, and pans it by where it happens on screen.

const DIR := "res://art/sfx/"
const SLOTS := ["whiff_light", "whiff_heavy", "hit_light", "hit_medium", "hit_heavy", "thump", "mat_steel", "mat_bronze",
		"clank", "parry", "shield_block", "shield_break", "ko", "body_fall", "jump", "land", "grab", "throw", "footstool"]
const TAKES := 5  # at most, a slot
const VOICES := 10  # sounds at once: the oldest is cut
const PITCH := 0.04  # ± a play's pitch
const GAIN_DB := -12.0  # the takes are full-scale, and a hit stacks the blow, the blade and a thump
const LEVEL_DB := 1.5  # ± a play's level
const PAN := 0.6  # how far left or right a sound at the screen's edge sits (1: one speaker only)

var takes: Dictionary = {}  # slot -> Array of AudioStream; {} without art/sfx
var _voices: Array[AudioStreamPlayer] = []
var _panners: Array[AudioEffectPanner] = []
var _voice := 0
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
	for k in VOICES:  # a bus each, to pan it; kept by name so a new match reuses them
		var name := "sfx%d" % k
		var bus := AudioServer.get_bus_index(name)
		if bus < 0:
			bus = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus, name)
			AudioServer.set_bus_send(bus, "Master")
			AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
		_panners.append(AudioServer.get_bus_effect(bus, 0))
		var p := AudioStreamPlayer.new()
		p.bus = name
		add_child(p)
		_voices.append(p)


## Take index for a play: the hash's pick, moved on one if that is the take this fighter had last (pure: tested).
static func pick(h: int, n: int, last: int) -> int:
	var k := h % n
	return (k + 1) % n if n > 1 and k == last else k


## who: the fighter it belongs to (-1: none); frame: the sim frame (-1: any take); x: -1 (left edge) to 1 (right).
func play(slot: String, who: int, frame: int, x: float, db := 0.0) -> void:
	var a: Array = takes.get(slot, [])
	if a.is_empty() or _voices.is_empty():
		return
	var h: int = (hash([slot, who, frame]) if frame >= 0 else randi()) & 0x7fffffff  # hash() may be negative
	var key := "%s/%d" % [slot, who]
	var k := pick(h, a.size(), int(_last.get(key, -1)))
	_last[key] = k
	var p: AudioStreamPlayer = _voices[_voice]
	_panners[_voice].pan = clampf(x, -1.0, 1.0) * PAN
	_voice = (_voice + 1) % VOICES
	p.stream = a[k]
	p.pitch_scale = 1.0 + PITCH * (float((h >> 8) & 255) / 127.5 - 1.0)
	p.volume_db = GAIN_DB + db + LEVEL_DB * (float((h >> 16) & 255) / 127.5 - 1.0)
	p.play()
