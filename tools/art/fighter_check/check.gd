extends SceneTree
## Fighter check (docs/pipeline/NEW_FIGHTER.md, step "balance"): one fighter's move data against another fighter.
## The file against the sword bands and timings.json, each hitbox's reach, KO % and safety on hit and on shield, the
## jab chain, the short-hop aerials, and CPU matches. check.py runs it in a scratch copy of the game whose Sim reads
## each fighter's own moves and weight. Prints a markdown report; the last line is "CHECK OK" or "CHECK FAILED n".

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const HALF := 7      # px: half the standing hurtbox's width (Fighter.HURT_STAND's radius)
const CENTRE := 240  # px: the stage's centre, where MVP §10 measures KO %
const FLOOR := 200
const PERCENTS: Array[int] = [0, 30, 60, 100, 150]
const AIR_PRESS := {"nair": InputFrame.C_NONE, "fair": InputFrame.C_RIGHT, "bair": InputFrame.C_LEFT,
	"uair": InputFrame.C_UP, "dair": InputFrame.C_DOWN}
const SHORT_HOPS := [["nair", 0, 0], ["nair", 0, 20], ["nair", 0, -20], ["fair", 64, 10], ["fair", 64, 25],
	["fair", 64, 40], ["bair", -64, -15], ["bair", -64, -25], ["bair", -64, -40]]  # MVP §10 target 2's cases


class Def:
	var name: String
	var cls: String
	var moves: Moves
	var t: Tuning
	var jab_from: int   # jab1's first hitbox frame
	var jab_reach: int  # px: jab1's far edge + 5, the distance test_content.gd's K walks from (36 for the Gladiator)
	var air_from := 99  # his fastest aerial's first hitbox frame (5, the Gladiator's nair: test_content.gd's K of 6 in the air)
	var tip_from := 0   # px: the spacing CPU's band (0 = it has no tip)
	var tip_to := 0


var failed := 0


func _init() -> void:
	var names := PackedStringArray()
	var matches := 40
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("matches="):
			matches = int(arg.get_slice("=", 1))
		elif arg.begins_with("only="):
			only = arg.get_slice("=", 1)
		else:
			names.append(arg)
	if names.size() != 2:
		print("usage: check.gd -- <fighter> <opponent> [matches=40] [only=file|reach|ko|hit|shield|basics|matches]")
		quit(2)
		return
	var a := _def(names[0])
	var b := _def(names[1])
	if a == null or b == null:
		print("CHECK FAILED 1")
		quit(1)
		return
	print("# %s against %s\n" % [a.name.capitalize(), b.name.capitalize()])
	for pair: Array in [[a, b], [b, a]]:
		var x: Def = pair[0]
		var y: Def = pair[1]
		if only == "" or only == "file":
			_file(x)
		var bands := _reach(x, y, only == "" or only == "reach")
		if only == "" or only == "ko":
			_ko(x, y, bands)
		if only == "" or only == "hit":
			_on_hit(x, y, bands)
		if only == "" or only == "shield":
			_on_shield(x)
		if only == "" or only == "basics":
			_basics(x, y)
		_tip_band(x, bands)
	if matches > 0 and (only == "" or only == "matches"):
		_matches(a, b, matches)
	print("\nCHECK OK" if failed == 0 else "\nCHECK FAILED %d" % failed)
	quit(0 if failed == 0 else 1)


# --- the fighters ---

func _def(fighter: String) -> Def:
	var data := _json("res://content/fighters/%s.json" % fighter)
	if data.is_empty():
		print("content/fighters/%s.json is missing or not JSON." % fighter)
		return null
	var d := Def.new()
	d.name = fighter
	d.cls = str(data.get("moves", ""))
	d.moves = Moves.from_file("res://content/moves/%s.json" % d.cls)
	d.t = Tuning.from_file()
	var own: Dictionary = data.get("tuning", {})
	for key: String in own:
		d.t.set_value(StringName(key), int(own[key]))
	var problems := d.moves.errors + d.t.errors
	if not problems.is_empty() or d.moves.is_empty():
		print("%s does not load:\n  %s" % [fighter, "\n  ".join(problems)])
		return null
	var jab := d.moves.get_move(Moves.id_of("jab1"))
	d.jab_from = jab.len
	for h in jab.hitboxes:
		d.jab_from = mini(d.jab_from, h.first)
		d.jab_reach = maxi(d.jab_reach, maxi(h.x, h.x2) + h.r + 5)
	for mv in d.moves.list:
		if mv.kind == Moves.Kind.AERIAL:
			for h in mv.hitboxes:
				d.air_from = mini(d.air_from, h.first)
	return d


## A 2-fighter sim: player 0 is `a`, player 1 is `b`, each with its own moves and tuning.
func _sim(a: Def, b: Def, lives: int = 9) -> Sim:
	var sim := Sim.new(2, 1, lives, a.t, a.moves)
	for i in 2:
		var d: Def = a if i == 0 else b
		sim.fighters[i]._t = d.t
		sim.fighters[i]._moves = d.moves
	return sim


## MVP §10's set-up: the attacker d px behind the victim at victim_x (in front of him when d < 0), both facing right
## and standing.
func _fight(a: Def, b: Def, d: int, victim_x: int = 200) -> Sim:
	var sim := _sim(a, b)
	sim.fighters[0].spawn(victim_x - d, FLOOR)
	sim.fighters[1].spawn(victim_x, FLOOR)
	for f in sim.fighters:
		f.facing = 1
	for i in 10:
		_step(sim, N, N)
	return sim


## The attacker starts move `id` on the next step: set into a ground move, or put in the air (`up` px) with the press.
## Returns the input of that first step.
func _begin(sim: Sim, a: Def, id: int, up: int = 30) -> int:
	var f: Fighter = sim.fighters[0]
	var mv := a.moves.get_move(id)
	if mv.kind != Moves.Kind.AERIAL:
		f.state = S.ATTACK
		f.move = id
		f.state_frame = -1
		f.charge = 0
		f.hit_mask = 0
		return N
	var x: int = f.x / SUB
	f.spawn(x, FLOOR - up)
	f.facing = 1
	if mv.name == "nair":
		return InputFrame.pack(InputFrame.ATTACK, 0, 0)
	return InputFrame.pack(InputFrame.SMASH, 0, 0, AIR_PRESS[mv.name])


static func _step(sim: Sim, attacker: int, victim: int) -> void:
	sim.step(PackedInt32Array([attacker, victim]))


static func _victim_event(sim: Sim, type: String) -> Dictionary:
	for e in sim.events:
		if e.type == type and e.get("target", e.get("player")) == 1:
			return e
	return {}


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _fail(line: String) -> void:
	failed += 1
	print("- **FAIL** " + line)


# --- 1. the file ---

## test_content.gd's file tests, for this fighter's class: timings.json, kinds and flips, the sword bands, and
## targets 7's two smash rules. The bands are read from the test itself, so the two cannot drift apart.
func _file(a: Def) -> void:
	print("## %s: the move file (content/moves/%s.json)\n" % [a.name.capitalize(), a.cls])
	var before := failed
	var timings := _json("res://art/anims/timings.json")
	var cls: Dictionary = timings.get("classes", {}).get(a.cls, {})
	var air: Array = timings.get("air", [])
	var tc: Script = load("res://tests/core/test_content.gd")
	var consts: Dictionary = tc.get_script_constant_map() if tc != null else {}
	if not consts.has("BANDS"):
		_fail("tests/core/test_content.gd's BANDS could not be read, so the bands are not checked")
	var bands: Dictionary = consts.get("BANDS", {})
	var kinds: PackedStringArray = consts.get("KINDS", PackedStringArray())
	var flips: PackedStringArray = consts.get("FLIPS", PackedStringArray())
	if cls.is_empty():
		_fail("art/anims/timings.json has no class \"%s\"" % a.cls)
	for mv in a.moves.list:
		var want: Dictionary = cls.get(mv.name, {})
		var windows := []
		var first := mv.len
		var last := 0
		for h in mv.hitboxes:
			windows.append([h.first, h.last])
			first = mini(first, h.first)
			last = maxi(last, h.last)
		if int(want.get("len", -1)) != mv.len:
			_fail("%s: len is %d, timings.json says %s" % [mv.name, mv.len, want.get("len")])
		if _frames(windows) != _frames(want.get("active", [])):
			_fail("%s: the hitboxes are out on frames %s, timings.json's active frames are %s"
					% [mv.name, _frames(windows), _frames(want.get("active", []))])
		if int(want.get("charge", -1)) != mv.charge:
			_fail("%s: charge is %d, timings.json says %s" % [mv.name, mv.charge, want.get("charge", "none")])
		var kind: String = Moves.KIND_NAMES[mv.kind]
		if mv.id < kinds.size() and kind != kinds[mv.id]:
			_fail("%s: kind is %s, should be %s" % [mv.name, kind, kinds[mv.id]])
		if (kind == "aerial") != air.has(mv.name):
			_fail("%s: kind is %s, which timings.json's air list disagrees with" % [mv.name, kind])
		if mv.kind == Moves.Kind.SMASH and mv.iasa - last < 20:
			_fail("%s: %d frames from its last hitbox frame to iasa; a missed smash needs 20 (target 7)" % [mv.name, mv.iasa - last])
		if not bands.has(mv.name):
			continue
		var b: Array = bands[mv.name]
		_band(mv.name, "first hit (from + 1)", first + 1, b[0])
		_band(mv.name, "FAF (iasa + 1, 1 frame of slack)", mv.iasa + 1, [b[1][0] - 1, b[1][1] + 1])
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			var at := "%s hitbox %d" % [mv.name, n]
			if mv.id < flips.size() and Moves.FLIP_NAMES[h.flip] != flips[mv.id]:
				_fail("%s: flip is %s, should be %s" % [at, Moves.FLIP_NAMES[h.flip], flips[mv.id]])
			_band(at, "damage", h.damage, b[2])
			_band(at, "bkb", h.bkb, b[3])
			_band(at, "kbg", h.kbg, b[4])
			_band(at, "hitlag", h.hitlag, b[5])
			_band(at, "r", h.r, b[6])
			if not _angle_in(h.angle, b[7]):
				_fail("%s: angle %d is not one of the band's %s" % [at, h.angle, b[7]])
		if mv.kind == Moves.Kind.SMASH:
			_band(mv.name, "charge + 1", mv.charge + 1, b[8])
		if mv.kind == Moves.Kind.AERIAL:
			_band(mv.name, "landing_lag", mv.landing_lag, [7, 14])
			_band(mv.name, "autocancel_before + 1", mv.autocancel_before + 1, b[9][0])
			_band(mv.name, "autocancel_from + 1", mv.autocancel_from + 1, b[9][1])
	if failed == before:
		print("All %d moves load, agree with timings.json and sit inside the sword bands.\n" % a.moves.list.size())
	else:
		print("")


func _band(at: String, what: String, value: int, band: Array) -> void:
	if value < band[0] or value > band[1]:
		_fail("%s: %s is %d, outside the band %d to %d" % [at, what, value, band[0], band[1]])


static func _angle_in(angle: int, allowed: Array) -> bool:
	for v: Variant in allowed:
		if (v is Array and angle >= v[0] and angle <= v[1]) or ((v is int or v is float) and angle == int(v)):
			return true
	return allowed.is_empty()


static func _frames(windows: Array) -> Array:
	var seen := {}
	for w: Array in windows:
		for f in range(int(w[0]), int(w[1]) + 1):
			seen[f] = true
	var frames := seen.keys()
	frames.sort()
	return frames


# --- 2. reach ---

## For every move, the distances (px, centre to centre; behind < 0) at which each hitbox entry is the first hit on a
## standing opponent: {move id: {entry n: [lo, hi]}}. An aerial is thrown from 30 px up (dair 70).
func _reach(a: Def, b: Def, show: bool) -> Dictionary:
	var all := {}
	if show:
		print("## %s: reach on a standing %s\n" % [a.name.capitalize(), b.name.capitalize()])
		print("Distance between the two fighters' centres at the start of the move, in game px (1 px = 2 art px). "
				+ "An aerial is started 30 px above the ground (dair 70).\n")
		print("| Move | Hitbox | First frame | Hits first from | to | Note |")
		print("|---|---|---|---|---|---|")
	for mv in a.moves.list:
		var found := {}
		for d in range(-75, 101):
			var n := _first_hit(a, b, mv.id, d)
			if n >= 0:
				if not found.has(n):
					found[n] = [d, d]
				found[n][1] = d
		all[mv.id] = found
		if not show:
			continue
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			var tags := ", ".join(h.tags)
			if found.has(n):
				print("| %s | %d | %d | %d | %d | %s |" % [mv.name, n, h.first, found[n][0], found[n][1], tags])
			else:
				print("| %s | %d | %d | | | %s (never the first hit on a standing fighter) |" % [mv.name, n, h.first, tags])
	if show:
		print("")
	return all


func _first_hit(a: Def, b: Def, id: int, d: int) -> int:
	var sim := _fight(a, b, d)
	var press := _begin(sim, a, id, _up(a, id))
	for frame in a.moves.get_move(id).len + 2:
		_step(sim, press if frame == 0 else N, N)
		var hit := _victim_event(sim, "hit")
		if not hit.is_empty():
			return int(hit.n)
		if frame > 2 and not sim.fighters[0].attacking():
			break
	return -1


static func _up(a: Def, id: int) -> int:
	return 70 if a.moves.get_move(id).name == "dair" else 30


## The band where only a tagged sweet spot lands on a ground move, for the spacing CPU: the forward smash's.
func _tip_band(a: Def, bands: Dictionary) -> void:
	var mv := a.moves.get_move(Moves.id_of("ftilt"))
	for n in mv.hitboxes.size():
		if mv.hitboxes[n].tags.has("sweetspot") and bands[mv.id].has(n) and mv.hitboxes[n].id > 0:
			a.tip_from = bands[mv.id][n][0]
			a.tip_to = bands[mv.id][n][1]


# --- 3. KO % ---

func _ko(a: Def, b: Def, bands: Dictionary) -> void:
	print("## %s: lowest KO %% on a %s at centre stage\n" % [a.name.capitalize(), b.name.capitalize()])
	print("The opponent stands at the stage's centre with no stick input; the hitbox lands from the middle of its reach. "
			+ "\"none\" = no KO up to 300 %. A KO off the bottom does not count.\n")
	print("| Move | Hitbox | From (px) | Damage | KO % | Note |")
	print("|---|---|---|---|---|---|")
	for mv in a.moves.list:
		for n: int in bands[mv.id]:
			var d: int = (bands[mv.id][n][0] + bands[mv.id][n][1]) / 2
			var p := _lowest_ko(a, b, mv.id, n, d)
			var h: Moves.Hitbox = mv.hitboxes[n]
			print("| %s | %d | %d | %.1f | %s | %s |" % [mv.name, n, d, h.damage / 10.0, str(p) if p >= 0 else "none", ", ".join(h.tags)])
	print("")


## The lowest % from 0 to 300 at which hitbox entry n, landing from d px, KOs off the top or a side; -1 if none.
## KOs are taken to come at every % above the first one, so it steps by 10 and then by 1.
func _lowest_ko(a: Def, b: Def, id: int, n: int, d: int) -> int:
	var coarse := -1
	for p in range(0, 301, 10):
		if _kos(a, b, id, n, d, p):
			coarse = p
			break
	if coarse <= 0:
		return coarse
	for p in range(coarse - 9, coarse):
		if _kos(a, b, id, n, d, p):
			return p
	return coarse


func _kos(a: Def, b: Def, id: int, n: int, d: int, p: int) -> bool:
	var sim := _fight(a, b, d, CENTRE)
	sim.fighters[1].percent = p * 1000
	var press := _begin(sim, a, id, _up(a, id))
	var hit_n := -1
	for frame in 400:
		_step(sim, press if frame == 0 else N, N)
		var hit := _victim_event(sim, "hit")
		if not hit.is_empty():
			hit_n = int(hit.n)
		var ko := _victim_event(sim, "ko")
		if not ko.is_empty():
			return hit_n == n and (ko.y < sim.stage.blast_top or ko.x > sim.stage.blast_right or ko.x < sim.stage.blast_left)
		var v: Fighter = sim.fighters[1]
		if frame >= 10 and not sim.fighters[0].attacking() and v.ground >= 0 and v.hitlag == 0 and v.kb_speed == 0 \
				and v.state != S.HITSTUN and v.state != S.TUMBLE:
			return false
	return false


# --- 4. on hit ---

## MVP §14 target 4, as test_content.gd measures it: after the hit the opponent holds Attack. "Free first by" is
## how many frames the attacker can act before the opponent attacks; it fails when the opponent's attack would land.
func _on_hit(a: Def, b: Def, bands: Dictionary) -> void:
	print("## %s: on hit, frames the attacker is free before the %s can attack\n" % [a.name.capitalize(), b.name.capitalize()])
	print("Ground moves, each hitbox from the nearest distance at which it lands. KO = the hit KO'd. A minus is fine "
			+ "as long as the opponent was sent too far to reach him (that is the test; a real problem is marked PUNISHED). "
			+ "The forward smash's first column is at 10 %: 0 and 5 % wait for the owner's decision (MVP §14 target 4).\n")
	print("| Move | Hitbox | " + " | ".join(PERCENTS.map(func(p: int) -> String: return "%d %%" % p)) + " |")
	print("|---|---|" + "---|".repeat(PERCENTS.size()))
	for mv in a.moves.list:
		if mv.kind == Moves.Kind.AERIAL:
			continue
		for n: int in bands[mv.id]:
			var d: int = clampi(0, bands[mv.id][n][0], bands[mv.id][n][1])  # the nearest, as test_content.gd's _closest
			var cells := PackedStringArray()
			for p in PERCENTS:
				var r := _punish(a, b, mv.id, d, 10 if p == 0 and mv.name == "fsmash" else p)
				if r.ko:
					cells.append("KO")
				elif r.a < 0 or r.v < 0:
					cells.append("?")
				elif r.k <= r.a - r.v:
					cells.append("**PUNISHED** (%d)" % (r.v - r.a))
					failed += 1
				else:
					cells.append("%+d" % (r.v - r.a))
			print("| %s | %d | %s |" % [mv.name, n, " | ".join(cells)])
	print("")


func _punish(a: Def, b: Def, id: int, d: int, p: int) -> Dictionary:
	var sim := _fight(a, b, d)
	var att: Fighter = sim.fighters[0]
	var vic: Fighter = sim.fighters[1]
	vic.percent = p * 1000
	_begin(sim, a, id)
	var r := {"a": -1, "v": -1, "k": 0, "ko": false}
	var hit_step := 0
	for step in range(1, 601):
		var began: int = vic.state
		var began_stun: int = vic.stun
		_step(sim, N, InputFrame.pack(InputFrame.ATTACK, 0, 0) if hit_step > 0 else N)
		if r.v < 0 and not _victim_event(sim, "ko").is_empty():
			r.ko = true
			return r
		if hit_step == 0:
			if not _victim_event(sim, "hit").is_empty():
				hit_step = step
				var hmv: Moves.Move = a.moves.get_move(id)
				r.a = step + att.hitlag + (hmv.get("iasa_hit") if "iasa_hit" in hmv else hmv.iasa) - att.state_frame  # a hit may end sooner than a whiff (iasa_hit)
			elif not att.attacking():
				return r
		elif r.v < 0 and _acts(vic, began, began_stun):
			r.v = step
			var g: int = absi(vic.x - att.x) / SUB
			var in_air: bool = vic.state == S.AIR_ATTACK or vic.state == S.LANDING
			r.k = b.air_from + 1 if in_air else b.jab_from + 1 + (maxi(g - b.jab_reach, 0) + 3) / 4
		if r.v > 0 and step >= r.a:
			return r
	return r


static func _acts(f: Fighter, began: int, began_stun: int) -> bool:
	if f.state == S.ATTACK or f.state == S.AIR_ATTACK:
		return true
	return f.state == S.LANDING and (began == S.TUMBLE or (began == S.HITSTUN and began_stun == 0))


# --- 5. on shield ---

## MVP §14 target 7's arithmetic for every ground hitbox: how long after dropping his shield (12 frames, fresh and
## uncharged) the defender is free before the attacker. 5 or more = a jab punishes; it is the rule for jab3, the
## dash attack and the smashes.
func _on_shield(a: Def) -> void:
	print("## %s: on shield\n" % a.name.capitalize())
	print("Frames a defender who drops his shield is free before the attacker (5 or more: a jab punishes).\n")
	print("| Move | Hitbox | Frames |")
	print("|---|---|---|")
	for mv in a.moves.list:
		if mv.kind == Moves.Kind.AERIAL or mv.kind == Moves.Kind.GETUP:
			continue
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			var d := Combat.staled(Combat.charged(h.damage, 0, false, a.t), Combat.stale_factor(0, mv.id, false))
			var free: int = mv.iasa - h.first - Combat.shieldstun(d, mv.kind, a.t) - 12
			var must: bool = mv.name in ["jab3", "dash_attack", "fsmash", "usmash", "dsmash"]
			if must and free < 5:
				_fail("%s hitbox %d on a shield leaves the defender %d frames; target 7 needs 5" % [mv.name, n, free])
			print("| %s | %d | %d |" % [mv.name, n, free])
	print("")


# --- 6. the basics: the jab chain and the short-hop aerials ---

func _basics(a: Def, b: Def) -> void:
	print("## %s: jab chain and short-hop aerials on a %s\n" % [a.name.capitalize(), b.name.capitalize()])
	var before := failed
	var reach: int = a.jab_reach - 5 + HALF - 3  # 3 px inside the far edge of jab1 on a body
	var tried := 0
	for d in range(0, reach + 1, 4):
		for p in [0, 60, 120, 180]:
			var sim := _fight(a, b, d)
			sim.fighters[1].percent = p * 1000
			var hits := PackedStringArray()
			for frame in 130:
				_step(sim, InputFrame.pack(InputFrame.ATTACK, 0, 0) if frame < 90 and frame % 3 == 0 else N, N)
				var hit := _victim_event(sim, "hit")
				if not hit.is_empty():
					hits.append(Moves.NAMES[hit.move])
			tried += 1
			if hits != PackedStringArray(["jab1", "jab2", "jab3"]):
				_fail("tapped Attack from %d px at %d %%: the hits were %s" % [d, p, hits])
	for c: Array in SHORT_HOPS:
		var sim := _fight(a, b, int(c[2]))
		sim.fighters[1].invuln = 600
		var id := Moves.id_of(c[0])
		var touching := 0
		for frame in 60:
			var buttons: int = (InputFrame.JUMP | InputFrame.ATTACK) if frame == 0 else 0
			_step(sim, InputFrame.pack(buttons, c[1] if frame < 4 else 0, 0), N)
			var f: Fighter = sim.fighters[0]
			if f.state == S.AIR_ATTACK and f.move == id and _touching(sim):
				touching += 1
		if touching < 2:
			_fail("short-hop %s on a fighter at %d px touches on %d frames (target 2 needs 2)" % [c[0], c[2], touching])
	if failed == before:
		print("Held Attack lands jab1, jab2, jab3 from 0 to %d px at 0, 60, 120 and 180 %% (%d cases). "
				% [reach / 4 * 4, tried] + "A rising short-hop nair, fair and bair each touch a standing fighter on 2 frames or more.\n")
	else:
		print("")


static func _touching(sim: Sim) -> bool:
	for h in sim.hitboxes(0):
		for hurt in sim.fighters[1].hurtboxes():
			if Combat.touches(h, hurt):
				return true
	return false


# --- 7. CPU matches ---

## `count` 3-life matches per CPU pairing: half with `a` as player 1, half as player 2, each starting a little
## differently (the CPU has no dice of its own, so the same start is the same match).
func _matches(a: Def, b: Def, count: int) -> void:
	print("## CPU matches: %s against %s\n" % [a.name.capitalize(), b.name.capitalize()])
	print("3 lives, the game's own CPU on both sides, %d matches a row. \"Spaced\" = that fighter's CPU also attacks "
			% count + "from his tip range (%d to %d px for %s) with a forward tilt, or a forward smash at 80 %% or more.\n"
			% [a.tip_from, a.tip_to, a.name])
	print("| CPUs | %s wins | %s wins | Draws or time | Avg length (s) | %s: %% dealt a match | %s: %% dealt a match | %s: avg KO %% | %s: avg KO %% | %s tip hits |"
			% [a.name, b.name, a.name, b.name, a.name, b.name, a.name])
	print("|---|---|---|---|---|---|---|---|---|---|")
	for spaced: bool in [false, true]:
		if spaced and a.tip_to == 0:
			continue
		var wins := [0, 0, 0]
		var frames := 0
		var dealt := [0, 0]
		var ko_sum := [0, 0]
		var kos := [0, 0]
		var tips := 0
		var hits := 0
		for m in count:
			var a_is: int = m % 2
			var sim := _sim(a if a_is == 0 else b, b if a_is == 0 else a, 3)
			for i in m / 2 * 7 % 61:  # a different phase of the CPU's dice
				sim.step(PackedInt32Array([N, N]))
			var last := [0, 0]
			while sim.winner() == -1 and sim.frame < 60 * 60 * 8:
				for i in 2:
					last[i] = sim.fighters[i].percent
				var inputs := PackedInt32Array([0, 0])
				for i in 2:
					inputs[i] = _think(sim, i, a if i == a_is else b, spaced and i == a_is)
				sim.step(inputs)
				for e in sim.events:
					if e.type == "hit":
						var who: int = 0 if e.attacker == a_is else 1
						dealt[who] += e.damage
						if who == 0:
							hits += 1
							tips += 1 if "sweetspot" in e.tags else 0
					elif e.type == "ko":
						var who: int = 1 if e.player == a_is else 0  # the other one scored it
						ko_sum[who] += last[e.player]
						kos[who] += 1
			frames += sim.frame
			var w := sim.winner()
			wins[2 if w < 0 else (0 if w == a_is else 1)] += 1
		print("| %s | %d | %d | %d | %.0f | %.0f | %.0f | %s | %s | %d of %d |" % ["spaced " + a.name if spaced else "both plain",
				wins[0], wins[1], wins[2], frames / 60.0 / count, dealt[0] / 1000.0 / count, dealt[1] / 1000.0 / count,
				"%.0f" % (ko_sum[0] / 1000.0 / kos[0]) if kos[0] > 0 else "-",
				"%.0f" % (ko_sum[1] / 1000.0 / kos[1]) if kos[1] > 0 else "-", tips, hits])
	print("")


## The game's CPU; with `spaced`, first the one rule it lacks: attack from the tip's range.
func _think(sim: Sim, me: int, d: Def, spaced: bool) -> int:
	var f: Fighter = sim.fighters[me]
	var t: Fighter = sim.fighters[1 - me]
	if spaced and f.ground >= 0 and t.ground >= 0 and f.state in Bot.ACT_STATES and f.hitlag == 0 and sim.frame % 2 == 0:
		var dx: int = (t.x - f.x) / SUB
		if absi(dx) >= d.tip_from and absi(dx) <= d.tip_to and t.state != S.OUT and t.state != S.RESPAWN:
			if t.percent >= 80000:
				return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if dx > 0 else InputFrame.C_LEFT)
			return InputFrame.pack(InputFrame.ATTACK, 60 * signi(dx), 0)
	return Bot.think(sim, me, Bot.Mode.FIGHT)
