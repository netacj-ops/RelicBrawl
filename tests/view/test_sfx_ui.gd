extends GutTest
## The menu and match-flow sounds (view/sfx.gd Sfx.ui, art/sfx/ui): every name the game calls has its file, and the
## shared voices sit on the SFX bus (the Effects slider) with Stream playback, as the fight's voices do for the web.

const NAMES := ["count_3", "count_2", "count_1", "count_go", "game", "menu_move", "menu_confirm", "menu_back",
		"chip_lift", "chip_drop", "chip_blocked", "ready", "versus_slam", "pause_in", "pause_out", "stock_pop",
		"ko_glint", "results_reveal", "storm_pass", "storm_drift"]


func test_every_ui_sound_has_its_file() -> void:
	for name: String in NAMES:
		assert_true(ResourceLoader.exists(Sfx.UI_DIR + name + ".ogg"), name)


func test_a_ui_sound_plays_on_a_shared_sfx_voice_with_its_own_pitch() -> void:
	Sfx.ui("menu_move")
	await wait_physics_frames(2)
	assert_eq(Sfx._ui.size(), Sfx.UI_VOICES)
	for p: AudioStreamPlayer in Sfx._ui:
		assert_true(p.is_inside_tree())
		assert_eq(p.bus, &"SFX")
		assert_eq(p.playback_type, AudioServer.PLAYBACK_TYPE_STREAM)
	var p: AudioStreamPlayer = Sfx._ui[(Sfx._ui_next + Sfx.UI_VOICES - 1) % Sfx.UI_VOICES]
	assert_not_null(p.stream)
	assert_almost_eq(p.pitch_scale, 1.0, Sfx.UI_PITCH + 0.0001)


func test_a_name_with_no_file_plays_nothing() -> void:
	var next: int = Sfx._ui_next
	Sfx.ui("no_such_sound")
	assert_eq(Sfx._ui_next, next)


func test_the_metal_layers_load_four_takes_each_under_their_switch() -> void:
	var s := Sfx.new()
	add_child_autofree(s)
	for slot: String in ["metal_tick", "metal_ring", "shield_clank"]:
		assert_eq(s.takes.get(slot, []).size(), 4, slot)
	for slot: String in Sfx.METAL_TRIM:
		assert_true(slot in Sfx.SLOTS, "a trimmed slot is a real slot: " + slot)


func _three(lives: Array) -> Array:
	var out: Array = []
	for l: int in lives:
		var f := Fighter.new()
		f.lives = l
		out.append(f)
	return out


func test_a_ko_grows_with_what_it_decides() -> void:
	var slots := func(layers: Array) -> Array: return layers.map(func(l: Array) -> String: return l[0])
	assert_eq(slots.call(Sfx.ko_layers(_three([2, 1, 3]), 1)), ["ko_boom", "ko_crowd", "ko_chime"], "stocks left: a normal KO")
	assert_eq(slots.call(Sfx.ko_layers(_three([2, 0, 3]), 1)), ["ko_boom_last", "ko_crowd_last", "ko_chime", "ko_horn"],
			"his last stock, two fight on: the stinger")
	assert_eq(slots.call(Sfx.ko_layers(_three([2, 0, 0]), 2)), ["ko_boom_game", "ko_crowd_game", "ko_chime_game", "ko_horn_game"],
			"the game-winning KO")
	assert_eq(slots.call(Sfx.ko_layers([], 0)), ["ko_boom", "ko_crowd", "ko_chime"], "no fighters known: a normal KO")
	var s := Sfx.new()
	add_child_autofree(s)
	for layer: Array in Sfx.ko_layers(_three([0, 0]), 0) + Sfx.ko_layers(_three([0, 1, 1]), 0) + Sfx.ko_layers(_three([1]), 0) + [["ko_hit"]]:
		assert_true(s.takes.has(layer[0]), "its file: " + layer[0])


func test_two_kos_at_once_cannot_clip() -> void:
	add_child_autofree(Sfx.new())
	add_child_autofree(Sfx.new())
	assert_eq(AudioServer.get_bus_effect_count(0), 1, "one limiter, however many matches")
	assert_eq((AudioServer.get_bus_effect(0, 0) as AudioEffectHardLimiter).ceiling_db, Sfx.CEILING_DB)


## The press that changes a screen clicks, and the transition's wind sounds with it, not over it.
func test_a_storm_does_not_cut_the_click() -> void:
	Sfx.ui("menu_confirm")
	var click: AudioStreamPlayer = Sfx._ui[Sfx._ui_click]
	var heard: AudioStream = click.stream
	Sfx.ui("storm_drift")
	assert_eq(click.stream, heard)
