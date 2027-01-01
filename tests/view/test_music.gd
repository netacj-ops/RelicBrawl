extends GutTest
## The adaptive music (view/music.gd): the composer's pieces, each a set of looping stems in step, their
## levels following the game state from art/music/adaptive.json (the spec's table) in fades that never jump, a piece
## that never restarts while it plays and a crossfade between pieces, a duck on a KO, the pause's low-pass, and the
## Music and SFX volumes (decision 127), kept.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const TICK := 1.0 / 60.0
const STEMS: PackedStringArray = ["drone", "piano", "cello_lament", "cello_ostinato", "tension"]

var _real_path := ""


func before_each() -> void:
	_real_path = Music.path
	Music.path = "user://test_audio_%d.json" % OS.get_process_id()
	Music._volumes = {}


func after_each() -> void:
	DirAccess.remove_absolute(Music.path)
	Music.path = _real_path
	Music._volumes = {}
	Music.apply_volumes()  # the real file's volumes back on the buses


func _music() -> Music:
	return add_child_autofree(Music.new())


func _run(m: Music, seconds: float) -> void:
	for t in int(seconds / TICK):
		m._process(TICK)


func _sim(lives := 3) -> Sim:
	return Sim.new(2, 1, lives, Tuning.new(), Fixture.moves())


func _db(p: Music.Piece, stem: String) -> float:
	return linear_to_db(maxf(p.gain[p.stems.find(stem)], Music.QUIET))


func test_each_piece_loops_its_five_stems_of_one_length_on_the_music_bus() -> void:
	var m := _music()
	assert_eq(m.pieces.keys(), ["main_theme", "piano_cello_sample"], "read at the start; a map's song only when its fight asks for it")
	for id: String in ["piano_cello_sample"]:
		var p: Music.Piece = m.pieces[id]
		assert_eq(p.stems, STEMS, id)
		var length := p.players[0].stream.get_length()
		for k in p.stems.size():
			var s := p.players[k].stream as AudioStreamOggVorbis
			assert_eq(p.players[k].bus, &"Music", id)
			assert_true(s.loop, id + "/" + p.stems[k] + " loops")
			assert_almost_eq(s.get_length(), length, 0.0001, id + ": one length, the stems stay aligned")


const BORROWED := {"harlech": "oldstones", "hohenwerfen": "cloudstep", "malbork": "castle", "grove": "swamp", "fleet": "quay"}


func test_each_map_has_its_song_read_when_its_fight_starts() -> void:
	var m := _music()
	for stage: String in StageView.IDS:
		if stage == "montsaintmichel":
			assert_false(m.table.stages.has(stage), "no song of its own yet")
			continue
		if BORROWED.has(stage):  # another map's song until they have their own
			assert_eq(m.table.stages[stage], BORROWED[stage])
			m.set_state("fight_start", stage)
			assert_eq(m.piece, BORROWED[stage], stage)
			continue
		var id: String = m.table.stages[stage]
		assert_eq(id, "main_theme" if stage == "causeway" else stage)
		assert_eq(m.pieces.has(id), stage == "causeway", stage + ": not read before")
		m.set_state("fight_start", stage)
		assert_eq(m.piece, id)
		var p: Music.Piece = m.pieces[id]
		assert_eq(p.stems, PackedStringArray(["full" if stage == "causeway" else "song"]), stage)
		var s := p.players[0].stream as AudioStreamOggVorbis
		assert_true(s.loop, stage)
		assert_between(s.get_length(), 60.0, 125.0, stage)
		_run(m, 3.0)
		for row: String in ["close", "last_stock", "fight_start"]:
			m.set_state(row, stage)
			_run(m, 3.0)
			assert_eq(p.starts, 1, stage + ": it plays on through the fight")
			assert_almost_eq(_db(p, p.stems[0]), 1.5 if row == "last_stock" else 0.0, 0.01, stage + ", " + row)


func test_a_song_loops_without_a_click() -> void:
	var m := _music()
	var rate := AudioServer.get_mix_rate()
	for id: String in m.table.stages.values():
		assert_true(m._add(id), id)
		var s := m.pieces[id].players[0].stream as AudioStreamOggVorbis
		var pb := s.instantiate_playback()
		pb.start(s.get_length() - 0.5)
		var heard := pb.mix_audio(1.0, int(rate))
		assert_eq(pb.get_loop_count(), 1, id)
		var steps := PackedFloat32Array()
		for k in range(1, heard.size()):
			steps.append((heard[k] - heard[k - 1]).length())
		var seam := int(rate * 0.5)
		var most := 0.0
		for k in range(seam - 100, seam + 100):
			most = maxf(most, steps[k])
		steps.sort()
		assert_lt(most, maxf(steps[-1 - int(rate * 0.002)] * 3.0, 0.004), id + ": the step at the seam is one of the song's own")


func test_the_music_through_the_causeway_a_rematch_and_another_map() -> void:
	var m := _music()
	m.set_state("select")
	_run(m, 3.0)
	m.set_state("fight_start", "causeway")
	_run(m, 3.0)
	assert_eq(m.pieces.main_theme.starts, 1, "the Causeway: the theme plays on from the menu")
	m.set_state("fight_start", "castle")
	_run(m, 3.0)
	m.set_state("results", "castle")
	_run(m, 3.0)
	assert_false(m.pieces.castle.is_playing())
	m.set_state("fight_start", "castle")
	assert_eq(m.pieces.castle.starts, 2, "a rematch: from its start")
	m.set_state("fight_start", "quay")
	_run(m, 3.0)
	assert_eq([m.pieces.castle.is_playing(), m.pieces.quay.level], [false, 1.0], "another map: its own song")


func test_a_song_still_downloading_comes_in_when_it_is_here() -> void:
	var was := [Packs.on, Packs._looked, Packs._packs, Packs._here]
	Packs.on = true
	Packs._looked = true
	Packs._packs = {"song/castle": [1000.0, 0.0, 0.0, ""]}
	Packs._here = {}
	var m := _music()
	m.set_state("fight_start", "castle")
	assert_eq(m.piece, "piano_cello_sample", "the row's own piece meanwhile")
	Packs._here = {"song/castle": true}
	m.set_state("fight_start", "castle")
	assert_eq(m.piece, "castle")
	Packs.on = was[0]
	Packs._looked = was[1]
	Packs._packs = was[2]
	Packs._here = was[3]


func test_no_rejected_track_ships() -> void:
	for id: String in ["title_theme", "match_battle", "match_last_stock", "stage_fjord", "stage_pyramid"]:
		assert_false(ResourceLoader.exists(Music.DIR + id + ".ogg"), id)


func test_the_state_follows_the_game() -> void:
	var t := _music().table
	assert_eq(Music.state_of("title", null, t), "menu")
	assert_eq(Music.state_of("menu", null, t), "menu")
	assert_eq(Music.state_of("controls", null, t), "menu")
	assert_eq(Music.state_of("fighters", null, t), "select")
	assert_eq(Music.state_of("stages", null, t), "select")
	assert_eq(Music.state_of("results", null, t), "results")
	var sim := _sim()
	assert_eq(Music.state_of("fight", sim, t), "fight_start")
	sim.fighters[0].percent = 30000
	assert_eq(Music.state_of("fight", sim, t), "close", "rising damage")
	assert_almost_eq(Music.heat(sim, t), 0.2, 0.001, "30% of 150")
	sim.fighters[0].percent = 80000
	sim.fighters[1].percent = 80000
	assert_eq(Music.heat(sim, t), 1.0, "same stocks, both past 80%: a close fight")
	sim.fighters[1].lives = 2
	assert_almost_eq(Music.heat(sim, t), 80.0 / 150.0, 0.001, "a stock ahead")
	sim.fighters[1].lives = 1
	assert_eq(Music.state_of("fight", sim, t), "last_stock")
	sim.fighters[1].lives = 0
	assert_eq(Music.state_of("fight", sim, t), "results", "the GAME beat")
	assert_eq(Music.state_of("fight", _sim(1), t), "fight_start", "a one-stock match is not all last stock")


func test_the_spec_table_state_to_piece_and_gains() -> void:
	var m := _music()
	var want := {  # ADAPTIVE_SPEC.md's table: dB, or off
		"menu": ["main_theme", [5.2]],  # the owner's pick, whole; 6 dB over the first one: "a little too quiet", then "turn the main theme up slightly"
		"select": ["main_theme", [5.2]],
		"fight_start": ["piano_cello_sample", [0.0, 0.0, null, 0.0, null]],
		"last_stock": ["piano_cello_sample", [-3.0, -10.0, 3.0, null, 6.0]],  # levels_follow (Music.FOLLOW): hushed, not thin
		"results": ["main_theme", [5.2]],
	}
	for row: String in want:
		m.set_state(row)
		_run(m, 7.0)  # a stem over 0 dB takes longer than fade_s: silent to +6 dB is two of them
		assert_eq(m.piece, want[row][0], row)
		var p: Music.Piece = m.pieces[m.piece]
		for k in p.stems.size():
			var db: Variant = want[row][1][k]
			assert_almost_eq(_db(p, p.stems[k]), -80.0 if db == null else float(db), 0.01, row + ": " + p.stems[k])
			assert_almost_eq(p.players[k].volume_db, float(m.table.level_db) + (-80.0 if db == null else float(db)), 0.01, row)
			assert_eq(p.players[k].playing, db != null, row + ": only a stem that is heard is decoded, " + p.stems[k])
	m.set_state("fight_start", "colosseum")
	assert_eq(m.piece, "colosseum", "the Colosseum's own piece")
	m.set_state("last_stock", "swamp")
	assert_eq(m.piece, "swamp", "the swamp's song")
	m.set_state("results", "swamp")
	assert_eq(m.piece, "main_theme", "the results are the menu piece on any stage")


func test_the_tension_follows_the_intensity_smoothly() -> void:
	var m := _music()
	var sim := _sim()
	m.hear("fight", sim)
	_run(m, 3.5)
	var p: Music.Piece = m.pieces.piano_cello_sample
	assert_almost_eq(_db(p, "tension"), -80.0, 0.01, "no damage: off")
	sim.fighters[0].percent = 150000
	m.hear("fight", sim)
	assert_eq(m.state, "close")
	_run(m, 1.0)
	assert_lt(m.intensity, 0.5, "smoothed over 3 s")
	_run(m, 7.0)
	assert_almost_eq(_db(p, "tension"), 6.0, 0.05, "at its most (tension_db_follow: heard, where -3 dB was not)")
	sim.fighters[0].percent = 15000
	m.hear("fight", sim)
	_run(m, 7.0)
	assert_almost_eq(_db(p, "tension"), lerpf(-6.0, 6.0, 0.1), 0.05, "low intensity: near -6 dB")


func test_fades_never_jump_and_take_one_to_three_seconds() -> void:
	var m := _music()
	var heard := func() -> Dictionary:  # each stem's level as heard: its own times its piece's crossfade
		var out := {}
		for id: String in m.pieces:
			for k in m.pieces[id].stems.size():
				out["%s%d" % [id, k]] = m.pieces[id].gain[k] * m.pieces[id].level
		return out
	for row: String in ["menu", "select", "fight_start", "last_stock", "results", "select", "close"]:
		var fade: float = float(m.table.states[row].fade_s)
		assert_between(fade, 1.0, 3.0, row)
		var limit: float = TICK * (1.0 / fade + db_to_linear(6.0) / float(m.table.piece_fade_s)) + 0.00001  # the loudest stem is +6 dB
		var was: Dictionary = heard.call()
		m.set_state(row)
		var most := 0.0
		for s in 240:
			if s > 0:
				m._process(TICK)
			var now: Dictionary = heard.call()
			for key: String in now:
				most = maxf(most, absf(now[key] - was[key]))
			was = now
		assert_true(most <= limit, "%s: the biggest step %f, at most %f" % [row, most, limit])
	assert_between(float(m.table.piece_fade_s), 1.0, 3.0, "a piece's crossfade")


func test_a_piece_never_restarts_while_it_plays_and_a_new_one_crossfades_in() -> void:
	var m := _music()
	m.set_state("menu")
	var menu: Music.Piece = m.pieces.main_theme
	assert_eq(menu.starts, 1)
	for row: String in ["select", "menu", "select", "menu", "select"]:
		m.set_state(row)
		_run(m, 0.5)
		assert_eq(menu.starts, 1, row + ": the same piece plays on, no restart")
	var fight: Music.Piece = m.pieces.piano_cello_sample
	m.set_state("fight_start")
	assert_eq(fight.starts, 1, "the fight's piece starts")
	assert_almost_eq(_db(fight, "drone"), 0.0, 0.01, "at its row's levels")
	assert_eq(fight.level, 0.0, "but fading in")
	_run(m, 1.0)
	assert_between(menu.level, 0.4, 0.6, "both play mid-crossfade")
	assert_between(fight.level, 0.4, 0.6)
	_run(m, 1.5)
	assert_eq(fight.level, 1.0)
	assert_eq(menu.level, 0.0, "the old piece faded out")
	for row: String in ["close", "last_stock", "fight_start"]:
		m.set_state(row)
		_run(m, 0.5)
		assert_eq(fight.starts, 1, row + ": no restart within the fight")
	m.set_state("results")
	assert_eq(menu.starts, 2, "the menu piece came back from its start (the spec's rule 4)")


## A stem that was silent is not decoded; when its row comes it joins where the others are, and stays there.
func test_a_stem_joins_in_step() -> void:
	var m := _music()
	m.set_state("fight_start")
	var p: Music.Piece = m.pieces.piano_cello_sample
	assert_false(p.players[4].playing, "the tension is not heard yet: not decoded")
	await wait_seconds(0.5)
	m.set_state("last_stock")  # adds the lament and the tension
	await wait_seconds(0.5)
	AudioServer.lock()
	var at := PackedFloat64Array(p.players.map(func(a: AudioStreamPlayer) -> float: return a.get_playback_position()))
	AudioServer.unlock()
	assert_gt(at[0], 0.3, "the piece has played on")
	for k in STEMS.size():
		assert_almost_eq(at[k], at[0], 0.006, STEMS[k])
	assert_eq(p.starts, 1)


## The main theme comes in under the loop's last quiet ring, 2 s before the cello's first note, so the fade in is over
## when that note comes and the loop's end is passed at once; then a fight takes over with its own piece from its start.
func test_the_main_theme_fades_in_before_its_first_note_loops_and_hands_over() -> void:
	var m := _music()
	var p: Music.Piece = m.pieces.main_theme
	var s := p.players[0].stream as AudioStreamOggVorbis
	assert_true(s.loop)
	assert_almost_eq(s.get_length(), 121.6, 0.0001, "38 bars, whole")
	assert_almost_eq(p.from, s.get_length() - float(m.table.piece_fade_s), 0.0001)
	var pb := s.instantiate_playback()  # mixed by hand over the loop's end: no gap, no click
	pb.start(p.from)
	var rate := AudioServer.get_mix_rate()
	var heard := pb.mix_audio(1.0, int(rate * 3.0))
	assert_eq(pb.get_loop_count(), 1)
	var step := 0.0
	var seam := int(rate * 2.0)
	for k in range(seam - 200, seam + 200):
		step = maxf(step, (heard[k] - heard[k - 1]).length())
	assert_lt(step, 0.02, "no click")
	var sum := 0.0
	for k in range(seam, seam + int(rate * 0.8)):
		sum += heard[k].length_squared()
	assert_gt(sqrt(sum / (rate * 0.8)), 0.01, "the cello's first note is there")
	m.set_state("menu")
	assert_eq(p.level, 0.0, "from silence")
	await wait_seconds(0.5)
	assert_between(p.players[0].get_playback_position(), p.from + 0.2, s.get_length(), "playing its start")
	m.set_state("fight_start")
	await wait_seconds(0.5)
	assert_between(m.pieces.piano_cello_sample.players[0].get_playback_position(), 0.2, 1.5, "the fight's piece, from its start")
	await wait_seconds(2.0)
	assert_eq([p.is_playing(), m.pieces.piano_cello_sample.level], [false, 1.0], "handed over")


func test_a_ko_ducks_the_music_and_it_comes_back() -> void:
	var m := _music()
	var sim := _sim()
	m.duck()
	assert_eq(m._duck_left, 0.0, "no fight: no duck")
	m.hear("fight", sim)
	_run(m, 3.0)
	var p: Music.Piece = m.pieces.piano_cello_sample
	var level: float = p.players[1].volume_db
	Music._player = m
	Music.ko()  # the KO's event (view/hud.gd heard()): online it comes only once confirmed
	Music._player = null
	_run(m, float(m.table.duck_in_s) + 0.05)
	assert_almost_eq(p.players[1].volume_db, level + float(m.table.duck_db), 0.01, "-12 dB under the KO")
	_run(m, float(m.table.duck_hold_s) + float(m.table.duck_out_s) + 0.1)
	assert_almost_eq(p.players[1].volume_db, level, 0.01, "back")
	sim.fighters[0].lives -= 1  # a rollback's guess: the lives fall and no event comes
	m.hear("fight", sim)
	m._process(TICK)
	assert_eq(m.duck_db, 0.0, "lives alone do not duck")


func test_the_pause_muffles_and_lowers_the_music() -> void:
	var m := _music()
	var bus := AudioServer.get_bus_index("Music")
	var filter := AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
	assert_not_null(filter, "the Music bus's low-pass")
	assert_false(AudioServer.is_bus_effect_enabled(bus, 0), "off when not paused")
	m.hear("fight", _sim())
	_run(m, 3.0)
	var p: Music.Piece = m.pieces.piano_cello_sample
	var level: float = p.players[1].volume_db
	m.hear("fight", _sim(), "", true)
	_run(m, float(m.table.pause_in_s) + 0.05)
	assert_almost_eq(filter.cutoff_hz, float(m.table.pause_hz), 1.0, "muffled at 800 Hz")
	assert_true(AudioServer.is_bus_effect_enabled(bus, 0))
	assert_almost_eq(p.players[1].volume_db, level - 6.0, 0.01, "-6 dB")
	m.hear("fight", _sim(), "", false)
	_run(m, float(m.table.pause_out_s) + 0.05)
	assert_false(AudioServer.is_bus_effect_enabled(bus, 0), "open again")
	assert_almost_eq(p.players[1].volume_db, level, 0.01)
	assert_eq(m.piece, "piano_cello_sample", "the pause keeps the fight's piece")


func test_the_slider_sets_the_music_bus_over_the_table_levels() -> void:
	var m := _music()
	m.set_state("menu")
	_run(m, 2.5)
	var level: float = m.pieces.main_theme.players[0].volume_db
	assert_eq(Music.get_volume("Music"), 0.84, "no file: 70% (the spec), the slider at 0.84")
	Music.set_volume("Music", 0.5)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), Music.to_db(0.5), 0.01)
	m._process(TICK)
	assert_almost_eq(m.pieces.main_theme.players[0].volume_db, level, 0.01, "the table's level is untouched: the slider scales the bus")
	Music._volumes = {}
	assert_eq(Music.get_volume("Music"), 0.5, "saved")


func test_music_and_sfx_buses_and_the_sfx_voices_on_the_sfx_bus() -> void:
	for bus: String in Music.BUSES:
		var i := AudioServer.get_bus_index(bus)
		assert_gt(i, 0, bus)
		assert_eq(AudioServer.get_bus_effect_count(i), 1 if bus == "Music" else 0, bus + ": the pause's low-pass only")
		assert_eq(AudioServer.get_bus_send(i), &"Master", bus)
	var s := Sfx.new()
	add_child_autofree(s)
	for p: AudioStreamPlayer in s._voices:
		assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(p.bus)), &"SFX", p.bus)


## Menus-music review #11: the pause panel's drag sets the bus at once and saves once, when the panel closes.
func test_a_drag_saves_once() -> void:
	Music.set_volume("Music", 0.5, false)
	assert_false(FileAccess.file_exists(Music.path), "not written per step")
	assert_true(Music.unsaved)
	Music.save()
	assert_true(FileAccess.file_exists(Music.path), "written")
	assert_false(Music.unsaved)
	Music._volumes = {}


func test_volumes_are_saved_and_loaded() -> void:
	assert_eq(Music.get_volume("SFX"), 1.0, "no file: full")
	Music.set_volume("Music", 0.25)
	Music.set_volume("SFX", 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), Music.to_db(0.25), 0.01)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "0 is off")
	Music._volumes = {}
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), 0.0)
	Music.apply_volumes()
	assert_eq(Music.get_volume("Music"), 0.25)
	assert_eq(Music.get_volume("SFX"), 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), Music.to_db(0.25), 0.01, "loaded onto the bus")
	Music._volumes = {}
	var f := FileAccess.open(Music.path, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	assert_eq(Music.get_volume("Music"), 0.84, "a bad file: the default")


## Swarm sound #8: the slider's place is squared into the level, so its half way is -12 dB and not -6; a file saved
## before (version 1, amplitudes) sounds as it did.
func test_a_slider_is_squared_and_an_old_file_keeps_its_loudness() -> void:
	assert_almost_eq(Music.to_db(0.5), linear_to_db(0.25), 0.001, "half way: -12 dB")
	var f := FileAccess.open(Music.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "volumes": {"Music": 0.25, "SFX": 1.0}}))
	f.close()
	assert_almost_eq(Music.get_volume("Music"), 0.5, 0.0001, "version 1 kept the amplitude: its place is the root")
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.25), 0.01, "as loud as before")


## Smash part 6.7: the sound test holds a piece at a fight row; the screens' rows wait until it lets go.
func test_the_sound_test_holds_a_piece_at_a_row() -> void:
	var m := _music()
	m.hear("menu", null)
	var id: String = m.table.stages.get("swamp", "swamp")
	for row: String in Music.FIGHT_ROWS:
		m.hold(id, row)
		assert_eq([m.held, m.piece, m.state], [true, id, row])
		assert_eq(m.intensity, 1.0 if row == "close" else 0.0, "Close is heard with its tension stem up")
		var p := m.pieces.get(id) as Music.Piece
		if p != null and row == Music.FIGHT_ROWS[0]:  # it comes in at the row's levels at once; the next rows ease there
			assert_eq(p.gain, p.target, row)
	m.hear("fight", _sim())
	assert_eq(m.state, "last_stock", "a held piece is not taken away by the screen")
	m.release()
	m.hear("menu", null)
	assert_eq([m.held, m.state, m.piece], [false, "menu", m.table.states.menu.piece], "let go: the menu's row again")


## Swarm sound #1, #2, #5: the "_follow" levels are the table's, beside the composer's first ones (Music.FOLLOW).
func test_the_table_keeps_both_sets_of_levels() -> void:
	var t := _music().table
	assert_eq(t.tension_db, [-12.0, -3.0])
	assert_eq(t.tension_db_follow, [-6.0, 6.0])
	assert_eq(t.states.last_stock.levels.drone, -6.0, "the first levels, for FOLLOW off")
	assert_eq(t.states.last_stock.levels_follow.song, 1.5, "a map's song, a little up on the last stock")


## The web's loading page plays the theme first (tools/net/web_shell.html): the game's copy takes over at the page's
## place, after the page's has faded out, in a fast fade; with no copy sounding the theme starts as it always did.
func test_the_theme_goes_on_where_the_loading_page_left_it() -> void:
	var asked := []
	var real: Callable = Music.page_at
	Music.page_at = func(fade: float) -> float:
		asked.append(fade)
		return 30.0
	var m := _music()
	m.set_state("menu")
	var p: Music.Piece = m.pieces.main_theme
	m._process(TICK)
	assert_eq([asked, p.is_playing()], [[Music.HAND_S], false], "asked once; silent while the page's copy fades out")
	for n in 12:
		m._process(TICK)
	assert_true(p.is_playing(), "it comes in when the page's is out")
	assert_between(p.players[0].get_playback_position(), 30.0 + Music.HAND_S, 30.6, "where the page's ended, not at its start")
	for n in 12:
		m._process(TICK)
	assert_eq(p.level, 1.0, "in within a fifth of a second, not the 2 s of a first start")
	m.set_state("select")
	m._process(TICK)
	assert_eq([asked.size(), p.starts], [1, 1], "the page is asked once, and the theme never restarts")
	var hung := _music()
	hung.set_state("menu")
	hung._process(TICK)
	OS.delay_msec(900)  # the title opens: no frame is drawn, and the page's copy plays on
	hung._process(0.9)
	assert_between(hung.pieces.main_theme.players[0].get_playback_position(), 30.9, 31.5, "the seconds of a hang are not heard twice")
	Music.page_at = func(_fade: float) -> float: return -1.0
	var plain := _music()
	plain.set_state("menu")
	plain._process(TICK)
	var q: Music.Piece = plain.pieces.main_theme
	assert_true(q.is_playing(), "no copy on the page: at once, as before")
	assert_almost_eq(q.players[0].get_playback_position(), q.from, 0.2, "from its own start")
	Music.page_at = real
