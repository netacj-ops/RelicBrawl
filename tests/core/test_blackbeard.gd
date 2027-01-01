extends GutTest
## Blackbeard (content/moves/cutlass.json), off the roster until he is drawn: the jab chain, the monkey thrown, bounced
## and away, the rum and the pistol that lights it, the plank and the monkey's reach for the ledge, the ghost ship.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "pirate"
const FOE := "knight"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at `at` px, the foe `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, at := 150, stage := "") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, FOE]), stage)
	sim.start_left = 0
	for i in 2:
		_put(sim, i, at + i * gap, 0)
		sim.fighters[i].facing = 1 if (i == 0) == (gap > 0) else -1
	return sim


func _put(sim: Sim, i: int, x: int, up: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.spawn(0, 0)
	f.x = x * SUB
	f.y = sim.stage.floor_y - up * SUB
	f.ground = 0 if up == 0 else -1
	f.state = S.IDLE if up == 0 else S.AIR


func _step(sim: Sim, mine: int, frames: int, his := N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, his]))
		out.append_array(sim.events)
	return out


## On without a press until `what` happens, `most` frames at the most.
func _until(sim: Sim, what: String, most: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in most:
		out.append_array(_step(sim, N, 1))
		if not _of(out, what).is_empty():
			break
	return out


func _of(seen: Array[Dictionary], what: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == what)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func _id(f: Fighter, move: String) -> int:
	return f._moves.names.find(move)


func _shot(f: Fighter) -> String:
	return f._moves.names[f.shot] if f.shot != 0 else ""


func test_his_file_is_good_and_he_is_not_on_the_roster() -> void:
	assert_eq(Moves.from_file("res://content/moves/cutlass.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 98)
	assert_true(WHO in Sim.fighter_list())


func test_every_move_ends_by_itself() -> void:
	for id in _sim().fighters[0]._moves.list.size():
		for up: int in [0, 120]:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			var mv: Moves.Move = f._moves.get_move(id)
			if (mv.kind == Moves.Kind.AERIAL) != (up > 0) and mv.kind != Moves.Kind.SPECIAL or mv.name == "ledge_attack" or mv.pet or mv.name == "bottle":
				continue
			_put(sim, 0, 200, up)
			if mv.kind == Moves.Kind.SPECIAL:
				f._start_special(id)
			elif mv.kind == Moves.Kind.AERIAL:
				f._start_aerial(id)
			else:
				f._start_attack(id, 1)
			_step(sim, N, 200)
			assert_eq(f.state, S.IDLE, "%s, %d px up" % [mv.name, up])


# --- the jab ---

func test_held_attack_is_three_cuts_and_the_hard_one() -> void:
	assert_eq(_cuts(90).slice(0, 4), PackedStringArray(["jab1", "jab2", "jab3", "jab_end"]))


func test_letting_go_after_two_cuts_ends_in_the_hard_one() -> void:
	assert_eq(_cuts(16).slice(0, 3), PackedStringArray(["jab1", "jab2", "jab_end"]))


## The jabs in turn, Attack held for so many ticks.
func _cuts(held: int) -> PackedStringArray:
	var sim := _sim()
	var seen := PackedStringArray()
	for k in 90:
		_step(sim, _in(AT) if k < held else N, 1)
		if seen.is_empty() or seen[-1] != _doing(sim.fighters[0]):
			seen.append(_doing(sim.fighters[0]))
	return seen


func test_one_tap_is_one_cut() -> void:
	var sim := _sim()
	_step(sim, _in(AT), 1)
	var was := {}
	for k in 40:
		_step(sim, N, 1)
		was[_doing(sim.fighters[0])] = true
	assert_false(was.has("jab2") or was.has("jab_end"))


func test_the_held_jab_lets_a_foe_go_in_the_end() -> void:
	var sim := _sim(26)
	_step(sim, _in(AT), 600)
	assert_lt(sim.fighters[1].percent, 60000)


# --- the monkey thrown ---

func test_the_monkey_scratches_pushes_off_and_comes_home() -> void:
	var sim := _sim(90)
	var me: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP), 2)
	seen.append_array(_until(sim, "hit", 60))
	assert_eq(_shot(me), "monkey_on")
	assert_false(me.pet_home())
	seen = _step(sim, N, 38)
	assert_eq(_of(seen, "damage").size(), 4, "scratch after scratch")
	assert_true(seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 0), "his monkey")
	seen = _until(sim, "hit", 20)
	assert_eq(_of(seen, "hit").size(), 1, "the push")
	assert_eq(_shot(me), "monkey_off")
	for t in 45:
		_step(sim, N, 1)
		assert_lte(me.shot_y, sim.stage.floor_y, "not through the floor")
	assert_eq(_shot(me), "monkey_home")
	seen = _step(sim, N, 200)
	assert_eq(_of(seen, "shot_back").size(), 1)
	assert_eq(me.shot, 0)


## Thrown out of a full hop: the push pops everybody up a little and away from him, alike at every percent; he can strike
## again before that one may act, and the monkey is not back by then: no loop.
func test_the_air_throw_pops_a_foe_up_for_his_next_blow() -> void:
	var follows := 0
	for foe: String in ["gladiator", "ronin", "knight", "huscarl", "shinobi", "medjay", "chief", "celtic_champion", "monk", "jaguar"]:
		var pushes := []
		for percent: int in [0, 60, 120]:
			var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]), "")
			sim.start_left = 0
			for i in 2:
				_put(sim, i, 150 + i * 110, 0)
				sim.fighters[i].facing = 1 - 2 * i
			var me: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			_step(sim, _in(InputFrame.JUMP), 14)
			_step(sim, _in(SP), 2)
			_until(sim, "hit", 60)
			assert_eq(_shot(me), "monkey_on", "%s %d: it lands on him" % [foe, percent])
			var pushed := 0  # ticks since the push, 0: not yet
			var free := -1
			var back := 999  # not within the test
			var struck := -1
			var from := Vector2i.ZERO
			var top := 0
			for t in 260:
				var gap: int = (g.x - me.x) / SUB
				var press := N  # a plain pursuit: he dashes to him, waits for the push, a short hop and a cut upward
				if me.ground < 0 and pushed > 0:
					press = _in(AT, 0, -100) if t % 2 == 0 else N
				elif absi(gap) > 30 and me.state != S.WALK:
					press = _in(0, 127 * signi(gap))
				elif absi(gap) <= 45 and pushed >= 6 and struck < 0 and me.state != S.JUMPSQUAT:
					press = _in(InputFrame.JUMP)
				var seen := _step(sim, press, 1)
				for e in _of(seen, "hit"):
					if pushed == 0:
						pushed = 1
						from = Vector2i(g.x, g.y)
						pushes.append([e.kb, signi(g.x - me.x)])
					elif struck < 0:
						struck = pushed
				if not _of(seen, "shot_back").is_empty() and back == 999:
					back = pushed
				if pushed > 0:
					if pushed == 16:
						assert_gt(from.y - g.y, 15 * SUB, "%s %d: up" % [foe, percent])
						assert_gt(g.x, from.x, "%s %d: away from him" % [foe, percent])
					top = maxi(top, from.y - g.y) if struck < 0 else top
					if free < 0 and pushed > 8 and g.stun == 0:
						free = pushed
					pushed += 1
			assert_gt(back, free, "%s %d: he may act before the monkey is back" % [foe, percent])
			follows += int(struck > 0 and (free < 0 or struck <= free))
			gut.p("PUSH %s %d: free after %d, %d px up, struck after %d, monkey back after %d" % [foe, percent, free, top / SUB, struck, back])
		assert_eq(pushes.size(), 3, "%s: the push" % foe)
		assert_eq(pushes.count(pushes[0]), 3, "%s: the same at every percent" % foe)
	assert_gte(follows, 24, "of 30 he strikes again in time")


## Holds it for `charge` frames more than a tap, then lets go: his move's drawing waits, nothing is thrown yet.
func _charged(sim: Sim, charge: int, his := N) -> Array[Dictionary]:
	return _step(sim, _in(SP), 13 + charge, his) if charge > 0 else _step(sim, _in(SP), 2, his)


func test_the_longer_he_holds_the_farther_it_flies() -> void:
	for up: int in [0, 60]:
		var far := []
		for charge: int in [0, 30, 60, 130]:
			var sim := _sim(-30, 130)  # the foe behind him
			var me: Fighter = sim.fighters[0]
			me.facing = 1
			_put(sim, 0, 130, up)
			me.facing = 1
			_step(sim, _in(SP), 2)
			if charge > 0:
				_step(sim, _in(SP), 11 + charge)
				assert_eq([me.charge, me.shot, me.state], [charge, 0, S.SPECIAL], "held %d" % charge)
			if up > 0:
				_put_up(sim, me, up)
			for t in 30:
				if me.shot == 0:
					_step(sim, N, 1)
			var from: int = me.shot_x
			var flew := 0
			while _shot(me) != "monkey_home" and flew < 90:
				_step(sim, N, 1)
				flew += 1
			assert_lt(flew, 90, "it comes down")
			far.append((me.shot_x - from) / SUB)
		gut.p("MONKEY FAR from %d up: %s" % [up, far])
		assert_between(far[2] * 100 / far[0], 165, 195, "full from %d up" % up)
		assert_between(far[1], far[0] + 20, far[2] - 20)
		assert_eq(far[3], far[2], "held on it gathers no more")
		assert_lt(far[2], 280, "not across the usual deck")


## Still in his move, set back to the height he began it at: the way it flies, not how far he sank.
func _put_up(sim: Sim, f: Fighter, up: int) -> void:
	f.y = sim.stage.floor_y - up * SUB
	f.vy = 0
	f.ground = -1


func test_a_charged_monkey_scratches_longer_and_kicks_harder() -> void:
	var all := []
	for row: Array in [[0, 90, 4], [19, 90, 4], [20, 90, 5], [40, 90, 6], [60, 150, 7], [130, 150, 7]]:
		for percent: int in [0, 60, 150]:
			var sim := _sim(row[1])
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			var seen := _charged(sim, row[0])
			seen.append_array(_until(sim, "hit", 60))
			seen.append_array(_step(sim, N, 1))
			assert_eq(_shot(sim.fighters[0]), "monkey_on", "%s" % [row])
			var rides := 1
			while _shot(sim.fighters[0]) == "monkey_on" and rides < 120:
				seen.append_array(_step(sim, N, 1))
				rides += 1
			assert_eq(_of(seen, "damage").size(), row[2], "%s: scratches" % [row])
			var stun: int = g.stun
			var took: int = (g.percent - percent * 1000) / 100
			var top: int = g.y
			var t := 0
			while g.state != S.OUT and t < 200:
				_step(sim, N, 1)
				top = mini(top, g.y)
				t += 1
			assert_eq(sim.fighters[1].lives, sim.fighters[0].lives, "%s: no kill at %d" % [row, percent])
			if percent == 0:
				all.append(took)
			gut.p("MONKEY %d at %d: %d.%d %%, rides %d, stun %d, up %d" % [row[0], percent, took / 10, took % 10, rides, stun, (sim.stage.floor_y - top) / SUB])
	assert_eq(all[0], all[1], "up to 19 as a tap")
	assert_between(all[4] * 100 / all[0], 170, 190)
	assert_eq(all[4], all[5])


## The lightest one, who does nothing against it: from which percent (as the kick lands) the full one's last kick sends him out over a side
## or the top. One who only drops beside the stage could have come back.
func test_the_full_monkeys_kick_finishes_nobody_early() -> void:
	for at: int in [240, 375]:
		var least := 999
		for percent in range(60, 301, 15):
			var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "shinobi"]), "")
			sim.start_left = 0
			_put(sim, 0, at - 140, 0)
			_put(sim, 1, at, 0)
			sim.fighters[0].facing = 1
			sim.fighters[1].facing = -1
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			_charged(sim, 60)
			_until(sim, "hit", 60)
			_until(sim, "hit", 120)
			assert_eq(_shot(sim.fighters[0]), "monkey_off", "%d at %d: the kick lands" % [percent, at])
			var had: int = g.percent / 1000
			var lives: int = g.lives
			var from: int = g.y
			for t in 300:
				if g.lives < lives:
					break
				from = g.y
				_step(sim, N, 1)
			if g.lives < lives and from <= sim.stage.floor_y:
				least = had
				break
		gut.p("MONKEY FINISH from %d px: %s" % [at, "%d %%" % least if least < 999 else "none up to 300"])
		assert_gte(least, 150, "from %d px" % at)


func test_a_cpu_gathers_as_much_as_the_way_needs() -> void:
	for row: Array in [[90, 0, 0], [170, 15, 45], [215, 45, 60], [300, 60, 60]]:
		var sim := _sim(row[0], 95)
		var me: Fighter = sim.fighters[0]
		_step(sim, _in(SP), 1)
		for t in 100:
			if me.shot != 0:
				break
			_step(sim, Bot._in_special(me, sim.fighters[1], sim.stage, 1, 50), 1)
		assert_between(me.pet_charge(), row[1], row[2], "%d px" % row[0])
		if row[0] < 220:
			assert_false(_until(sim, "hit", 60).filter(func(e: Dictionary) -> bool: return e.type == "hit").is_empty(), "it reaches him %d px off" % row[0])


func test_struck_while_he_holds_it_he_keeps_the_monkey() -> void:
	var sim := _sim(40)
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 50)
	assert_gt(me.charge, 30)
	for t in 60:
		_step(sim, _in(SP), 1, _in(AT) if t % 8 == 0 else N)
		if me.state != S.SPECIAL:
			break
	assert_ne(me.state, S.SPECIAL, "no armour")
	assert_eq([me.shot, me.pet_home()], [0, true])


func test_a_shield_sends_a_full_one_home_and_a_dodge_shakes_it_off() -> void:
	var sim := _sim(150)
	var seen := _charged(sim, 60, _in(InputFrame.SHIELD))
	seen.append_array(_step(sim, N, 60, _in(InputFrame.SHIELD)))
	assert_eq(_of(seen, "damage").size() + _of(seen, "hit").size(), 0)
	assert_eq(_shot(sim.fighters[0]), "monkey_home")
	sim = _sim(150)
	_charged(sim, 60)
	_until(sim, "hit", 60)
	var hurt := []
	for t in 80:
		hurt.append_array(_of(_step(sim, N, 1, _in(InputFrame.SHIELD, 0, 100) if t >= 14 else N), "hit"))
	assert_eq(hurt.size(), 0)


func test_a_dodge_shakes_the_monkey_off_and_a_shield_stops_its_push() -> void:
	for down: int in [100, 0]:
		var sim := _sim(90)
		_step(sim, _in(SP), 2)
		_until(sim, "hit", 60)
		var hurt := []
		for t in 60:
			var his: int = _in(InputFrame.SHIELD, 0, down) if t >= 14 else N
			hurt.append_array(_of(_step(sim, N, 1, his), "hit"))
		assert_eq(hurt.size(), 0, "%d" % down)


func test_fallen_off_the_stage_it_comes_home_round_the_edge() -> void:
	for at: Array in [[-40, 60], [60, 260], [-90, 10]]:  # px from the stage's left end, and under its floor
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		me.shot = _id(me, "monkey_home")
		me.shot_left = 300
		me.shot_age = 45
		me.shot_x = sim.stage.floor_left + at[0] * SUB
		me.shot_y = sim.stage.floor_y + at[1] * SUB
		var under: bool = me.shot_y < sim.stage.floor_bottom
		var took := 0
		while me.shot != 0 and took < 260:
			_step(sim, N, 1)
			took += 1
			if me.shot != 0 and me.shot_x > sim.stage.floor_left and me.shot_x < sim.stage.floor_right:
				assert_false(me.shot_y > sim.stage.floor_y and me.shot_y < sim.stage.floor_bottom, "%s: in the stone after %d" % [at, took])
		assert_lt(took, 200, "%s" % [at])
		gut.p("HOME %s %s: %d ticks" % [at, under, took])


func test_a_shield_or_a_miss_sends_the_monkey_back_without_a_scratch() -> void:
	for gap: int in [90, 260]:
		var sim := _sim(gap)
		var his: int = _in(InputFrame.SHIELD) if gap == 90 else N
		_step(sim, N, 10, his)
		var seen := _step(sim, _in(SP), 2, his)
		seen.append_array(_step(sim, N, 260, his))
		assert_eq(_of(seen, "damage").size() + _of(seen, "hit").size(), 0, "%d" % gap)
		assert_eq(sim.fighters[0].shot, 0, "%d" % gap)


func test_the_side_tilt_and_the_back_air_reach_farther_with_the_monkey() -> void:
	for move: String in ["ftilt", "bair"]:
		var far := []
		for away in 2:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			if away == 1:
				f.shot = _id(f, "monkey_home")
				f.shot_left = 300
			f.move = _id(f, move)
			f.state = S.ATTACK if move == "ftilt" else S.AIR_ATTACK
			var reach := 0
			for at in f._now().len:
				f.state_frame = at
				for b in sim.hitboxes(0):
					reach = maxi(reach, maxi(absi(b[0] - f.x), absi(b[2] - f.x)) + b[4])
			far.append(reach)
		assert_gt(far[0], far[1] + 8 * SUB, move)
		assert_gt(far[1], 0, move)


func test_the_ball_bounces_off_the_floor_back_into_his_hand() -> void:
	var sim := _sim()
	_put(sim, 0, 150, 90)
	_put(sim, 1, 300, 0)
	var seen := _step(sim, _in(SP, 0, 127), 2)
	seen.append_array(_step(sim, N, 50))
	assert_eq(_of(seen, "hit").size(), 0)
	assert_eq(_of(seen, "shot_back").size(), 1)
	assert_eq(sim.fighters[0].shot, 0)


## Thrown down on one who stands: held by the head, one scratch, pressed down where he stands; he may act again before Blackbeard is at him.
func test_the_ball_on_a_head_presses_one_down_who_stands() -> void:
	for foe: String in ["shinobi", "medjay", "knight"]:
		for percent: int in [0, 50, 100]:
			var sim := _down_on(foe, percent, 150, 0, 110)
			var me: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			_until(sim, "hit", 60)
			assert_eq(_shot(me), "monkey_down", "%s %d" % [foe, percent])
			var seen := _until(sim, "hit", 30)
			assert_eq(_of(seen, "damage").size(), 1, "one scratch")
			assert_eq(_of(seen, "hit").size(), 1, "the push")
			assert_eq(_shot(me), "monkey_spring")
			var free := 0
			var back := 0
			for t in 90:
				back = t if back == 0 and me.shot == 0 else back
				free = t if free == 0 and g.stun == 0 and g.hitlag == 0 else free
				assert_gte(g.ground, 0, "%s %d: he stays on the floor" % [foe, percent])
				_step(sim, N, 1)
			assert_between(free, 1, 30, "%s %d: a short stagger" % [foe, percent])
			assert_between(back, 1, 60, "%s %d: it is back" % [foe, percent])
			gut.p("PUSH floor %s %d: free after %d, monkey back after %d" % [foe, percent, free, back])


## Caught 10 to 30 px under the ledge, over the pit: home again at low percent, lost at high. The Medjay gets back from farther than most:
## at 100 with the KO line where it was when the hit was set (360 px), at 140 since it lies 50 px lower.
func test_the_ball_on_a_head_spikes_one_in_the_air() -> void:
	for foe: String in ["shinobi", "medjay", "knight", "medjay_360"]:
		var line := ""
		for percent: int in [0, 40, 60, 80, 100, 120, 125, 130, 135, 140]:
			var sim := _down_on(foe.trim_suffix("_360"), percent, 0, 20, 60)
			if foe.ends_with("_360"):
				sim.tuning.set_value(&"blast_bottom", 360)
				sim.apply_tuning()
			var g: Fighter = sim.fighters[1]
			var hits := 0
			var end := ""
			for k in 500:
				sim.step(PackedInt32Array([_in(SP, 0, 127) if k < 2 else N, Bot.think(sim, 1, Bot.Mode.FIGHT, 9) if hits > 0 else N]))
				hits += _of(sim.events, "hit").size()
				if g.lives < 9 or g.ground >= 0 or g.state == S.LEDGE_HANG:
					end = "lost" if g.lives < 9 else "home"
					break
			assert_eq(hits, 2, "%s %d: caught and spiked" % [foe, percent])
			if percent <= 40 or percent == (140 if foe == "medjay" else 100):
				assert_eq(end, "home" if percent <= 40 else "lost", "%s %d" % [foe, percent])
			line += " %d %s" % [percent, end]
		gut.p("PUSH pit %s:%s" % [foe, line])


func test_a_shield_or_a_dodge_stops_the_monkey_on_a_head() -> void:
	var sim := _down_on("medjay", 0, 150, 0, 110)
	var seen := _step(sim, N, 40, _in(InputFrame.SHIELD))
	assert_eq(_of(seen, "hit").size(), 0, "a shield: it never holds on")
	assert_eq(_shot(sim.fighters[0]) in ["monkey_up", ""], true)
	sim = _down_on("medjay", 0, 150, 0, 110)
	_until(sim, "hit", 60)
	seen = _step(sim, N, 30, _in(InputFrame.SHIELD))
	assert_eq(_of(seen, "hit").size(), 0, "a shield before the push")


## He drops it on `foe`, who is `up` px over the floor: at x 150, or with 0 beside the left ledge, 25 px out.
func _down_on(foe: String, percent: int, x: int, up: int, over: int) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]), "")
	sim.start_left = 0
	var at: int = x if x > 0 else sim.stage.ledge_x(0) / SUB - 25 * sim.stage.ledge_side(0)
	_put(sim, 0, at, up + over)
	_put(sim, 1, at, up)
	sim.fighters[0].facing = 1
	sim.fighters[1].percent = percent * 1000
	if x > 0:
		_step(sim, _in(SP, 0, 127), 2)
	return sim


# --- the rum and the pistol ---

func test_the_rum_soaks_and_only_then_the_blast_burns() -> void:
	var hurt := []
	for soaked in 2:
		var sim := _sim(40)
		var me: Fighter = sim.fighters[0]
		me.set_wet(1, 100 * soaked)
		var seen := _step(sim, _in(SP, 100), 2)
		seen.append_array(_step(sim, N, 200))
		assert_eq(_of(seen, "hit").size(), 1)
		assert_eq(_of(seen, "ignite").size(), soaked)
		assert_eq(_of(seen, "damage").size(), 12 * soaked if sim.fighters[1].lives == 9 else 0)
		assert_true(seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 0), "his fire")
		assert_eq(me.wet(1), 0, "burnt out")
		hurt.append(sim.fighters[1].percent)
	assert_between(hurt[1] - hurt[0], 21600, 27000, "12 times 1.5 %, x1.2, and the lit blast's quarter more")


func test_the_bottle_soaks_whom_it_hits_and_dries() -> void:
	var sim := _sim(90)
	var me: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 0, 127), 2)
	seen.append_array(_step(sim, N, 60))
	assert_eq(_of(seen, "soaked").size(), 1)
	assert_gt(me.wet(1), 0)
	_step(sim, N, 480)
	assert_eq(me.wet(1), 0)


func test_the_down_smash_shot_lights_the_rum_and_the_blade_behind_him_does_not() -> void:
	for gap: int in [30, -30]:
		var sim := _sim(gap, 200)
		var me: Fighter = sim.fighters[0]
		me.facing = 1
		me.set_wet(1, 200)
		me._start_attack(Moves.id_of("dsmash"), 1)
		assert_eq(_of(_step(sim, N, 60), "ignite").size(), 1 if gap > 0 else 0)


## The ball of fire is the attack: from right against him to its rim, and at a full charge a little farther.
func test_the_pistols_blast_hits_from_his_hand_to_its_rim() -> void:
	var rim := []
	for full in 2:
		var far := 0
		for gap in range(14, 90, 2):
			var sim := _sim(gap, 200)
			sim.fighters[0]._start_attack(Moves.id_of("dsmash"), 1)
			var seen := _step(sim, _in(AT) if full == 1 else N, 66 * full)
			seen.append_array(_step(sim, N, 18))
			if _of(seen, "hit").is_empty():
				break
			far = gap
		rim.append(far)
	assert_between(rim[0], 55, 68)
	assert_between(rim[1], rim[0] + 4, rim[0] + 8, "a quarter of its size more")


func test_the_side_special_hits_hard_in_the_core_and_weaker_at_the_rim() -> void:
	for up: int in [0, 60]:
		var hurt := []
		for gap: int in [16, 46, 52, 58, 64, 68, 72, 76, 84]:
			var sim := _sim(gap, 200)
			for i in 2:
				_put(sim, i, 200 + i * gap, up + (25 * i if up > 0 else 0))  # he falls slower than the other: level by the shot
			var me: Fighter = sim.fighters[0]
			me._start_special(_id(me, "sspecial"))
			var hits := _of(_step(sim, N, 24), "hit")
			hurt.append(0 if hits.is_empty() else int(hits[0].damage))
		assert_gt(hurt[0], 0, "against him")
		assert_true(hurt.any(func(d: int) -> bool: return d > 0 and d < hurt[1]), "%d px up: a weaker outer fire %s" % [up, hurt])
		for k in range(2, hurt.size()):
			assert_lte(hurt[k], hurt[k - 1], "never harder further out %s" % [hurt])
		assert_eq(hurt[-1], 0, "outside it")


## The drawn blade is ahead of him all through: nobody behind him is touched.
func test_the_neutral_air_hits_ahead_and_not_behind() -> void:
	for gap: int in [30, -30]:
		var sim := _sim(gap, 200)
		for i in 2:
			_put(sim, i, 200 + i * gap, 60)
		var me: Fighter = sim.fighters[0]
		me.facing = 1
		me._start_attack(Moves.id_of("nair"), 1)
		me.state = S.AIR_ATTACK
		assert_eq(_of(_step(sim, N, 20), "hit").size(), 1 if gap > 0 else 0)


func test_the_back_throw_steps_past_and_stays_on_the_floor_at_the_edge() -> void:
	var sim := _sim(16, 200)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	_put(sim, 0, sim.stage.floor_right / SUB - 24, 0)
	_put(sim, 1, sim.stage.floor_right / SUB - 8, 0)
	me.facing = 1
	_step(sim, InputFrame.pack(InputFrame.GRAB, 0, 0), 2)
	_step(sim, N, 14)
	assert_eq(me.state, S.GRAB_HOLD)
	_step(sim, _in(0, -127), 2)
	_step(sim, N, 24)
	assert_gt(foe.percent, 9000)
	assert_eq(me.state, S.THROW)
	assert_eq(me.ground, 0)


func test_each_foe_has_his_own_rum() -> void:
	var f: Fighter = _sim().fighters[0]
	for t in MatchRules.SEATS:
		for v: int in [480, 300, 4, Fighter.WET_MAX, -120, -1]:
			for others: int in [0, 480, -120]:
				var want := []
				for k in MatchRules.SEATS:
					f.set_wet(k, others)
					want.append(others)
				f.set_wet(t, v)
				want[t] = v
				assert_eq(range(MatchRules.SEATS).map(f.wet), want, "player %d at %d" % [t + 1, v])


func test_the_moves_rum_and_fire_fit() -> void:
	for mv: Moves.Move in Moves.from_file(Sim.MOVES_DIR + "cutlass.json").list:
		for h: Moves.Hitbox in mv.hitboxes if mv != null else []:
			assert_between(h.soak, 0, Fighter.WET_MAX)
			assert_between(h.burn, 0, Fighter.WET_BURNS - 1)


## With eight in the fight: the last one soaked dries and the one before him burns out, each in his own time, and nobody else is touched.
func test_the_rum_among_eight() -> void:
	var sim := Sim.new(MatchRules.SEATS, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, FOE, FOE, FOE, FOE, FOE, FOE, FOE]))
	sim.start_left = 0
	var me: Fighter = sim.fighters[0]
	me.set_wet(7, 480)
	me.set_wet(6, -120)
	var none := PackedInt32Array()
	none.resize(MatchRules.SEATS)
	none.fill(N)
	var others := []
	for k in 480:
		sim.step(none)
		if range(6).any(func(t: int) -> bool: return me.wet(t) != 0):
			others.append(k)
		if k == 100:
			assert_eq(me.wet(6), -19)
			assert_between(me.wet(7), 480 - 101 - Fighter.WET_STEP, 480 - 101 + Fighter.WET_STEP)
	assert_eq([me.wet(6), me.wet(7), others], [0, 0, []])
	assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.percent), [0, 0, 0, 0, 0, 0, 12 * Sim.BURN_HIT, 0])


# --- the ghost ship, the plank ---

func test_the_ghost_ship_strikes_over_him_and_hardest_before_him() -> void:
	var damage := []
	for at: Array in [[2, 40], [38, 0]]:
		var sim := _sim()
		sim.fighters[0]._start_attack(Moves.id_of("utilt"), 1)
		var seen: Array[Dictionary] = []
		for k in 40:
			if k < 14:
				_put(sim, 1, 150 + at[0], at[1])
			seen.append_array(_step(sim, N, 1))
		assert_eq(_of(seen, "hit").size(), 1, "%s" % [at])
		damage.append(sim.fighters[1].percent)
	assert_gt(damage[1], damage[0])


func test_the_monkey_pulls_him_to_a_ledge_only_when_he_has_it() -> void:
	var pulled := []
	for away in 2:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		_put(sim, 0, sim.stage.floor_left / SUB - 60, -60)
		me.jumps_left = 0
		me.facing = 1
		if away == 1:
			me.shot = _id(me, "monkey_home")
			me.shot_left = 300
		var was := false
		_step(sim, _in(SP, 0, -127), 2)
		for k in 75:
			if away == 1:
				me.shot_age = 1
			_step(sim, N, 1)
			was = was or _doing(me) == "monkey_pull"
		pulled.append(was)
	assert_eq(pulled, [true, false])


func test_he_gets_home_from_afar_and_from_below() -> void:
	for stage: String in Stage.DECKS.keys() + [""]:
		for side in 2:
			for from: Array in [[100, 0], [80, 50], [50, 80], [10, 90], [20, -20]]:
				var sim := _sim(200, 150, stage)
				var me: Fighter = sim.fighters[0]
				var in_way: int = sim.stage.ledge_side(side)
				_put(sim, 0, sim.stage.ledge_x(side) / SUB - in_way * from[0], -from[1])
				me.jumps_left = 0
				me.facing = in_way
				_step(sim, _in(SP, 60 * in_way, -127), 2)
				var home := false
				for k in 200:
					_step(sim, _in(0, 127 * in_way if from[0] > 10 or me.y < sim.stage.floor_y + 40 * SUB else 0), 1)
					if me.ground >= 0 or me.state == S.LEDGE_HANG:
						home = true
						break
				assert_true(home, "%s, ledge %d, %s px" % [stage, side, from])


# --- the state, the CPU ---

func test_a_state_taken_back_in_the_middle_of_it_all_goes_the_same_way() -> void:
	var sim := _sim(80)
	sim.fighters[0].set_wet(1, 300)
	_step(sim, _in(SP), 2)
	_step(sim, N, 50)
	var kept := sim.save_state()
	_step(sim, _in(SP, 100), 150)
	var end: int = sim.checksum()
	sim.load_state(kept)
	_step(sim, _in(SP, 100), 150)
	assert_eq(sim.checksum(), end)


func test_the_cpu_uses_every_special_and_stays_on_the_stage() -> void:
	var used := {}
	var wet := 0
	for n in 4:
		var sim := Sim.new(2, n + 1, 3, Tuning.from_file(), null, PackedStringArray([WHO, FOE]))
		sim.start_left = 0
		var alone := 0
		for k in 3600:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT, 1)]))
			if sim.fighters[0].move >= 0 and sim.fighters[0].attacking():
				used[_doing(sim.fighters[0])] = true
			wet += _of(sim.events, "soaked").size()
			alone += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko" and e.player == 0 and e.attacker < 0).size()
		assert_lte(alone, 1, "falls nobody dealt, seed %d" % n)
	for move: String in ["nspecial", "sspecial", "dspecial", "dspecial_air"]:  # uspecial: only once he is off, see below
		assert_true(used.has(move), move)
	assert_gt(wet, 0, "the bottle finds its man")


func test_the_cpu_runs_in_on_one_it_has_soaked_and_lights_him() -> void:
	for gap: int in [40, 110]:
		var sim := _sim(gap, 120)
		sim.fighters[0].set_wet(1, 480)
		var lit := 0
		for k in 240:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), N]))
			lit += _of(sim.events, "ignite").size()
		assert_eq(lit, 1, "%d px" % gap)


func test_the_cpu_brings_him_home() -> void:
	for level: int in [1, 9]:
		var lost := []
		var pulled := false
		for side in 2:
			for out: int in [30, 60, 90]:
				for down: int in [-30, 20, 50]:
					var sim := _sim()
					var me: Fighter = sim.fighters[0]
					_put(sim, 0, sim.stage.ledge_x(side) / SUB - sim.stage.ledge_side(side) * out, -down)
					me.jumps_left = 0
					me.ground = -1
					me.state = S.AIR
					for k in 300:
						sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, level), N]))
						pulled = pulled or _doing(me) == "uspecial"
						if me.lives < 9 or me.ground >= 0 or me.state == S.LEDGE_HANG:
							break
					if me.lives < 9:
						lost.append([side, out, down])
		assert_eq(lost, [], "level %d" % level)
		assert_true(pulled, "uspecial, level %d" % level)
