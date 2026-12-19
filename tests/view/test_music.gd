extends GutTest
## The music (view/music.gd): the owner's one track loops and keeps playing on every screen, and the Music and SFX
## volumes (decision 127) are kept.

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


func test_one_track_that_loops() -> void:
	var s := load(Music.DIR + Music.THEME + ".ogg") as AudioStreamOggVorbis
	assert_not_null(s)
	assert_gt(s.get_length(), 45.0, "the whole swamp song")
	var m: Music = add_child_autofree(Music.new())
	m.play(Music.THEME)
	assert_true((m._decks[m._on].stream as AudioStreamOggVorbis).loop, "loops")
	assert_eq(m._decks[m._on].bus, &"Music")


func test_a_ko_dips_the_music_and_it_comes_back() -> void:
	var kept := Music._player
	var m: Music = add_child_autofree(Music.new())
	Music._player = m
	m.play(Music.THEME)
	m._gain[m._on] = 1.0
	var sim := Sim.new()
	var f := Fighter.new()
	f.lives = 3
	sim.fighters = [f] as Array[Fighter]
	Music.follow("fight", sim, 0)
	m._process(0.0)
	assert_almost_eq(m._decks[m._on].volume_db, Music.LEVEL_DB, 0.01, "no KO, no dip")
	f.lives = 2
	Music.follow("fight", sim, 0)
	m._process(0.0)
	assert_almost_eq(m._decks[m._on].volume_db, Music.LEVEL_DB + Music.KO_DUCK_DB, 0.01, "dipped under the blast")
	m._process(Music.KO_HOLD + Music.KO_BACK)
	assert_almost_eq(m._decks[m._on].volume_db, Music.LEVEL_DB, 0.01, "back")
	Music._player = kept


func test_it_keeps_playing_through_every_screen_without_restarting() -> void:
	var m: Music = add_child_autofree(Music.new())
	m.play(Music.THEME)
	var deck := m._on
	for screen: String in ["title", "menu", "fighters", "stages", "fight", "controls", "results"]:
		m.play(Music.THEME)
		assert_eq(m.now, Music.THEME, screen)
		assert_eq(m._on, deck, screen + ": the same deck, no restart or crossfade")


func test_music_and_sfx_buses_with_no_effects_and_the_sfx_voices_on_the_sfx_bus() -> void:
	for bus: String in Music.BUSES:
		var i := AudioServer.get_bus_index(bus)
		assert_gt(i, 0, bus)
		assert_eq(AudioServer.get_bus_effect_count(i), 0, bus)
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
	assert_eq(Music.get_volume("Music"), 1.0, "no file: full")
	Music.set_volume("Music", 0.25)
	Music.set_volume("SFX", 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.25), 0.01)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "0 is off")
	Music._volumes = {}
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), 0.0)
	Music.apply_volumes()
	assert_eq(Music.get_volume("Music"), 0.25)
	assert_eq(Music.get_volume("SFX"), 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.25), 0.01, "loaded onto the bus")
	Music._volumes = {}
	var f := FileAccess.open(Music.path, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	assert_eq(Music.get_volume("Music"), 1.0, "a bad file: full")
