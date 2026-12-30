extends GutTest
## The match's rules (core/match_rules.gd, Sim.rules): handicap, the decider, teams, the Time and Stamina matches,
## the launch rate. Each is a setting the sim is built with; only a Time match's score is saved. With a new MatchRules
## the game is the one it was: the recorded matches keep their checksums.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const Golden := preload("res://tests/core/test_golden.gd")
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.NEUTRAL | InputFrame.ATTACK
const G := InputFrame.NEUTRAL | InputFrame.GRAB

var sim: Sim


func _rules(d := {}) -> MatchRules:
	return MatchRules.from_dict(d)


## A sim with these rules: player 0 at 220 px facing right, 1 at 240 facing left, 2 at 400, 3 at 120, all standing.
func _setup(players: int, d := {}, lives := 3) -> void:
	sim = Sim.new(players, 1, lives, Tuning.new(), Fixture.moves(), PackedStringArray(), "", 0, _rules(d))
	for i in players:
		var f: Fighter = sim.fighters[i]
		if f.state == S.OUT:
			continue
		f.x = [220, 240, 400, 120][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
		f.facing = -1 if i == 1 else 1


func _step(inputs: Array = [], times := 1) -> void:
	for k in times:
		var row := PackedInt32Array()
		for i in sim.fighters.size():
			row.append(inputs[i] if i < inputs.size() and k == 0 else N)
		sim.step(row)


## Fighter i is put past the bottom line, hit last by `by` (-1: nobody), and the sim steps once.
func _fall(i: int, by := -1) -> Array[Dictionary]:
	_drop(i)
	sim.fighters[i].hit_by = by + 1
	sim.fighters[i].hit_frame = sim.frame
	_step()
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == "ko":
			out.append(e)
	return out


## Fighter i is put in the air past the bottom line: the next step is his fall.
func _drop(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.y = sim.stage.blast_bottom + SUB
	f.ground = -1
	f.state = S.AIR


func test_with_new_rules_every_recorded_match_keeps_its_checksum() -> void:
	for m: Dictionary in Golden.MATCHES:
		var r: Dictionary = Golden.load_replay(m.name)
		assert_false(r.is_empty(), "%s is there" % m.name)
		var plain: Sim = Golden._sim(r)
		var ruled := Sim.new(r.fighters.size(), int(r.seed), int(r.lives), Tuning.from_file(), Moves.from_file(),
			PackedStringArray(r.fighters), String(r.stage), 0, MatchRules.new())
		assert_eq(ruled.save_state().size(), plain.save_state().size(), "nothing new is saved")
		var first := -1
		for k in r.inputs.size():
			var row: PackedInt32Array = Golden._inputs(r.inputs[k])
			plain.step(row)
			ruled.step(row)
			if first < 0 and (Golden._hash(ruled) != Golden._hash(plain) or Golden._hash(ruled) != int(r.hashes[k])):
				first = k
		assert_eq(first, -1, "%s: the rules changed play from frame %d" % [m.name, first])


func test_new_rules_are_the_game_as_it_was() -> void:
	var r := MatchRules.new()
	assert_eq([r.mode, r.lives, r.time, r.hp, r.launch, r.first_to, r.stage_pick], [MatchRules.Mode.STOCK, 0, 0, 150, 100, 1,
		MatchRules.StagePick.PLAYERS])
	assert_eq([r.team_attack, r.hazards, r.platforms, r.sudden_death, r.sudden, r.pause], [false, true, true, true, false, true])
	assert_eq([r.start.size(), r.teams.size(), r.seats.size(), r.alts.size()], [0, 0, 0, 0])
	assert_not_null(Sim.new(2).rules, "a sim always has rules")
	var tuning := Tuning.new()
	tuning.launch_rate = 90
	var plain := Sim.new(2, 1, 4, tuning)
	assert_eq([plain.start_lives, plain.time_frames], [4, 0], "the lives given, no clock")
	assert_same(plain.fighters[0]._t, tuning, "and the shared tuning")


func test_a_dictionary_from_elsewhere_is_clamped_and_a_wrong_type_is_the_default() -> void:
	var r := _rules({"mode": 9.0, "lives": 5000, "time": -7.0, "hp": 5, "start": [999.0, 55, "x", 20, 30, 40],
		"teams": [7, -3, 1.0], "team_attack": 1, "launch": 500.0, "hazards": "no", "sudden": true, "seats": [9, 0],
		"alts": [-5, 8], "first_to": 0, "stage_pick": 2.5, "pause": false, "unknown": 1})
	assert_eq([r.mode, r.lives, r.time, r.hp, r.launch, r.first_to], [MatchRules.Mode.STAMINA, 99, 0, 100, 200, 1])
	assert_eq(Array(r.start), [300, 50, 0, 20, 30, 40], "300 at most, in steps of 10")
	assert_eq(Array(r.teams), [1, 0, 1], "a team of 7 is team 1")
	assert_eq([r.team_attack, r.hazards, r.sudden, r.pause], [false, true, true, false], "not a bool: the default")
	assert_eq([Array(r.seats), Array(r.alts), r.stage_pick], [[7, 0], [-1, 7], MatchRules.StagePick.PLAYERS])
	assert_eq(_rules({"launch": 1e30, "lives": NAN, "time": 1e30}).launch, 200)
	assert_eq(_rules({"launch": 20, "time": 1e30}).time, 216000)
	assert_eq(_rules({"launch": 20}).launch, 50)
	assert_eq(_rules({"launch": 127}).launch, 120, "in steps of 10")
	assert_eq(_rules().to_dict(), MatchRules.new().to_dict(), "nothing given: the defaults")


func test_the_rules_go_through_json_whole() -> void:
	var r := _rules({"mode": 1, "lives": 7, "time": 7200, "hp": 200, "start": [0, 150], "teams": [0, 1, 1, 0], "team_attack": true,
		"launch": 150, "hazards": false, "platforms": false, "sudden_death": false, "sudden": true, "seats": [1, 3], "alts": [2, -1],
		"first_to": 3, "stage_pick": 3, "pause": false})
	var back: Variant = JSON.parse_string(JSON.stringify(r.to_dict()))
	assert_eq(MatchRules.from_dict(back).to_dict(), r.to_dict(), "JSON's floats read as the whole numbers they are")
	assert_eq(r.to_dict().size(), 17, "every value is in it")


func test_the_sim_keeps_its_own_copy_of_the_rules() -> void:
	var r := _rules({"lives": 5, "start": [20]})
	var s := Sim.new(2, 1, 3, null, null, PackedStringArray(), "", 0, r)
	r.lives = 9
	r.start[0] = 300
	assert_eq([s.rules.lives, s.start_lives, Array(s.rules.start)], [5, 5, [20, 0]], "the menus' rules may change: his do not")


func test_the_launch_rate_is_each_fighters_own_and_the_shared_tuning_stays() -> void:
	var tuning := Tuning.new()
	var s := Sim.new(2, 1, 3, tuning, Fixture.moves(), PackedStringArray(), "", 0, _rules({"launch": 150}))
	assert_eq([s.fighters[0]._t.launch_rate, s.fighters[1]._t.launch_rate, tuning.launch_rate], [150, 150, 100])
	tuning.launch_rate = 80
	s.apply_tuning()
	assert_eq(s.fighters[0]._t.launch_rate, 120, "on top of the tuning's own")
	var by_name := Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["gladiator", "ronin"]), "", 0,
		_rules({"launch": 50}))
	assert_eq(by_name.fighters[1]._t.launch_rate, 50, "and on a fighter with tuning of his own")
	_setup(2, {"launch": 200})
	var far := _launch()
	_setup(2)
	assert_gt(far, _launch(), "the same blow launches further")


## Player 0's forward tilt on player 1 at 100 %: the knockback speed he flies with.
func _launch() -> int:
	sim.fighters[1].percent = 100000
	_step([InputFrame.pack(InputFrame.ATTACK, 60, 0)])
	var top := 0
	for k in 20:
		_step()
		top = maxi(top, sim.fighters[1].kb_speed)
	return top


func test_hazards_are_handed_to_a_stage_that_has_them() -> void:
	assert_false(Sim.new(2, 1, 3, null, null, PackedStringArray(), "", 0, _rules({"hazards": false})).rules.hazards)
	if "hazards" in Stage.new():
		assert_false(Sim.new(2, 1, 3, null, null, PackedStringArray(), "", 0, _rules({"hazards": false})).stage.hazards)


# ---- the decider (2.3)

func test_a_decider_is_one_life_at_300_percent_for_its_seats_and_no_clock() -> void:
	_setup(4, {"sudden": true, "seats": [1, 3], "lives": 5, "time": 3600, "mode": 2, "start": [50, 50, 50, 50]})
	assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.lives), [0, 1, 0, 1])
	assert_eq(sim.fighters.map(func(f: Fighter) -> int: return int(f.state == S.OUT)), [1, 0, 1, 0], "the others are not on the stage")
	assert_eq([sim.fighters[1].percent, sim.fighters[3].percent], [300000, 300000])
	assert_eq([sim.time_frames, sim.start_lives, sim.winner()], [0, 1, -1])
	_step([], 30)
	assert_eq(sim.fighters[1].percent, 300000, "no stamina fall: a decider is a stock match")
	assert_eq(_fall(1).size(), 1)
	assert_eq(sim.winner(), 3)
	_setup(2, {"sudden": true})
	assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.lives), [1, 1], "no seats named: everybody")


func test_a_deciders_blast_lines_close_in_from_frame_1200() -> void:
	_setup(2, {"sudden": true})
	var st: Stage = sim.stage
	var wide := [st.blast_left, st.blast_right, st.blast_top, st.blast_bottom]
	_step([], Sim.SUDDEN_SHRINK_FROM + 2)
	assert_eq(sim.frame, 1202)
	assert_eq([st.blast_left, st.blast_right, st.blast_top, st.blast_bottom], wide, "not before 3 frames past 1200")
	sim.frame = 1203
	_step()
	assert_eq([st.blast_left, st.blast_right, st.blast_top, st.blast_bottom],
		[wide[0] + SUB, wide[1] - SUB, wide[2] + SUB, wide[3] - SUB], "1 px each")
	sim.frame = 1200 + 3 * 37
	_step()
	assert_eq(st.blast_left, wide[0] + 37 * SUB)
	var kept: PackedInt64Array = sim.save_state()
	sim.frame = 1200 + 3 * 1000
	_step()
	assert_eq([st.blast_left, st.blast_right, st.blast_top, st.blast_bottom],
		[st.floor_left - 20 * SUB, st.floor_right + 20 * SUB, 40 * SUB, st.floor_bottom + 30 * SUB], "and no further")
	assert_true(st.blast_top < st.floor_y - Fighter.HEIGHT, "a standing fighter is inside")
	sim.load_state(kept)
	assert_eq(st.blast_left, wide[0] + 37 * SUB, "a rollback puts the lines back: they follow the frame")
	sim._memo[PackedInt64Array([1])] = true
	kept[0] = 1100  # the frame
	sim.load_state(kept)
	assert_eq([sim.frame, st.blast_left, sim._memo.size()], [1100, wide[0], 0], "all the way out: no verdict for closer lines is kept")
	_setup(2)
	sim.frame = 9000
	_step()
	assert_eq(sim.stage.blast_left, wide[0], "no decider: the lines stay")


func test_a_closed_in_line_knocks_out_a_fighter_off_the_stage() -> void:
	_setup(2, {"sudden": true})
	sim.frame = 1200 + 3 * 1000
	var f: Fighter = sim.fighters[1]
	f.x = sim.stage.floor_right + 30 * SUB
	f.ground = -1
	f.state = S.AIR
	_step()
	assert_eq(sim.winner(), 0, "30 px off the ledge is out")


func test_tied_names_who_shares_a_time_out() -> void:
	_setup(3, {"time": 60})
	assert_eq(sim.tied().size(), 0, "the fight goes on")
	sim.frame = sim.time_frames
	sim.fighters[0].percent = 20000
	sim.fighters[1].percent = 20000
	sim.fighters[2].percent = 50000
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 1]], "level on lives and damage")
	sim.fighters[1].percent = 30000
	assert_eq([sim.winner(), Array(sim.tied())], [0, []], "a winner: nobody is tied")


func test_tied_names_those_who_fell_on_the_last_frame() -> void:
	_setup(3, {}, 1)
	_fall(2)
	_step([], 5)
	_drop(0)
	_fall(1)
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 1]], "not the one who fell earlier")
	_setup(4, {"sudden": true, "seats": [0, 2]})
	_step([], 5)
	_drop(0)
	_fall(2)
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 2]], "a decider that ties again: the same two")


# ---- teams (2.4)

func test_two_against_two_ends_when_one_team_is_out() -> void:
	_setup(4, {"teams": [0, 1, 1, 0]}, 1)
	_fall(1)
	assert_eq(sim.winner(), -1, "two teams still have lives")
	_fall(0)
	assert_eq(sim.winner(), -1)
	_fall(2)
	assert_eq(sim.winner(), 3, "the lowest fighter with lives of the team left")
	_setup(4, {"teams": [0, 1, 1, 0]}, 1)
	_fall(0)
	_fall(1)
	_drop(2)
	_fall(3)
	assert_eq(sim.winner(), -2, "both teams gone on one frame")


func test_everybody_on_one_team_is_a_free_for_all() -> void:
	for c: Array in [[2, [1, 1]], [2, [0, 0, 1, 1]], [2, [0]], [4, [1, 1, 1, 1]]]:
		_setup(c[0], {"teams": c[1]}, 1)
		assert_eq([sim.winner(), sim.rules.teams.size()], [-1, 0], "%s for %d players: the fight starts" % [c[1], c[0]])
		assert_true(_jab_hits(), "and they can hit each other")
	_setup(2, {"teams": [0, 1, 1, 1]})
	assert_eq(Array(sim.rules.teams), [0, 1], "two teams stay")


func test_three_against_one() -> void:
	_setup(4, {"teams": [0, 0, 1, 0]}, 1)
	_fall(0)
	_fall(1)
	assert_eq(sim.winner(), -1)
	_fall(2)
	assert_eq(sim.winner(), 3)
	_setup(4, {"teams": [0, 0, 1, 0]}, 1)
	_fall(3)
	_fall(0)
	_fall(1)
	assert_eq(sim.winner(), 2, "the one beat the three")


func test_a_teams_time_out_goes_by_the_teams_sums() -> void:
	_setup(4, {"teams": [0, 0, 1, 1], "time": 60})
	sim.fighters[0].lives = 1
	sim.fighters[1].lives = 0
	sim.fighters[2].lives = 1
	sim.fighters[3].lives = 1
	sim.frame = sim.time_frames
	assert_eq(sim.winner(), 2, "two lives against one")
	sim.fighters[1].lives = 1
	sim.fighters[0].percent = 10000
	assert_eq(sim.winner(), 2, "level lives: the less hurt team")
	sim.fighters[2].percent = 10000
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 1, 2, 3]])


## Player 0 jabs at player 1 beside him; true if it hit.
func _jab_hits() -> bool:
	var before: int = sim.fighters[1].percent
	_step([A], 10)
	return sim.fighters[1].percent > before


## Player 0 grabs at player 1 beside him; true if he holds him.
func _grab_holds() -> bool:
	_step([G], 12)
	return sim.fighters[0].partner == 2


## Player 0 in the air over player 1's head: whom he would footstool.
func _stool() -> int:
	var g: Fighter = sim.fighters[1]
	var top: int = g.y
	for hurt in g.column():
		top = mini(top, mini(hurt[1], hurt[3]) - hurt[4])
	var f: Fighter = sim.fighters[0]
	f.x = g.x
	f.y = top - SUB
	f.ground = -1
	f.state = S.AIR
	return sim._stool_target(0)


func test_mates_do_not_hit_grab_or_footstool_each_other() -> void:
	_setup(3, {"teams": [0, 0, 1]})
	assert_false(_jab_hits(), "no hit on a mate")
	_setup(3, {"teams": [0, 0, 1]})
	assert_false(_grab_holds(), "no grab on a mate")
	_setup(3, {"teams": [0, 0, 1]})
	assert_eq(_stool(), -1, "no footstool on a mate")
	_setup(3, {"teams": [0, 1, 1]})
	assert_true(_jab_hits(), "a foe is hit")
	_setup(3, {"teams": [0, 1, 1]})
	assert_true(_grab_holds(), "and grabbed")
	_setup(3, {"teams": [0, 1, 1]})
	assert_eq(_stool(), 1, "and trodden on")
	_setup(3)
	assert_true(_jab_hits(), "no teams: everybody is a foe")


## The Warchief's thrown axe and a jab that meets it, at every timing: [hits, axes stopped].
func _axe(d: Dictionary) -> Array[int]:
	var out: Array[int] = [0, 0]
	for at in range(14, 34):
		sim = Sim.new(3, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["chief", "gladiator", "gladiator"]), "", 0, _rules(d))
		for i in 3:
			var f: Fighter = sim.fighters[i]
			f.x = [110, 200, 420][i] * SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
			f.facing = 1 if i == 0 else -1
		for k in 60:
			_step([N | InputFrame.SPECIAL if k == 0 else N, InputFrame.pack(InputFrame.ATTACK, -60, 0) if k == at else N])
			for e in sim.events:
				out[0] += int(e.type == "hit" and e.target == 1)
				out[1] += int(e.type == "shot_clank")
	return out


func test_a_thrown_weapon_passes_a_mate_and_his_blow() -> void:
	var foes := _axe({})
	assert_true(foes[0] > 0 and foes[1] > 0, "a foe is hit by it, or stops it")
	assert_eq(_axe({"teams": [0, 0, 1]}), [0, 0] as Array[int])


func test_with_team_attack_on_mates_hit_and_grab_each_other() -> void:
	_setup(3, {"teams": [0, 0, 1], "team_attack": true})
	assert_true(_jab_hits())
	_setup(3, {"teams": [0, 0, 1], "team_attack": true})
	assert_true(_grab_holds())
	_setup(3, {"teams": [0, 0, 1], "team_attack": true})
	assert_eq(_stool(), 1)


func test_a_mate_is_never_credited() -> void:
	_setup(3, {"teams": [0, 0, 1]})
	sim._credit(1, 2)
	sim._credit(1, 0)
	assert_eq(sim.fighters[1].hit_by, 3, "the foe who hit him last keeps the KO")


func test_a_mate_who_hits_with_team_attack_on_has_no_credit() -> void:
	_setup(3, {"mode": 1, "teams": [0, 0, 1], "team_attack": true})
	assert_true(_jab_hits())
	assert_eq(sim.fighters[1].hit_by, 0, "nobody else hit him")
	_drop(1)
	_step()
	assert_eq(Array(sim.score), [0, -1, 0], "only the fall: the team gets nothing back")
	_setup(3, {"mode": 1, "teams": [0, 0, 1], "team_attack": true})
	sim._credit(1, 2)
	var at: int = sim.fighters[1].hit_frame
	_step([], 3)
	assert_true(_jab_hits())
	assert_eq([sim.fighters[1].hit_by, sim.fighters[1].hit_frame], [3, at], "the foe who launched him keeps it")
	_drop(1)
	_step()
	assert_eq(Array(sim.score), [0, -1, 1])
	assert_eq(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko").map(func(e: Dictionary) -> int: return e.attacker), [2])


func test_mates_still_push_each_other() -> void:
	_setup(3, {"teams": [0, 0, 1]})
	sim.fighters[1].x = sim.fighters[0].x + 2 * SUB
	_step([], 20)
	assert_gt(sim.fighters[1].x - sim.fighters[0].x, 2 * SUB, "two bodies in one place are pushed apart")


# ---- the Time match (2.5)

func test_a_time_match_counts_falls_and_kos_and_nobody_loses_a_life() -> void:
	_setup(3, {"mode": 1})
	assert_eq(sim.time_frames, 10800 + Sim.START_COUNT - Sim.GO_FRAMES, "no time picked: three minutes from GO")
	var ko: Array[Dictionary] = _fall(1, 0)
	assert_eq(Array(sim.score), [1, -1, 0], "the fallen -1, his attacker +1")
	assert_eq([sim.fighters[1].lives, sim.fighters[1].state, ko[0].lives, ko[0].attacker], [3, S.RESPAWN, 3, 0])
	_fall(2)
	assert_eq(Array(sim.score), [1, -1, -1], "nobody credited: only the fall")
	assert_eq(sim.winner(), -1, "until the clock")
	sim.frame = sim.time_frames
	assert_eq(sim.winner(), 0, "the highest score")
	sim.score[1] = 1
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 1]], "level at the top: a decider for those two")


func test_a_time_match_with_teams_goes_to_the_higher_sum() -> void:
	_setup(4, {"mode": 1, "teams": [0, 1, 0, 1], "time": 600})
	sim.score = PackedInt32Array([3, 2, -2, 0])
	sim.frame = sim.time_frames
	assert_eq(sim.winner(), 1, "2 + 0 beats 3 - 2")


func test_the_score_is_saved_and_hashed_in_a_time_match_only() -> void:
	_setup(2, {"mode": 1})
	var size: int = Sim.HEADER + 2 * Fighter.FIELDS.size()
	assert_eq(sim.save_state().size(), size + 2)
	var before: int = sim.checksum()
	var kept: PackedInt64Array = sim.save_state()
	_fall(1, 0)
	assert_eq(Array(sim.score), [1, -1])
	sim.load_state(kept)
	assert_eq([Array(sim.score), sim.checksum()], [[0, 0], before], "a rollback takes the score back")
	sim.score[0] = 4
	assert_ne(sim.checksum(), before, "a peer with another score is out of step")
	_setup(2)
	assert_eq(sim.save_state().size(), size, "a stock match saves what it always did")


func test_no_finishing_blow_in_a_time_match() -> void:
	_setup(2, {"mode": 1}, 1)
	var t: Fighter = sim.fighters[1]
	t.percent = 300000
	_step([InputFrame.pack(InputFrame.ATTACK, 60, 0)])
	_step([], 20)
	assert_gt(t.percent, 300000, "the tilt hit")
	assert_eq(sim.finish_frame, -1, "with one life each every KO would be one")


# ---- the Stamina match (2.6)

func test_a_stamina_fighter_falls_where_he_stands_when_his_hp_is_gone() -> void:
	_setup(2, {"mode": 2, "hp": 100, "start": [0, 50]})
	var t: Fighter = sim.fighters[1]
	assert_eq(t.percent, 0, "no handicap in a stamina match")
	t.percent = 99000
	_step([], 3)
	assert_eq(t.lives, 3, "1 HP left")
	var x: int = t.x
	var kos: Array[Dictionary] = []
	for k in 10:
		_step([A if k == 0 else N])
		kos.append_array(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko"))
	assert_eq([t.lives, t.state, t.percent], [2, S.RESPAWN, 0], "a life gone, back at 0")
	assert_eq(kos.size(), 1, "on the step of the hit")
	if kos.size() == 1:
		assert_eq([kos[0].line, kos[0].attacker, kos[0].player, kos[0].lives], ["hp", 0, 1, 2])
		assert_almost_eq(int(kos[0].x), x, 8 * SUB, "where he stood")


func test_a_stamina_match_still_has_blast_lines_and_ends_on_the_last_life() -> void:
	_setup(2, {"mode": 2, "hp": 300}, 1)
	var ko: Array[Dictionary] = _fall(1)
	assert_eq([ko[0].line, sim.winner()], [Sim.Line.BOTTOM, 0])
	_setup(2, {"mode": 2, "hp": 150}, 1)
	sim.fighters[0].percent = 150000
	_step()
	assert_eq([sim.winner(), sim.fighters[0].state], [1, S.OUT])


func test_a_held_fighter_whose_hp_a_pummel_ends_is_let_go() -> void:
	_setup(2, {"mode": 2, "hp": 100})
	var t: Fighter = sim.fighters[1]
	assert_true(_grab_holds())
	t.percent = 99500
	for k in 40:
		_step([A if k % 2 == 0 else N])
		if t.state == S.RESPAWN:
			break
	assert_eq([t.state, t.lives, t.partner], [S.RESPAWN, 2, 0])
	_step([], 60)
	assert_eq(sim.fighters[0].partner, 0, "the grabber holds nobody")
	assert_ne(sim.fighters[0].state, S.GRAB_HOLD)


# ---- every rule, a rollback and a CPU

func test_a_fight_under_every_rule_re_steps_to_the_same_checksum() -> void:
	for d: Dictionary in [{"mode": 1, "time": 600, "teams": [0, 1, 0, 1]}, {"mode": 2, "hp": 100, "launch": 200, "start": [0, 100]},
			{"sudden": true, "seats": [0, 3]}, {"teams": [0, 0, 1, 1], "team_attack": true, "start": [100, 0, 300, 20], "launch": 50}]:
		var a := Sim.new(4, 7, 2, Tuning.from_file(), Moves.from_file(), PackedStringArray(["gladiator", "ronin", "chief", "gladiator"]),
			"colosseum", 0, _rules(d))
		var b := Sim.new(4, 7, 2, Tuning.from_file(), Moves.from_file(), PackedStringArray(["gladiator", "ronin", "chief", "gladiator"]),
			"colosseum", 0, _rules(d))
		var kept: PackedInt64Array = b.save_state()
		var rows: Array[PackedInt32Array] = []
		for k in 1500:
			var row := PackedInt32Array()
			for i in 4:
				row.append(Bot.think(a, i, Bot.Mode.FIGHT))  # the computer player meets every rule and does not stall the sim
			rows.append(row)
			a.step(row)
			b.step(row)
			if k % 50 == 49:  # a rollback of 8 frames
				b.load_state(kept)
				for j in range(k - 7, k + 1):
					b.step(rows[j])
			if k % 50 == 41:
				kept = b.save_state()
		assert_eq(b.checksum(), a.checksum(), "%s" % [d])
		assert_eq(Array(b.score), Array(a.score))


func test_a_fight_of_eight_re_steps_to_the_same_checksum() -> void:
	var who := PackedStringArray(["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"])
	var a := Sim.new(8, 7, 2, Tuning.from_file(), Moves.from_file(), who, "citadel", 0, _rules({"teams": [0, 1, 0, 1, 0, 1, 0, 1]}))
	var b := Sim.new(8, 7, 2, Tuning.from_file(), Moves.from_file(), who, "citadel", 0, _rules({"teams": [0, 1, 0, 1, 0, 1, 0, 1]}))
	var kept: PackedInt64Array = b.save_state()
	var rows: Array[PackedInt32Array] = []
	for k in 900:
		var row := PackedInt32Array()
		for i in 8:
			row.append(Bot.think(a, i, Bot.Mode.FIGHT))
		rows.append(row)
		a.step(row)
		b.step(row)
		if k % 50 == 49:
			b.load_state(kept)
			for j in range(k - 7, k + 1):
				b.step(rows[j])
		if k % 50 == 41:
			kept = b.save_state()
	assert_eq(b.checksum(), a.checksum())
	assert_true(a.fighters.any(func(f: Fighter) -> bool: return f.percent > 0 or f.lives < 2), "they fought")
