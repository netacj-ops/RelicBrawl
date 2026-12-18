extends GutTest
## The music (view/music.gd, decisions 126 and 127): the track follows the sim's saved state (GO, the last stock,
## GAME), a rollback cannot flap it, the loops are there, and the Music and SFX volumes are kept.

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


func _sim(lives := 3) -> Sim:
	var sim := Sim.new(2, 1, lives, Tuning.new(), Moves.from_file())
	for f: Fighter in sim.fighters:
		f.start_wait = Fighter.START_WAIT
	return sim


func _steps(sim: Sim, n: int) -> void:
	for k in n:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))


func test_the_menus_play_the_title_theme_and_the_controls_screen_keeps_what_plays() -> void:
	for screen: String in ["title", "menu", "fighters", "stages"]:
		assert_eq(Music.track(screen, _sim(), ""), Music.TITLE, screen)
	assert_eq(Music.track("controls", _sim(), Music.BATTLE), Music.BATTLE, "the controls from the pause panel")
	assert_eq(Music.track("controls", _sim(), Music.TITLE), Music.TITLE, "and from the menu")


func test_silent_until_go_then_the_battle_track() -> void:
	var sim := _sim()
	var m: Music = autofree(Music.new())
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, "", "under the veil, before GO")
	_steps(sim, Fighter.START_WAIT - 1)
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, "", "the frame before GO")
	_steps(sim, 1)
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, Music.BATTLE, "GO")


func test_the_last_stock_track_once_any_fighter_is_on_his_last_life() -> void:
	var sim := _sim()
	_steps(sim, Fighter.START_WAIT)
	var m: Music = autofree(Music.new())
	m.show_state("fight", sim, sim.frame)
	sim.fighters[0].lives = 2
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, Music.BATTLE)
	sim.fighters[1].lives = 1
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, Music.LAST)


func test_silence_at_game_and_on_the_results() -> void:
	var sim := _sim()
	_steps(sim, Fighter.START_WAIT)
	var m: Music = autofree(Music.new())
	sim.fighters[1].lives = 1
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, Music.LAST)
	sim.fighters[1].lives = 0
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, "", "GAME")
	m.show_state("results", sim, sim.frame)
	assert_eq(m.now, "", "the results")
	m.show_state("menu", sim, sim.frame)
	assert_eq(m.now, Music.TITLE, "back to the menu")


## The track is read from what save_state() keeps: a rollback to a state before the KO gives the battle track again.
func test_the_track_is_read_from_the_saved_state() -> void:
	var sim := _sim()
	_steps(sim, Fighter.START_WAIT)
	var before := sim.save_state()
	sim.fighters[0].lives = 1
	assert_eq(Music.track("fight", sim, ""), Music.LAST)
	sim.load_state(before)
	assert_eq(Music.track("fight", sim, ""), Music.BATTLE)


## Online, a KO the prediction showed and a late packet took back never reaches the music: a change waits until the
## frame that asked for it is confirmed.
func test_a_rollback_cannot_flap_the_music() -> void:
	var sim := _sim()
	_steps(sim, Fighter.START_WAIT)
	var m: Music = autofree(Music.new())
	m.show_state("fight", sim, sim.frame)
	assert_eq(m.now, Music.BATTLE)
	var real := sim.save_state()
	_steps(sim, 2)
	sim.fighters[0].lives = 1  # a predicted KO
	var confirmed := sim.frame - 2
	m.show_state("fight", sim, confirmed)
	_steps(sim, 1)
	m.show_state("fight", sim, confirmed + 1)
	assert_eq(m.now, Music.BATTLE, "not before it is confirmed")
	sim.load_state(real)  # the rollback: the KO was a wrong guess
	_steps(sim, 4)
	m.show_state("fight", sim, sim.frame - 1)
	assert_eq(m.now, Music.BATTLE, "never flapped to the last stock and back")
	sim.fighters[0].lives = 1  # a real KO this time
	var at := sim.frame
	m.show_state("fight", sim, at - 3)
	assert_eq(m.now, Music.BATTLE)
	_steps(sim, 3)
	m.show_state("fight", sim, at)
	assert_eq(m.now, Music.LAST, "once confirmed")


func test_three_looping_tracks() -> void:
	for id: String in [Music.TITLE, Music.BATTLE, Music.LAST]:
		var s := load(Music.DIR + id + ".ogg") as AudioStreamOggVorbis
		assert_not_null(s, id)
		assert_gt(s.get_length(), 60.0, id)
	var m: Music = add_child_autofree(Music.new())
	m.play(Music.BATTLE)
	assert_true((m._decks[m._on].stream as AudioStreamOggVorbis).loop, "loops")
	assert_eq(m._decks[m._on].bus, &"Music")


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
