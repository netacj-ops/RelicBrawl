class_name Music
extends Node
## The adaptive music. The owner (2026-12-18): "I like the music it should play in the background not super loud and be
## dynamic with the game". The composer's pieces (art/music/<piece>/<stem>.ogg, made by tools/art/music/make_stems.py)
## are each a set of looping stems of one length, a player each, in step. Only a stem that is heard plays (the web build
## decodes them all on its one thread): one that fades in joins at the place the others are at. The game state picks a row
## of the table art/music/adaptive.json (data, from the composer's ADAPTIVE_SPEC.md): a piece and its stems' levels.
## Within a piece only the stems' levels move, in 1-3 s fades, and its transport never restarts; a new piece starts
## from its start_s at its row's levels and crossfades with the old over piece_fade_s. A KO ducks the music; the pause lowers it
## and muffles it (the Music bus's low-pass). One player lives under the tree's root, so it plays on across a scene
## reload (main.gd _leave()); view/main.gd and the title call follow().
## Volumes (decision 127): the "Music" and "SFX" buses (default_bus_layout.tres), set by the sliders of the pause
## panel and the controls screen through set_volume() and kept in user://audio.json; the slider's level is the bus's,
## over the table's. A slider's place is squared into the level (to_db()), so its half way sounds about half as loud.

const DIR := "res://art/music/"
const TABLE := DIR + "adaptive.json"
const BUSES: PackedStringArray = ["Music", "SFX", "Announcer"]
const DEFAULTS := {"Music": 0.84, "SFX": 1.0, "Announcer": 1.0}  # with no saved volume: the spec's music at 70% (0.84 squared)
const VERSION := 2  # 1 kept each bus's amplitude; 2 keeps its slider's place
## The fight is heard in the music (swarm sound #1, #2, #5): a table key with "_follow" after its name is used in
## place of the plain one (tension_db_follow, a row's levels_follow). false: the composer's first levels.
const FOLLOW := true
const FIGHT_ROWS: PackedStringArray = ["fight_start", "close", "last_stock"]  # a stage's own piece plays these
const OPEN_HZ := 20000.0  # the low-pass's cutoff when not paused, where it is switched off
const QUIET := 0.0001  # linear: -80 dB, a silent stem
## On the web the loading page plays the main theme first (tools/net/web_shell.html, relicTheme). When this player
## first starts that piece it asks the page where its copy is: the page's fades out in HAND_S and stops for good, and
## this one comes in where that ended, as fast. No overlap, so no echo; a small dip at most.
const PAGE_PIECE := "main_theme"
const HAND_S := 0.15
const HAND_LAG_S := 0.05  # shortcut: a guess at how late a started player is heard; tune by ear in a browser

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://audio.json"  # "": nothing read or kept; tests point it elsewhere
static var unsaved := false  # a volume set with keep false, not yet written
static var _volumes: Dictionary = {}  # bus -> linear 0..1; {} until loaded
static var _player: Music = null
static var page_at := Callable()  # tests set their own (fade s) -> the page's place in s, or -1; empty: the page is asked (no function is kept in a static var: one left there broke the memory on closing)


## One piece: its stems, each on its own player.
class Piece:
	var stems := PackedStringArray()
	var players: Array[AudioStreamPlayer] = []
	var gain := PackedFloat32Array()  # each stem's linear level now
	var target := PackedFloat32Array()
	var level := 0.0  # the piece's crossfade, linear
	var starts := 0  # times its transport started
	var from := 0.0  # where its transport starts, s

	## Plays the stems that are or will be heard and stops the rest. The mixer is held while a stem starts, so it starts
	## on the same mix as the place it reads (they can differ by the resampler's 5 ms, no more), and let go between
	## two joiners: each has to seek, up to 10 ms.
	func sound() -> void:
		if not players[0].is_inside_tree():
			return
		var first := not is_playing()
		if first:
			AudioServer.lock()  # they all start on one mix
		for k in players.size():
			var heard: bool = gain[k] > 0.0 or target[k] > 0.0
			if heard and not players[k].playing:
				AudioServer.lock()
				players[k].play(from if first else _place())
				AudioServer.unlock()
			elif not heard and players[k].playing:
				players[k].stop()
		if first:
			AudioServer.unlock()
			starts += 1

	func _place() -> float:
		for p in players:
			if p.playing:
				return p.get_playback_position()
		return 0.0

	func is_playing() -> bool:
		return players.any(func(p: AudioStreamPlayer) -> bool: return p.playing)

	func stop() -> void:
		for p in players:
			p.stop()


var table: Dictionary = {}
var pieces: Dictionary = {}  # name -> Piece, those with their files
var piece := ""  # the piece playing or fading in
var state := ""  # the table's row
var still := false  # paused
var hz := OPEN_HZ  # the low-pass's cutoff now
var duck_db := 0.0  # the KO duck now
var pause_db := 0.0  # the pause's dip now
var intensity := 0.0  # the fight's, smoothed: the tension stem follows it
var _aim := 0.0  # the fight's intensity now
var _duck_left := 0.0  # s
const DIP_DB := -4.0
const DIP_S := 0.3
var _dip_left := 0.0  # s
var _mute_left := 0.0  # s
var _fight := false  # a fight is on: a KO ducks
var _asked := false  # the page was asked once: after that its copy is silent for good
var _hand_in := 0.0  # s until this player takes the theme over from the page
var _hand_at := 0.0  # and the place it starts at then
var _quick := 0.0  # s left of the taken-over piece's fast fade in
var held := false  # the sound test holds a piece and a row: the screens' rows wait (hold(), release())


static func follow(screen: String, sim: Sim, _settled: int, stage := "", paused := false) -> void:
	player().hear(screen, sim, stage, paused)


## The one player under the tree's root, made on first use.
static func player() -> Music:
	if _player == null or not is_instance_valid(_player):
		_player = Music.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	return _player


## The sound test: piece `id` at a fight row's levels (FIGHT_ROWS; "close" with the tension stem full up) until
## release(). The screens' own rows are not followed meanwhile.
func hold(id: String, row: String) -> void:
	held = true
	still = false
	_fight = false
	_aim = 1.0 if row == "close" else 0.0
	intensity = _aim
	state = row
	piece = id
	_add(id)
	var p := pieces.get(id) as Piece
	if p != null:
		_aim_stems(p)
		if not p.is_playing():
			p.gain = p.target.duplicate()
		p.sound()


## Back to the screens' rows: the next hear() picks its own.
func release() -> void:
	held = false
	state = ""


func _init() -> void:
	apply_volumes()
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(TABLE)) == OK and json.data is Dictionary:
		table = json.data
	for info: Dictionary in table.get("states", {}).values():
		_add(info.piece)  # a map's own song is read when its fight first asks for it (set_state)


## Reads piece `id`, once. False when none of its files is here.
func _add(id: String) -> bool:
	if pieces.has(id):
		return true
	var info: Dictionary = table.get("pieces", {}).get(id, {})
	var p := Piece.new()
	for stem: String in info.get("stems", []):
		var file: String = DIR + info.dir + stem + ".ogg"
		if ResourceLoader.exists(file):  # a stem not delivered is left out
			var s := load(file) as AudioStreamOggVorbis
			s.loop = true
			p.stems.append(stem)
			var out := AudioStreamPlayer.new()
			out.stream = s
			out.bus = &"Music"
			out.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # the web default, Sample, skips the bus's low-pass
			out.volume_db = linear_to_db(QUIET)
			add_child(out)
			p.players.append(out)
	if p.stems.is_empty():
		return false
	p.gain.resize(p.stems.size())
	p.target.resize(p.stems.size())
	p.from = fposmod(info.get("start_s", 0.0), p.players[0].stream.get_length())
	pieces[id] = p
	return true


func _ready() -> void:
	var p := pieces.get(piece) as Piece  # asked for before the player was in the tree
	if p != null:
		_start(p)


static func _ask_page(fade: float) -> float:
	if not OS.has_feature("web"):
		return -1.0
	return float(JavaScriptBridge.eval("window.relicTheme ? window.relicTheme.handOver(%f) : -1" % fade, true))


## Starts the piece that is to play; the main theme's first start waits HAND_S if the page's copy is sounding (_process).
func _start(p: Piece) -> void:
	if not _asked and p.players[0].is_inside_tree():
		_asked = true  # whatever piece is first, the page's copy ends here
		var at: float = page_at.call(HAND_S) if page_at.is_valid() else _ask_page(HAND_S)
		if at >= 0.0 and piece == PAGE_PIECE and not p.is_playing():
			_hand_at = at + HAND_S + HAND_LAG_S
			_hand_in = HAND_S
	if _hand_in <= 0.0:
		p.sound()


## The page's copy has faded out: the theme goes on from where it was, and fades in as fast.
func _take_over() -> void:
	var p := pieces.get(PAGE_PIECE) as Piece
	if p == null or piece != PAGE_PIECE or p.is_playing():
		return  # another piece was asked for meanwhile: that one plays, from its own start
	var kept: float = p.from
	p.from = fposmod(_hand_at, p.players[0].stream.get_length())
	p.sound()
	p.from = kept  # a later start is from its start_s again
	_quick = HAND_S


## This screen and fight's row, and the pause. Called every frame.
func hear(screen: String, sim: Sim, stage := "", paused := false) -> void:
	if held:
		return
	_fight = sim != null and screen == "fight"
	still = paused
	_aim = heat(sim, table) if _fight else 0.0
	set_state(state_of(screen, sim, table), stage)


## A KO, from its event (view/hud.gd heard()): online that comes only once confirmed, so no rollback's guessed KO
## ducks the music, as the predicted lives did.
static func ko() -> void:
	if _player != null and is_instance_valid(_player):
		_player.duck()


## The finishing blow's freeze: quiet at once.
static func _t_hush() -> void:
	ko()
	if _player != null and is_instance_valid(_player) and _player._fight:
		_player.duck_db = float(_player.table.get("duck_db", -12.0))


## The KO's duck, in a fight only.
func duck() -> void:
	if _fight:
		_duck_left = float(table.get("duck_in_s", 0.3)) + float(table.get("duck_hold_s", 1.0))


## A very heavy blow: the music steps back a little for a moment, in a fight only (view/effects.gd _own_hit()).
static func dip() -> void:
	if _player != null and is_instance_valid(_player) and _player._fight:
		_player._dip_left = DIP_S


## Nothing at all for `secs`, sinking as fast as under a KO; 0 lets it come back (view/decisive.gd).
static func _t_silence(secs: float) -> void:
	if _player != null and is_instance_valid(_player):
		_player._mute_left = secs


## The announcer speaks for `secs`: the same step back, on any screen.
static func under(secs: float) -> void:
	if _player != null and is_instance_valid(_player):
		_player._dip_left = maxf(_player._dip_left, secs)


## The fight's intensity, 0 to 1: the most hurt fighter's % over tension_pct, or 1 when everyone still in is on the
## same stocks and at least tension_even_pct hurt (the spec's).
static func heat(sim: Sim, t: Dictionary) -> float:
	var stocks := {}
	var most := 0
	var least := 1 << 30
	for f: Fighter in sim.fighters:
		if f.lives > 0:
			stocks[f.lives] = true
			most = maxi(most, f.percent)
			least = mini(least, f.percent)
	if stocks.size() == 1 and least >= int(t.get("tension_even_pct", 80000)):
		return 1.0
	return clampf(most / float(t.get("tension_pct", 150000)), 0.0, 1.0)


## The table's row for a screen and fight: menu, select, fight_start, close, last_stock or results.
static func state_of(screen: String, sim: Sim, t: Dictionary) -> String:
	match screen:
		"fighters", "stages":
			return "select"
		"results":
			return "results"
		"fight":
			if sim == null:
				return "menu"
			if sim.winner() != -1:
				return "results"  # the GAME beat: the results' row fades in under it
			for f: Fighter in sim.fighters:
				if sim.start_lives > 1 and f.lives == 1:
					return "last_stock"
			return "close" if heat(sim, t) > 0.0 else "fight_start"
	return "menu"


## Fades to this row of the table (a stem it leaves out: silent), on this stage's own piece for the fight rows.
func set_state(row: String, stage := "") -> void:
	var info: Dictionary = table.get("states", {}).get(row, {})
	var id: String = info.get("piece", "")
	if row in FIGHT_ROWS and table.get("stages", {}).has(stage):
		var song: String = table.stages[stage]
		if Packs.coming("song/" + song):
			Packs.hurry("song/" + song)  # until it is here the row's own piece plays, then they crossfade
		elif _add(song):
			id = song
	if row == state and id == piece:
		return
	state = row
	var p := pieces.get(id) as Piece
	piece = id
	if p == null:
		return
	_aim_stems(p)
	if not p.is_playing():  # a piece comes in from its start at its row's levels (the spec's rule 4)
		p.gain = p.target.duplicate()
	_start(p)


func _aim_stems(p: Piece) -> void:
	var row: Dictionary = table.get("states", {}).get(state, {})
	var levels: Dictionary = row.get("levels_follow" if FOLLOW and row.has("levels_follow") else "levels", {})
	var span: Array = table.get("tension_db_follow" if FOLLOW and table.has("tension_db_follow") else "tension_db", [-12.0, -3.0])
	for k in p.stems.size():
		var v: Variant = levels.get(p.stems[k])
		if v is String:  # "intensity": off at 0, then from span[0] up to span[1]
			p.target[k] = db_to_linear(lerpf(span[0], span[1], intensity)) if intensity > 0.001 else 0.0
		else:
			p.target[k] = db_to_linear(float(v)) if v != null else 0.0


func _t__process(delta: float) -> void:
	intensity = move_toward(intensity, _aim, delta / float(table.get("tension_s", 3.0)))
	var fade: float = float(table.get("states", {}).get(state, {}).get("fade_s", 2.0))
	_duck_left = maxf(_duck_left - delta, 0.0)
	_dip_left = maxf(_dip_left - delta, 0.0)
	_mute_left = maxf(_mute_left - delta, 0.0)
	var duck := float(table.get("duck_db", -12.0))
	var to := -60.0 if _mute_left > 0.0 else duck if _duck_left > 0.0 else (DIP_DB if _dip_left > 0.0 else 0.0)
	duck_db = move_toward(duck_db, to, delta * absf(duck) / float(table.get("duck_in_s" if to < duck_db else "duck_out_s", 1.0)))
	var dip := float(table.get("pause_db", -6.0))
	pause_db = move_toward(pause_db, dip if still else 0.0, delta * absf(dip) / float(table.get("pause_in_s" if still else "pause_out_s", 1.0)))
	if _hand_in > 0.0:
		_hand_in -= delta
		if _hand_in <= 0.0:
			_take_over()
	_quick = maxf(_quick - delta, 0.0)
	for id: String in pieces:
		var p: Piece = pieces[id]
		p.level = move_toward(p.level, 1.0 if id == piece else 0.0, delta / (HAND_S if _quick > 0.0 and id == piece else float(table.get("piece_fade_s", 2.0))))
		if id == piece:
			_aim_stems(p)
		var whole := float(table.get("level_db", 0.0)) + duck_db + pause_db
		for k in p.stems.size():
			p.gain[k] = move_toward(p.gain[k], p.target[k], delta / fade)  # silent to full takes fade_s
			p.players[k].volume_db = whole + linear_to_db(maxf(p.gain[k] * p.level, QUIET))
		if id == piece and _hand_in <= 0.0:
			p.sound()
		elif id != piece and p.level <= 0.0:
			p.stop()  # faded out: the next time it plays, it starts from its start_s
	var shut := float(table.get("pause_hz", 800.0))
	hz = exp(move_toward(log(hz), log(shut if still else OPEN_HZ),
			delta * log(OPEN_HZ / shut) / float(table.get("pause_in_s" if still else "pause_out_s", 1.0))))
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) > 0 and AudioServer.get_bus_effect(bus, 0) is AudioEffectLowPassFilter:
		(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = hz
		AudioServer.set_bus_effect_enabled(bus, 0, hz < OPEN_HZ - 1.0)  # off when open: no colour on the music


## A slider's place, 0 to 1, as the bus's level in dB: squared, so the slider's half way is -12 dB, not -6.
static func to_db(place: float) -> float:
	return linear_to_db(maxf(place * place, QUIET))


## A bus's volume, 0 (off) to 1 (full), as saved: its slider's place.
static func get_volume(bus: String) -> float:
	apply_volumes()
	return float(_volumes.get(bus, 1.0))


## Sets a bus's volume, 0 to 1, and saves it. The sliders call this (view/pause_panel.gd add_sound()).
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
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": VERSION, "volumes": _volumes}))
	if OS.has_feature("web"):  # the loading page plays the theme before the game can read its file
		JavaScriptBridge.eval("try { localStorage.setItem('relicMusic', '%f') } catch (e) {}" % float(_volumes.get("Music", DEFAULTS["Music"])))


## Loads the saved volumes once (no file or a bad one: DEFAULTS) and sets the buses. Sfx and the player call it.
static func apply_volumes() -> void:
	if not _volumes.is_empty():
		return
	for bus: String in BUSES:
		_volumes[bus] = DEFAULTS[bus]
	var json := JSON.new()
	if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary \
			and json.data.get("version") in [1.0, float(VERSION)] and json.data.get("volumes") is Dictionary:
		for bus: String in BUSES:
			var v: Variant = json.data.volumes.get(bus)
			if v is float:
				var place: float = v
				if json.data.version == 1.0:  # an amplitude: the place that gives it
					place = sqrt(maxf(place, 0.0))
				_volumes[bus] = clampf(place, 0.0, 1.0)
	for bus: String in BUSES:
		_apply(bus)


static func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, to_db(float(_volumes[bus])))
		AudioServer.set_bus_mute(i, float(_volumes[bus]) <= 0.0)


static func silence(secs: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_silence(secs)
	preload("res://view/_probe.gd").add("music.silence", Time.get_ticks_usec() - _t0)


static func hush() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_hush()
	preload("res://view/_probe.gd").add("music.hush", Time.get_ticks_usec() - _t0)


func _process(delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__process(delta)
	preload("res://view/_probe.gd").add("music._process", Time.get_ticks_usec() - _t0)
