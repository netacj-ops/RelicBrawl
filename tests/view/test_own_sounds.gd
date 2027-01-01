extends GutTest
## The fighters' own sounds (view/sfx.gd OWN, view/effects.gd): his own when its files are there, today's shared ones when
## not. The files are licensed and never in git, so silent takes stand in for them here.

const S := Fighter.State


class Heard extends Effects:
	var heard: Array = []  # [slot, dB, seconds skipped]

	func _play(slot: String, db := 0.0, who := -1, at := Vector2.INF, pitch := 1.0) -> void:
		heard.append([slot, db, snappedf(_skip, 0.001)])
		super._play(slot, db, who, at, pitch)


func _effects(who: String, own: Array, n := 3) -> Heard:
	var fx := Heard.new()
	add_child_autofree(fx)
	fx.colours = [Color.RED, Color.BLUE]
	fx.names = PackedStringArray([who, "ronin"])
	for slot: String in own:
		fx.sound.takes["%s_%s" % [who, slot]] = range(n).map(func(_k: int) -> AudioStream: return _tone())
	return fx


func _tone() -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	w.data.resize(44100)
	return w


## Plays one move through, frame by frame: {frame: [[slot, dB, skipped], ...]}.
func _through(fx: Heard, who: String, move: String, charge := 0, on_floor := false) -> Dictionary:
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([who, "ronin"]))
	var f: Fighter = sim.fighters[0]
	var none: Array[Dictionary] = []
	fx.clear()
	fx.step(none, sim.fighters, 99)
	f.state = S.AIR_ATTACK if move in ["nair", "fair", "bair", "uair", "dair"] else (S.ATTACK if Moves.NAMES.has(move) else S.SPECIAL)
	f.move = f._moves.names.find(move)
	assert_gte(f.move, 0, move)
	f.charge = charge
	if on_floor:
		f.ground = 0
	var out := {}
	for k in f._moves.get_move(f.move).len:
		f.state_frame = k
		fx.heard.clear()
		fx.step(none, sim.fighters, 100 + k)
		if not fx.heard.is_empty():
			out[k] = fx.heard.duplicate(true)
	return out


func _hit(fx: Heard, kb: int, damage: int, move: String, tags := PackedStringArray()) -> Array:
	var who := fx.names[0]
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([who, "ronin"]))
	var events: Array[Dictionary] = [{"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": damage, "kb": kb,
			"move": sim.fighters[0]._moves.names.find(move), "tags": tags}]
	fx.heard.clear()
	fx.step(events, sim.fighters)
	return fx.heard.map(func(h: Array) -> Array: return [h[0], h[1]])


func test_the_files_are_not_in_the_repository() -> void:
	assert_false(DirAccess.dir_exists_absolute("res://art/sfx/own"), "tools/art/sfx/own_sounds.sh out")
	var s: Sfx = autofree(Sfx.new())
	for slot: String in s.takes:
		assert_true(Sfx.SLOTS.has(slot), slot)


func test_without_his_files_every_fighter_sounds_as_today() -> void:
	for who in Sfx.FIGHTERS:
		var fx := _effects(who, [])
		for move in Moves.NAMES:
			for row: Array in _through(fx, who, move).values():
				for h: Array in row:
					assert_true(Sfx.SLOTS.has(h[0]) and h[2] == 0.0, "%s %s: %s" % [who, move, h])
		assert_true(_hit(fx, 40, 30, "jab1")[0][0] == "whiff_light", who)


## The take's loudest point lies SWING_LEAD frames in: start + lead - skipped is the first frame that can hit.
func test_every_swing_peaks_on_the_frame_its_blow_can_hit() -> void:
	for who in Sfx.FIGHTERS:
		var swings: Array = ["swing_light", "swing_heavy", "toss"]
		for key: String in Effects.SWINGS:
			if key.begins_with(who + "/"):
				swings.append_array([Effects.SWINGS[key][0]] + (Effects.SWINGS[key][2].values() if Effects.SWINGS[key].size() > 2 else []))
		swings = swings.filter(func(slot: String) -> bool: return Effects.SWING_LEAD.has(slot))
		var fx := _effects(who, swings)
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([who, "ronin"]))
		var moves: Moves = sim.fighters[0]._moves
		for move in Moves.NAMES:
			var mv: Moves.Move = moves.get_move(moves.names.find(move))
			var blows: Array = fx._blows("%s/%s" % [who, move], mv)[0].keys()
			var peaks: Array = []
			var got := _through(fx, who, move)
			for k: int in got:
				for h: Array in got[k]:
					assert_false(String(h[0]).begins_with("whiff"), "%s %s: the shared swish is gone" % [who, move])
					if swings.has(String(h[0]).trim_prefix(who + "_")):
						assert_true(k > mv.charge or mv.charge < 0, "%s %s: not before a held smash is let go" % [who, move])
						peaks.append(k + int(Effects.SWING_LEAD[String(h[0]).trim_prefix(who + "_")]) - roundi(h[2] * 60.0) - 1)
			assert_false(peaks.is_empty(), "%s %s swings" % [who, move])
			for at: int in peaks:
				assert_has(blows, at, "%s %s" % [who, move])
			assert_has(peaks, blows.min(), "%s %s: the first blow" % [who, move])


func test_only_a_smash_and_a_full_charge_ring() -> void:
	var rings := func(fx: Heard, who: String, move: String, charge := 0) -> bool:
		return _through(fx, who, move, charge).values().any(func(row: Array) -> bool: return row.any(func(h: Array) -> bool: return h[0] == who + "_swing_big"))
	for who in Sfx.FIGHTERS:
		var fx := _effects(who, ["swing_light", "swing_heavy", "swing_big"])
		for move in Moves.NAMES:
			assert_eq(rings.call(fx, who, move), move in ["fsmash", "usmash", "dsmash"], "%s %s" % [who, move])
	var fx := _effects("knight", ["swing_light", "swing_heavy", "swing_big"])
	for move: String in ["nspecial", "sspecial", "sspecial_air", "slash_3", "slash_4", "uspecial", "dspecial", "cleave", "plunge"]:
		assert_false(rings.call(fx, "knight", move, 89), move)
		assert_eq(rings.call(fx, "knight", move, 90), move == "nspecial", move + ", full")


func test_an_own_hit_grows_with_the_blow_and_leaves_the_shared_metal_out() -> void:
	var fx := _effects("knight", ["hit", "hit_heavy"])
	assert_eq(_hit(fx, 40, 30, "jab1"), [["knight_hit", -5.5]], "a light one")
	assert_eq(_hit(fx, 80, 80, "ftilt"), [["knight_hit", -4.5]])
	assert_eq(_hit(fx, 130, 90, "ftilt"), [["knight_hit_heavy", -4.5], ["thump", -9.0]], "a strong one")
	assert_eq(_hit(fx, 200, 185, "fsmash"), [["knight_hit_heavy", -4.0], ["thump", -3.0]])
	assert_eq(_hit(fx, 80, 185, "fsmash"), [["knight_hit_heavy", -4.0]], "a smash at no damage: heavy by its own")
	assert_eq(_hit(fx, 40, 0, "jab1"), [["knight_hit", -11.5]], "one that deals nothing is quieter")
	fx = _effects("huscarl", ["hit", "haft"])
	assert_eq(_hit(fx, 40, 30, "jab1"), [["huscarl_haft", -5.5]], "with the wood")
	assert_eq(_hit(fx, 130, 90, "ftilt")[0][0], "huscarl_hit", "no heavy file: the plain one")
	fx = _effects("monk", ["hit"])
	assert_true(_hit(fx, 80, 80, "usmash").any(func(h: Array) -> bool: return h[0] == "hit_light"), "his bare foot stays a foot")


## His rim, then his point: the hit's sound goes by the frame the blow struck on, the swing's by the blow it leads to.
func test_the_legionarys_two_blows_sound_apart() -> void:
	var fx := _effects("legionary", ["hit", "rim_hook", "stab_deep", "shield_swing", "thrust_big", "pilum_throw", "pilum_throw_full"])
	var e := {"attacker": 0, "target": 1, "damage": 150, "kb": 90}
	for row: Array in [[14, "rim_hook"], [31, "stab_deep"], [33, "stab_deep"]]:
		fx.heard.clear()
		assert_true(fx._own_hit(e, "legionary/fsmash", true, 0.0, Vector2.ZERO, row[0]))
		assert_eq(fx.heard[0][0], "legionary_" + row[1], str(row[0]))
	var got: Array = _through(fx, "legionary", "fsmash").values().reduce(func(all: Array, r: Array) -> Array: return all + r.map(func(h: Array) -> String: return h[0]), [])
	assert_eq([got.count("legionary_shield_swing"), got.count("legionary_thrust_big")], [1, 1])
	for held: int in [0, 50]:
		got = _through(fx, "legionary", "nspecial", held).values().reduce(func(all: Array, r: Array) -> Array: return all + r.map(func(h: Array) -> String: return h[0]), [])
		assert_eq([got.count("legionary_pilum_throw"), got.count("legionary_pilum_throw_full")], [int(held == 0), int(held == 50)], "held %d" % held)


## The Impi's ram by the herd that came with him, his animals apart from his blade, and no herd that never came.
func test_the_impis_herd_and_animals() -> void:
	var fx := _effects("impi", ["hit", "hide_bash", "herd_ram", "herd_ram_full", "kick_big", "buffalo_ram", "herd_on", "stop_stamp", "spear_throw", "spear_throw_full"])
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["impi", "ronin"]))
	var f: Fighter = sim.fighters[0]
	for row: Array in [["stampede_ram", 0, 3, [], "hide_bash"], ["stampede_ram", 2, 3, ["spirit"], "herd_ram"], ["stampede_ram", 4, 3, ["spirit"], "herd_ram_full"],
			["fsmash", 0, 28, [], "kick_big"], ["fsmash", 0, 28, ["spirit"], "buffalo_ram"]]:
		f.move = f._moves.names.find(row[0])
		f.charge = row[1]
		f.state_frame = row[2]
		fx.heard.clear()
		fx.step([{"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 100, "kb": 80, "move": f.move, "tags": PackedStringArray(row[3])}] as Array[Dictionary], sim.fighters)
		assert_eq(fx.heard[0][0], "impi_" + row[4], str(row))
	var said := func(move: String, charge: int) -> Array: return _through(fx, "impi", move, charge).values().reduce(func(all: Array, r: Array) -> Array: return all + r.map(func(h: Array) -> String: return h[0]), [])
	assert_eq([0, 2].map(func(herd: int) -> bool: return said.call("stampede_halt", herd).has("impi_herd_on")), [false, true])
	assert_eq([0, 50].map(func(held: int) -> bool: return said.call("nspecial", held).has("impi_spear_throw_full")), [false, true])


func test_armour_steps_the_drawn_sword_and_the_ground() -> void:
	var fx := _effects("knight", ["gear", "step", "slam"])
	var got := _through(fx, "knight", "dash_attack")
	assert_has(got[1], ["knight_gear", 3.0, 0.0], "before a heavy blow")
	assert_eq(got.values().reduce(func(n: int, r: Array) -> int: return n + r.count(["knight_gear", -3.0, 0.0]), 0), 1, "and once after it")
	assert_false(_through(fx, "knight", "jab1").has(1), "a jab has no wind-up")
	fx.heard.clear()
	fx.foot_down(0, Fighter.new())
	assert_eq(fx.heard, [["knight_step", Sfx.QUIET.knight.step, 0.0]])
	fx = _effects("huscarl", ["draw"])
	assert_has(_through(fx, "huscarl", "fsmash")[2], ["huscarl_draw", -2.0, 0.0])


func test_the_knights_specials_have_his_swings_fire_and_slam() -> void:
	var fx := _effects("knight", ["swing_light", "swing_heavy", "slam", "fire", "voice"])
	var got := _through(fx, "knight", "nspecial")
	assert_has(got[15], ["knight_swing_heavy", 4.0, 0.0], "its loudest point on 23, the blow")
	assert_has(got[15], ["knight_voice", -2.0, 0.0])
	for move: String in ["nspecial", "sspecial", "sspecial_air", "slash_2", "slash_3", "slash_4", "slash_4_back", "slash_4_up", "slash_4_down", "uspecial", "dspecial", "cleave", "plunge", "crash", "cleave_land"]:
		for row: Array in _through(fx, "knight", move).values():
			for h: Array in row:
				assert_false(String(h[0]).begins_with("whiff"), "%s: %s" % [move, h])
	var floor_of := func(charge: int) -> Array: return _through(fx, "knight", "nspecial", charge, true).get(26, []).map(func(h: Array) -> Array: return [h[0], h[1]])
	assert_eq([10, 30, 60, 100].map(floor_of), [[["knight_slam", -2.0]], [["knight_slam", 0.0], ["knight_fire", -9.0]],
			[["knight_slam", 2.0], ["knight_fire", 0.0], ["thump", -4.0]], [["knight_slam", 4.0], ["knight_fire", 3.0], ["thump", -1.0]]], "heavier by step")
	assert_has(_through(fx, "knight", "nspecial", 100)[21], ["knight_fire", 0.0, 0.0], "the flames on the way down")
	assert_eq(fx._own_cue("knight/crash", 0, [0, "thump", 3.0, 0.85])[1], "knight_slam")
	assert_eq(fx._own_cue("knight/nspecial", 0, [0, "whiff_light", -7.0, 0.6])[1], "knight_fire")
	var jarl := _effects("huscarl", ["draw", "slam"])
	assert_eq(Effects.TRUCE_LOADS[27].map(func(s: Array) -> String: return jarl._own_cue("huscarl/nspecial", 0, [0, s[0], s[1], s[2]])[1]), ["huscarl_draw", "huscarl_slam"], "his full charge")
	var chief := _effects("chief", ["push", "gear"])
	assert_eq([_through(chief, "chief", "answer")[6][0][0], _through(chief, "chief", "dspecial")[1][0][0]], ["chief_push", "chief_gear"])
	assert_eq(fx._own_cue("ronin/jab1", 0, [0, "thump", 0.0]), [0, "thump", 0.0], "nobody else's")


func test_the_shinobis_specials_have_his_chain_shadow_and_bomb() -> void:
	var fx := _effects("shinobi", ["swing_light", "swing_heavy", "toss", "pull", "vanish", "appear", "hit", "ball", "stick", "bounce", "blast", "fuse"])
	var got := _through(fx, "shinobi", "uspecial")
	assert_eq([got[13], got[26]], [[["shinobi_vanish", 0.0, 0.0]], [["shinobi_appear", 0.0, 0.0]]], "out of sight and back")
	got = _through(fx, "shinobi", "sspecial")
	assert_eq(got, {14: [["shinobi_toss", 0.0, 0.0]]}, "loudest on 20, as it can bite")
	assert_eq(_through(fx, "shinobi", "reel"), {1: [["shinobi_pull", 0.0, 0.0]], 10: [["shinobi_swing_heavy", 2.0, 0.0]]})
	assert_eq(_hit(fx, 80, 80, "ftilt")[0][0], "shinobi_hit", "the blade")
	assert_eq(_hit(fx, 80, 80, "ftilt", PackedStringArray(["sweetspot"]))[0][0], "shinobi_ball", "the ball")
	assert_eq(_hit(fx, 80, 80, "ftilt", PackedStringArray(["late"]))[0][0], "shinobi_ball", "the ball on its way back")
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["shinobi", "ronin"]))
	var f: Fighter = sim.fighters[0]
	fx.clear()
	fx.step([] as Array[Dictionary], sim.fighters, 499)
	fx.heard.clear()
	f.shot = f._moves.names.find("pot")
	f.shot_left = 90
	for k in 90:
		f.shot_age = k
		fx.step([] as Array[Dictionary], sim.fighters, 500 + k)
	assert_eq(fx.heard.map(func(h: Array) -> String: return h[0]), ["shinobi_fuse", "shinobi_fuse"], "it hisses all its life")
	fx.heard.clear()
	fx.step([{"type": "bomb_bounce", "player": 0, "x": 0, "y": 0}, {"type": "bomb_burst", "player": 0, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, 600)
	assert_eq(fx.heard.map(func(h: Array) -> String: return h[0]), ["shinobi_bounce", "shinobi_blast"])
	f.state = S.SPECIAL
	fx.heard.clear()
	fx.step([{"type": "grab", "attacker": 0, "target": 1, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, 601)
	assert_has(fx.heard, ["shinobi_stick", 0.0, 0.0])


func test_the_medjays_sand_sun_and_scarab() -> void:
	var fx := _effects("medjay", ["hit", "swing_light", "swing_heavy", "sand_rise", "sand_form", "sand_punch", "sand_hit", "sand_fall", "sand_whirl", "sand_blast",
			"fire_throw", "fire_burst", "sun_hum", "sun_beat", "sun_lost", "scarab_buzz", "scarab_go"])
	var said := func(got: Dictionary, slot: String) -> Array: return got.keys().filter(func(k: int) -> bool: return got[k].any(func(h: Array) -> bool: return h[0] == "medjay_" + slot))
	var got := _through(fx, "medjay", "sspecial")
	assert_eq([said.call(got, "sand_rise"), said.call(got, "sand_form"), said.call(got, "sand_punch")], [[0], [1], [6]], "loudest on 9, as the fist can hit")
	assert_eq([said.call(_through(fx, "medjay", "nair"), "sand_whirl"), said.call(_through(fx, "medjay", "bair"), "sand_blast")], [[3], [3]], "with the blade's swing")
	assert_eq(said.call(_through(fx, "medjay", "uspecial"), "scarab_buzz"), [6, 30, 54, 78], "it hums as long as it flies")
	assert_eq(_hit(fx, 80, 120, "fist")[0][0], "medjay_sand_hit")
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["medjay", "ronin"]))
	fx.heard.clear()
	fx.step([{"type": "rain_ball", "player": 0, "n": 0, "x": 0, "y": 0}, {"type": "rain_burst", "player": 0, "n": 0, "x": 0, "y": 0},
			{"type": "sun_lost", "player": 0, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, 600)
	assert_eq(fx.heard.map(func(h: Array) -> String: return h[0]), ["medjay_fire_throw", "medjay_fire_burst", "medjay_sun_lost"])
	for slot in ["medjay_sun_hum", "medjay_scarab_buzz"]:
		assert_eq(Sfx.like(slot), "jump", "never cuts a blow short, two at most")


func test_the_jaguars_claps_animals_and_growl() -> void:
	var fx := _effects("jaguar", ["hit", "kick_hit", "shield_bash", "boom_kick", "boom_hit", "clap_high", "clap_low", "clap_palm", "eagle_cry", "eagle_dive", "snake_whip", "snake_punch", "chain_throw", "monkeys",
			"chain_snag", "chain_boom", "slam", "prowl", "squeeze"])
	var said := func(got: Dictionary, slot: String) -> Array: return got.keys().filter(func(k: int) -> bool: return got[k].any(func(h: Array) -> bool: return h[0] == "jaguar_" + slot))
	for row: Array in [["fsmash", "boom_kick", [15]], ["usmash", "clap_high", [10]], ["dsmash", "clap_low", [18]], ["uair", "clap_palm", [9]], ["utilt", "eagle_cry", [12]], ["utilt", "eagle_dive", [31]],
			["ftilt", "snake_whip", [5]], ["sspecial", "snake_punch", [16]], ["uspecial", "chain_throw", [3]], ["chain_catch", "chain_boom", [26, 29, 32, 35]], ["slam_land", "slam", [0]], ["nspecial", "prowl", [16]]]:
		assert_eq(said.call(_through(fx, "jaguar", row[0]), row[1]), row[2], "%s: %s" % [row[0], row[1]])
	assert_eq([_hit(fx, 40, 30, "jab1")[0][0], _hit(fx, 80, 120, "fsmash")[0][0], _hit(fx, 80, 120, "bair")[0][0], _hit(fx, 40, 120, "utilt")[0][0]],
			["jaguar_kick_hit", "jaguar_boom_hit", "jaguar_shield_bash", "jaguar_hit"])
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["jaguar", "ronin"]))
	fx.heard.clear()
	fx.step([{"type": "chain", "player": 0, "x": 0, "y": 0, "foe": -1}, {"type": "pummel", "attacker": 0, "target": 1, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, 600)
	assert_eq(fx.heard.map(func(h: Array) -> String: return h[0]), ["jaguar_chain_snag", "jaguar_squeeze"])
	assert_eq(Sfx.like("jaguar_prowl"), "jump", "never cuts a blow short")


func test_the_highlanders_wolf_flames_counter_and_ancestor() -> void:
	var fx := _effects("celtic_champion", ["hit", "wolf_bite", "wolf_gather", "wolf_snap", "bear_swipe", "bear_hit", "boom_1", "boom_2", "boom_3", "ancestor", "throw_down", "stab", "steel_catch", "swing_big"])
	var said := func(got: Dictionary, slot: String) -> Array: return got.keys().filter(func(k: int) -> bool: return got[k].any(func(h: Array) -> bool: return h[0] == "celtic_champion_" + slot))
	for row: Array in [["utilt", "wolf_gather", [1]], ["utilt", "wolf_snap", [18]], ["nspecial", "bear_swipe", [18]], ["uspecial", "boom_1", [8]], ["uspecial", "boom_2", [21]], ["uspecial", "boom_3", [34]],
			["ankles", "throw_down", [17]], ["pin", "stab", [40, 56]], ["fsmash", "ancestor", [24]], ["dsmash", "ancestor", [14, 22]]]:
		assert_eq(said.call(_through(fx, "celtic_champion", row[0]), row[1]), row[2], "%s: %s" % [row[0], row[1]])
	assert_eq([_hit(fx, 40, 80, "utilt")[0][0], _hit(fx, 80, 120, "nspecial")[0][0], _hit(fx, 40, 30, "jab1")[0][0]], ["celtic_champion_wolf_bite", "celtic_champion_bear_hit", "celtic_champion_hit"])
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["celtic_champion", "ronin"]))
	fx.heard.clear()
	fx.step([{"type": "counter", "player": 0, "target": 1, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, 600)
	assert_eq(fx.heard.map(func(h: Array) -> String: return h[0]), ["celtic_champion_steel_catch"])
	assert_eq([Sfx.bare("celtic_champion_swing_light"), Sfx.bare("knight_hit"), Sfx.bare("finish_smack")], ["swing_light", "hit", "smack"], "a name with a _ of its own")
	assert_eq(Sfx.like("celtic_champion_aura"), "jump", "never cuts a blow short")


func test_the_shaolins_brothers_step_out_push_and_hit() -> void:
	var fx := _effects("monk", ["hit", "hit_light", "swing_heavy", "brothers_in", "brothers_step", "brothers_push", "brothers_hit"])
	var at := {}
	var got := _through(fx, "monk", "sspecial")
	for k: int in got:
		for h: Array in got[k]:
			at[h[0]] = at.get(h[0], []) + [k]
	assert_eq(at, {"monk_brothers_in": [1], "monk_brothers_step": [16, 19, 22, 26], "monk_brothers_push": [22], "monk_swing_heavy": [18]})
	var hit: Array = _hit(fx, 150, 100, "sspecial").map(func(h: Array) -> String: return h[0])
	assert_has(hit, "monk_brothers_hit")
	assert_does_not_have(hit, "hit_light", "not the old slap on top")


func test_blackbeards_pistol_monkey_rum_and_ship() -> void:
	var fx := _effects("pirate", ["hit", "slice", "spike", "monkey_chatter", "monkey_screech", "monkey_catch", "monkey_scratch", "monkey_yelp", "monkey_feet", "pistol_blast", "plank_spring", "ship_crash", "rum_glass", "rum_splash", "rum_catch", "rum_burn"])
	var said := func(got: Dictionary, slot: String) -> Array: return got.keys().filter(func(k: int) -> bool: return got[k].any(func(h: Array) -> bool: return h[0] == "pirate_" + slot))
	for row: Array in [["sspecial", "pistol_blast", 18], ["dsmash", "pistol_blast", 13], ["uspecial", "plank_spring", 10], ["utilt", "ship_crash", 18], ["ftilt", "monkey_screech", 8]]:
		assert_eq(said.call(_through(fx, "pirate", row[0]), row[1]), [row[2]], "%s: %s" % [row[0], row[1]])
	assert_eq([_hit(fx, 40, 30, "jab1")[0][0], _hit(fx, 80, 120, "dair", PackedStringArray(["meteor", "sweetspot"]))[0][0]], ["pirate_slice", "pirate_spike"])
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["pirate", "ronin"]))
	var f: Fighter = sim.fighters[0]
	var none: Array[Dictionary] = []
	var way := func(name: String, to: int, start: int) -> Dictionary:
		var out := {}
		f.shot = f._moves.names.find(name)
		f.shot_left = 300
		for k in to:
			f.shot_age = k
			fx.heard.clear()
			fx.step(none, sim.fighters, start + k)
			if not fx.heard.is_empty():
				out[k] = fx.heard.duplicate(true)
		return out
	fx.clear()
	f.shot_age = 9
	fx.step(none, sim.fighters, 999)
	var on: Dictionary = way.call("monkey_on", 70, 1000)
	assert_eq([said.call(on, "monkey_catch"), said.call(on, "monkey_scratch")], [[0], [9, 17, 25, 33]])
	f.shot = f._moves.names.find("monkey_on")
	for turn: int in [1, 2]:  # a charged one scratches on: back at 33 where the kick would be
		f.shot_age = 40
		fx.step(none, sim.fighters, 1080 + turn * 8)
		f.hook_y = Fighter.PET_FULL + turn * (Fighter.PET_BITS + 1)
		f.shot_age = 33
		fx.heard.clear()
		fx.step(none, sim.fighters, 1081 + turn * 8)
		assert_eq(fx.heard.filter(func(h: Array) -> bool: return h[0] == "pirate_monkey_scratch").size(), 1, "turn %d" % turn)
	f.hook_y = 0
	var home: Dictionary = way.call("monkey_home", 60, 1100)
	assert_eq([said.call(home, "monkey_yelp"), said.call(home, "monkey_feet").slice(0, 2)], [[0], [46, 52]])
	var ev := func(type: String, frame: int) -> Array:
		fx.heard.clear()
		fx.step([{"type": type, "player": 0, "target": 1, "x": 0, "y": 0}] as Array[Dictionary], sim.fighters, frame)
		return fx.heard.map(func(h: Array) -> String: return h[0])
	f.shot = 0
	assert_eq(ev.call("shot_back", 1200), ["pirate_monkey_catch"])
	f.shot = f._moves.names.find("bottle")
	f.shot_left = -10
	assert_eq(ev.call("shot_end", 1300), ["pirate_rum_glass", "pirate_rum_splash"])
	f.shot = 0
	f.shot_left = 0
	assert_eq(ev.call("shot_back", 1400), [], "a new bottle is no monkey")
	assert_eq(ev.call("ignite", 1500), ["pirate_rum_catch"])
	f.set_wet(1, -60)
	var burns := []
	for k in 60:
		fx.heard.clear()
		fx.step(none, sim.fighters, 3000 + k)
		if fx.heard.any(func(h: Array) -> bool: return h[0] == "pirate_rum_burn"):
			burns.append(k)
	assert_eq(burns, [0, 24, 48], "the flames run on")


## The owner, 2026-12-23: "the Shinobi's weapon, the swinging doesn't have a sound."
func test_every_swing_of_the_shinobi_is_heard_and_the_chain_with_the_ball() -> void:
	var fx := _effects("shinobi", ["swing_light", "swing_heavy", "swing_big", "chain", "chain_long"])
	for move in Moves.NAMES:
		var got: Array = _through(fx, "shinobi", move).values().reduce(func(a: Array, row: Array) -> Array: return a + row.map(func(h: Array) -> String: return h[0]), [])
		assert_true(got.any(func(s: String) -> bool: return s.begins_with("shinobi_swing")), "%s swings: %s" % [move, got])
		var links: Array = Effects.FULL_BLOWS.get("shinobi/" + move, {}).values().filter(func(s: String) -> bool: return s != "")
		assert_eq(got.filter(func(s: String) -> bool: return s.begins_with("shinobi_chain")), links.map(func(s: String) -> String: return "shinobi_" + s), move)
	for key: String in Effects.FULL_BLOWS:  # a chain is cut to the heavy swing's lead: never beside a light one
		var move := key.get_slice("/", 1)
		assert_true(Effects.HEAVY_SLASH.has(move) or Effects.SWINGS.get(key, [""])[0] == "whiff_heavy" or not "chain" in Effects.FULL_BLOWS[key].values(), key)
	assert_eq([Effects.SWING_LEAD.swing_heavy, Effects.SWING_LEAD.swing_big], [8, 8])


func test_the_fighters_swings_stand_out_of_the_music_and_under_their_hits() -> void:
	var fx := _effects("knight", ["swing_light", "hit", "step"])
	var level := func(slot: String) -> float:
		fx.sound.play(slot, 0, -1, 0.0)
		return fx.sound._voices[fx.sound._slot.rfind(slot)].volume_db
	assert_almost_eq(level.call("knight_swing_light"), Sfx.GAIN_DB + 5.5, Sfx.LEVEL_DB + 0.01)
	assert_almost_eq(level.call("knight_hit"), Sfx.GAIN_DB + 6.0, Sfx.LEVEL_DB + 0.01)
	assert_almost_eq(level.call("knight_step"), Sfx.GAIN_DB, Sfx.LEVEL_DB + 0.01, "the rest as before")


## The owner, 2026-12-23: "All the walk sounds should be quieter for every character."
func test_steps_jumps_and_landings_are_quiet_for_every_fighter() -> void:
	for who in Sfx.FIGHTERS:
		var fx := _effects(who, ["jump", "land"])
		var sim := Sim.new(2, 1)
		var none: Array[Dictionary] = []
		fx.step(none, sim.fighters, 100)
		var f: Fighter = sim.fighters[0]
		f.state = S.JUMPSQUAT
		f.state_frame = 0
		fx.step(none, sim.fighters, 101)
		assert_eq(fx.heard, [], who + ": no sound as he jumps off the floor")
		fx.step([{"type": "land", "player": 0, "x": 0, "y": 0, "state": S.LANDING}] as Array[Dictionary], sim.fighters, 130)
		assert_has(fx.heard, ["land", 2.5 + float(Sfx.QUIET[who].land), 0.0], who)
		for slot: String in ["step", "jump", "land"]:
			assert_lte(Sfx.quiet(who, slot), 0.0, who + " " + slot)
			assert_lt(Sfx.HARD.get(who + "_" + slot, []).size(), Sfx.TAKES - 1, "two takes stay")
		assert_eq(Sfx.quiet(who, "hit"), 0.0)
	assert_eq(Sfx.quiet("nobody", "jump"), float(Sfx.QUIET_ANY.jump))


func test_a_shared_sound_is_his_own_when_he_has_it() -> void:
	var fx := _effects("knight", ["land", "swing_light"])
	fx.sound.play("land", 0, 5, 0.0)
	assert_true(fx.sound._last.has("knight_land/0"))
	fx.sound.play("whiff_light", 0, 6, 0.0)
	assert_true(fx.sound._last.has("knight_swing_light/0"))
	fx.sound.play("land", 1, 7, 0.0)
	assert_true(fx.sound._last.has("land/1"), "the other keeps the shared one")


func test_no_take_twice_in_a_row_and_the_shared_ranks_and_caps_hold() -> void:
	var s: Sfx = _effects("knight", ["hit", "step"]).sound
	var last := -1
	for frame in 40:
		s.play("knight_hit", 0, frame, 0.0)
		assert_ne(int(s._last["knight_hit/0"]), last)
		last = int(s._last["knight_hit/0"])
	assert_eq(["knight_swing_heavy", "monk_step", "ko_hit", "knight_hit", "finish_poosh"].map(Sfx.like), ["whiff_heavy", "jump", "ko_hit", "", "ko_hit"])
	s = _effects("knight", ["step"]).sound
	for w: AudioStreamWAV in s.takes.knight_step:  # they last: on a slow machine the half second was over before the count
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = 22050
	for frame in 9:
		s.play("knight_step", 0, frame, 0.0)
	assert_eq(s._voices.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size(), int(Sfx.CAP.jump), "steps never pile up")


## Every fighter's four throws: something of his own before he lets go, and the thrown one's way through the air as he does.
func test_every_throw_is_heard_from_the_grip_to_the_letting_go() -> void:
	for who: String in ["knight", "chief", "huscarl", "monk", "shinobi"]:
		var fx := _effects(who, ["gear", "grab", "voice", "swing_light", "swing_heavy", "slam", "step", "haft", "push", "pull", "chain", "stick"])
		fx.names = PackedStringArray([who, who])
		for slot: String in ["fling_side", "fling_up", "fling_down", "fling_free"]:
			fx.sound.takes[slot] = [_tone()]
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([who, "ronin"]))
		var f: Fighter = sim.fighters[0]
		var none: Array[Dictionary] = []
		for dir in 4:
			var row: PackedInt32Array = f._moves.grab.throws[dir]
			fx.clear()
			f.state = S.IDLE
			fx.step(none, sim.fighters, 1000 * dir)
			f.state = S.THROW
			f.grab_kind = dir
			var before := 0
			for k in row[0]:
				f.state_frame = k
				fx.heard.clear()
				fx.step(none, sim.fighters, 1000 * dir + 1 + k)
				before += fx.heard.size()
			assert_gt(before, 0, "%s %s" % [who, Moves.THROW_DIRS[dir]])
			for c: Array in Effects.OWN_ONLY["%s/throw_%s" % [who, Moves.THROW_DIRS[dir]]]:
				assert_lte(int(c[0]), row[0], "%s %s: %s before he lets go" % [who, Moves.THROW_DIRS[dir], c])
			fx.heard.clear()
			fx.step([{"type": "throw", "attacker": 0, "target": 1, "dir": dir, "x": 0, "y": 0, "damage": 70, "kb": 60, "angle": 45, "facing": 1}] as Array[Dictionary], sim.fighters, 1000 * dir + 1 + row[0])
			var got: Array = fx.heard.map(func(h: Array) -> String: return h[0])
			assert_has(got, Effects.FLINGS[dir])
			assert_does_not_have(got, "throw")
		fx.heard.clear()
		fx.step([{"type": "release", "attacker": 0, "target": 1, "x": 0, "y": 0, "air": false}] as Array[Dictionary], sim.fighters, 9000)
		assert_has(fx.heard, ["fling_free", -4.0, 0.0])
	assert_eq(FileAccess.file_exists("res://art/sfx/own/fling_side_0.wav"), false, "never in git")


## A KO into the screen and into the distance: their own sounds, the shared ones under them; as before without the files.
func test_a_ko_at_the_screen_and_far_off_has_its_own_sounds() -> void:
	var own := ["rush", "glass", "splash", "slide", "away", "far"]
	for with: bool in [false, true]:
		var fx := _effects("knight", [])
		for slot: String in own if with else []:
			fx.sound.takes["show_" + slot] = [_tone()]
		var show: KoShow = autofree(KoShow.new())
		show.fx = fx
		var heard := func(kind: KoShow.Show) -> Array:
			var sim := Sim.new(2)
			var s := {show = kind, who = 1, f = 0, at = Vector2(120, 20), x = 0.25, y = 0.4, floor = INF, layers = Sfx.ko_layers([], 1), done = 0, to = 0.6, goal = Vector2.INF}
			fx.heard.clear()
			for k in 60:
				sim.frame = k
				show._sounds(s, sim)
			return fx.heard.map(func(h: Array) -> Array: return [h[0], h[1]])
		var screen: Array = heard.call(KoShow.Show.SCREEN)
		var star: Array = heard.call(KoShow.Show.STAR)
		if with:
			assert_eq(screen.map(func(h: Array) -> String: return h[0]), ["ko", "show_rush", "ko_crowd", "show_glass", "body_fall", "show_splash", "show_slide", "ko_boom", "ko_chime"])
			assert_eq(star.map(func(h: Array) -> String: return h[0]), ["ko", "show_away", "ko_crowd", "show_far"], "no chime")
			assert_eq([screen[0][1], star[0][1]], [KoShow.UNDER_DB, KoShow.UNDER_DB], "the KO goes under them")
		else:
			var old: Array = screen.filter(func(h: Array) -> bool: return fx.sound.takes.has(h[0]))  # a slot with no takes is silent
			assert_eq(old.slice(0, 5), [["ko", 0.0], ["whiff_heavy", 4.0], ["ko_crowd", 13.0], ["body_fall", 5.0], ["thump", 2.0]])
			assert_has(star, ["ko_chime", 4.0])
	assert_eq(["show_glass", "show_slide"].map(Sfx.like), ["ko_hit", ""])


func test_the_music_steps_back_a_little_and_a_ko_still_ducks_it_more() -> void:
	var m := Music.new()
	add_child_autofree(m)
	m.set_process(false)
	m._dip_left = Music.DIP_S
	for k in 12:
		m._process(1.0 / 60.0)
	assert_almost_eq(m.duck_db, Music.DIP_DB, 0.01)
	for k in 60:
		m._process(1.0 / 60.0)
	assert_eq(m.duck_db, 0.0, "and is back")
	m._fight = true
	m._dip_left = Music.DIP_S
	m.duck()
	for k in 25:
		m._process(1.0 / 60.0)
	assert_almost_eq(m.duck_db, float(m.table.get("duck_db", -12.0)), 0.01)


## At a finishing blow's loudest moment every voice is taken: what is thrown out is never the thump behind the burst.
func test_the_burst_keeps_its_thump() -> void:
	var s: Sfx = add_child_autofree(Sfx.new())
	var order := [[94, "finish_rip_blade_r"], [94, "finish_smack"], [100, "finish_poosh"], [100, "finish_wave"], [100, "finish_boom"],
		[102, "ko_boom_game"], [102, "ko_crowd_game"], [102, "ko_chime_game"], [102, "ko_horn_game"], [112, "finish_gush"], [115, "finish_drop"], [120, "finish_patter"]]
	for one: Array in order:
		s.takes[one[1]] = s.takes.ko  # the files are not in git
	for k in Sfx.VOICES:
		s.play("hit_light", k, 70 + k, 0.0)
	for one: Array in order:
		s.play(one[1], 0, one[0], 0.0)
	assert_eq(s._voices.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size(), Sfx.VOICES)
	assert_true(s._slot.has("finish_boom"), "it still sounds")
	assert_lt(order.filter(func(one: Array) -> bool: return Sfx.RANK.get(Sfx.like(one[1]), 1) == 2).size(), Sfx.VOICES, "room for all that outrank a hit")


## A spirit animal comes and goes with its own sounds, once each; broken off early it goes at once; without the files it is silent.
func test_a_spirit_animal_is_heard_coming_and_going() -> void:
	for with: bool in [true, false]:
		var fx := _effects("knight", ["tiger_come", "tiger_go"] if with else [])
		fx.moving.take({"knight/ftilt": [{"sheet": "vg_beasts", "spirit": "vg_tiger", "from": 0, "ticks": [0, 80], "at": [0, 0]}]})
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["knight", "ronin"]))
		var f: Fighter = sim.fighters[0]
		var none: Array[Dictionary] = []
		for stop: int in [40, 6]:
			var got := {}
			for k in 50:
				if k < stop:
					f._start_attack(Moves.id_of("ftilt"), 1)
					f.state_frame = k
				else:
					f.state = Fighter.State.IDLE
				fx.heard.clear()
				fx.step(none, sim.fighters, stop * 100 + k)
				for h: Array in fx.heard:
					if String(h[0]).begins_with("knight_tiger"):
						got[h[0]] = got.get(h[0], []) + [k]
			assert_eq(got, {"knight_tiger_come": [0], "knight_tiger_go": [mini(int(fx.moving.spirits.vg_tiger.go[0]), stop)]} if with else {})
