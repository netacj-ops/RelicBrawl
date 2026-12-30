extends GutTest
## The fight's sounds pan through a bus AudioEffectPanner (view/sfx.gd). The web build's default playback type, Sample,
## does not run bus effects, so the voices ask for Stream playback, where it does.


func test_every_sfx_voice_uses_stream_playback_so_its_bus_panner_runs_on_the_web() -> void:
	var s := Sfx.new()
	add_child_autofree(s)
	assert_eq(s._voices.size(), Sfx.VOICES)
	for p: AudioStreamPlayer in s._voices:
		assert_eq(p.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, p.bus)
		assert_true(AudioServer.get_bus_effect(AudioServer.get_bus_index(p.bus), 0) is AudioEffectPanner, p.bus)


## Before a fight only its own fighters' takes and the shared ones are made ready, each once: all ten's held the first fight up for seconds.
func test_only_the_takes_of_this_fight_are_made_ready() -> void:
	var s: Sfx = autofree(Sfx.new())
	var shared := AudioStreamWAV.new()
	var his := AudioStreamWAV.new()
	var others := AudioStreamWAV.new()
	s.takes = {"clank": [shared], "knight_hit": [his], "ronin_hit": [others]}
	var left: Array[AudioStream] = s.unwarmed(PackedStringArray(["knight", "knight"]))
	assert_eq(left.size(), 2, "each once, with two of one fighter too")
	assert_true(left.has(shared) and left.has(his), "the shared and his own")
	assert_false(left.has(others), "not those of a fighter who is not in it")
	s._tried[shared] = true
	s._tried[his] = true
	assert_eq(s.unwarmed(PackedStringArray(["knight"])).size(), 0, "each once")
	assert_eq(s.unwarmed(PackedStringArray(["ronin"])).size(), 1, "his turn comes with his fight")


func test_the_ronins_sounds_are_known_and_wait_on_what_happens() -> void:
	const E := preload("res://view/effects.gd")
	for key: String in E.OWN_ONLY:
		for c: Array in E.OWN_ONLY[key]:
			assert_true(Sfx.OWN.has(c[1]), "%s: %s" % [key, c[1]])
	var f: Fighter = Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["ronin", "gladiator"])).fighters[0]
	f.ground = 0
	f.state = Fighter.State.SPECIAL
	f.move = f._moves.names.find("nspecial")
	f.charge = 30
	assert_true(E._unheard("beam", f), "a short hold sends no beam")
	f.charge = 31
	assert_false(E._unheard("beam", f))
	f.move = f._moves.names.find("sspecial")
	f.state_frame = 21
	assert_false(E._unheard("swing_heavy", f) or E._unheard("skid", f))
	f.state_frame = 28
	f.ground = -1
	assert_true(E._unheard("swing_heavy", f) and E._unheard("skid", f), "he met someone, and flies")
