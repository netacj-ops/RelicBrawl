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
	s.takes["jaguar_snake_bite"] = [AudioStreamWAV.new()]
	assert_eq(s.unwarmed(PackedStringArray(["ronin"])).size(), 2, "and his serpent's voice")
