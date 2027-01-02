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


func test_both_screens_roll_the_same_online() -> void:
	var smash: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var shown := 0
	var split := 0  # blows whose first guess would have rolled the other way
	const FIGHTS := 16
	for k in FIGHTS:
		var press := func(i: int, f: int) -> int: return (smash if f >= 12 and f < 15 else InputFrame.NEUTRAL) if i == 0 else InputFrame.pack(0, -30 if ((f + k) / 3) % 2 == 0 else 0, 0)  # he walks up to him, on and off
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
	assert_eq("", "x", "FIN 30: split %d shown %d" % [split, shown])
	gut.p("%d of %d shown, %d guesses rolled the other way" % [shown, FIGHTS, split])


## A blow heard 8 frames late, his KO already past, each alone and both at once: on his second-last life nothing is shown, whatever he
## has left by now; on his last the show opens where he was struck, as on a screen that heard it in time, not at the line.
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
