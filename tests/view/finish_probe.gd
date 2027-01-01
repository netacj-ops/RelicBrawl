extends GutTest
## Measuring only, not for merging: many last blows; what the view, the freeze and the promised end do.

const SUB := Fighter.SUB
const MOST := 20.0
var found := {}  # kind -> [how often, the first ones]
var big: Array = []  # view steps: [world px, what]
var sums := {}


func part() -> int:
	return 0


func note(kind: String, what: String) -> void:
	var r: Array = found.get_or_add(kind, [0, []])
	r[0] += 1
	if r[1].size() < 14:
		r[1].append(what)


func add(k: String, n := 1) -> void:
	sums[k] = int(sums.get(k, 0)) + n


func tell(what: String) -> void:
	big.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("FOUND %s sums %s" % [what, JSON.stringify(sums)])
	for b: Array in big.slice(0, 14):
		print("FOUND step %.1f %s" % b)
	for kind: String in found:
		print("FOUND %s: %d times" % [kind, found[kind][0]])
		for one: String in found[kind][1]:
			print("FOUND    " + one)


## One screen's view of a fight.
class Eye:
	var sim: Sim
	var show: Finisher
	var decisive: Decisive
	var camera := FightCamera.new()
	var fx: Effects
	var t: Node
	var name := ""
	var promised := -1
	var opened := -1
	var still := 0
	var was: Array = []
	var out := 0
	var last_hit := ""
	var held := 0
	var saw := -1
	var base_by := ""
	var others := {live = load("res://tests/view/probe_cam_live.gd").new(), master = load("res://tests/view/probe_cam_master.gd").new(), uncapped = load("res://tests/view/probe_cam_uncapped.gd").new()}
	var away := {}
	var rough := {}

	func _init(test: Node, s: Sim, stage_id: String, says: String) -> void:
		t = test
		sim = s
		name = says
		fx = t.add_child_autofree(Effects.new())
		fx.names = s.fighter_names
		fx.stage = s.stage
		fx.ground = stage_id
		show = t.add_child_autofree(Finisher.new())
		show.fx = fx
		decisive = t.add_child_autofree(Decisive.new())
		decisive.fx = fx
		camera.show = show
		camera.span = StageView.span(stage_id)
		camera.reset(s)
		for c in others.values():
			c.show = show
			c.span = camera.span
			c.reset(s)

	## The same kill through the live camera, master's, and this one without its cap: steps after the close-up, and frames he flies unseen.
	func _compare(before: Rect2, confirmed: int) -> void:
		var near: bool = FightCamera.finishing(sim, confirmed)
		var now: bool = sim.finish_frame >= 0 and sim.frame - sim.finish_frame < 110 and not near
		for c: String in ["fixed"] + others.keys():
			var a: Rect2 = before
			var b: Rect2 = camera.view
			if c != "fixed":
				a = others[c].view
				others[c].confirmed = confirmed
				others[c].follow(sim)
				b = others[c].view
			if not now:
				continue
			var d: Vector2 = (a.position - b.position).abs().max((a.end - b.end).abs())
			var far: float = maxf(d.x, d.y)
			t.sums["%s most" % c] = maxi(int(t.sums.get("%s most" % c, 0)), int(far))
			for over: int in [20, 50, 100]:
				if far > over:
					t.add("%s over %d" % [c, over])
			if far > 50 and rough.get(c, -1) != sim.finish_frame:
				rough[c] = sim.finish_frame
				t.add("%s kills with a leap" % c)
			var v: int = sim.finish_target
			if FightCamera._shown(sim, v) and not show.has(v) and not b.grow(4).has_point(camera._centre(sim, v)):
				t.add("%s frames he is unseen" % c)
				if away.get(c, -1) != sim.finish_frame:
					away[c] = sim.finish_frame
					t.add("%s kills he is unseen in" % c)

	func step(events: Array[Dictionary], sure: Array[Dictionary], confirmed: int, state_of: Callable) -> void:
		for e in sure:
			if e.type in ["hit", "throw"] and int(e.kb) > 0:
				var by: Fighter = sim.fighters[int(e.attacker)]
				var mv: Moves.Move = LineRow.moves(e, int(e.attacker), sim).get_move(int(e.get("move", by.move)))
				last_hit = "%s/%s f%d kb%d at%d%s" % [sim.who(int(e.attacker)), mv.name if mv != null else "throw", int(e.get("f", sim.frame - 1)), int(e.kb), int(e.angle) / 100, "" if int(e.get("horn", -1)) < 0 else " ghost"]
				if not show._show.is_empty() and show._show.who == int(e.target) and show._show.sure and sim.winner() == -1:
					t.note("struck while shown in pieces", "%s now %s" % [name, last_hit])
		var had: bool = not show._show.is_empty()
		var had_open: int = int(show._show.get("open", -1))
		show.step(sure, sim, confirmed, state_of, func(_i: int, node: FramePlayer) -> void: node.set_light({}))
		if had and show._show.is_empty():
			t.note("taken back", "%s, %d frames after it was seen, %s" % [name, sim.frame - opened, last_hit])
		decisive.step(events, sim)
		show.place(sim)
		camera.confirmed = confirmed
		var before: Rect2 = camera.view
		camera.follow(sim)
		_compare(before, confirmed)
		fx.view = camera.view
		var s: Dictionary = show._show
		if not s.is_empty() and not had:
			opened = sim.frame
			promised = -1
			t.add("shown " + ("at the line" if s.has("line") else "crushed" if s.flat >= 0 else "cut"))
			base_by = last_hit
		if not s.is_empty() and s.sure and promised < 0 and not s.has("line"):
			promised = int(s.open) + int(s.burst)
		if promised >= 0 and sim.winner() == -1 and sim.frame == maxi(promised, opened) + 12:
			var f: Fighter = sim.fighters[s.who] if not s.is_empty() else null
			t.note("PROMISE BROKEN: unseen, the fight goes on", "%s, by %s, then %s, now %s" % [name, base_by, last_hit, [f.state, f.x / SUB, f.y / SUB, f.lives, f.stun] if f != null else "gone"])
		var phase: String = "close-up" if FightCamera.finishing(sim, confirmed) else "line" if show.stays() else "show" if show.middle() != Vector2.INF else "after" if sim.finish_frame >= 0 and sim.frame - sim.finish_frame < 110 else "win" if sim.winner() >= 0 else "calm"
		var d: Vector2 = (before.position - camera.view.position).abs().max((before.end - camera.view.end).abs())
		var far: float = maxf(d.x, d.y)
		t.sums["most " + phase] = maxi(int(t.sums.get("most " + phase, 0)), int(far))
		if far > MOST:
			t.add("over 20 px " + phase)
			t.big.append([far, "%s f%d %s %d frames after the blow, width %d to %d, %s" % [name, sim.frame, phase, sim.frame - sim.finish_frame if sim.finish_frame >= 0 else -1, before.size.x, camera.view.size.x, last_hit]])
			if t.big.size() > 400:
				t.big.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
				t.big.resize(100)
		if phase == "close-up" and saw != sim.finish_frame:
			saw = sim.finish_frame
			t.add("close-ups")
			if sim.frame - sim.finish_frame > 2:
				t.note("close-up late", "%s %d frames after the blow, %d left of the hold" % [name, sim.frame - sim.finish_frame, sim.finish_hold])
		# the picture stands: nobody moves
		var now: Array = sim.fighters.map(func(f: Fighter) -> Array: return [f.x, f.y, f.state, f.state_frame])
		still = still + 1 if (sim.finish_hold > 0 or sim.fighters.any(func(f: Fighter) -> bool: return f.hitlag > 0)) and now == was and sim.winner() == -1 and sim.start_left == 0 else 0
		was = now
		t.sums["longest stand"] = maxi(int(t.sums.get("longest stand", 0)), still)
		if still == 56:
			t.note("stands over 55 frames", "%s, %s" % [name, last_hit])
		# who fights on is out of the picture
		var gone := false
		for i in sim.fighters.size():
			if sim.winner() == -1 and sim.fighters[i].lives > 0 and FightCamera._shown(sim, i) and not show.has(i) and not camera.view.grow(4).has_point(camera._centre(sim, i)):
				gone = true
		out = out + 1 if gone else 0
		if out == 12:
			t.note("out of the picture 12 frames", "%s f%d %s view %s, %s" % [name, sim.frame, phase, camera.view, last_hit])
		if show.middle() != Vector2.INF and not camera.view.grow(10).has_point(show.middle()):
			t.add("frames the show is out of the picture, " + phase)
			if sim.frame - opened in [12, 20]:
				t.note("show out of the picture", "%s %d frames on, at %s, view %s, %s" % [name, sim.frame - opened, show.middle(), camera.view, last_hit])
		held = held + 1 if not s.is_empty() and show.holds(s.who, sim) and sim.finish_hold == 0 else 0
		t.sums["longest hold by the show"] = maxi(int(t.sums.get("longest hold by the show", 0)), held)


func _fight(k: int, players: int, rules: MatchRules, percent: int) -> Dictionary:
	var all: Array = Array(Sim.fighter_list())
	var n: int = all.size()
	var who := PackedStringArray()
	for i in players:
		who.append(all[(k * (1 if i == 0 else 0) + (k / n + 1) * (i + (k if i > 0 else 0)) + i) % n])
	var stage: String = StageView.IDS[(k * 7 + k / n) % StageView.IDS.size()]
	var sim := Sim.new(players, 100 + k, 2, Tuning.new(), null, who, stage, 0, rules)
	sim.start_left = 0
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.invuln = 0
		if rules.mode != MatchRules.Mode.STAMINA:
			f.lives = 1
			f.percent = (percent + (k * 13 + i * 29) % 60) * 1000
	return {sim = sim, stage = stage, name = "#%d %s on %s" % [k, " v ".join(who), stage]}


func _offline(k: int, players: int, rules: MatchRules, percent := 95) -> void:
	var got := _fight(k, players, rules, percent)
	var sim: Sim = got.sim
	var eye := Eye.new(self, sim, got.stage, got.name)
	var inputs := PackedInt32Array()
	inputs.resize(players)
	var after := 0
	for n in 2400:
		for i in players:
			inputs[i] = Bot.think(sim, i, Bot.Mode.FIGHT, 9) if sim.winner() == -1 else InputFrame.NEUTRAL
		sim.step(inputs)
		eye.step(sim.events, sim.events, FightCamera.OFFLINE, func(f: int) -> PackedInt64Array: return sim.save_state() if f == sim.frame else PackedInt64Array())
		if sim.winner() != -1:
			after += 1
			if after > 90:
				break
	add("fights")
	add("won" if sim.winner() >= 0 else "open")
	eye.fx.queue_free()
	eye.show.queue_free()
	eye.decisive.queue_free()


func before_all() -> void:
	Finisher._loaded = true
	Finisher.on = true
	Gore._loaded = true
	Gore.mode = Gore.FULL
	Finisher.force = true


func after_all() -> void:
	Finisher.force = false
	Decisive.force = false
