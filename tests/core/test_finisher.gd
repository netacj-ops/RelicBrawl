extends GutTest
## The finishing blow (view/finisher.gd): it starts only on a KO nobody can still change, it leaves the sim as it was,
## and its limits hold against every move there is.

const SUB := Fighter.SUB
const NAMES: PackedStringArray = ["knight", "ronin", "gladiator", "huscarl", "chief", "monk"]
static var FIGHTERS := NAMES + PackedStringArray(["shinobi", "medjay", "jaguar", "celtic_champion", "pirate"].filter(func(who: String) -> bool: return FileAccess.file_exists(Sim.FIGHTERS_DIR + who + ".json")))
const MASH: PackedInt32Array = [InputFrame.JUMP, InputFrame.SHIELD, InputFrame.SPECIAL, InputFrame.ATTACK, InputFrame.SMASH, InputFrame.GRAB]


static func _sim(by: String, percent: int, x: int, blow: int, lives := 1, seed_value := 5, held := 3, gap := 30) -> Dictionary:
	var sim := Sim.new(2, seed_value, lives, Tuning.new(), null, PackedStringArray([by, "huscarl"]), "")
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = x + i * gap * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = percent * 1000
	var hit := {}
	for n in 160:
		sim.step(PackedInt32Array([blow if n >= 2 and n < 2 + held else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
		for e in sim.events:
			if e.type == "hit" and int(e.target) == 1 and Finisher.heavy(e, sim):
				hit = e
		var f: Fighter = sim.fighters[1]
		if not hit.is_empty() and f.launched == 1 and f.hitlag == 0 and f.state == Fighter.State.TUMBLE:
			return {sim = sim, hit = hit}
	return {}


func test_a_blow_that_is_shown_always_ends_the_match() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var shown := 0
	var special := 0
	for k in 96:
		var dir: int = [InputFrame.C_RIGHT, InputFrame.C_UP, InputFrame.C_DOWN][k % 3]
		var by: String = FIGHTERS[(k / 3) % FIGHTERS.size()] if k < 72 else "huscarl"  # then the Jarl's held neutral special
		var got := _sim(by, dice.randi_range(120, 260), dice.randi_range(110, 350) * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, dir) if k < 72 else InputFrame.pack(InputFrame.SPECIAL, 0, 0), 1, 5, 3 if k < 72 else 45)
		if got.is_empty():
			continue
		var sim: Sim = got.sim
		var state: PackedInt64Array = sim.save_state()
		var t: int = Finisher.flight(sim, state, 1)
		assert_eq(sim.save_state(), state, "the sim is as it was")
		if t < 0:
			continue
		shown += 1
		special += int(k >= 72)
		for play in 8:  # everybody presses whatever they like
			sim.load_state(state)
			var held := PackedInt32Array([0, 0])
			for n in t:
				if n % (1 + play) == 0:
					for i in 2:
						held[i] = InputFrame.pack(MASH[dice.randi() % MASH.size()] if dice.randf() < 0.7 else 0, dice.randi_range(-127, 127), dice.randi_range(-127, 127))
				assert_eq(sim.winner(), -1, "not before")
				sim.step(held)
			assert_eq(sim.winner(), 0, "%s, %d frames: the loser is out, on that frame" % [by, t])
	assert_gt(special, 3, "the Jarl's special too")
	assert_gt(shown, 15, "and it is shown often enough to mean something")
	gut.p("shown %d of 96, %d with the special" % [shown, special])


func test_a_weak_launch_is_not_shown() -> void:
	var got := _sim("knight", 60, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	assert_false(got.is_empty(), "it does launch")
	if not got.is_empty():
		assert_eq(Finisher.flight(got.sim, got.sim.save_state(), 1), -1, "nowhere near a line")


func test_only_the_last_life_of_the_last_side() -> void:
	var rules := MatchRules.new()
	rules.teams = PackedInt32Array([0, 0, 1, 1])
	var sim := Sim.new(4, 5, 1, Tuning.new(), null, PackedStringArray(), "", 0, rules)
	assert_false(Finisher.last(sim, 3), "a team mate is still in")
	sim.fighters[2].lives = 0
	assert_true(Finisher.last(sim, 3))
	sim.fighters[3].lives = 2
	assert_false(Finisher.last(sim, 3))
	var free := Sim.new(3, 5, 1, Tuning.new())
	assert_false(Finisher.last(free, 2), "two others still fight on")
	assert_true(Finisher.last(free, 2, PackedInt32Array([1, 0, 1])), "by the lives given")


## By the hit alone: the same answer each time, and about as often as finish.json says.
func test_the_chance() -> void:
	var got := _sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	for kind: String in ["heavy", "other"]:
		var e: Dictionary = got.hit.duplicate()
		if kind == "other":
			e.damage = 1
		assert_eq(Finisher.heavy(e, got.sim), kind == "heavy")
		var n := 0
		for k in 4000:
			e.x = k * 37
			e.f = 600 + k % 91
			var yes: bool = Finisher.rolls(e, got.sim)
			n += int(yes)
			if k % 100 == 0:
				assert_eq(Finisher.rolls(e.duplicate(), got.sim), yes)
		assert_almost_eq(n / 40.0, float(Finisher.drawn().chance[kind]), 4.0, kind)
	Finisher.force = true
	assert_true(Finisher.rolls(got.hit, got.sim))
	Finisher.force = false


## Two screens, each hearing the other's presses 8 frames late, so the blow is first guessed with other numbers: both show the same.
func test_both_screens_roll_the_same_online() -> void:
	var smash: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var shown := 0
	var split := 0  # blows whose first guess would have rolled the other way
	const FIGHTS := 16
	for k in FIGHTS:
		var press := func(i: int, f: int) -> int: return (smash if f >= 12 and f < 15 else InputFrame.NEUTRAL) if i == 0 else InputFrame.pack(0, -50 if ((f + k) / 3) % 2 == 0 else 0, 0)  # he walks up to him, on and off
		var got: Array = [[], []]
		for me in 2:
			var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.x = (180 + 5 * k + 30 * i) * SUB
				f.y = sim.stage.floor_y
				f.ground = 0
				f.state = Fighter.State.IDLE
				f.invuln = 0
				f.facing = 1 - 2 * i
			sim.fighters[1].percent = 260000
			var peer := Rollback.new(sim, me, 0)
			var fx := Effects.new()
			add_child_autofree(fx)
			fx.names = sim.fighter_names
			fx.stage = sim.stage
			var show: Finisher = add_child_autofree(Finisher.new())
			show.fx = fx
			var state_of := func(f: int) -> PackedInt64Array: return sim.save_state() if f == sim.frame else peer._states[f % Rollback.RING] if f > sim.frame - Rollback.RING else PackedInt64Array()
			var guess := {}
			for n in 170:
				if n >= Rollback.MAX_ROLLBACK:
					var late: int = n - Rollback.MAX_ROLLBACK
					peer._add_remote(1 - me, late, press.call(1 - me, late))
				assert_true(peer.tick(press.call(me, n)))
				var events := peer.take_events()
				var sure := peer.take_blows()
				for e in events:
					if e.type == "hit" and int(e.target) == 1:
						guess[e.key] = e
				for e in sure:
					var first: Dictionary = guess.get(Rollback.event_key(e.f, e), {})
					if int(e.target) == 1 and not first.is_empty():
						split += int(Finisher.rolls(first, sim) != Finisher.rolls(e, sim))
				sure.append_array(events.filter(func(e: Dictionary) -> bool: return e.type == "ko"))
				show.step(sure, sim, peer.confirmed(), state_of, func(_i: int, node: FramePlayer) -> void: node.set_light({}))
				if show._show.get("sure", false):
					got[me] = [show._show.who, show._show.seed, show._show.power, show._show.way]
		assert_eq(got[0], got[1], "fight %d" % k)
		shown += int(not got[0].is_empty())
	assert_between(shown, 1, FIGHTS - 1, "some burst, some do not")
	assert_gt(split, 0, "a guess would have rolled the other way")
	gut.p("%d of %d shown, %d guesses rolled the other way" % [shown, FIGHTS, split])


## A blow heard 8 frames late, his KO already past, each alone and both at once: on his second-last life nothing is shown, whatever he
## has left by now; on his last the show opens where he was struck, as on a screen that heard it in time, not at the line.
func test_a_blow_heard_after_its_ko() -> void:
	for lives: int in [2, 1]:
		for at_once: bool in [false, true]:
			for blood: int in [Gore.FULL, Gore.OFF]:
				var got := _sim("knight", 260, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), lives)
				var sim: Sim = got.sim
				sim.fighters[1].x = sim.stage.blast_right - 5 * SUB
				var states := {sim.frame: sim.save_state()}
				var hit: Dictionary = got.hit.merged({f = sim.frame - 1})
				var ko := {}
				for _n in Rollback.MAX_ROLLBACK:
					sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
					states[sim.frame] = sim.save_state()
					for e in sim.events:
						if e.type == "ko":
							ko = e.merged({f = sim.frame - 1})
				assert_eq(ko.get("lives"), lives - 1, "he is over the line by then")
				var fx := Effects.new()
				add_child_autofree(fx)
				fx.names = sim.fighter_names
				fx.stage = sim.stage
				var show := Finisher.new()
				show.fx = fx
				add_child_autofree(show)
				var was: int = Gore.mode
				Gore.mode = blood
				Finisher.force = true
				for events: Array in ([[hit, ko]] if at_once else [[hit], [ko]]):
					show.step(Array(events, TYPE_DICTIONARY, "", null), sim, sim.frame - 1, func(k: int) -> PackedInt64Array: return states.get(k, PackedInt64Array()), func(_i: int, node: FramePlayer) -> void: node.set_light({}))
				Finisher.force = false
				Gore.mode = was
				var what := "%d lives, at once %s, blood %d" % [lives, at_once, blood]
				assert_eq([show.has(1), show._bare.is_empty()], [lives == 1 and blood == Gore.FULL, lives == 2 or blood == Gore.FULL], what)
				assert_false(show._show.has("line"), what)


## Steps a fight of `players` in which the Knight strikes the Jarl's last life away, as main.gd does, `frames` long; `each` hears every frame.
func _play(players: int, rules: MatchRules, frames: int, each: Callable, loser := "huscarl", ground := "") -> Finisher:
	var names := PackedStringArray(["knight", loser, "chief", "monk"]).slice(0, players)
	var sim := Sim.new(players, 5, 1, Tuning.new(), null, names, "", 0, rules)
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.x = [200, 230, 110, 130][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = (rules.hp - 1 if rules.mode == MatchRules.Mode.STAMINA else 260) * 1000
	var fx := Effects.new()
	add_child_autofree(fx)
	fx.names = names
	fx.ground = ground
	var light: Dictionary = Lighting.of(ground) if ground != "" else {}
	var show := Finisher.new()
	show.fx = fx
	add_child_autofree(show)
	Finisher.force = true
	var smash: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	for n in frames:
		var row := PackedInt32Array()
		row.resize(players)
		row[0] = smash if n >= 2 and n < 5 else 0
		sim.step(row)
		fx.stage = sim.stage
		show.step(sim.events, sim, FightCamera.OFFLINE, func(k: int) -> PackedInt64Array: return sim.save_state() if k == sim.frame else PackedInt64Array(), func(_i: int, node: FramePlayer) -> void: node.set_light(light))
		show.place(sim)
		each.call(sim, show)
	Finisher.force = false
	return show


## On a dark map the bones are as dark as on every other fighter where he wears dyed cloth too, and his first piece keeps the map's colours.
func test_the_light_on_the_pieces() -> void:
	for loser: String in ["huscarl", "shinobi", "jaguar", "pirate"]:
		var seen := []
		_play(2, MatchRules.new(), 200, func(_sim: Sim, show: Finisher) -> void:
			if show.has(1) and not show._show.chunks.is_empty() and seen.is_empty():
				seen.append((show._show.node.get_child(0).body.material as ShaderMaterial).get_shader_parameter("ambient"))
				seen.append(show._pale.get_luminance()), loser, "causeway")
		assert_eq(seen.size(), 2, loser + " burst")
		if seen.size() == 2:
			var round_him := Color(String(Lighting.of("causeway").ambient))
			assert_eq(seen[0], Vector3(round_him.r, round_him.g, round_him.b), loser)
			assert_lt(seen[1], 0.6, loser)


## A fighter whose halves are not drawn yet loses his last life the usual way, and the fight ends.
func test_one_without_his_sheet_gets_the_usual_ko() -> void:
	var row: Dictionary = Finisher.drawn().pirate
	Finisher.drawn().erase("pirate")
	var end := [-1]
	var shown := [false]
	_play(2, MatchRules.new(), 260, func(sim: Sim, show: Finisher) -> void:
		shown[0] = shown[0] or show.has(1)
		end[0] = sim.winner(), "pirate")
	Finisher.drawn().pirate = row
	assert_eq([shown[0], end[0]], [false, 0])


## He stays struck, as last drawn, till the frame he bursts: never upright and whole in between.
func test_he_is_held_till_he_bursts() -> void:
	var stamina := MatchRules.new()
	stamina.mode = MatchRules.Mode.STAMINA
	for rules: MatchRules in [MatchRules.new(), stamina]:
		var seen := {}
		_play(2, rules, 200, func(sim: Sim, show: Finisher) -> void:
			if not show.has(1):
				return
			var burst: bool = not show._show.chunks.is_empty()
			seen[burst] = true
			assert_eq([show.holds(1, sim), show._show.node.get_child(0).visible], [not burst, false], "frame %d" % sim.frame))
		assert_eq(seen.size(), 2, "held, then in pieces")


## The nodes of his pieces are made in the freeze of the blow, not in the picture of the burst.
func test_his_pieces_hang_before_the_burst() -> void:
	var hung := []
	var shown := []
	_play(2, MatchRules.new(), 200, func(_sim: Sim, show: Finisher) -> void:
		if show._show.is_empty() and not show._made.is_empty() and hung.is_empty():
			hung.append(show._made.node)
		elif not show._show.is_empty() and shown.is_empty():
			shown.append(show._show.node))
	assert_eq(hung.size(), 1, "made while he is held")
	assert_eq(shown, hung, "and those are the ones that fly")


## A blow that was to get it and could not promise it: he bursts at the line instead, inside the view, and nobody is bloody.
## Without a foe's blow behind it, or after a later one that was not to get it, the KO plays as ever.
func test_at_the_line() -> void:
	for how: String in ["blow", "fell", "later"]:
		var got := _sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
		var sim: Sim = got.sim
		var fx := Effects.new()
		add_child_autofree(fx)
		fx.names = sim.fighter_names
		fx.stage = sim.stage
		var show := Finisher.new()
		show.fx = fx
		add_child_autofree(show)
		var step := func(events: Array[Dictionary]) -> void: show.step(events, sim, FightCamera.OFFLINE, func(_k: int) -> PackedInt64Array: return PackedInt64Array(), func(_i: int, node: FramePlayer) -> void: node.set_light({}))
		Finisher.force = true
		step.call([got.hit] as Array[Dictionary])
		assert_true(show._show.is_empty(), "nothing is promised")
		Finisher.force = false
		if how == "later":
			var weak: Dictionary = got.hit.duplicate()
			while Finisher.rolls(weak, sim):
				weak.x += 37
			step.call([weak] as Array[Dictionary])
		sim.fighters[1].lives = 0
		sim.fighters[1].out_frame = sim.frame - 1
		var ko := {type = "ko", player = 1, x = 9000 * SUB, y = 100 * SUB, lives = 0, line = Sim.Line.RIGHT, dx = 900, dy = 0, attacker = -1 if how == "fell" else 0}
		step.call([ko] as Array[Dictionary])
		assert_eq([show.has(1), ko.has("cut")], [how == "blow", how == "blow"], how)
		if how != "blow":
			continue
		assert_true(show.stays())
		for _n in 30:
			sim.frame += 1
			step.call([] as Array[Dictionary])
			show.place(sim)
		assert_gt(show._show.chunks.size(), 4)
		assert_true(fx.view.has_point(show.middle()))
		assert_lt(show._show.chunks.reduce(func(sum: float, c: Dictionary) -> float: return sum + c.at.x - show.middle().x, 0.0), 0.0, "back into the view")
		assert_eq(show.stained(0), 0.0)


## With others still in the fight it is shown beside it: no stop, no dark, no camera, fewer parts, and at last nothing is left of it but the stains.
func test_while_others_fight_on() -> void:
	var team := MatchRules.new()
	team.teams = PackedInt32Array([0, 1, 1, 0])
	for rules: MatchRules in [MatchRules.new(), team]:
		var seen := {open = 0, most = 0, blood = 0.0}
		var show := _play(4, rules, 420, func(sim: Sim, s: Finisher) -> void:
			assert_true(s._show.is_empty(), "never the match's own")
			assert_eq([s.dark(sim), s.tilt(sim), s.jerk(sim), s.tremble(0), s.middle()], [0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.INF])
			if s.others.has(1) and not s.others[1]._show.is_empty():
				var one: Dictionary = s.others[1]._show
				seen.open += 1
				seen.most = maxi(seen.most, one.chunks.size() + one.bits.size() + one.drops.size())
				seen.blood = maxf(seen.blood, s.stained(0))
				if one.done == 2:
					assert_true(s._liquid.z_index < Doll.Z_SPAN and s._liquid.tint == s.others[1]._liquid.tint, "his blood behind them, in his light"))
		assert_gt(seen.open, Finisher.FADE, "it was shown")
		assert_lte(seen.most, 10 + Finisher.FEW_BITS + Finisher.FEW_DROPS)
		assert_eq(seen.blood, 1.0)
		assert_true(show.others[1]._show.is_empty(), "and it is over")
		assert_eq([show.has(1), show.stained(0)], [false, 0.0])


## The one that ends the match gets it all, in teams and in stamina too.
func test_the_last_one_in_every_mode() -> void:
	var team := MatchRules.new()
	team.teams = PackedInt32Array([0, 1])
	var stamina := MatchRules.new()
	stamina.mode = MatchRules.Mode.STAMINA
	for rules: MatchRules in [MatchRules.new(), team, stamina]:
		var seen := {dark = 0.0, stop = 0, most = 0, trail = 0.0, others = 1.0, last = 0.0}
		var show := _play(2, rules, 260, func(sim: Sim, s: Finisher) -> void:
			seen.dark = maxf(seen.dark, s.dark(sim))
			seen.stop += int(s._grip >= 0)
			seen.others = minf(seen.others, s.trail(1, sim))
			seen.last = s.trail(0, sim)
			if s._grip >= 4:
				seen.trail = maxf(seen.trail, s.trail(0, sim))
			if not s._show.is_empty():
				seen.most = maxi(seen.most, s._show.chunks.size() + s._show.bits.size() + s._show.drops.size()))
		assert_eq(seen.dark, Finisher.DARK, "mode %d" % rules.mode)
		assert_gt(seen.stop, 8)
		assert_eq([seen.trail, seen.others], [0.0, 1.0], "the winner's trail is out in the freeze, nobody else's")
		assert_eq(seen.last, 1.0, "and his next blow has one")
		assert_between(seen.most, 20, 10 + Finisher.BITS + Finisher.MOST_DROPS + Finisher.MORE_DROPS)
		assert_true(show.others.is_empty())
		assert_eq(show.stained(0), 1.0, "till the results")


## Four fighters who press whatever they like: whoever is shown going out does go out, on that frame.
func test_nobody_shown_in_a_crowd_survives() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var shown := 0
	for k in 24:
		var sim := Sim.new(4, 5, 1, Tuning.new(), null, PackedStringArray([FIGHTERS[k % FIGHTERS.size()], "huscarl", FIGHTERS[(k + 1) % FIGHTERS.size()], FIGHTERS[(k + 3) % FIGHTERS.size()]]), "")
		for i in 4:
			var f: Fighter = sim.fighters[i]
			f.x = [240, 270, 90 + k * 5, 400 - k * 4][i] * SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.facing = 1 if i == 0 else -1
		sim.fighters[1].percent = (160 + k * 5) * 1000
		for n in 120:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if n >= 2 and n < 5 else 0, 0, 0, 0]))
			if sim.fighters[1].launched == 1 and sim.fighters[1].hitlag == 0 and sim.fighters[1].state == Fighter.State.TUMBLE:
				break
		var state: PackedInt64Array = sim.save_state()
		var t: int = Finisher.flight(sim, state, 1)
		if t < 0:
			continue
		shown += 1
		for play in 6:
			sim.load_state(state)
			var held := PackedInt32Array([0, 0, 0, 0])
			for n in t:
				assert_eq(sim.fighters[1].lives, 1, "not before")
				if n % (1 + play) == 0:
					for i in 4:
						held[i] = InputFrame.pack(MASH[dice.randi() % MASH.size()] if dice.randf() < 0.7 else 0, dice.randi_range(-127, 127), dice.randi_range(-127, 127))
				sim.step(held)
			assert_eq(sim.fighters[1].lives, 0)
	assert_gt(shown, 4)
	gut.p("shown %d of 24 in a crowd" % shown)


func test_the_heavy_blows() -> void:
	var got := _sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	assert_false(got.is_empty(), "a smash is one")
	assert_true(_sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), 1, 5, 3, 18).is_empty(), "its weak part by the hilt is not")
	for who: String in ["huscarl", "chief", "knight", "monk", "medjay", "jaguar", "ronin"]:
		var moves: Moves = Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray([who, who])).fighters[0]._moves
		for m: String in Finisher.HEAVY.get(who, []) + Finisher.CRUSH.get(who, []):
			assert_true(moves.names.has(m), "%s has %s" % [who, m])


func test_a_cut_that_opens_yet_is_waited_for() -> void:
	var f: Fighter = Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["ronin", "knight"])).fighters[0]
	f._start_special(f._moves.names.find("sspecial_full"))
	assert_false(Finisher._opens(f, 1), "nobody cut")
	f.hit_mask = 1 << 1
	assert_true(Finisher._opens(f, 1))
	f.hit_mask |= 1 << (1 + Fighter.BLOCKED)
	assert_false(Finisher._opens(f, 1), "it has opened, or a shield took it")
	f._start_special(f._moves.names.find("sspecial"))
	f.hit_mask = 1 << 1
	assert_false(Finisher._opens(f, 1), "no such cut in this move")


## SOONEST, TRAVEL, FALL and REACH are the most that is in content/: a new move past them needs new numbers here.
func test_nothing_is_faster_than_the_limits() -> void:
	for who in NAMES:
		var moves: Moves = Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray([who, who])).fighters[0]._moves
		for id in moves.names.size():
			var mv: Moves.Move = moves.get_move(id)
			if mv == null:
				continue
			for h in mv.hitboxes:
				if h.marked:
					continue
				for at: Vector2i in [Vector2i(h.x, h.y), Vector2i(h.x2, h.y2)]:
					assert_lte(Vector2(at.x, at.y + Fighter.HEIGHT_PX / 2).length() + h.r + 12.0, Finisher.REACH / float(SUB), "%s %s reaches" % [who, mv.name])
			var gone := 0.0
			for k in 60:
				for n in mv.movement.size():
					if k >= mv.movement[n].x and k <= mv.movement[n].y:
						var more: Vector2i = mv.fuller[n] if n < mv.fuller.size() else Vector2i.ZERO
						gone += Vector2(absi(mv.movement[n].z) + absi(more.x) + absi(mv.steer[n]), absi(mv.rise[n].x) + absi(more.y)).length()
						assert_lte(mv.rise[n].x, Finisher.FALL, "%s %s falls" % [who, mv.name])
				assert_lte(gone, float(Finisher.TRAVEL) * (k + 1), "%s %s travels, frame %d" % [who, mv.name, k])


## The chunks: one low hop on the floor, then they lie; past the edge they fall on. The slow beat costs them no way.
func test_the_chunks_hop_once_and_lie() -> void:
	var sim := Sim.new(2, 5, 1, Tuning.new())
	var floor_y: float = sim.stage.floor_y / float(SUB)
	var show := Finisher.new()
	show.fx = autofree(Effects.new())
	show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
	var over := {at = Vector2(sim.stage.floor_left / SUB + 60, floor_y - 60), v = Vector2(1, 2), turn = 0.0, spin = 9.0, half = Vector2(5, 6), lie = 90.0, stick = INF, big = false, hops = 1, hit = 0, rest = false, bleed = -99.0, near = -1.0}
	var past := {at = Vector2(sim.stage.floor_right / SUB + 20, floor_y - 60), v = Vector2(1, 2), turn = 0.0, spin = 9.0, half = Vector2(5, 6), lie = 90.0, stick = INF, big = false, hops = 1, hit = 0, rest = false, bleed = -99.0, near = -1.0}
	show._show = {who = 0, done = 2, clock = 0.0, chunks = [over, past], bits = [], drops = [], marks = [], jets = [], flown = 5}
	var ups := 0
	for k in 80:
		var fell: bool = over.v.y > 0.0
		show._fly(sim, 1.0)
		ups += int(fell and over.v.y < 0.0)
	assert_eq(ups, 1)
	assert_true(over.rest and not past.rest)
	assert_almost_eq(over.at.y, floor_y - 5.0, 1.1, "on the floor")
	assert_gt(past.at.y, floor_y)
	sim.stage.platforms.append(Vector3i(100, 150, 90) * SUB)
	for k in 500:
		show._drop(Vector2.ZERO, Vector2.ZERO, k)
		show._mark(sim, Vector2(80, 90), 0.0, false, k)
		show._mark(sim, Vector2(80, 30), 0.0, false, k)  # over nothing: no puddle
	assert_eq([show._show.drops.size(), show._show.marks.size()], [Finisher.MOST_DROPS, Finisher.MOST_MARKS], "never more")
	assert_true(show._show.marks.all(func(m: Dictionary) -> bool: return m.at == Vector2(107, 90)), "on the platform")
	show._show = {}
	show.free()


## Forty fights of two CPUs to their last blow, with the burst and without: from one frame to the next the view is never thrown, tipped or moved far.
func test_the_picture_never_jumps_at_the_last_blow() -> void:
	var all: PackedStringArray = Sim.fighter_list()
	var most := {throw = 0.0, tip = 0.0, edge = 0.0}
	var closed := [999, 0]  # frames the close-up was on
	var unseen := 0
	var blows := 0
	var bursts := 0
	for k in 40:
		var sim := Sim.new(2, 100 + k, 1, Tuning.new(), null, PackedStringArray([all[k % all.size()], all[(k * 5 + 3) % all.size()]]), "")
		sim.start_left = 0
		for f: Fighter in sim.fighters:
			f.percent = 110000
			f.invuln = 0
		var fx: Effects = add_child_autofree(Effects.new())
		fx.names = sim.fighter_names
		fx.stage = sim.stage
		var show: Finisher = add_child_autofree(Finisher.new())
		show.fx = fx
		var cam := FightCamera.new()
		cam.show = show
		cam.reset(sim)
		Finisher.force = k % 2 == 0
		var was_throw := Vector2.ZERO
		var was_tip := 0.0
		var on := 0
		var over := 0
		while over < 90 and sim.frame < 1800:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT)]) if sim.winner() == -1 else PackedInt32Array([0, 0]))
			show.step(sim.events, sim, FightCamera.OFFLINE, func(n: int) -> PackedInt64Array: return sim.save_state() if n == sim.frame else PackedInt64Array(), func(_i: int, node: FramePlayer) -> void: node.set_light({}))
			show.place(sim)
			var was: Rect2 = cam.view
			cam.follow(sim)
			fx.view = cam.view
			most.throw = maxf(most.throw, show.jerk(sim).distance_to(was_throw))
			most.tip = maxf(most.tip, absf(show.tilt(sim) - was_tip))
			was_throw = show.jerk(sim)
			was_tip = show.tilt(sim)
			if FightCamera.finishing(sim):
				on += 1
			else:
				var step: Vector2 = (was.position - cam.view.position).abs().max((was.end - cam.view.end).abs())
				most.edge = maxf(most.edge, maxf(step.x, step.y))
				if on > 0 and show._show.is_empty() and FightCamera._shown(sim, sim.finish_target) and not cam.view.grow(4.0).has_point(cam._centre(sim, sim.finish_target)):
					unseen += 1
			over += int(sim.winner() != -1)
		if on > 0:
			blows += 1
			bursts += int(show._burst_at >= 0)
			closed = [mini(closed[0], on), maxi(closed[1], on)]
	Finisher.force = false
	gut.p("LAST BLOWS %d, %d burst, most %s, close-up %s frames, %d frames out of view" % [blows, bursts, most, closed, unseen])
	assert_gt(bursts, 5)
	assert_gt(blows - bursts, 2, "and some without")
	assert_lt(most.throw, 3.0, "world px")
	assert_lt(most.tip, Finisher.TILT * 0.15, "radians")
	assert_lt(most.edge, FightCamera.FINISH_MOST + 0.1, "world px")


## The release at full speed, after a hard blow faster and without the slow beat a soft one has; the whole at most 2.5 s with the freeze.
func test_the_time_it_takes() -> void:
	var soft: float = Finisher.POWER.x
	var hard: float = Finisher.POWER.y
	assert_eq(Finisher.clock(1, soft) - Finisher.clock(0, soft), 1.0)
	assert_eq(Finisher.clock(Finisher.SLOW_FROM + 1, soft) - Finisher.clock(Finisher.SLOW_FROM, soft), Finisher.PACE)
	assert_eq(Finisher.clock(1, hard) - Finisher.clock(0, hard), 1.0 + Finisher.RUSH)
	for from: int in [Finisher.POOF, Finisher.SLOW_FROM, 59]:
		assert_eq(Finisher.clock(from + 1, hard) - Finisher.clock(from, hard), 1.0)
	assert_lte(Sim.FINISH_FREEZE + Finisher._hold(Finisher.POWER.y, true) + Finisher.BURST + Finisher.TEAR, 150)
	for kind: String in Finisher.WAYS:
		assert_eq(Finisher.WAYS[kind].size(), 3)


## The harder the blow, the longer the hold, the faster and farther the pieces, the less slow beat; a spike counts for more.
func test_a_hard_blow_bursts_faster() -> void:
	var soft: float = Finisher.power({kb = 80, angle = 4000}, false)
	var smash: float = Finisher.power({kb = 170, angle = 4000}, false)
	var spike: float = Finisher.power({kb = 170, angle = 27000}, false)
	assert_true(soft < smash and smash < spike)
	assert_eq(Finisher.power({kb = 170, angle = 4000}, true), spike)
	assert_lt(Finisher._hold(soft, false), Finisher._hold(spike, false))
	assert_eq([Finisher._hold(soft, true), Finisher._slow(spike)], [0, 0.0])
	assert_gt(Finisher._slow(soft), 2.0)
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	var floor_y: float = sim.stage.floor_y / float(SUB)
	var far: Array[float] = []
	for hard: float in [soft, smash, spike]:
		var show := Finisher.new()
		show.fx = autofree(Effects.new())
		show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
		show._show = {who = 1, by = 0, at = Vector2(240, floor_y - 80.0), way = Vector2.from_angle(-0.7), flat = -1, torn = false, across = true, power = hard, kb = 140.0 * hard, seed = 7, face = 1.0,
			own = Finisher.drawn().huscarl, done = 2, clock = 0.0, flown = 0, chunks = [], bits = [], drops = [], sprays = [], marks = [], jets = []}
		show._part(sim)
		var out: Vector2 = show._show.chunks[0].at
		for _n in 3:
			show._fly(sim, 1.0)
			show._show.flown += 1
		far.append(out.distance_to(show._show.chunks[0].at))
		show.free()
	assert_true(far[0] * 1.5 < far[1] and far[1] < far[2], str(far))


## What comes at the camera: every frame faster and bigger, out over an edge in 9 to 24 frames, the big ones never over more
## than a third of the picture and over a fifth for 5 frames at most; the short version throws less.
func test_what_comes_at_the_camera() -> void:
	Finisher.force_rush = true
	var was: int = Gore.mode
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	var floor_y: float = sim.stage.floor_y / float(SUB)
	var counts: Array = []
	for mode: int in [Gore.FULL, Gore.LIGHT]:
		Gore.mode = mode
		for who: String in ["knight", "huscarl", "jaguar", "celtic_champion", "pirate"]:
			for hard: float in [Finisher.POWER.x, Finisher.POWER.y]:
				for one_seed in 4:
					var show := Finisher.new()
					show.fx = autofree(Effects.new())
					show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
					show.fx.view = Rect2(100, floor_y - 170, 300, 169) if one_seed % 2 else Effects.SCREEN
					show._show = {who = 1, by = 0, at = Vector2(240, floor_y - 30.0), way = Vector2.from_angle(-0.7), flat = -1, torn = false, across = true, power = hard, kb = 140.0 * hard, seed = one_seed, face = 1.0,
						own = Finisher.drawn()[who], done = 2, clock = 0.0, flown = 0, chunks = [], bits = [], drops = [], sprays = [], marks = [], jets = []}
					show._part(sim)
					var things: Array = show._rush.things
					var big: Array = things.filter(func(t: Dictionary) -> bool: return t.drawn)
					counts.append([things.size(), big.size()])
					var wide := 0
					for n in 24:
						var before: Array = things.map(func(t: Dictionary) -> float: return t.size)
						var grew: Array = things.map(func(t: Dictionary) -> float: return t.get("grew", 0.0))
						show._fly(sim, 1.0)
						show._show.flown += 1
						var most := 0.0
						for k in things.size():
							var t: Dictionary = things[k]
							if t.gone:
								continue
							t.grew = t.size - before[k]
							assert_gt(t.grew, grew[k], "it never slows down")
							var half: Vector2 = Vector2.ONE * t.half.length() * 0.8 * t.size
							most = maxf(most, Rect2(t.at - half, half * 2.0).intersection(show.fx.view).get_area() / show.fx.view.get_area())
						assert_lt(most, 0.34, who)
						wide += int(most > 0.2)
						assert_true(n > 8 or big.all(func(t: Dictionary) -> bool: return not t.gone), "not gone at once")
					assert_lte(wide, 5, who)
					assert_true(things.all(func(t: Dictionary) -> bool: return t.gone), "all are past")
					show.free()
	Gore.mode = was
	for k in counts.size():
		assert_eq(counts[k][0] - counts[k][1], Finisher.NEAR if k < counts.size() / 2 else Finisher.FEW_NEAR)
		assert_between(counts[k][1], 1 if k < counts.size() / 2 else 0, 2 if k < counts.size() / 2 else 1)
	Finisher.force_rush = false


## Most blows send nothing at the camera: then as many pieces and as much blood fly in the arena, for no more drawing, and the two biggest pieces part.
func test_most_blows_send_nothing_at_the_camera() -> void:
	var was: int = Gore.mode
	Gore.mode = Gore.FULL
	var yes := 0
	for k in 4000:
		yes += int(Finisher.rushes(hash([k, 600])))
	assert_almost_eq(yes / 40.0, float(Finisher.drawn().chance.rush), 4.0, "as often as finish.json says")
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	var seen := {}
	var dear := {true: 0, false: 0}  # the most drawn in one picture
	var red := {true: 0, false: 0}
	var wet := {pieces = 0, usec = 0}  # the liquid: its squares, all in one draw, and the dearest frame
	var stay := 0
	var of := 0
	for one_seed in 24:
		var show := Finisher.new()
		show.fx = autofree(Effects.new())
		show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
		show.fx.view = Effects.SCREEN
		var own: Dictionary = Finisher.drawn().huscarl
		show._show = {who = 1, by = 0, at = Vector2(240, sim.stage.floor_y / SUB - 30.0), way = Vector2.from_angle(-0.7), flat = -1, torn = false, across = true, power = 1.0, kb = 140.0, seed = one_seed, face = 1.0,
			own = own, done = 2, clock = 0.0, flown = 0, chunks = [], bits = [], drops = [], sprays = [], marks = [], jets = []}
		show._part(sim)
		var rush: bool = Finisher.rushes(one_seed)
		seen[rush] = true
		assert_eq(show._show.chunks.size(), own.chunks.size(), "no piece is missing")
		assert_eq(show._show.chunks.filter(func(c: Dictionary) -> bool: return c.near >= 0.0).size() > 0, rush)
		assert_eq(show._rush.things.is_empty(), not rush)
		assert_true(show._liquid.alive > 100 and not show._rush.drops.is_empty() and not show._show.bits.is_empty() and not show._show.drops.is_empty(), "blood, guts and drops")
		assert_eq(show._show.bits.size() + show._rush.things.filter(func(t: Dictionary) -> bool: return not t.drawn).size(), Finisher.BITS, "as many small ones")
		if not rush:
			var big: Array = show._show.chunks.duplicate()
			big.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.half.x * a.half.y > b.half.x * b.half.y)
			assert_lt(big[0].v.x * big[1].v.x, 0.0, "to different sides")
		for _n in 24:
			show._fly(sim, 1.0)
			show._show.flown += 1
			assert_true(rush or show._rush.drops.all(func(d: Dictionary) -> bool: return d.z == 1.0), "nothing comes nearer")
			var blood: int = show._rush.drops.size() + show._show.drops.size()
			red[rush] = maxi(red[rush], blood)
			var since: int = Time.get_ticks_usec()
			show._liquid.step(sim.stage, 0.0)
			var wets: int = show._liquid.mesh()[0].size() / 4
			wet.pieces = maxi(wet.pieces, wets)
			wet.usec = maxi(wet.usec, Time.get_ticks_usec() - since)
			assert_lte(show._liquid.alive, Liquid.MOST)
			var hang: int = show._rush.ropes.reduce(func(sum: int, r: Dictionary) -> int: return sum + 7 * GoreRush.stamps(r).size() / 2, 0)
			dear[rush] = maxi(dear[rush], wets + hang + blood + show._show.bits.size() + show._rush.things.filter(func(t: Dictionary) -> bool: return not t.gone).size() * (1 + GoreRush.GHOSTS.size()))
		for _n in 0 if rush else Finisher.BURST - 24:
			show._fly(sim, 1.0)
			show._show.flown += 1
		stay += 0 if rush else show._show.chunks.filter(func(c: Dictionary) -> bool: return c.rest and c.at.y < sim.stage.floor_y / float(SUB)).size()
		of += 0 if rush else show._show.chunks.size()
		show.free()
	assert_gt(stay, of * 9 / 10, "nearly all of him lies on the deck: %d of %d" % [stay, of])
	assert_eq(seen.size(), 2, "both kinds")
	gut.p("drawn %s, blood %s, liquid %s" % [dear, red, wet])
	assert_gte(red[false], red[true])
	assert_lte(dear[false], dear[true] * 1.15)  # the strands are the same ones, now a little longer, now shorter
	assert_lt(dear[false], 2200, "no more than before the guts, the liquid with it")
	Gore.mode = was


## A gush is drawn out and tears: first one sheet, then ribbons, then drops; it comes down, splashes and is gone.
func test_the_blood_is_a_liquid() -> void:
	var stage := Stage.new()
	var blood: Liquid = autofree(Liquid.new())
	blood.gush(Vector2(240, stage.floor_y / float(SUB) - 40.0), Vector2.from_angle(-0.6), 14.0, 0.6, 4, 9, 2.5, 3.0)
	var links := func() -> int: return Array(blood.up).filter(func(k: int) -> bool: return k >= 0).size()
	var sheets := func() -> int: return Array(blood.beside).filter(func(k: int) -> bool: return k >= 0).size()
	assert_eq([blood.alive, links.call(), sheets.call()], [36, 32, 27])
	var way := 0.0
	for one: Vector2 in blood.v:
		way += one.x
	assert_gt(way, 0.0, "the way it was struck")
	var landed := 0
	var whole := 32
	for t in 90:
		landed += blood.step(stage, 1.0).size()
		assert_lte(links.call(), whole, "what is torn stays torn")
		whole = links.call()
		assert_eq(blood.mesh()[0].size(), blood.mesh()[1].size())
		if t == 3:
			assert_gt(whole, 6, "still ribbons, though two alone let go early")
	assert_gt(landed, 25)
	assert_eq([blood.alive, blood.p.size()], [0, 0])
	blood.few = true
	for k in 900:
		blood.add(Vector2.ZERO, Vector2.ZERO, 1.0)
	assert_eq(blood.alive, Liquid.FEW, "never more")


## Before he bursts he is torn the way the blow goes: the flesh between his two parts is drawn longer every frame, and bleeds.
func test_the_tear() -> void:
	var far: Array[float] = []
	var seen := {drops = 0}
	_play(2, MatchRules.new(), 200, func(_sim: Sim, show: Finisher) -> void:
		if show.has(1) and show._show.has("off") and show._show.chunks.is_empty():
			far.append(show._show.off[0].dot(show._show.way))
			seen.drops = maxi(seen.drops, show._show.drops.size())
			assert_eq(show._rush.strands.size(), Finisher.FAT.size())
			assert_true(show._shown >= 0 and StageView.wave.is_empty())
		elif show.has(1) and not show._show.chunks.is_empty() and not seen.has("wave"):
			seen.wave = show.wave(_sim))
	assert_eq(far.size(), Finisher.TEAR)
	assert_gt(far[0], 5.0, "at once")
	for k in range(1, far.size()):
		assert_gt(far[k] - far[k - 1], 2.0, "and on")
	assert_gt(seen.drops, 10)
	assert_between(int(seen.get("wave", {}).get("age", 99)), 0, 1, "the wave starts with the burst")


## Only his arms, broken small, and his weapon can be told; the rest is guts, all from one picture.
func test_nothing_of_his_clothes_is_left() -> void:
	for who: String in FIGHTERS:
		if not Finisher.drawn().has(who):
			continue
		var own: Dictionary = Finisher.drawn()[who]
		var drawn: Image = (load(Finisher.PATH + own.file) as Texture2D).get_image()
		assert_between(own.chunks.size(), 6, 7, who)
		for k: int in own.chunks.size():
			var c: Array = own.chunks[k]
			assert_true(k == own.get("weapon", [-1])[0] or c[2] * c[3] < 2000, "%s %d is small" % [who, k])
			assert_false(drawn.get_region(Rect2i(c[0], c[1], c[2], c[3])).is_invisible(), "%s %d" % [who, k])
	var all: Image = (load(Finisher.PATH + "guts.png") as Texture2D).get_image()
	assert_between(Finisher.GUTS.size(), 25, 45)
	for c: Array in Finisher.GUTS + GoreRush.GUT.map(func(g: Array) -> Array: return g[0]) + GoreRush.GUT.map(func(g: Array) -> Array: return g[1]):
		assert_true(Rect2i(Vector2i.ZERO, all.get_size()).encloses(Rect2i(c[0], c[1], c[2], c[3])))
		assert_false(all.get_region(Rect2i(c[0], c[1], c[2], c[3])).is_invisible())


## Three of four pieces go the way he was struck, and lie ahead of where he stood; from above they go out to both sides.
func test_the_blow_flings_him() -> void:
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	for way: Vector2 in [Vector2.from_angle(-0.5), Vector2.from_angle(PI + 0.5), Vector2.DOWN]:
		var show := Finisher.new()
		show.fx = autofree(Effects.new())
		show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
		show._show = {who = 1, by = 0, at = Vector2(240, sim.stage.floor_y / SUB - 4.0), way = way, flat = -1, torn = false, across = true, power = 1.2, kb = 160.0, seed = 7, face = 1.0,
			own = Finisher.drawn().huscarl, done = 2, clock = 0.0, flown = 0, chunks = [], bits = [], drops = [], sprays = [], marks = [], jets = []}
		show._part(sim)
		var right: int = show._show.bits.filter(func(b: Dictionary) -> bool: return b.v.x > 0.0).size()
		var of: int = show._show.bits.size()
		if way.y > 0.9:
			assert_between(right, of / 4, of * 3 / 4, "both sides")
		else:
			assert_gt(right if way.x > 0.0 else of - right, of * 2 / 3, "ahead")
		show.free()


## The wound is on him in whatever drawing he is struck: each hurt one of everybody has its waist.
func test_every_hurt_drawing_has_its_waist() -> void:
	for who: String in FIGHTERS:
		if not Finisher.drawn().has(who):
			continue
		var anims: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who])).anims
		for anim: String in anims:
			if anim in ["hit", "tumble"] or anim.begins_with("hurt"):
				var rows: Array = Finisher.drawn()[who].waist.get(anim, [])
				assert_eq(rows.size(), anims[anim].rects.size(), "%s %s: run tools/art/fx/waist.py again" % [who, anim])
				for w: Array in rows:
					assert_true(absf(w[0]) < 40.0 and w[1] > 0.0 and w[3] > 0.0)


## A flung gut is drawn long in the air, comes down on the deck and lies still.
func test_the_guts_whip_and_lie() -> void:
	var stage := Stage.new()
	var rush: GoreRush = autofree(GoreRush.new())
	var floor_y: float = stage.floor_y / float(SUB)
	rush.fling(Vector2(240, floor_y - 40.0), Vector2(6, -5), 7.0, 0, 1)
	var r: Dictionary = rush.ropes[0]
	var most := 0.0
	for _n in 200:
		rush.whip(stage, 1.0)
		most = maxf(most, r.p[0].distance_to(r.p[GoreRush.LINKS - 1]))
	assert_gt(most, 30.0, "drawn long")
	assert_true(r.rest)
	for at: Vector2 in r.p:
		assert_almost_eq(at.y, floor_y, 3.0)
	assert_lt(GoreRush.stamps(r).size(), 200)
	rush.fling(Vector2(stage.floor_right / float(SUB) + 60.0, floor_y), Vector2(6, -5), 7.0, 0, 1)
	for _n in 200:
		rush.whip(stage, 1.0)
	assert_true(rush.ropes[1].rest, "one that misses the deck is not drawn for ever")


## The shockwave pushes what is loose on the map off as it passes, and lets it come back; without one nothing moves.
func test_the_wave_moves_the_map_and_lets_go() -> void:
	StageView.wave = {}
	assert_eq([StageView.shoved(Vector2(100, 0)), StageView.stirred(20.0)], [Vector2.ZERO, 0.0])
	var most := 0.0
	var last := Vector2.ZERO
	for n in ShockWave.STIRS:
		StageView.wave = {at = Vector2.ZERO, way = Vector2.RIGHT, age = n, size = 1.0}
		var now: Vector2 = StageView.shoved(Vector2(100, 0))
		assert_lt(now.distance_to(last), 8.0, "it never jumps")
		most = maxf(most, now.x)
		last = now
		if n < 2:
			assert_eq(now, Vector2.ZERO, "the front is not there yet")
	assert_between(most, 10.0, 30.0)
	assert_lt(last.length(), 0.5)
	assert_lt(absf(StageView.stirred(20.0)), 0.5)
	StageView.wave = {}


## With the blood off nobody bursts, and the wave comes alone, where he goes over the line.
func test_the_wave_without_blood() -> void:
	var was: int = Gore.mode
	Gore.mode = Gore.OFF
	var seen := []
	var trails := []
	_play(2, MatchRules.new(), 260, func(sim: Sim, show: Finisher) -> void:
		assert_true(show._show.is_empty())
		if sim.finish_frame >= 0 and sim.frame - sim.finish_frame in [4, 20, 40]:
			trails.append(show.trail(0, sim))
		if not show.wave(sim).is_empty():
			seen.append(show.wave(sim)))
	assert_eq(trails, [0.0, 0.0, 0.0], "his trail is out in the hold without blood too")
	assert_eq(seen.size(), ShockWave.STIRS)
	assert_false(seen.is_empty() or seen[0].blood)
	assert_true(not seen.is_empty() and seen[0].size == 1.0)
	var beside := []
	var show := _play(3, MatchRules.new(), 260, func(sim: Sim, one: Finisher) -> void:
		beside.append(one.wave(sim).get("size", 0.6)))
	assert_eq([beside.min(), beside.max(), show._bare.get("size")], [0.6, 0.6, 0.6], "a small one while others fight on")
	show._grip = 3
	show._blow = {who = 1}
	var none: Array[Dictionary] = []
	show.step(none, null, 0, Callable(), Callable())
	assert_eq([show._grip, show._blow], [-1, {}], "switched off in the freeze: no dark left")
	Gore.mode = was


## A fighter without drawings cut across the waist is cut down the middle by such a blow.
func test_every_cut_has_its_drawings() -> void:
	for who: String in FIGHTERS:
		if not Finisher.drawn().has(who):
			continue
		var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", who]), "")
		for across: bool in [true, false]:
			var show: Finisher = add_child_autofree(Finisher.new())
			show.fx = autofree(Effects.new())
			show.fx.names = PackedStringArray(["knight", who])
			show._blow = {who = 1, by = 0, across = across, power = 1.0, seed = 7}
			show._begin(sim, 0, 0, func(_i: int, _n: FramePlayer) -> void: pass)
			var own: Dictionary = show._show.own
			assert_eq(own.get("across" if show._show.across else "down", []).size() >= 2, true, "%s, across %s" % [who, across])
			assert_eq(show._show.across, across and own.has("across"), who)


func test_the_switch_is_kept() -> void:
	var was: Array = [Finisher.on, Finisher.path]
	Finisher.path = "user://test_finisher.cfg"
	Finisher.set_on(false)
	Finisher.on = true
	Finisher._loaded = false
	Finisher.load_saved()
	assert_false(Finisher.on)
	DirAccess.remove_absolute(Finisher.path)
	Finisher.path = was[1]
	Finisher.on = was[0]


func test_a_won_match_lets_the_spark_burn_out() -> void:
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	sim.fighters[0].hitlag = 5  # the sim stops with it
	var fx: Effects = autofree(Effects.new())
	assert_true(fx._frozen(0, sim.fighters))
	fx.over = 1
	assert_false(fx._frozen(0, sim.fighters))


## His pictures are read one a call, before the fight, each once; a fighter without any reads none.
func test_the_pictures_are_read_ahead() -> void:
	Finisher._art = {}
	for who: String in Finisher.drawn():
		if who == "chance":
			continue
		var n := 0
		while Finisher.warm_next(who):
			n += 1
		assert_between(n, 1, 5, who)  # the Ronin has only his own sheet; the guts and the winner's blood are everybody's, read once
		assert_not_null(Finisher._art.get(Finisher.drawn()[who].file), who)
	assert_false(Finisher.warm_next("gladiator"))


## The puddles: on every stage each lies whole on the drawn deck, drops all over its depth, at most two drip over the edge.
func test_the_puddles_lie_on_the_deck() -> void:
	var sheets: Dictionary = Effects.load_sheets("res://art/fx/")
	var sizes: Array = sheets.gore_puddles.sizes
	assert_eq([int(sheets.gore_puddles.frames), int(sheets.gore_puddles.rows)], [sizes.size(), FloorBlood.STEPS])
	for id: String in Stage.DECKS.keys() + ["swamp"]:
		var stage := Stage.new(id)
		var deck: Array = FloorBlood.DECK.get(id, FloorBlood.EDGE)
		var blood := FloorBlood.new()
		for k in 60:
			var x: float = lerpf(stage.floor_left, stage.floor_right, k / 59.0) / SUB
			blood.stain(stage, sheets, Vector2(x, stage.floor_y / float(SUB)), FloorBlood.deep(id, k), k % 6 == 0, k)
		var rows := {}
		for g: Dictionary in blood._growing:
			var mid: Vector2i = g.to + Vector2i(sheets.gore_puddles.anchor)
			var size := Vector2(sizes[g.cell][0], sizes[g.cell][1])
			rows[mid.y] = true
			assert_true(mid.y - int(size.y / 2) >= 0 and mid.y + int(size.y / 2) <= blood._rows, "%s: %s of %d rows" % [id, mid, blood._rows])
			var back: float = maxf(-deck[0] - (mid.y - size.y / 2.0) * FloorBlood.TEXEL, 0.0)  # art px behind the line, where the deck is narrower
			assert_true((mid.x - size.x / 2.0) * FloorBlood.TEXEL >= back and (blood._view.size.x - mid.x - size.x / 2.0) * FloorBlood.TEXEL >= back, "%s: not over its side" % id)
		assert_gt(rows.size(), 1 if id == "swamp" else 5, id)
		assert_lte(blood._drips.size(), FloorBlood.MOST_DRIPS)
		blood.free()
