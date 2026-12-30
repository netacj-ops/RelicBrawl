extends GutTest
## The hit effects (view/effects.gd): which of art/fx/'s sheets each event, landing, dash and skid starts.

const S := Fighter.State


func _effects() -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	fx.layers.sheets.clear()  # without the hand-drawn layers (tests/view/test_fx_layers.gd): what shows then is pinned here
	add_child_autofree(fx)
	return fx


## The sheets as they were before the dynamic ones (art/fx/dyn/, tests/view/test_dynamic_fx.gd): without them a hit
## falls back to its tier's one spark and a launch to the old smoke, the path these older tests pin.
func _old(fx: Effects) -> void:
	for k: String in fx.sheets.keys():
		if k.begins_with("mark_") or k.begins_with("spray_") or k.begins_with("trail_"):
			fx.sheets.erase(k)


func _one(e: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = [e]
	return events


func _kinds(fx: Effects) -> Array:
	return fx._fx.map(func(e: Dictionary) -> String: return e.kind)


func test_shield_hits_bounces_and_kos_turn_and_colour_their_sheets() -> void:
	var fx := _effects()
	fx.step(_one({"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 300}))
	assert_eq([_kinds(fx), fx.shield_hits.keys()], [[], [1]], "a block: no spark, only his bubble's ripple (the owner's SH pick)")
	fx.clear()
	fx.step(_one({"type": "shield_break", "target": 1, "x": 0, "y": 0}))
	assert_eq([_kinds(fx).count("truce_sparks"), fx._fx.size(), fx._fx[0].colour], [6, 6, Effects.BREAK_TINT], "bronze specks all round (the owner's SH pick), no ring")
	assert_eq(fx.moving._bursts.map(func(b: Dictionary) -> String: return b.rule.grains), ["shield_glass", "shield_rim"], "and its shards")
	assert_eq([fx.moving._bursts[0].colour, fx.moving._bursts[1].colour], [fx.colours[1].lerp(Color.WHITE, 0.35), Color.WHITE], "the glass in his colour")
	await wait_process_frames(2)  # _draw throws them
	assert_eq(fx.moving._bursts.map(func(b: Dictionary) -> int: return b.get("bits", []).size()), [6, 6])
	for bit: Array in fx.moving._bursts[0].get("bits", []):
		assert_gt((bit[0] as Vector2).dot(bit[1]), 0.0, "outward from the edge")
	fx.clear()
	fx.step(_one({"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "hitlag": 20}))
	assert_eq([fx._fx[0].kind, fx._fx[0].colour], ["parry", Color.WHITE], "the parry's gold glint, untinted")
	assert_eq(_kinds(fx), ["parry"], "and nothing else: no screen flash")
	fx.clear()
	fx.step(_one({"type": "bounce", "player": 0, "x": 80 * Fighter.SUB, "y": 200 * Fighter.SUB, "surface": 1}))
	assert_eq(fx._fx[0].kind, "land_dust")
	assert_almost_eq(float(fx._fx[0].angle), -PI / 2.0, 0.001, "off the stage's left side: it puffs out to the left")
	fx.clear()
	fx.step(_one({"type": "bounce", "player": 0, "x": 240 * Fighter.SUB, "y": 280 * Fighter.SUB, "surface": 2}))
	assert_eq(fx._fx[0].at, Vector2(240, 240), "off the underside: at his head, under the stage")
	fx.clear()
	fx.step(_one({"type": "ko", "player": 0, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 2}))
	assert_eq([fx._fx[0].kind, fx._fx[0].at], ["ko_edge", Vector2(0, 135)], "on the screen's edge")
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
	assert_eq(_kinds(fx), ["truce_sparks"], "specks, no ring")
	assert_eq(fx._fx[0].at, Vector2(200, 100 - Effects.GLINT_UP), "at his chest")
	fx.step(none, fighters)
	assert_eq(_kinds(fx), ["truce_sparks"], "once: the fast fall goes on")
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


## A rollback re-steps frames: a state's sound on frame 10 is heard once, however often frame 10 is stepped. On another
## frame it is a new one. The jump off the floor has none (the owner, 2026-12-23: "Don't use any sound there").
func test_a_rollbacks_re_step_does_not_play_a_state_sound_twice() -> void:
	var fx: Effects = autofree(Effects.new())
	var f := Fighter.new()
	f.state = Fighter.State.IDLE
	var fighters := [f]
	var none: Array[Dictionary] = []
	fx.step(none, fighters, 9)
	f.state = Fighter.State.JUMPSQUAT
	fx.step(none, fighters, 10)
	assert_eq(fx.plays, 0, "no sound as he jumps off the floor")
	fx._play_once("whiff_light", 0.0, 0, f, 10)
	assert_eq(fx.plays, 1, "a state's sound")
	fx._play_once("whiff_light", 0.0, 0, f, 10)
	assert_eq(fx.plays, 1, "the re-step's is not heard again")
	fx._play_once("whiff_light", 0.0, 0, f, 21)
	assert_eq(fx.plays, 2, "a new one is")


## The dynamic sounds (view/sfx.gd): a take from the hash, moved on one when it is the take that fighter had last.
func test_a_sound_never_repeats_the_take_he_had_last() -> void:
	assert_eq(Sfx.pick(7, 5, 2), 3, "7 % 5 is 2, his last: the next one")
	assert_eq(Sfx.pick(7, 5, 0), 2, "not his last: the hash's take")
	assert_eq(Sfx.pick(9, 1, 0), 0, "one take: it repeats")
	var fx: Effects = autofree(Effects.new())
	for slot: String in Sfx.SLOTS:
		var least := 3
		if slot.begins_with("ko_"):  # rare, so two do; the bell is the same every KO on purpose, the horn marks one moment
			least = 1 if "chime" in slot or "horn" in slot else 2
		elif slot == "crowd_gasp":  # rarer still: once in ten seconds at most
			least = 2
		assert_gte(fx.sound.takes.get(slot, []).size(), least, "%s has its takes" % slot)


## A sword connects with its swish and the blade, never the fist recordings. A pummel stays a fist.
class Heard extends Effects:
	var heard: Array = []

	func _play(slot: String, db := 0.0, who := -1, _at := Vector2.INF, pitch := 1.0) -> void:
		heard.append([slot, db, who])
		super._play(slot, db, who, _at, pitch)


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
	assert_eq(fx.heard, [["whiff_light", -1.0, 0], ["mat_bronze", -4.5, 0]] + ([["metal_tick", -16.0, 0]] if Sfx.HIT_METAL else []), "a jab: light swish, then bronze, the small tick")
	fx.heard.clear()
	fx.step(_one({"type": "hit", "attacker": 1, "target": 0, "x": 0, "y": 0, "damage": 80, "kb": 140, "move": smash}))
	assert_eq(fx.heard, [["whiff_heavy", -8.0, 1], ["mat_steel", -4.0, 1]] + ([["metal_ring", -5.5, 1]] if Sfx.HIT_METAL else []) + [["thump", 0.0, 1]],
		"a smash from the ronin: heavy swish, then steel, and a thump under the strong hit")
	fx.heard.clear()
	fx.step(_one({"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 0, "kb": 0, "move": jab}))
	assert_eq(fx.heard, [["whiff_light", -7.0, 0], ["mat_bronze", -10.5, 0]] + ([["metal_tick", -22.0, 0]] if Sfx.HIT_METAL else []), "a hit that deals nothing is quieter")
	for row: Array in fx.heard:
		assert_false(String(row[0]).begins_with("hit_"), "no fist on a sword")


func test_a_swing_plays_with_the_trail_and_a_held_smash_stays_quiet() -> void:
	var fx := _heard()
	fx.names = PackedStringArray(["knight", "huscarl"])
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


## The Jarl's body slam: the grab and the throw events sound its catch and its landing, so the move itself must not again;
## and a hit that starts on a rehit's frame has one swish.
func test_the_body_slam_and_the_axe_wheel_sound_once() -> void:
	for key: String in ["huscarl/lift", "huscarl/heave"]:
		for c: Array in Effects.CUES[key]:
			assert_false(c[1] in ["grab", "thump"], "%s: %s" % [key, c])
	var fx := _heard()
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["huscarl", "gladiator"]))
	var f: Fighter = sim.fighters[0]
	for move: String in ["nair", "sspecial", "airleap"]:
		var swishes: Array = fx._blows("huscarl/" + move, f._moves.get_move(f._moves.names.find(move)))[0].keys()
		swishes.sort()
		assert_eq(swishes, {"nair": [7, 17, 21], "sspecial": [32], "airleap": [20]}[move], move)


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
	assert_eq(fx.heard, [["ko", 0.0, 0], ["thump", 0.0, 0]] + ([["ko_boom", 8.0, 0], ["ko_crowd", 13.0, 0], ["ko_chime", 4.0, 0]] if Sfx.KO_HYPE else []),
			"the KO blast and its thump (the owner approved the thump), then the KO's layers")
	fx.heard.clear()
	fx.finish_hold = Sim.FINISH_FREEZE
	fx.step(_one({"type": "hit", "attacker": 1, "target": 0, "x": 0, "y": 0, "damage": 80, "kb": 140, "move": Moves.NAMES.find("fsmash")}))
	assert_eq(["ko_hit", Sfx.KO_DB.ko_hit, 1] in fx.heard, Sfx.KO_HYPE, "the finishing blow lands heavier")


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


## art/fx/knight/slash.json's first trail frame for a move: the swing sound plays with it.
func _trail_start(move: String) -> int:
	return int(JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/knight/slash.json")).slash[move].start)


## clear() forgets the sounds heard: a rematch restarts the sim frames and its first sound is heard.
func test_a_rematch_plays_the_first_sound() -> void:
	var fx: Effects = autofree(Effects.new())
	var f := Fighter.new()
	for match_no in 2:
		fx._play_once("whiff_light", 0.0, 0, f, 10)
		assert_eq(fx.plays, match_no + 1, "match %d has its sound" % (match_no + 1))
		fx.clear()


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
		assert_false(ResourceLoader.exists("res://art/sfx/%s_0.wav" % slot), slot + "'s takes")
	assert_true(Sfx.SLOTS.has("hit_light"), "the pummel's")


## Every fighter's held smash gleams on his blade, and the gleam goes as the blow falls.
func test_a_held_smash_gleams_until_it_is_let_go() -> void:
	for who: String in Effects.LIVELY:
		var sim := Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray([who, who]), "colosseum")
		var fx := _effects()
		fx.names = PackedStringArray([who, who])
		var f: Fighter = sim.fighters[0]
		f.ground = 0
		var none: Array[Dictionary] = []
		fx.step(none, [f])
		for smash: String in ["fsmash", "usmash", "dsmash"]:
			f.state = Fighter.State.ATTACK
			f.move = Moves.NAMES.find(smash)
			f.state_frame = f._moves.get_move(f.move).charge
			f.charge = 1
			assert_true(f.charging(), who + "/" + smash)
			fx.step(none, [f])
			assert_eq(_kinds(fx).count("shield_twinkle"), 1, who + "/" + smash)
			f.charge = 0
			f.state_frame += 1
			fx.step(none, [f])
			assert_eq(_kinds(fx).count("shield_twinkle"), 0, "gone: " + who + "/" + smash)


## ---- Wave 2 stream VB: no flash, no spokes; tiers, rows, freeze sync, caps, shake, vibration, launch smoke ----

func _hit_e(kb: int, extra := {}) -> Dictionary:
	var e := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": kb}
	e.merge(extra, true)
	return e


## Fighter 1 as the sim leaves him on a hit's step: frozen for `lag`, launched on `angle` once it ends.
func _pair(lag := 0, angle := 0) -> Array:
	var g := Fighter.new()
	g.spawn(200, 100)
	g.state = S.TUMBLE
	g.stun = 40
	g.kb_speed = 2000
	g.kb_angle = angle
	g.hitlag = lag
	g.launched = 0 if lag > 0 else 1
	return [Fighter.new(), g]


## One frozen frame of the sim for fighter 1, then the effects' step. Returns the shake.
func _tick(fx: Effects, pair: Array) -> Vector2:
	var none: Array[Dictionary] = []
	var g: Fighter = pair[1]
	if g.hitlag > 0:
		g.hitlag -= 1
		if g.hitlag == 0:
			g.launched = 1
	return fx.step(none, pair)


func test_every_sheet_is_whole_cells_in_rows() -> void:
	var sheets := Effects.load_sheets(Effects.FX_DIR)
	assert_gte(sheets.size(), 18, "fx.json's sheets")
	for fx_name: String in sheets:
		var s: Dictionary = sheets[fx_name]
		assert_not_null(s.tex, fx_name)
		if s.tex != null:
			assert_eq(Vector2(s.tex.get_width(), s.tex.get_height()),
				Vector2(s.cell.x * s.frames, s.cell.y * s.rows * (2 if s.under else 1)), fx_name)
		assert_true(s.frames > 0 and s.ticks > 0 and s.rows > 0, fx_name)
		assert_between(int(s.hold_cell), 0, int(s.frames) - 1, fx_name + ": the hold cell is a cell")
		assert_between(float(s.alpha), 0.0, 1.0, fx_name)
		assert_true(Rect2(Vector2.ZERO, s.cell).grow(1.0).has_point(s.anchor), fx_name + ": the anchor is on the cell")


## The gate: no white screen, no spokes, no random numbers, and no code drawing at all left in the file.
func test_effects_has_no_flash_no_rays_and_no_randf() -> void:
	var src := FileAccess.get_file_as_string("res://view/effects.gd")
	for pattern: String in ["flash\\s*=", "_rays\\(", "randf", "draw_line", "draw_circle", "draw_arc", "draw_rect\\("]:
		assert_null(RegEx.create_from_string(pattern).search(src), pattern)
	var fx: Effects = autofree(Effects.new())
	assert_false("flash" in fx, "no flash to read either")


## Only sheets draw: with none, no event leaves anything behind.
func test_a_missing_sheet_draws_nothing() -> void:
	var fx := _effects()
	fx.sheets = {}
	var sub := Fighter.SUB
	var pair := _pair()
	for e: Dictionary in [_hit_e(200, {"tumble": true, "tags": PackedStringArray(["meteor"])}),
			{"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 300},
			{"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "hitlag": 20},
			{"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0},
			{"type": "grab", "attacker": 0, "target": 1, "x": 0, "y": 0},
			{"type": "pummel", "attacker": 0, "target": 1, "x": 0, "y": 0},
			{"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 80, "facing": 1},
			{"type": "footstool", "attacker": 0, "x": 0, "y": 0, "feet_x": 110 * sub, "feet_y": 140 * sub},
			{"type": "shield_break", "target": 1, "x": 0, "y": 0},
			{"type": "release", "attacker": 0, "target": 1, "x": 0, "y": 0},
			{"type": "bounce", "player": 0, "x": 0, "y": 0, "surface": 1},
			{"type": "ko", "player": 0, "x": 0, "y": 0, "lives": 1}]:
		fx.step(_one(e), pair)
		assert_eq(_kinds(fx), [], String(e.type))
	await wait_process_frames(2)  # _draw runs with nothing to draw


func test_the_footstool_puff_is_on_the_jumpers_feet() -> void:
	var fx := _effects()
	var sub := Fighter.SUB
	fx.step(_one({"type": "footstool", "attacker": 0, "x": 100 * sub, "y": 80 * sub, "feet_x": 110 * sub, "feet_y": 140 * sub}))
	var puff: Array = fx._fx.filter(func(item: Dictionary) -> bool: return item.kind == "footstool_puff")
	assert_eq(puff.size(), 1)
	assert_eq(puff[0].at, Vector2(110, 140), "the jumper's feet, not the victim's head at y 80")


## The tier is the knockback's, never the hitlag's: [kb, damage, tumble, doomed, tier].
func test_the_spark_tier_is_by_knockback() -> void:
	for c: Array in [[150, 0, true, false, 1], [29, 40, false, false, 1], [30, 40, false, false, 2], [59, 40, true, false, 2],
			[60, 40, false, false, 3], [119, 40, true, false, 3], [120, 40, false, false, 3], [300, 40, false, false, 3],
			[120, 40, true, false, 4], [250, 40, true, false, 4], [150, 40, true, true, 5], [150, 0, true, true, 1]]:
		assert_eq(Effects.tier(c[0], c[1], c[2], c[3]), c[4], str(c))


## Until stream VC's sheets land the tiers show today's sheets; a new name, and the blade's own render, win when there.
func test_a_hit_a_throw_and_a_pummel_start_their_tiers_sheet() -> void:
	var fx := _effects()
	_old(fx)
	fx.names = PackedStringArray(["gladiator", "ronin"])
	var pair := _pair()
	for c: Array in [[150, 0, false, "hit_weak"], [59, 40, false, "hit_weak"], [60, 40, false, "hit_medium"],
			[200, 40, false, "hit_medium"], [200, 40, true, "hit_strong"]]:
		fx.clear()
		fx.step(_one(_hit_e(c[0], {"damage": c[1], "tumble": c[2], "hitlag": 30})), pair)
		assert_eq(_kinds(fx), [c[3]], "kb %d, damage %d, tumble %s" % [c[0], c[1], c[2]])
	fx.clear()
	fx.step(_one({"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150, "facing": 1,
		"tumble": true}), pair)
	assert_eq(_kinds(fx), ["hit_strong"], "no dust under one who throws in the air")
	fx.clear()
	pair[0].ground = 0
	fx.step(_one({"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150, "facing": 1,
		"tumble": true}), pair)
	assert_eq(_kinds(fx), ["dash_dust", "hit_strong"], "a throw's event has no hitlag: its tier is its knockback's too")
	fx.clear()
	fx.step(_one({"type": "pummel", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 10, "hitlag": 9}), pair)
	assert_eq(_kinds(fx), ["hit_weak"], "the pummel gets the small spark sheet")
	assert_eq(fx._fx[0].life, 8, "its own 8 frames")
	fx.clear()
	fx.step(_one(_hit_e(150, {"tumble": true, "tags": PackedStringArray(["meteor"])})), pair)
	assert_eq(_kinds(fx), ["hit_meteor"], "today's one-row sheets keep the meteor's own")
	fx.sheets["hit_4"] = fx.sheets["hit_strong"]
	fx.sheets["hit_4_steel"] = fx.sheets["hit_strong"]
	fx.sheets.erase("hit_meteor")
	fx.clear()
	fx.step(_one(_hit_e(150, {"tumble": true})), pair)
	assert_eq(_kinds(fx), ["hit_4"], "the new name wins; the Gladiator has no bronze render here")
	fx.clear()
	fx.step(_one(_hit_e(150, {"tumble": true, "attacker": 1, "target": 0})), pair)
	assert_eq(_kinds(fx), ["hit_4_steel"], "the Ronin's blade's own render")


## Sheets with direction rows are never turned: the row is the launch's elevation, the left half the mirror.
func test_a_spark_takes_its_direction_row_and_is_not_turned() -> void:
	for c: Array in [[9000, 0], [6750, 1], [4500, 2], [0, 4], [18000, 4], [13500, 2], [31500, 6], [27000, 8], [22500, 6],
			[1124, 4], [1126, 3]]:
		assert_eq(Effects.row(c[0], 9), c[1], "angle %d" % c[0])
	assert_eq(Effects.row(27000, 1), 0, "a one-row sheet")
	var fx := _effects()
	_old(fx)
	var rows: Dictionary = fx.sheets["hit_medium"].duplicate()
	rows.rows = 9
	fx.sheets["hit_3"] = rows
	fx.step(_one(_hit_e(80, {"angle": 13500})), _pair())
	assert_eq([fx._fx[0].kind, fx._fx[0].row, fx._fx[0].angle, fx._fx[0].flip], ["hit_3", 2, 0.0, -1.0],
		"up and to the left: the up-right row, mirrored, not turned")
	fx.clear()
	fx.step(_one(_hit_e(80, {"angle": 31500, "tags": PackedStringArray(["meteor"])})), _pair())
	assert_eq([fx._fx[0].kind, fx._fx[0].row, fx._fx[0].flip], ["hit_3", 6, 1.0], "a meteor is a down row, no sheet of its own")
	fx.clear()
	fx.sheets.erase("hit_3")
	fx.step(_one(_hit_e(80, {"angle": 14000})), _pair())
	assert_eq([fx._fx[0].kind, fx._fx[0].flip], ["hit_medium", -1.0], "sent left by a bair facing right: mirrored")
	fx.clear()
	fx.step(_one(_hit_e(80, {"angle": 4000, "attacker": 1, "target": 0})), _pair())
	assert_eq(fx._fx[0].flip, 1.0, "sent right by a bair facing left: as drawn")
	await wait_process_frames(2)  # _draw runs with a turned one-row sheet


## A spark is in the freeze exactly while its target's saved hitlag is over 0, or the sim's finish hold is on; then
## it lives its tail. The event's own `hitlag` (wrong here on purpose) decides nothing.
func test_a_spark_stays_through_its_targets_freeze_then_lives_its_tail() -> void:
	var fx := _effects()
	_old(fx)
	var pair := _pair(5)
	fx.step(_one(_hit_e(150, {"tumble": true, "hitlag": 1})), pair)
	var s: Dictionary = fx.sheets["hit_strong"]
	while pair[1].hitlag > 1:
		_tick(fx, pair)
		assert_eq(_kinds(fx), ["hit_strong"], "frozen, hitlag %d" % pair[1].hitlag)
		assert_lte(fx._cell(fx._fx[0], s), int(s.hold_cell), "no further than its hold cell")
	var tail := 0
	while not fx._fx.is_empty() and tail < 99:
		_tick(fx, pair)  # the first of these ends the freeze
		tail += 1
	assert_eq(tail, Effects.TAILS[3] + 1, "the heavy spark's tail: 10 frames shown from the frame the freeze ended")
	# the finish hold freezes it too, with his own hitlag at 0
	pair = _pair()
	fx.finish_hold = 3
	fx.step(_one(_hit_e(150, {"tumble": true})), pair)
	for k in 30:
		_tick(fx, pair)
	assert_eq(_kinds(fx), ["hit_strong"], "30 frames in: still held by the finish")
	fx.finish_hold = 0
	for k in Effects.TAILS[3]:
		_tick(fx, pair)
		assert_eq(_kinds(fx), ["hit_strong"], "tail frame %d" % k)
	_tick(fx, pair)
	assert_eq(_kinds(fx), [], "then gone")
	# with 3 or more alive the tail is short
	fx.step(_one(_hit_e(150, {"tumble": true})), [Fighter.new(), Fighter.new(), Fighter.new()])
	assert_eq(fx._fx[0].tail, Effects.CROWD_TAIL)
	# a parry's glint is tied to the shielder's freeze the same way
	fx.clear()
	pair = _pair(20)
	fx.step(_one({"type": "parry", "attacker": 0, "target": 1, "x": 0, "y": 0, "hitlag": 20}), pair)
	for k in 19 + 8:
		_tick(fx, pair)
	assert_eq(_kinds(fx), ["parry"], "8 frames after his freeze")
	_tick(fx, pair)
	assert_eq(_kinds(fx), [], "and no longer")
	await wait_process_frames(2)


func test_two_sparks_a_victim_and_32_effects_in_all() -> void:
	var fx := _effects()
	_old(fx)
	var pair := _pair(30)
	for k in 3:
		fx.step(_one(_hit_e(80, {"x": k * Fighter.SUB})), pair)
	assert_eq(fx._fx.map(func(x: Dictionary) -> float: return x.at.x), [1.0, 2.0], "the newest replaces the oldest")
	fx.step(_one(_hit_e(80, {"attacker": 1, "target": 0})), pair)
	assert_eq(fx._fx.size(), 3, "another victim's is his own")
	var many: Array[Dictionary] = []
	for k in 40:
		many.append({"type": "bounce", "player": 0, "x": k * Fighter.SUB, "y": 0, "surface": 0})
	fx.step(many, pair)
	assert_eq(fx._fx.size(), Effects.MAX_FX)
	assert_eq(fx._fx[-1].at.x, 39.0, "the oldest went")


## Decision 23. No shake on a jab; a 1-frame kick on impact; nothing in the freeze; the main shake from the frame the
## freeze ends, along the launch, the sign turning every frame, fading to nothing.
func test_the_shake_kicks_waits_for_the_freeze_then_fades_along_the_launch() -> void:
	var fx: Effects = autofree(Effects.new())
	var pair := _pair(4, 4500)
	assert_eq(fx.step(_one(_hit_e(40, {"hitlag": 4})), pair), Vector2.ZERO, "a jab: none")
	assert_eq(_tick(fx, pair), Vector2.ZERO)
	pair = _pair(4, 4500)
	var dir := Vector2.from_angle(-PI / 4.0)  # 45 degrees up and right on screen
	var kick: Vector2 = fx.step(_one(_hit_e(150, {"tumble": true, "angle": 4500, "hitlag": 4})), pair)
	assert_true(kick.is_equal_approx(dir * 2.0), "the heavy hit's kick: 2 px along the launch")
	for k in 3:
		assert_eq(_tick(fx, pair), Vector2.ZERO, "frozen: still")
	var main: Array = []
	for k in 10:
		main.append(_tick(fx, pair))
	for k in 10:
		var v: Vector2 = main[k]
		assert_almost_eq(absf(v.cross(dir)), 0.0, 0.001, "along the launch")
		assert_almost_eq(v.length(), 2.0 * pow((10 - k) / 10.0, 2.0), 0.001, "2 px from the frame the freeze ends, dying down softly: frame %d" % k)
		if k > 0:
			assert_lt(v.dot(main[k - 1]), 0.0, "the sign turns every frame")
	assert_eq(_tick(fx, pair), Vector2.ZERO, "zero after its 10 frames")
	# the solid tier: the kick alone
	pair = _pair(2)
	assert_almost_eq(fx.step(_one(_hit_e(80)), pair).length(), 1.0, 0.001)
	for k in 6:
		assert_eq(_tick(fx, pair), Vector2.ZERO, "no main shake")
	# a throw has no freeze: the kick, then the main shake at once, straight up
	var e := {"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150, "facing": 1,
		"angle": 9000, "tumble": true, "f": 5}
	pair = _pair()
	assert_true(fx.step(_one(e), pair).is_equal_approx(Vector2(0, -2)), "a tumbling throw kicks as a hit does")
	assert_almost_eq(_tick(fx, pair).length(), 2.0, 0.001)
	fx.calm()
	e.tumble = false
	e.kb = 50
	assert_eq(fx.step(_one(e), pair), Vector2.ZERO, "a weak throw: none")


## The table's top rows, the 5 px ceiling, and half of everything with 3 or more fighters alive.
func test_the_shake_never_passes_5_px_and_halves_with_three_alive() -> void:
	for spec: Array in Effects.SHAKES + [Effects.SHAKE_KO, Effects.SHAKE_FINISH]:
		assert_lte(float(maxi(spec[0], spec[1])), Effects.SHAKE_MAX, str(spec))
	var fx := _effects()  # with the players' colours: the KO burst is tinted
	var pair := _pair()
	var ko := {"type": "ko", "player": 0, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 1, "attacker": 1}
	var first: Vector2 = fx.step(_one(ko), pair)
	assert_true(first.is_equal_approx(Vector2(-3, 0)), "a KO off the left: 3 px along the burst, no kick, at once")
	for k in 13:
		assert_ne(_tick(fx, pair), Vector2.ZERO, "14 frames")
	assert_eq(_tick(fx, pair), Vector2.ZERO)
	ko.erase("attacker")
	assert_eq(fx.step(_one(ko), pair), Vector2.ZERO, "a fall nobody caused: no KO shake (Fable look review #5)")
	assert_eq(_tick(fx, pair), Vector2.ZERO)
	# no event says finish: the sim's hold, set by main.gd before the step, does (Fable look review #1)
	fx.finish_hold = Sim.FINISH_FREEZE
	assert_almost_eq(fx.step(_one(_hit_e(200, {"tumble": true})), pair).length(), 3.0, 0.001, "the finish's kick")
	fx.finish_hold = 0
	assert_almost_eq(_tick(fx, pair).length(), 5.0, 0.001, "and its 5 px")
	fx.calm()
	var four: Array = [Fighter.new(), pair[1], Fighter.new(), Fighter.new()]
	four[3].lives = 0
	assert_almost_eq(fx.step(_one(_hit_e(150, {"tumble": true})), four).length(), 1.0, 0.001, "3 alive: the 2 px kick is 1")
	assert_almost_eq(_tick(fx, four).length(), 1.0, 0.001, "and the 2 px shake 1")
	fx.calm()
	four[2].lives = 0
	assert_almost_eq(fx.step(_one(_hit_e(150, {"tumble": true})), four).length(), 2.0, 0.001, "2 alive of 4: whole again")


## Decision 24. Sized by the freeze left (1 to 2 art px), along the launch in 8 ways of whole px, turned every 2 frames
## of his own freeze counter, and still on the last frozen frame.
func test_the_victim_vibrates_along_the_launch_and_is_still_on_the_last_frozen_frame() -> void:
	var fx: Effects = autofree(Effects.new())
	var f := Fighter.new()
	f.kb_angle = 0
	var seen: Array = []
	for lag in [20, 19, 18, 17, 9, 1, 0]:
		f.hitlag = lag
		seen.append(fx.vibration(f))
	assert_eq(seen, [Vector2(-2, 0), Vector2(2, 0), Vector2(2, 0), Vector2(-2, 0), Vector2(-1, 0), Vector2.ZERO, Vector2.ZERO])
	f.hitlag = 19
	for c: Array in [[4500, Vector2(2, -2)], [9000, Vector2(0, -2)], [14000, Vector2(-2, -2)], [27000, Vector2(0, 2)],
			[35000, Vector2(2, 0)]]:
		f.kb_angle = c[0]
		assert_eq(fx.vibration(f), c[1], "launch %d: whole px on each axis" % c[0])
	fx.finish_hold = 10
	f.kb_angle = 0
	assert_eq(fx.vibration(f).abs(), Vector2(1, 0), "1 px through the finish hold")
	# his hitlag stands still in the sim's hold: the hold's count turns the sign (look review #2, va review #5)
	f.hitlag = 14
	fx.finish_hold = 20
	var a := fx.vibration(f)
	fx.finish_hold = 18
	assert_eq(fx.vibration(f), -a, "the tremble runs on through the hold")


## Fable va review #9: under the finish's 2.0x close-up the kill spark is drawn at half, so it shows its usual size.
## Fable flow-view #5: decided as it is drawn, so a close-up that starts a few ticks after the hit (online) halves it too.
func test_the_kill_spark_is_half_under_the_close_up() -> void:
	var fx := _effects()
	var pair := _pair()
	fx.step(_one(_hit_e(200, {"tumble": true})), pair)
	fx.finishing = true
	assert_eq(fx.spark_scale(fx._fx[-1]), 1.0, "not the finishing blow: full size")
	fx.clear()
	fx.finishing = false
	fx.finish_hold = 20
	fx.step(_one(_hit_e(200, {"tumble": true})), pair)
	var spark: Dictionary = fx._fx[-1]
	assert_eq(fx.spark_scale(spark), 1.0, "the close-up not yet on: full size")
	fx.finishing = true
	assert_eq(fx.spark_scale(spark), 0.5, "the close-up: half")


## Decision 7's emit rule (the puff's art is a later stream): behind a heavy launch only, none in the freeze, one puff
## each 16 px travelled, 6 at most, and none from the moment he can act.
func test_launch_smoke_puffs_by_distance_and_stops_when_he_can_act() -> void:
	var fx := _effects()
	_old(fx)
	fx.sheets["launch_puff"] = fx.sheets["dash_dust"]
	var puffs := func() -> int: return _kinds(fx).count("launch_puff")
	var pair := _pair(3)
	var g: Fighter = pair[1]
	fx.step(_one(_hit_e(80, {"tumble": true})), pair)
	assert_true(fx._trails.is_empty(), "a solid hit leaves no smoke")
	fx.step(_one(_hit_e(150, {"tumble": true, "key": "k"})), pair)
	for k in 2:
		g.x += 40 * Fighter.SUB  # SDI in the freeze
		_tick(fx, pair)
	assert_eq(puffs.call(), 0, "none while he is frozen")
	_tick(fx, pair)  # the freeze ends
	for k in 3:
		g.x += 8 * Fighter.SUB
		_tick(fx, pair)
	assert_eq(puffs.call(), 2, "after the freeze's 80 px, then 24 more: one each 16 px")
	g.stun = 0  # he can act, still in TUMBLE and still flying
	g.x += 40 * Fighter.SUB
	_tick(fx, pair)
	g.stun = 5
	g.x += 40 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(puffs.call(), 2, "none from the moment he can act, and it does not come back")
	# 6 at most, and a wrong guess's trail is withdrawn
	fx.clear()
	pair = _pair()
	g = pair[1]
	fx.step(_one(_hit_e(150, {"tumble": true, "key": "k"})), pair)
	for k in 9:
		g.x += 20 * Fighter.SUB
		_tick(fx, pair)
	assert_eq(puffs.call(), Effects.PUFF_MAX)
	fx.clear()
	pair = _pair()
	g = pair[1]
	fx.step([_hit_e(150, {"tumble": true}), _hit_e(20)], pair)
	assert_false(fx._trails.is_empty(), "a jab on the same frame does not take it")
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	fx.step(_one(_hit_e(80, {"tumble": true})), pair)
	assert_true(fx._trails.is_empty(), "a lighter blow does not carry it on")
	fx.clear()
	fx.step(_one(_hit_e(150, {"tumble": true, "key": "k"})), pair)
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(puffs.call(), 1)
	fx.withdraw(["k"])
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_kinds(fx), [], "its puff, its spark and the rest of its trail go")
	await wait_process_frames(2)


## The same events give the same shakes: nothing random, and nothing read from the frame number either.
func test_the_same_events_shake_the_same_twice() -> void:
	var runs: Array = []
	for run in 2:
		var fx: Effects = autofree(Effects.new())
		var pair := _pair(2, 4500)
		var out: Array = [fx.step(_one(_hit_e(200, {"tumble": true, "angle": 4500})), pair, 30 + run * 7)]
		for k in 8:
			out.append(_tick(fx, pair))
		runs.append(out)
	assert_eq(runs[0], runs[1])


## withdraw(): a wrongly guessed event's spark and shake go while under 8 frames old; an older spark stays, but a
## main shake still waiting for the freeze has not been seen, so it goes whatever its age.
func test_a_withdrawn_hit_loses_its_spark_and_shake_while_young() -> void:
	var fx: Effects = autofree(Effects.new())
	_old(fx)
	var key := [40, "hit", 0, 1]
	var e := _hit_e(200, {"tumble": true, "key": key, "f": 40})
	var pair := _pair(20)
	fx.step(_one(e), pair, 40)
	fx.step(_one(_hit_e(80, {"attacker": 1, "target": 0, "key": [40, "hit", 1, 0]})), pair, 41)
	fx.withdraw([[40, "hit", 9, 9]])
	assert_eq(fx._fx.size(), 2, "another key: nothing goes")
	fx.withdraw([key])
	assert_eq(_kinds(fx), ["hit_medium"], "its spark is gone; the other hit's stays")
	pair[1].hitlag = 0
	assert_eq(fx.step(_one({"type": "bounce", "player": 0, "x": 0, "y": 0, "surface": 0}), pair, 42), Vector2.ZERO, "and its shake")
	fx.clear()
	pair = _pair(20)
	fx.step(_one(e), pair, 40)
	for k in 9:
		_tick(fx, pair)
	assert_eq(fx._fx[0].age, 9)
	fx.withdraw([key])
	assert_eq(_kinds(fx), ["hit_strong"], "9 frames old: it has been seen, it stays")
	fx.withdraw([])
	assert_eq(_kinds(fx), ["hit_strong"], "nothing listed: nothing goes")
	pair[1].hitlag = 0
	assert_eq(_tick(fx, pair), Vector2.ZERO, "its main shake had not started: withdrawn with the wrong guess")


## The KO burst comes in over the edge of the view he left by, straight in from it whatever way he flew, for half a second,
## its loose drops in his own colour. Decision 32's aim, against his way and snapped to 8, still leads the shake.
func test_a_ko_burst_comes_in_over_the_edge_he_left_by_with_drops_in_his_colour() -> void:
	var fx := _effects()
	var ko := {"type": "ko", "player": 1, "x": -100 * Fighter.SUB, "y": 135 * Fighter.SUB, "lives": 2,
		"line": Sim.Line.LEFT, "dx": -900, "dy": -1000, "attacker": 0, "target": 1}
	fx.step(_one(ko))
	var b: Dictionary = fx._fx[0]
	assert_eq([b.kind, b.at, b.colour, b.angle], ["ko_edge", Vector2(0, 135), Color.BLUE, 0.0], "on the edge, straight in, in his colour")
	assert_eq(int(b.life), 30, "half a second")
	for kind: String in KoBlast.STARTS:
		assert_eq(KoBlast.STARTS[kind].size(), int(fx.sheets[kind].frames), kind + ": a time for each drawn stage")
	assert_true(Effects.ko_aim(ko).is_equal_approx(Vector2(1, 1).normalized()), "off the left going up: the aim is right and down")
	assert_eq(Effects.ko_aim({"line": Sim.Line.LEFT, "dx": -300, "dy": 3000}), Vector2(1, -1).normalized(),
		"Fable flow-view #12: a fast fall drifting over the left line points up and right, not along the edge")
	assert_eq(Effects.ko_aim({"line": Sim.Line.RIGHT, "dx": 0, "dy": 0}), Vector2.LEFT, "no speed past the right line: left, in")
	await wait_process_frames(2)  # it is drawn
	var none: Array[Dictionary] = []
	for k in 29:
		fx.step(none)
	assert_eq([_kinds(fx), KoBlast.stage_at("ko_edge", int(fx._fx[0].age))], [["ko_edge"], 7], "frame 30: its last stage")
	fx.step(none)
	assert_eq(_kinds(fx), [], "then gone")


## Drawn (KoBlast): on every side, in every corner and as the camera moves the fan's root lies along the view's edge, a little
## outside it, all its length on the screen; upside up, the same size however near the camera is, and at its end its drops fall.
func test_the_ko_fan_is_rooted_on_every_edge_and_its_drops_fall_down() -> void:
	var fx := _effects()
	var none: Array[Dictionary] = []
	var blasts := {Vector2.RIGHT: Vector2(-100, 135), Vector2.LEFT: Vector2(580, 340), Vector2.DOWN: Vector2(-20, -100), Vector2.UP: Vector2(300, 360)}
	for way: Vector2 in blasts:
		fx.clear()
		fx.view = Effects.SCREEN
		fx.ko_burst(blasts[way], 1, Vector2(1, 1).normalized())
		for view: Rect2 in [Effects.SCREEN, Rect2(60, 30, 384, 216), Rect2(-24, -27, 528, 297)]:
			fx.view = view
			var px: float = 0.5 * view.size.x / 480.0
			var t := KoBlast.transform_of(fx._fx[0], view)
			var edge: Vector2 = view.get_center() - way * view.size / 2.0
			assert_almost_eq((t.origin - edge).dot(way), -KoBlast.OUT * px, 0.01, "%s: its root just outside the edge" % way)
			assert_true(view.grow(0.1 + KoBlast.OUT * px).has_point(t * Vector2(0, KoBlast.ROOT)) and view.grow(0.1 + KoBlast.OUT * px).has_point(t * Vector2(0, -KoBlast.ROOT)), "%s: all its length" % way)
			assert_almost_eq(t.x.length(), px, 0.001, "%s: its size on the screen" % way)
			assert_gt(t.x.dot(way), 0.0, "%s: it sprays in" % way)
			assert_gt(t.y.y, -0.01, "%s: never upside down" % way)
		var first := KoBlast.transform_of(fx._fx[0], fx.view).origin
		for k in 12:
			fx.step(none)
		assert_eq(KoBlast.transform_of(fx._fx[0], fx.view).origin, first, "%s: rooted as long as there is blood along the edge" % way)
		for k in 16:
			fx.step(none)
		var late := KoBlast.transform_of(fx._fx[0], fx.view).origin - first
		assert_true(absf(late.x) < 0.001 and late.y > 5.0, "%s: then the drops fall down" % way)


## Out of HP on his last life (KoShow.Show.LIE): the burst comes out of the body lying on the floor, not from above it.
func test_the_lying_knockout_bursts_from_his_body() -> void:
	var fx := _effects()
	var show := KoShow.new()
	show.fx = fx
	autofree(show)
	var sim := Sim.new(2)
	sim.frame = KoShow.LIE_LONG
	show._sounds({show = KoShow.Show.LIE, who = 1, f = 0, at = Vector2(120, 200), x = 0.25, floor = 200.0, layers = [], done = 2}, sim)
	assert_eq(fx._fx[0].kind, "ko_burst")
	var middle: Vector2 = KoBlast.transform_of(fx._fx[0], fx.view) * Vector2(KoBlast.MIDDLE, 0.0)
	assert_true(middle.is_equal_approx(Vector2(120, 200.0 - Fighter.HEIGHT_PX / 4.0)), str(middle))


## A blast inside the view, the finishing blow's: the round burst, its spray wholly in the view, in the map's light.
func test_a_burst_inside_the_view_is_the_round_one() -> void:
	var fx := _effects()
	fx.ground = "montsaintmichel"
	fx.ko_burst(Vector2(240, 200), 1, Vector2.UP)
	assert_eq([fx._fx[0].kind, fx._fx[0].at], ["ko_burst", Vector2(240, 200)])
	assert_true(Effects.SCREEN.grow(-KoBlast.RADIUS * 0.5 + 0.1).has_point(KoBlast.transform_of(fx._fx[0], fx.view) * Vector2(KoBlast.MIDDLE, 0.0)))
	fx.clear()
	fx.ko_burst(Vector2(120, 180), 1)
	assert_true((KoBlast.transform_of(fx._fx[0], fx.view) * Vector2(KoBlast.MIDDLE, 0.0)).is_equal_approx(Vector2(120, 180)), "out of stamina, no aim: on his body")
	await wait_process_frames(2)
	var blast: KoBlast = fx.get_children().filter(func(n: Node) -> bool: return n is KoBlast)[0]
	assert_eq(blast.get_child_count(), 2, "one burst: its blood and its coloured drops")
	var blood: Sprite2D = blast.get_child(0)
	assert_true(blood.visible)
	assert_gt(float((blood.material as ShaderMaterial).get_shader_parameter("rim_strength")), 0.0, "in the map's light")
	fx.clear()
	await wait_process_frames(2)
	assert_false(blood.visible, "cleared")


## Decision 33: the KO shake is 3 px (look review #5 B) over 14 frames along the burst, sign strictly alternating, fading.
func test_the_ko_shake_runs_along_the_burst() -> void:
	var fx := _effects()
	var pair := _pair()
	var ko := {"type": "ko", "player": 0, "x": 240 * Fighter.SUB, "y": -200 * Fighter.SUB, "lives": 1,
		"line": Sim.Line.TOP, "dx": 800, "dy": -900, "attacker": 1, "target": 0}
	var first: Vector2 = fx.step(_one(ko), pair)
	var aim := Vector2(-1, 1).normalized()  # off the top going right: back in is left and down
	assert_true(first.is_equal_approx(-aim * 3.0), "3 px along the burst at once: %s" % first)
	var last := first
	for k in 13:
		var v := _tick(fx, pair)
		assert_almost_eq(absf(v.normalized().dot(aim)), 1.0, 0.0001, "frame %d: along the burst" % (k + 1))
		assert_lt(v.dot(last), 0.0, "frame %d: the sign turns" % (k + 1))
		assert_lt(v.length(), last.length(), "fading")
		last = v
	assert_eq(_tick(fx, pair), Vector2.ZERO, "14 frames")
