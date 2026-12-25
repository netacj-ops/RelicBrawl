class_name CampSound
extends Node
## The night about the select's camp, quiet under the menu's music (the owner: "Ambient nighttime vibes"): the fire, louder as it
## burns hotter, crickets and wind in the leaves; now and then one of RARE, far off: never two alike running, no two gaps the same.
## On the effects slider. It hangs on the tree's root: it comes with the select, and fades out by itself once that is gone.
## Made by tools/art/sfx/make_camp_sfx.py; one whose file is not here is left out, and without any the camp is still.

const LOOPS := ["camp_fire", "camp_night"]
const RARE := {"camp_owl": -17.0, "camp_horse": -15.0, "camp_voices": -14.0, "camp_clink": -16.0}  # dB
const NIGHT_DB := -13.0
const FIRE_DB := -17.0  # as low as it burns; HOT_DB more when it roars
const HOT_DB := 9.0
const GAP := Vector2(6.0, 21.0)  # seconds from one to the next
const EASE := 0.012  # a tick, in and out: 1.4 s
const OWN_WHOOSH := Sfx.OWN_DIR + "camp_whoosh_0.wav"  # a recorded one, for the game only (Sfx.OWN)

static var _streams: Dictionary = {}

var _of: WeakRef  # the FighterSelect
var _much := 0.0
var _beds: Array[AudioStreamPlayer] = []
var _one: AudioStreamPlayer = null
var _last := ""
var _wait := 0.0


## Reads the next of its sounds not read yet; false once all are.
static func warm_next() -> bool:
	for name: String in LOOPS + RARE.keys():
		if not _streams.has(name):
			var file: String = Sfx.UI_DIR + name + ".ogg"
			_streams[name] = load(file) if ResourceLoader.exists(file) else null
			if _streams[name] != null and name in LOOPS:
				(_streams[name] as AudioStreamOggVorbis).loop = true
			return true
	return false


## The fire leaps as somebody joins.
static func whoosh() -> void:
	if ResourceLoader.exists(OWN_WHOOSH):
		Sfx.ui(OWN_WHOOSH, 2.0)
	elif ResourceLoader.exists(Sfx.UI_DIR + "camp_whoosh.ogg"):
		Sfx.ui("camp_whoosh", 2.0)
	else:
		Sfx.ui("whiff_heavy_0", -5.0)  # the gust that feeds it, and its deep breath
		Sfx.ui("thump_0", -9.0)


func _init(select: FighterSelect) -> void:
	_of = weakref(select)
	while warm_next():
		pass
	for name: String in LOOPS:
		_beds.append(_player(_streams[name]))
	_one = _player(null)
	_wait = randf_range(2.0, GAP.y / 2.0)


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"SFX"
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # as the menus' (Sfx.ui)
	p.volume_db = -80.0
	add_child(p)
	return p


func _ready() -> void:
	for p in _beds.filter(func(b: AudioStreamPlayer) -> bool: return b.stream != null):
		p.play(randf() * p.stream.get_length())  # never the same night twice


func _physics_process(delta: float) -> void:
	var select := _of.get_ref() as FighterSelect
	var on: bool = select != null and select.is_inside_tree() and not select.is_queued_for_deletion()
	_much = move_toward(_much, float(on), EASE)
	if _much <= 0.0:
		queue_free()
		return
	var fire: float = clampf(select._scene.hearth.fire(), 0.0, 1.4) if on else 0.3
	var there := linear_to_db(_much * _much)
	_beds[0].volume_db = lerpf(_beds[0].volume_db, FIRE_DB + HOT_DB * fire / 1.4, 0.15) if _much >= 1.0 else FIRE_DB + there
	_beds[1].volume_db = NIGHT_DB + there
	_wait -= delta
	if on and _wait <= 0.0 and not _one.playing:
		var left: Array = RARE.keys().filter(func(n: String) -> bool: return n != _last and _streams[n] != null)
		if left.is_empty():
			return
		_last = left.pick_random()
		_one.stream = _streams[_last]
		_one.pitch_scale = randf_range(0.92, 1.06)
		_one.volume_db = float(RARE[_last]) + randf_range(-3.0, 1.0)
		_one.play()
		_wait = _one.stream.get_length() + randf_range(GAP.x, GAP.y)
	elif not on:
		_one.volume_db -= 0.6
