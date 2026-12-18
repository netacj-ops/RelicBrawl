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
