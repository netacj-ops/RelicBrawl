extends GutTest
## The big moments' own sounds (view/moments.gd). Their files are never in git, so silent takes stand in for them here.

const NAMES := ["mood_crowd", "mood_storm", "first", "danger", "heart", "last_stock", "comeback", "double", "lead", "shield_break", "counter", "aura", "game", "count_go", "record"]

const UNLOCKS := ["line_next", "title_unlock", "card_unlock", "legendary_unlock"]


func before_each() -> void:
	for name: String in NAMES:
		var w := AudioStreamWAV.new()
		w.data.resize(200)
		Moments._takes[name] = [w]
	Moments.last = ""


func after_each() -> void:
	Moments._takes.clear()


func _sim(n := 2, lives := 3) -> Sim:
	var s := Sim.new(n, 1, lives)
	s.frame = 1000
	return s


## What this step's events sound: the last moment started, "" for none.
func _step(m: Moments, sim: Sim, events: Array, stage := "swamp", confirmed := FightCamera.OFFLINE) -> String:
	Moments.last = ""
	var typed: Array[Dictionary] = []
	typed.assign(events)
	m.heard(typed, sim, stage, confirmed)
	sim.frame += 1
	return Moments.last


func _ko(sim: Sim, who: int, by: int) -> Dictionary:
	sim.fighters[who].lives -= 1
	return {"type": "ko", "player": who, "attacker": by, "lives": sim.fighters[who].lives}


func test_without_files_todays_sound_plays() -> void:
	Moments._takes.clear()
	assert_false(Moments.play("game"))
	Sfx.ui("count_go")
	assert_eq(Sfx.last_ui, "count_go")
	for who in Sfx.FIGHTERS:
		assert_false(Moments.play("win_" + who), "none is in the repository")


func test_the_map_opens_with_its_own_air_once() -> void:
	var m := Moments.new()
	var sim := _sim()
	sim.start_left = 100
	assert_eq(_step(m, sim, [], "colosseum"), "mood_crowd")
	assert_eq(_step(m, sim, [], "colosseum"), "")
	m.clear()
	m.quiet = true
	assert_eq(_step(m, sim, []), "", "not behind the versus screen")
	m.quiet = false
	assert_eq(_step(m, sim, []), "mood_storm")


func test_the_first_hit_and_one_that_may_kill() -> void:
	var m := Moments.new()
	var sim := _sim()
	var hit := {"type": "hit", "attacker": 0, "target": 1, "damage": 30, "kb": 40}
	assert_eq(_step(m, sim, [hit]), "first")
	assert_eq(_step(m, sim, [hit]), "", "once a match")
	hit.kb = 150
	assert_eq(_step(m, sim, [hit]), "", "he is fresh: it will not kill")
	sim.fighters[1].percent = 120000
	assert_eq(_step(m, sim, [hit]), "danger")
	assert_eq(_step(m, sim, [hit]), "", "not twice in 1.5 s")


func test_stocks_the_last_one_a_double_and_a_comeback() -> void:
	var m := Moments.new()
	var sim := _sim()
	assert_eq(_step(m, sim, [_ko(sim, 0, 1)]), "", "two left: the knockout's own sounds are enough")
	sim.frame += 200
	assert_eq(_step(m, sim, [_ko(sim, 0, 1)]), "last_stock")
	sim.frame += 200
	assert_eq(_step(m, sim, [_ko(sim, 1, 0)]), "", "still one behind")
	sim.frame += 200
	assert_eq(_step(m, sim, [_ko(sim, 1, 0)]), "comeback", "from two behind to level")
	sim = _sim(4)
	m.clear()
	_step(m, sim, [_ko(sim, 0, 1)])
	assert_eq(_step(m, sim, [_ko(sim, 2, 1)]), "double")


func test_a_hurt_last_stock_beats_in_a_duel_and_the_end_is_silent() -> void:
	var m := Moments.new()
	var sim := _sim()
	sim.fighters[0].lives = 1
	assert_eq(_step(m, sim, []), "")
	sim.fighters[0].percent = 110000
	assert_eq(_step(m, sim, []), "heart")
	assert_eq(_step(m, sim, []), "", "with a pause between two beats")
	sim.frame += Moments.HEART_EVERY
	sim.fighters[1].lives = 0
	assert_eq(_step(m, sim, []), "", "one left")


func test_a_new_leader_on_the_clock() -> void:
	var m := Moments.new()
	var sim := _sim()
	sim.rules.mode = MatchRules.Mode.TIME
	var ko := {"type": "ko", "player": 1, "attacker": 0, "lives": 3}
	sim.score = PackedInt32Array([1, -1])
	assert_eq(_step(m, sim, [ko]), "", "the first lead is no change")
	sim.frame += 200
	sim.score = PackedInt32Array([1, 1])
	assert_eq(_step(m, sim, [ko]), "", "level")
	sim.frame += 200
	sim.score = PackedInt32Array([1, 2])
	assert_eq(_step(m, sim, [ko]), "lead")


func test_online_a_hit_waits_until_it_is_sure() -> void:
	var m := Moments.new()
	var sim := _sim()
	var hit := {"type": "hit", "attacker": 0, "target": 1, "damage": 30, "kb": 40, "key": "a", "f": 1000}
	assert_eq(_step(m, sim, [hit], "swamp", 999), "")
	assert_eq(_step(m, sim, [], "swamp", 1000), "")
	assert_eq(_step(m, sim, [], "swamp", 1001), "first")
	m.clear()
	assert_eq(_step(m, sim, [hit], "swamp", 999), "")
	m.withdraw(["a"])
	_step(m, sim, [], "swamp", 1001)
	assert_eq(_step(m, sim, [], "swamp", 1002), "", "the guess was wrong")


## Online a wrongly guessed hit gives nobody his aura, and does not use up the sound of the real one.
func test_an_aura_sounds_once_it_is_confirmed() -> void:
	var m := Moments.new()
	var sim := _sim()
	_step(m, sim, [])  # the map's own air is over
	var f: Fighter = sim.fighters[0]
	f._t.aura_from = 170
	f.percent = 171000
	assert_eq(_step(m, sim, [], "swamp", 995), "", "a guess")
	f.percent = 160000
	_step(m, sim, [], "swamp", 1010)
	f.percent = 171000
	assert_eq(_step(m, sim, [], "swamp", 1000), "")
	assert_eq(_step(m, sim, [], "swamp", 1003), "aura", "the real one")
	assert_eq(_step(m, sim, [], "swamp", 1010), "", "once a life")


func test_every_moment_has_its_level_and_its_place() -> void:
	for name in Moments.ORDER + Moments.DIPS:
		assert_true(Moments.DB.has(name), name)
	for stage in StageView.IDS:
		assert_true(Moments.DB.has(Moments.mood(stage)), stage)
	for db: float in Moments.DB.values():
		assert_between(db, -14.0, 14.0)


func test_the_next_of_a_line_sounds_once_it_is_sure() -> void:
	_give(["line_next"])
	var m := Moments.new()
	var sim := _sim()
	_step(m, sim, [])  # the map's air
	var e := {"type": "next", "player": 1, "at": 1, "x": 0, "y": 0, "f": 1001, "key": "a"}
	_step(m, sim, [e], "swamp", 999)
	m.withdraw(["a"])
	_step(m, sim, [e.merged({"key": "b"}, true)], "swamp", 1000)
	_step(m, sim, [], "swamp", 1002)
	assert_eq(Sfx.last_ui, "", "a guess, then made again")
	_step(m, sim, [], "swamp", 1003)
	assert_eq(Sfx.last_ui, "line_next")
	Sfx.last_ui = ""
	_step(m, sim, [], "swamp", 1004)
	assert_eq(Sfx.last_ui, "", "once")
	_give([])


func test_what_was_won_has_one_sound() -> void:
	var card: String = Records.feats().filter(func(f: Dictionary) -> bool: return f.has("card") and f["rarity"] < 3)[0]["id"]
	_give(["legendary_unlock", "card_unlock", "title_unlock"])
	for one: Array in [[["play_1", card, "wins_1000"], "legendary_unlock"], [["play_1", card], "card_unlock"], [["play_1"], "title_unlock"]]:
		Rarity.Won.sound(PackedStringArray(one[0]))
		assert_eq(Sfx.last_ui, one[1])
	_give([])
	Rarity.Won.sound(PackedStringArray(["play_1"]))
	assert_eq(Moments.last, "record", "without its file the one of before")
	for name: String in UNLOCKS:
		Sfx._ui_streams.erase(name)


## Silent files for these of UNLOCKS, none for the rest.
func _give(names: Array) -> void:
	Sfx.last_ui = ""
	for name: String in UNLOCKS:
		Sfx._ui_streams[name] = Moments._takes["game"][0] if name in names else null
