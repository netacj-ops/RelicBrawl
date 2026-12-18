extends GutTest
## The hit effects (view/effects.gd): which of art/fx/'s sheets each event, landing, dash and skid starts.

const S := Fighter.State


func _effects() -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	add_child_autofree(fx)
	return fx


func _one(e: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = [e]
	return events


func _kinds(fx: Effects) -> Array:
	return fx._fx.map(func(e: Dictionary) -> String: return e.kind)


func test_every_sheet_is_whole_cells_in_a_row() -> void:
	var sheets := Effects.load_sheets(Effects.FX_DIR)
	assert_eq(sheets.size(), 18, "fx.json's 18 sheets")
	for fx_name: String in sheets:
		var s: Dictionary = sheets[fx_name]
		assert_not_null(s.tex, fx_name)
		if s.tex != null:
			assert_eq(Vector2(s.tex.get_width(), s.tex.get_height()), Vector2(s.cell.x * s.frames, s.cell.y), fx_name)
		assert_true(s.frames > 0 and s.ticks > 0, fx_name)
		assert_true(Rect2(Vector2.ZERO, s.cell).grow(1.0).has_point(s.anchor), fx_name + ": the anchor is on the cell")


func test_a_hit_starts_the_sheet_for_its_knockback() -> void:
	var fx := _effects()
	# [kb, damage, sheet]: 0 damage is a hit on an invincible fighter; the bands 60 and 120 are fable-refine's (ours)
	for c: Array in [[150, 0, "hit_weak"], [59, 40, "hit_weak"], [60, 40, "hit_medium"], [119, 40, "hit_medium"],
			[120, 40, "hit_strong"], [200, 40, "hit_strong"]]:
		fx.clear()
		fx.step(_one({"type": "hit", "target": 1, "x": 0, "y": 0, "damage": c[1], "kb": c[0]}))
		assert_eq(_kinds(fx), [c[2]], "kb %d, damage %d" % [c[0], c[1]])
	fx.clear()
	var meteor := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150,
		"tags": PackedStringArray(["meteor"])}
	fx.step(_one(meteor))
	assert_eq(_kinds(fx), ["hit_meteor"], "a meteor hit has its own sheet")
	fx.clear()
	var a := Fighter.new()
	a.facing = -1
	var fighters: Array = [Fighter.new(), a]
	fx.step(_one({"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 80, "angle": 14000}), fighters)
	assert_eq([fx._fx[0].kind, fx._fx[0].flip], ["hit_medium", -1.0], "sent left by a bair facing right: mirrored")
	fx.clear()
	fx.step(_one({"type": "hit", "attacker": 1, "target": 0, "x": 0, "y": 0, "damage": 40, "kb": 80, "angle": 4000}), fighters)
	assert_eq(fx._fx[0].flip, 1.0, "sent right by a bair facing left: as drawn")
	fx.clear()
	fx.sheets = {}
	fx.step(_one(meteor))
	assert_eq(_kinds(fx), ["meteor"], "without its sheet a meteor hit falls back to its code drawing")


func test_shield_hits_bounces_and_kos_turn_and_colour_their_sheets() -> void:
	var fx := _effects()
	fx.step(_one({"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 300}))
	assert_eq([fx._fx[0].kind, fx._fx[0].colour], ["shield_ring", Color.BLUE.lightened(0.5)], "the shielder's colour")
	fx.clear()
	fx.step(_one({"type": "shield_break", "target": 1, "x": 0, "y": 0}))
	assert_eq([fx._fx[0].kind, fx._fx[0].colour], ["shield_break", Color.BLUE.lightened(0.5)], "tinted like the ring")
	fx.clear()
	fx.step(_one({"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "hitlag": 20}))
	assert_eq([fx._fx[0].kind, fx._fx[0].colour], ["parry", Color.WHITE], "the parry's gold glint, untinted")
	assert_gt(fx.flash, 0, "and a short screen flash")
	fx.clear()
	fx.step(_one({"type": "bounce", "player": 0, "x": 80 * Fighter.SUB, "y": 200 * Fighter.SUB, "surface": 1}))
	assert_eq(fx._fx[0].kind, "land_dust")
	assert_almost_eq(float(fx._fx[0].angle), -PI / 2.0, 0.001, "off the stage's left side: it puffs out to the left")
	fx.clear()
	fx.step(_one({"type": "bounce", "player": 0, "x": 240 * Fighter.SUB, "y": 280 * Fighter.SUB, "surface": 2}))
	assert_eq(fx._fx[0].at, Vector2(240, 240), "off the underside: at his head, under the stage")
	fx.clear()
	fx.step(_one({"type": "ko", "player": 0, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 2}))
	assert_eq([fx._fx[0].kind, fx._fx[0].at], ["ko_burst", Vector2(0, 135)], "on the screen's edge")
	assert_almost_eq(float(fx._fx[0].angle), 0.0, 0.001, "from the left it points right, into the screen")
	await wait_process_frames(2)  # _draw runs with the turned sheets
	assert_eq(_kinds(fx).size(), 1)


func test_a_landing_a_dash_and_a_skid_raise_dust_once() -> void:
	var fx := _effects()
	var none: Array[Dictionary] = []
	var f := Fighter.new()
	f.spawn(200, 100)
	f.state = S.AIR
	var fighters: Array = [f]
	fx.step(none, fighters)
	assert_eq(_kinds(fx), [], "the first step only notes the states")
	f.state = S.LANDING
	fx.step(none, fighters)
	assert_eq(_kinds(fx), [], "a landing's dust comes from the sim's keyed land event, not the state change")
	fx.step(_one({"type": "land", "player": 0, "x": 200 * Fighter.SUB, "y": 100 * Fighter.SUB, "state": S.LANDING}), fighters)
	assert_eq(_kinds(fx), ["land_dust"])
	assert_eq(fx._fx[0].at, Vector2(200, 100), "under his feet")
	f.state = S.TURN_DASH
	f.facing = -1
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["land_dust"], "a dash back stands still first")
	f.state = S.DASH
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["land_dust", "dash_dust"])
	assert_eq([fx._fx[1].at, fx._fx[1].flip], [Vector2(203, 100), -1.0], "behind his back foot, mirrored to face left")
	f.state = S.SKID
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["land_dust", "dash_dust", "dash_dust"])
	f.state = S.DASH
	f.state_frame = 6
	fx.step(none, fighters)
	f.state_frame = 0
	fx.step(none, fighters)
	assert_eq(_kinds(fx).count("dash_dust"), 4, "a re-dash: DASH again from state_frame 0")
	fx.step(none, fighters)
	assert_eq(_kinds(fx).count("dash_dust"), 4, "a frozen DASH keeps its state_frame: no more")
	await wait_process_frames(2)  # _draw runs with the mirrored sheet
	fx.clear()
	f.state = S.SKID
	fx.step(none, fighters)
	assert_eq(_kinds(fx), [], "after clear() the first step only notes the states again, even a changed one")


func test_a_fast_fall_starts_a_glint() -> void:
	var fx := _effects()
	var none: Array[Dictionary] = []
	var f := Fighter.new()
	f.spawn(200, 100)
	f.state = S.AIR
	var fighters: Array = [f]
	fx.step(none, fighters)
	f.fast_fall = 1
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["fastfall_glint"])
	assert_eq(fx._fx[0].at, Vector2(200, 100 - Effects.GLINT_UP), "at his chest")
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["fastfall_glint"], "once: the fast fall goes on")
	await wait_process_frames(2)  # _draw runs with it


## MVP §11: a grab flashes once on the ledge's corner, when the snap ends with his hand on it.
func test_a_ledge_grab_flashes_once_on_the_corner() -> void:
	var fx := _effects()
	var none: Array[Dictionary] = []
	var f := Fighter.new()
	f.spawn(200, 100)
	f.state = S.AIR
	var fighters: Array = [f]
	fx.step(none, fighters)
	f.state = S.LEDGE_HANG
	f.state_frame = 0
	f.facing = -1  # on the right ledge, facing the stage
	fx.step(none, fighters)
	assert_eq(_kinds(fx), [], "the grab step: halfway, the hand not home yet")
	f.state_frame = 1
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["ledge_catch"])
	assert_eq(fx._fx[0].at, Vector2(192, 68), "on the corner: HANG_X toward the stage, HANG_Y above his feet")
	f.state_frame = 2
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["ledge_catch"], "once: the hang goes on")
	f.state = S.LEDGE_CLIMB
	fx.step(none, fighters)
	f.state = S.LEDGE_HANG
	f.state_frame = 2  # a step that skips frame 1 still flashes
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["ledge_catch", "ledge_catch"], "every grab flashes")
	await wait_process_frames(2)  # _draw runs with it


## A rollback re-steps frames: a fighter shown entering his jump on frame 10, then put back to frame 9 and stepped
## into it again on frame 10, jumps once in sound. Entering it on another frame is a new jump.
func test_a_rollbacks_re_step_does_not_play_a_state_sound_twice() -> void:
	var fx: Effects = autofree(Effects.new())
	var f := Fighter.new()
	f.state = Fighter.State.IDLE
	var fighters := [f]
	var none: Array[Dictionary] = []
	fx.step(none, fighters, 9)
	f.state = Fighter.State.JUMPSQUAT
	fx.step(none, fighters, 10)
	assert_eq(fx.plays, 1, "the jump")
	f.state = Fighter.State.IDLE  # the rollback: back to frame 9, then frame 10 again
	fx.step(none, fighters, 9)
	f.state = Fighter.State.JUMPSQUAT
	fx.step(none, fighters, 10)
	assert_eq(fx.plays, 1, "the re-step's jump is not heard again")
	f.state = Fighter.State.IDLE
	fx.step(none, fighters, 20)
	f.state = Fighter.State.JUMPSQUAT
	fx.step(none, fighters, 21)
	assert_eq(fx.plays, 2, "a new jump is")


## The dynamic sounds (view/sfx.gd): a take from the hash, moved on one when it is the take that fighter had last.
func test_a_sound_never_repeats_the_take_he_had_last() -> void:
	assert_eq(Sfx.pick(7, 5, 2), 3, "7 % 5 is 2, his last: the next one")
	assert_eq(Sfx.pick(7, 5, 0), 2, "not his last: the hash's take")
	assert_eq(Sfx.pick(9, 1, 0), 0, "one take: it repeats")
	var fx: Effects = autofree(Effects.new())
	for slot: String in Sfx.SLOTS:
		assert_gt(fx.sound.takes.get(slot, []).size(), 2, "%s has its takes" % slot)


## A sword connects with its swish and the blade, never the fist recordings. A pummel stays a fist.
class Heard extends Effects:
	var heard: Array = []

	func _play(slot: String, db := 0.0, who := -1, _at := Vector2.INF) -> void:
		heard.append([slot, db, who])
		super._play(slot, db, who, _at)


func _heard() -> Heard:
	var fx := Heard.new()
	add_child_autofree(fx)
	fx.colours = [Color.RED, Color.BLUE]
	fx.names = PackedStringArray(["gladiator", "ronin"])
	return fx


func test_a_sword_hit_is_a_swish_and_metal_not_a_punch() -> void:
	var fx := _heard()
	var jab := Moves.NAMES.find("jab1")
	var smash := Moves.NAMES.find("fsmash")
	fx.step(_one({"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 30, "kb": 40, "move": jab}))
	assert_eq(fx.heard, [["whiff_light", -1.0, 0], ["mat_bronze", -4.5, 0]], "a jab: light swish, then bronze")
	fx.heard.clear()
	fx.step(_one({"type": "hit", "attacker": 1, "target": 0, "x": 0, "y": 0, "damage": 80, "kb": 140, "move": smash}))
	assert_eq(fx.heard, [["whiff_heavy", -8.0, 1], ["mat_steel", -4.0, 1], ["thump", 0.0, 1]],
		"a smash from the ronin: heavy swish, then steel, and a thump under the strong hit")
	fx.heard.clear()
	fx.step(_one({"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 0, "kb": 0, "move": jab}))
	assert_eq(fx.heard, [["whiff_light", -7.0, 0], ["mat_bronze", -10.5, 0]], "a hit that deals nothing is quieter")
	for row: Array in fx.heard:
		assert_false(String(row[0]).begins_with("hit_"), "no fist on a sword")


func test_a_swing_plays_with_the_trail_and_a_held_smash_stays_quiet() -> void:
	var fx := _heard()
	var f := Fighter.new()
	f.state = S.IDLE
	var fighters: Array = [f]
	var none: Array[Dictionary] = []
	fx.step(none, fighters, 1)
	f.state = S.ATTACK
	f.move = Moves.NAMES.find("jab1")
	fx.step(none, fighters, 2)
	assert_eq(fx.heard, [], "the jab is silent on the wind-up frame")
	f.state_frame = _trail_start("jab1")
	fx.step(none, fighters, 3)
	assert_eq(fx.heard, [["whiff_light", 2.0, 0]], "the jab's swing arrives with the trail")
	f.state = S.IDLE
	f.state_frame = 0
	fx.step(none, fighters, 4)
	f.state = S.ATTACK
	f.move = Moves.NAMES.find("fsmash")
	f.charge = 8
	f.state_frame = 6  # the charge frame: the sword is still held
	fx.heard.clear()
	fx.step(none, fighters, 5)
	assert_eq(fx.heard, [], "a held smash does not swish")
	f.state_frame = _trail_start("fsmash")  # the trail's first frame, after the release
	fx.step(none, fighters, 16)
	assert_eq(fx.heard, [["whiff_heavy", 4.0, 0]], "the smash's swing is the heavy swish, with the trail")


func test_a_throw_is_a_throw_and_a_quiet_thump_and_a_pummel_stays_a_fist() -> void:
	var fx := _heard()
	var pair: Array = [Fighter.new(), Fighter.new()]
	fx.step(_one({"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 80, "facing": 1}), pair)
	assert_eq(fx.heard, [["throw", 6.5, 0], ["thump", -2.5, 0]], "the throw, then a body thump under it")
	fx.heard.clear()
	fx.step(_one({"type": "pummel", "attacker": 0, "target": 1, "x": 0, "y": 0}))
	assert_eq(fx.heard, [["hit_light", -6.0, 0]], "the pummel is still the fist, and quieter")
	fx.heard.clear()
	fx.step(_one({"type": "ko", "player": 0, "x": 0, "y": 0, "lives": 1}))
	assert_eq(fx.heard, [["ko", 0.0, 0], ["thump", 0.0, 0]], "the KO blast and its thump (the owner approved the thump)")


func test_a_missing_footstool_puff_lands_on_the_jumpers_feet() -> void:
	var fx := _effects()
	var sub := Fighter.SUB
	var e := {"type": "footstool", "attacker": 0, "x": 100 * sub, "y": 80 * sub, "feet_x": 110 * sub, "feet_y": 140 * sub}
	fx.step(_one(e))
	var puff: Array = fx._fx.filter(func(item: Dictionary) -> bool: return item.kind == "footstool_puff")
	assert_eq(puff.size(), 1, "the sheet is in the tree")
	assert_eq(puff[0].at, Vector2(110, 140), "the puff is on the jumper's feet")
	fx.clear()
	fx.sheets.erase("footstool_puff")
	fx.step(_one(e))
	var dust: Array = fx._fx.filter(func(item: Dictionary) -> bool: return item.kind == "dust")
	assert_eq(dust.size(), 1, "no sheet: the stand-in dust")
	assert_eq(dust[0].at, Vector2(110, 140), "still the feet, not the victim's head at y 80")


## The takes are full-scale. Every fight sound starts 12 dB down, and a call's own cut stays on top of that.
func test_a_fight_sound_sits_twelve_db_under_the_take() -> void:
	var s: Sfx = add_child_autofree(Sfx.new())
	s.play("land", 0, 2, 0.0, 0.0)
	assert_false(s._voices.is_empty(), "the voices exist once the node is in the tree")
	var loud: float = s._voices[0].volume_db
	assert_between(loud, Sfx.GAIN_DB - Sfx.LEVEL_DB, Sfx.GAIN_DB + Sfx.LEVEL_DB, "land at 0 sits on the -12 line")
	s.play("land", 1, 3, 0.0, -6.0)
	var quiet: float = s._voices[1].volume_db
	assert_between(quiet, Sfx.GAIN_DB - 6.0 - Sfx.LEVEL_DB, Sfx.GAIN_DB - 6.0 + Sfx.LEVEL_DB, "a -6 call is another 6 down")
	assert_lt(quiet, loud, "the quieter call stays under the louder one")


## art/fx/gladiator/slash.json's first trail frame for a move: the swing sound plays with it.
func _trail_start(move: String) -> int:
	return int(JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/gladiator/slash.json")).slash[move].start)



## Stream 11 (FINAL_PLAN section 4): each shake keeps its own size and end. A strong one (5 px, 12 frames) with a weak
## one (2 px, 6 frames) starting near its end: the weak size once the strong one is over, not the strong one's.
func test_a_weak_shake_after_a_strong_one_keeps_its_own_size() -> void:
	var fx: Effects = autofree(Effects.new())
	var none: Array[Dictionary] = []
	var strong := {"type": "hit", "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 200, "tumble": true}
	var weak := {"type": "hit", "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 130, "tumble": true}
	assert_almost_eq(fx.step(_one(strong), [], 1).length(), 5.0, 0.001, "the strong shake")
	for k in 9:
		fx.step(none, [], 2 + k)
	assert_almost_eq(fx.step(_one(weak), [], 11).length(), 5.0, 0.001, "the strong one still has 2 frames")
	assert_almost_eq(fx.step(none, [], 12).length(), 5.0, 0.001, "its last frame")
	assert_almost_eq(fx.step(none, [], 13).length(), 2.0, 0.001, "then the weak one's own size")
	for k in 3:
		fx.step(none, [], 14 + k)
	assert_eq(fx.step(none, [], 17), Vector2.ZERO, "and its own end: 6 frames")


## The shake's direction and a drawn spark's turn come from the frame, not randf: the same steps, the same offsets.
func test_the_same_events_shake_the_same_twice() -> void:
	var runs: Array = []
	var none: Array[Dictionary] = []
	for run in 2:
		var fx: Effects = autofree(Effects.new())
		fx.sheets = {}  # the code spark: its angle was randf's
		var out: Array = []
		out.append(fx.step(_one({"type": "hit", "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 200, "tumble": true}), [], 30))
		out.append(fx._fx[0].angle)
		for k in 5:
			out.append(fx.step(none, [], 31 + k))
		runs.append(out)
	assert_eq(runs[0], runs[1])
	assert_ne(runs[0][2], runs[0][3], "it still moves frame to frame")
	assert_false(FileAccess.get_file_as_string("res://view/effects.gd").contains("randf"), "no randf in effects.gd")


## clear() forgets the sounds heard: a rematch restarts the sim frames and its first jump is heard.
func test_a_rematch_plays_the_first_jump_sound() -> void:
	var fx: Effects = autofree(Effects.new())
	var f := Fighter.new()
	var fighters := [f]
	var none: Array[Dictionary] = []
	for match_no in 2:
		f.state = S.IDLE
		f.state_frame = 0
		fx.step(none, fighters, 9)
		f.state = S.JUMPSQUAT
		fx.step(none, fighters, 10)
		assert_eq(fx.plays, match_no + 1, "match %d jumps with a sound" % (match_no + 1))
		fx.clear()


## A strong hit's 2-frame flash on the parry's step does not cut the parry's 4 (bug group 2).
func test_a_strong_hit_keeps_a_parrys_longer_flash() -> void:
	var fx: Effects = autofree(Effects.new())
	var events: Array[Dictionary] = [{"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "hitlag": 20},
		{"type": "hit", "attacker": 1, "target": 0, "x": 0, "y": 0, "damage": 40, "kb": 200}]
	fx.step(events)
	assert_eq(fx.flash, 4)


## withdraw(): a wrongly guessed parry's or clank's screen flash goes with its sparks; another key's leaves it.
func test_a_withdrawn_parry_or_clank_takes_its_flash_back() -> void:
	var fx: Effects = autofree(Effects.new())
	var key := "40 parry 0 1 -1 -1"
	fx.step(_one({"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "key": key, "f": 40}), [], 41)
	fx.withdraw(["40 hit 1 0 -1 -1"])
	assert_eq(fx.flash, 4, "another event's withdrawal leaves it")
	fx.withdraw([key])
	assert_eq(fx.flash, 0, "the wrong parry's flash goes")
	key = "50 clank 0 1 -1 -1"
	fx.step(_one({"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0, "key": key, "f": 50}), [], 51)
	fx.withdraw([key])
	assert_eq(fx.flash, 0, "and a clank's")


## The landing dust comes from the sim's keyed land event: a wrong guess's is withdrawn, a re-step's late one starts
## where it would be by now, and a fall to the floor thuds where a landing lands.
func test_a_land_events_dust_is_withdrawn_and_starts_late() -> void:
	var fx := _heard()
	var key := "40 land 0 -1 -1 -1"
	var e := {"type": "land", "player": 0, "x": 0, "y": 0, "state": S.LANDING, "key": key, "f": 40}
	fx.step(_one(e), [], 41)
	assert_eq([_kinds(fx), fx._fx[0].age], [["land_dust"], 0], "handed out on time: from its first cell")
	assert_eq(fx.heard.back()[0], "land")
	fx.withdraw([key])
	assert_eq(_kinds(fx), [], "a wrongly guessed landing's dust goes")
	fx.step(_one(e), [], 44)
	assert_eq(fx._fx[0].age, 3, "a re-step's landing handed out 3 frames late starts 3 frames in")
	e.state = S.KNOCKDOWN
	fx.step(_one(e), [], 41)
	assert_eq(fx.heard.back()[0], "body_fall")


## A throw that tumbles shakes as a hit does (its `tumble` comes from the sim); one that does not, does not.
func test_a_throw_with_tumble_starts_a_shake() -> void:
	var fx: Effects = autofree(Effects.new())
	var pair: Array = [Fighter.new(), Fighter.new()]
	var e := {"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150, "facing": 1, "f": 5}
	assert_eq(fx.step(_one(e), pair, 5), Vector2.ZERO, "no tumble: no shake")
	e.tumble = true
	assert_almost_eq(fx.step(_one(e), pair, 6).length(), 2.0, 0.001, "tumble: the hit's shake")


## The take comes from the event's own frame `f`: the same event handed out 3 frames late by a rollback sounds the same.
func test_the_same_event_delivered_late_picks_the_same_take() -> void:
	var lasts: Array = []
	var n := 0
	var e := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 30, "kb": 40,
		"move": Moves.NAMES.find("jab1"), "f": 10}
	for at in [10, 13]:
		var fx := _heard()
		fx.step(_one(e), [], at)
		lasts.append(fx.sound._last.duplicate())
		n = fx.sound.takes["whiff_light"].size()
	assert_eq(lasts[0], lasts[1])
	assert_eq(lasts[0]["whiff_light/0"], Sfx.pick(hash(["whiff_light", 0, 10]) & 0x7fffffff, n, -1), "frame 10's take")


## withdraw(): a wrongly guessed event's spark and shake go while under 8 frames old; an older one stays.
func test_a_withdrawn_hit_loses_its_spark_and_shake_while_young() -> void:
	var fx: Effects = autofree(Effects.new())
	fx.sheets = {}  # the code spark lives 10 frames: long enough to be 9 frames old
	var none: Array[Dictionary] = []
	var key := [40, "hit", 0, 1]
	var e := {"type": "hit", "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 200, "tumble": true, "key": key, "f": 40}
	fx.step(_one(e), [], 40)
	fx.step(_one({"type": "hit", "target": 0, "x": 0, "y": 0, "damage": 40, "kb": 80, "key": [40, "hit", 1, 0]}), [], 41)
	fx.withdraw([key])
	assert_eq(fx._fx.size(), 1, "its spark is gone; the other hit's stays")
	assert_eq(fx.step(none, [], 42), Vector2.ZERO, "and its shake")
	fx.clear()
	fx.step(_one(e), [], 40)
	for k in 9:
		fx.step(none, [], 41 + k)
	assert_eq(fx._fx[0].age, 9)
	fx.withdraw([key])
	assert_eq(_kinds(fx), ["spark"], "9 frames old: it has been seen, it stays")
	fx.withdraw([])
	assert_eq(_kinds(fx), ["spark"], "nothing listed: nothing goes")


## The voices go by rank: a run of landings takes the free and the movement voices, never the KO's.
func test_twelve_footsteps_after_a_ko_leave_the_ko_voice_playing() -> void:
	var s: Sfx = add_child_autofree(Sfx.new())
	s.play("ko", 0, 1, 0.0)
	var ko: Array = s.takes["ko"]
	for k in 12:
		s.play("land", 1, 2 + k, 0.0)
	var held := s._voices.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and ko.has(p.stream))
	assert_eq(held.size(), 1, "the KO still sounds")


## The fist takes no sound used are gone: hit_light stays for the pummel.
func test_the_unused_fist_slots_are_gone() -> void:
	for slot: String in ["hit_medium", "hit_heavy"]:
		assert_false(Sfx.SLOTS.has(slot), slot)
		assert_false(ResourceLoader.exists("res://art/sfx/%s_0.ogg" % slot), slot + "'s takes")
	assert_true(Sfx.SLOTS.has("hit_light"), "the pummel's")
