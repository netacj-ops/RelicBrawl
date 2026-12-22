extends GutTest
## The menu and match-flow sounds (view/sfx.gd Sfx.ui, art/sfx/ui): every name the game calls has its file, and the
## shared voices sit on the SFX bus (the Effects slider) with Stream playback, as the fight's voices do for the web.

const NAMES := ["count_3", "count_2", "count_1", "count_go", "game", "menu_move", "menu_confirm", "menu_back",
		"chip_lift", "chip_drop", "chip_blocked", "ready", "versus_slam", "pause_in", "pause_out", "stock_pop",
		"ko_glint", "results_reveal", "storm_pass", "storm_drift"]


class Ear extends Sfx:
	var heard: Array = []  # [slot, fighter]

	func play(slot: String, who: int, _frame: int, _x: float, _db := 0.0, _pitch := 1.0) -> void:
		heard.append([slot, who])


## Smash part 6: a play has its own pitch (a small hit's tick higher, a meteor's lower) under its small spread, and
## the crowd's gasp has its two takes.
func test_a_play_takes_its_own_pitch() -> void:
	var got: Array[float] = []
	for pitch: float in [1.0, 1.3]:
		var s: Sfx = add_child_autofree(Sfx.new())
		s.play("metal_tick", 0, 7, 0.0, 0.0, pitch)
		got.append(s._voices[s._slot.find("metal_tick")].pitch_scale)
		assert_eq(s.takes.get("crowd_gasp", []).size(), 2, "art/sfx/crowd_gasp_0.wav and _1")
	assert_almost_eq(got[1] / got[0], 1.3, 0.001, "the same take and spread, 1.3 times as high")


## Swarm sound #4, #7: the air jump, the ledge's catch, a roll, a dodge and a grab's reach are heard on entering them,
## once also when a rollback shows the same step twice; a bounce and an edge slip from their events; a shield is not.
func test_the_silent_moves_are_heard_once() -> void:
	const S := Fighter.State
	var ear := Ear.new()
	add_child_autofree(ear)
	var sim := Sim.new(2, 1, 3)
	var f: Fighter = sim.fighters[0]
	var none: Array[Dictionary] = []
	var view := Rect2(0, 0, 480, 270)
	f.state = S.AIR
	f.state_frame = 5
	ear.moves(none, sim.fighters, 100, view)
	assert_eq(ear.heard, [], "the first look: nothing")
	for again in 2:  # the second time is a rollback's: the jump taken back and stepped again
		f.jumps_left -= 1
		f.state_frame = 6
		ear.moves(none, sim.fighters, 101, view)
		assert_eq(ear.heard, [["jump", 0]], "the air jump, once")
		f.jumps_left += 1
		f.state_frame = 5
		ear.moves(none, sim.fighters, 100, view)
	var frame := 200
	for row: Array in [[S.ROLL_F, "whiff_light"], [S.AIR_DODGE, "whiff_light"], [S.GRAB, "whiff_light"], [S.LEDGE_HANG, "grab"], [S.SHIELD, ""]]:
		f.state = S.IDLE
		ear.moves(none, sim.fighters, frame, view)
		ear.heard.clear()
		f.state = row[0]
		f.state_frame = 0
		ear.moves(none, sim.fighters, frame + 1, view)
		assert_eq(ear.heard, [] if row[1] == "" else [[row[1], 0]], "state %d" % row[0])
		frame += 10
	ear.heard.clear()
	ear.moves([{"type": "bounce", "player": 1, "x": 0, "y": 0, "surface": 1}, {"type": "edge_slip", "player": 0, "x": 0, "y": 0, "facing": 1}] as Array[Dictionary],
			sim.fighters, 300, view)
	assert_eq(ear.heard, [["body_fall", 1], ["land", 0]], "a wall and an edge")
	for slot: String in ["jump", "whiff_light", "grab", "body_fall", "land"]:
		assert_true(ear.takes.has(slot), "its takes: " + slot)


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
