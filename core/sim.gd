class_name Sim
extends RefCounted
## The whole game simulation (PLAN §12.2). Fixed 60 Hz: step() takes one packed input per player and
## advances exactly one frame. Inputs are the only outside influence, so seed + inputs = an exact replay,
## and save_state()/load_state() are all rollback netcode needs (§8.3). Rendering only reads this.

const MASK := 0xFFFFFFFF
const FNV_OFFSET := 2166136261
const FNV_PRIME := 16777619
const HEADER := 3  # frame, rng state, fighter count
const SWEEP_MAX := 32768  # a hitbox sweeps only this far on each axis (128 px), so a teleport draws no line

var frame: int = 0
var rng: Rng
var stage: Stage
var fighters: Array[Fighter] = []
# Settings, not state: like the stage, they are not saved. The panel may change the tuning between steps.
var tuning: Tuning
var moves: Moves
var fighter_names := PackedStringArray()  # start state, like the seed: who each player is ("" = the sim's own moves and tuning)
var _overrides: Array[Dictionary] = []  # per fighter: his tuning values that differ from `tuning` (content/fighters)
var events: Array[Dictionary] = []  # this step's events, for the view only: nothing in core/ reads them back


## No tuning = the defaults in code, never the file (MVP §3.4). No moves, or moves with errors = no moves:
## Attack and Smash do nothing.
## `names`: one fighter per player (content/fighters/<name>.json): his own moves file and tuning overrides.
## Without names every player uses `moves` and `tuning`. `stage_id`: the stage's layout (core/stage.gd).
func _init(player_count: int = 4, seed_value: int = 1, lives: int = 2, tuning: Tuning = null, moves: Moves = null,
		names := PackedStringArray(), stage_id := "") -> void:
	assert(player_count >= 1 and player_count <= 4)
	assert(names.is_empty() or names.size() == player_count)
	self.tuning = tuning if tuning != null else Tuning.new()
	self.moves = moves if moves != null else Moves.new()
	fighter_names = names
	rng = Rng.new(seed_value)
	stage = Stage.new(stage_id)
	var loaded := {}  # moves file name -> Moves: two players with one fighter share one
	for i in player_count:
		var f := Fighter.new()
		f._moves = self.moves
		var over := {}
		if not names.is_empty():
			var def: Dictionary = fighter_def(names[i])
			if def.is_empty():
				push_error("Unknown fighter \"%s\": he uses the default moves" % names[i])
			else:
				if not loaded.has(def.moves):
					loaded[def.moves] = Moves.from_file(MOVES_DIR + def.moves + ".json")
				f._moves = loaded[def.moves]
				over = def.tuning
		_overrides.append(over)
		fighters.append(f)
	apply_tuning()  # gives each fighter his _t, before spawn(), which reads it
	for i in player_count:
		var f: Fighter = fighters[i]
		f.lives = lives
		f.spawn(stage.spawns_px[i].x, stage.spawns_px[i].y)
		f.facing = 1 if f.x < (stage.floor_left + stage.floor_right) / 2 else -1  # toward the middle: the start is its own mirror


## Copies the blast lines into the stage (the tuning has px, the stage keeps sub-pixels) and gives each fighter his
## tuning: `tuning` itself, or a copy with his overrides on top. Call after changing one. The tuning's side lines are
## for the usual main platform; a longer one (the causeway) moves them out as far as its ends go (MVP §1.3).
func apply_tuning() -> void:
	stage.blast_left = tuning.blast_left * Fighter.SUB + stage.floor_left - Stage.FLOOR_LEFT
	stage.blast_right = tuning.blast_right * Fighter.SUB + stage.floor_right - Stage.FLOOR_RIGHT
	stage.blast_top = tuning.blast_top * Fighter.SUB
	stage.blast_bottom = tuning.blast_bottom * Fighter.SUB
	for i in fighters.size():
		if _overrides[i].is_empty():
			fighters[i]._t = tuning  # shared, so a change to `tuning` reaches him at once
			continue
		var t := Tuning.new()
		for key: StringName in Tuning.KEYS:
			t.set(key, tuning.get(key))
		for key: String in _overrides[i]:
			t.set_value(StringName(key), int(_overrides[i][key]))
		if not t.errors.is_empty():
			push_error("Fighter %s's tuning: %s" % [fighter_names[i], "; ".join(t.errors)])
		fighters[i]._t = t


const FIGHTERS_DIR := "res://content/fighters/"
const MOVES_DIR := "res://content/moves/"


## The fighters there are, by file name, sorted: ["gladiator", "ronin"].
static func fighter_list() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(FIGHTERS_DIR):
		if file.ends_with(".json"):
			out.append(file.get_basename())
	out.sort()
	return out


## content/fighters/<name>.json as {"moves": String, "tuning": Dictionary}, or {} if it is missing or wrong.
static func fighter_def(fighter: String) -> Dictionary:
	if not fighter.is_valid_filename() or not FileAccess.file_exists(FIGHTERS_DIR + fighter + ".json"):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIGHTERS_DIR + fighter + ".json"))
	if not (data is Dictionary and data.get("moves") is String and data.get("tuning", {}) is Dictionary):
		return {}
	return {"moves": data.moves, "tuning": data.get("tuning", {})}


## One frame, in the order of MVP §5.
func step(inputs: PackedInt32Array) -> void:
	assert(inputs.size() == fighters.size())
	events = []
	if winner() != -1:  # the match is over: only the frame counts on (§5 step 1)
		frame += 1
		return
	var held_to_break: Array[bool] = []  # a shield that holding emptied this step: hits break shields only below
	for i in fighters.size():
		var was: bool = fighters[i].state == Fighter.State.SHIELD_BREAK
		fighters[i].step(inputs[i], stage)
		held_to_break.append(not was and fighters[i].state == Fighter.State.SHIELD_BREAK)
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f._bounce >= 0:
			events.append({"type": "bounce", "player": i, "x": f.x, "y": f.y, "surface": f._bounce})
		if held_to_break[i]:
			var c: Vector3i = f.shield_circle()
			events.append({"type": "shield_break", "target": i, "x": c.x, "y": c.y})
	_resolve_ledges()
	_resolve_hits(_find_hits())
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.state != Fighter.State.OUT and f.state != Fighter.State.RESPAWN and stage.outside_blast_zone(f):
			events.append({"type": "ko", "player": i, "x": f.x, "y": f.y, "lives": f.lives - 1})
			f.ko(stage.respawns_px[i])  # lose a Life; Gold and KO credit come later (PLAN §3.1)
	frame += 1


## MVP §5 step 4: every hit this frame, attacker by attacker, then target by target. Changes nothing. A record keeps
## all the hit needs from the attacker, so applying never reads him (he may be hit first).
func _find_hits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in fighters.size():
		var f: Fighter = fighters[a]
		var boxes := hitboxes(a)
		if boxes.is_empty():
			continue
		var mv: Moves.Move = f._moves.get_move(f.move)
		for t in fighters.size():
			var g: Fighter = fighters[t]
			if t == a or (f.hit_mask >> t) & 1 != 0 or g.state == Fighter.State.OUT or g.state == Fighter.State.RESPAWN:
				continue
			var hurts: Array[PackedInt32Array] = g.hurtboxes()
			if g.shielding() or g.parrying():  # the bubble is tried first, hitbox by hitbox (part -1)
				var c: Vector3i = g.shield_circle()
				hurts.push_front(PackedInt32Array([c.x, c.y, c.x, c.y, c.z, -1, 0]))
			var touch: Array[PackedInt32Array] = _first_touch(boxes, hurts)
			if touch.is_empty():
				continue
			var box: PackedInt32Array = touch[0]
			var hurt: PackedInt32Array = touch[1]
			var h: Moves.Hitbox = mv.hitboxes[box[5]]
			var b: int = Combat.charged(h.damage, f.charge if mv.kind == Moves.Kind.SMASH else 0,
				f.short_hop == 1 and mv.kind == Moves.Kind.AERIAL, tuning)
			var s: int = Combat.stale_factor(f.stale, f.move, f.hit_mask & Fighter.QUEUED != 0)
			var shield: bool = hurt[5] < 0 or g.parrying()  # parrying, a hit on his body is parried too (intangible)
			var tx: int = box[0] + (hurt[0] - box[0]) / 2  # a shield hit's touch point: halfway to the bubble's centre
			var ty: int = box[1] + (hurt[1] - box[1]) / 2
			if not shield:
				tx = clampi(box[0], mini(hurt[0], hurt[2]) - hurt[4], maxi(hurt[0], hurt[2]) + hurt[4])
				ty = clampi(box[1], mini(hurt[1], hurt[3]) - hurt[4], maxi(hurt[1], hurt[3]) + hurt[4])
			out.append({"a": a, "t": t, "h": h, "n": box[5], "b": b, "s": s, "d": Combat.staled(b, s),
				"a_percent": f.percent, "a_facing": f.facing, "a_x": f.x, "move": f.move, "kind": mv.kind,
				"first": f.hit_mask & Fighter.QUEUED == 0, "shield": shield, "part": hurt[5], "x": tx, "y": ty, "voided": false,
				"parry": false, "broke": false})
	return out


## The first of the attacker's hitboxes, in order, to touch one of the target's hurtboxes (the bubble, body, legs,
## head), skipping intangible ones: [hitbox, hurtbox], or [] if none.
static func _first_touch(boxes: Array[PackedInt32Array], hurts: Array[PackedInt32Array]) -> Array[PackedInt32Array]:
	for box in boxes:
		for hurt in hurts:
			if hurt[6] != 2 and Combat.touches(box, hurt):
				var pair: Array[PackedInt32Array] = [box, hurt]
				return pair
	return []


## MVP §5 steps 5 to 7: the shield hits, then damage, one P per target, the winner's launch (nothing on an
## invincible target), the mask bits, the events in record order, the hitlag, the attackers' rebound and the stale
## queues.
func _resolve_hits(found: Array[Dictionary]) -> void:
	if found.is_empty():
		return
	var n: int = fighters.size()
	var victim_lag: Array[int] = []
	var attacker_lag: Array[int] = []
	var took_hit: Array[bool] = []
	var rebound_from: Array[Dictionary] = []  # each attacker's unbroken shield record with the largest shieldstun
	victim_lag.resize(n)
	victim_lag.fill(-1)
	attacker_lag.resize(n)
	attacker_lag.fill(-1)
	took_hit.resize(n)
	took_hit.fill(false)
	rebound_from.resize(n)
	rebound_from.fill({})
	for t in n:
		var target: Fighter = fighters[t]
		var grounded: bool = target.ground >= 0
		var crouch: bool = target.state == Fighter.State.CROUCH
		var unhurt: bool = target.invincible()  # his hurtboxes' status 1: hits connect and do nothing to him
		var broken: bool = _resolve_shield_hits(found, t, victim_lag, attacker_lag, rebound_from)
		var p: int = target.percent
		for r in found:
			if r.t == t and not r.shield:
				p += r.d
		var best: Dictionary = {}
		for r in found:
			if r.t != t or r.shield:
				continue
			fighters[r.a].hit_mask |= 1 << t
			if broken:
				r.voided = true  # the shield broke this frame: the mask bit and nothing else
				continue
			var h: Moves.Hitbox = r.h
			var lag_a: int = Combat.hitlag(r.d, h.hitlag, false, n, crouch, false, tuning)
			attacker_lag[r.a] = maxi(attacker_lag[r.a], lag_a)
			if unhurt:  # the event says 0 damage and 0 KB; its hitlag is the attacker's, the only freeze there is
				r.shown = 0
				r.kb = 0
				r.angle = Combat.world_angle(Combat.launch_angle(h.angle, 0, grounded), h.flip, r.a_facing, signi(target.x - r.a_x))
				r.lag = lag_a
				continue
			r.shown = r.d * 12 / 10 if n == 2 else r.d  # the 1v1 x1.2, on the % only
			target.percent = mini(target.percent + r.shown, 999000)
			r.kb = Combat.knockback(p, Combat.kb_damage(r.b, r.s), h.kbg, h.bkb, crouch, Combat.rage(r.a_percent), target._t)  # the victim's weight
			r.angle = Combat.world_angle(Combat.launch_angle(h.angle, r.kb, grounded), h.flip, r.a_facing, signi(target.x - r.a_x))
			r.lag = Combat.hitlag(r.d, h.hitlag, false, n, crouch, true, tuning)
			victim_lag[t] = maxi(victim_lag[t], r.lag)
			if best.is_empty() or r.kb > best.kb:  # a tie keeps the lower attacker number
				best = r
		if not best.is_empty():
			var toward: int = signi(best.a_x - target.x)
			target.take_hit(best.kb, best.angle, best.a + 1, toward if toward != 0 else -best.a_facing, victim_lag[t])
			took_hit[t] = true
	for r in found:
		if r.voided:
			continue
		if r.shield and r.parry:
			events.append({"type": "parry", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "hitlag": r.lag})
		elif r.shield and r.broke:
			events.append({"type": "shield_break", "target": r.t, "x": r.x, "y": r.y})
		elif r.shield:
			events.append({"type": "shield_hit", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "damage": r.d,
				"hitlag": r.lag})
		else:
			events.append({"type": "hit", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "part": r.part,
				"damage": r.shown, "kb": r.kb / 1000, "angle": r.angle, "hitlag": r.lag,
				"tumble": fighters[r.t].state == Fighter.State.TUMBLE, "move": r.move, "n": r.n, "tags": r.h.tags})
	for i in n:
		if victim_lag[i] >= 0:
			fighters[i].hitlag = victim_lag[i]
		elif attacker_lag[i] >= 0:
			fighters[i].hitlag = attacker_lag[i]
			fighters[i].sdi_wait = -1
	for a in n:  # written after every target, so the order they were applied in changes nothing
		if not took_hit[a] and not rebound_from[a].is_empty():
			fighters[a].rebound = rebound_from[a].rebound
	for a in n:
		var first: Dictionary = {}
		var on_shield := true  # a shield entry if every connection this frame was on a shield
		for r in found:
			if r.a == a and not r.voided:
				on_shield = on_shield and r.shield
				if r.first and first.is_empty():
					first = r
		if not first.is_empty():
			fighters[a].stale = Combat.push_stale(fighters[a].stale, first.move, on_shield)
			fighters[a].hit_mask |= Fighter.QUEUED  # not set by a void record: that leaves nothing (the Fable audit's L2)


## The shield records on target t, in record order (MVP §5, §6.6): shield damage, the shield hitlag, shield SDI, and
## the kept shieldstun and push, or the break. Records after a break are void. Returns whether it broke.
func _resolve_shield_hits(found: Array[Dictionary], t: int, victim_lag: Array[int], attacker_lag: Array[int],
		rebound_from: Array[Dictionary]) -> bool:
	var target: Fighter = fighters[t]
	var n: int = fighters.size()
	var broken := false
	var kept: Dictionary = {}  # the record whose shieldstun and push he keeps: the largest shieldstun, the earlier on a tie
	for r in found:
		if r.t != t or not r.shield:
			continue
		fighters[r.a].hit_mask |= 1 << t
		if broken:
			r.voided = true
			continue
		var h: Moves.Hitbox = r.h
		r.parry = target.parrying()  # every hit of this frame in the window is parried (he leaves it after the loop)
		r.lag = Combat.hitlag(r.d, h.hitlag, true, n, false, true, tuning) + (Fighter.PARRY_LAG_DEFENDER if r.parry else 0)
		victim_lag[t] = maxi(victim_lag[t], r.lag)
		attacker_lag[r.a] = maxi(attacker_lag[r.a], Combat.hitlag(r.d, h.hitlag, true, n, false, false, tuning)
			+ (Fighter.PARRY_LAG_ATTACKER if r.parry else 0))
		if r.parry:  # no shield damage, no break, no guard count (research [03] 1.6)
			var pside: int = signi(target.x - r.a_x)
			if pside == 0:
				pside = r.a_facing
			r.stun = Combat.shieldstun(r.d, r.kind, tuning)
			r.push = Combat.shield_push(r.d, r.kind, tuning) * pside
			r.rebound = -pside * Combat.shield_rebound(r.d, tuning)
			if kept.is_empty() or r.stun > kept.stun:
				kept = r
			if rebound_from[r.a].is_empty() or r.stun > rebound_from[r.a].stun:
				rebound_from[r.a] = r
			continue
		target.shield_hp -= r.d * tuning.shield_damage / 100
		target.sdi_wait = 1
		target.sdi_buf = 0
		r.broke = target.shield_hp <= 0
		if r.broke:
			target.break_shield()
			broken = true
			continue
		target.guard_hits = mini(target.guard_hits + 1, Fighter.GUARD_CANCEL)
		var side: int = signi(target.x - r.a_x)
		if side == 0:
			side = r.a_facing
		r.stun = Combat.shieldstun(r.d, r.kind, tuning)
		r.push = Combat.shield_push(r.d, r.kind, tuning) * side
		r.rebound = -side * Combat.shield_rebound(r.d, tuning)
		if kept.is_empty() or r.stun > kept.stun:
			kept = r
		if rebound_from[r.a].is_empty() or r.stun > rebound_from[r.a].stun:
			rebound_from[r.a] = r
	if not broken and not kept.is_empty():
		if kept.parry:
			target.parry(kept.stun, kept.push)
		else:
			target.block(kept.stun, kept.push)
	return broken


## Fighter i's hitboxes out now, in file order: [ax, ay, bx, by, r, n], sub-pixels, world space (MVP §5).
## A capsule from the centre now to its second centre (stretched), to its centre on the previous frame (the
## sweep), or to itself (a circle). n is its index in Move.hitboxes.
func hitboxes(i: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var f: Fighter = fighters[i]
	var mv: Moves.Move = f._moves.get_move(f.move) if f.attacking() else null
	if mv == null:
		return out
	var sweeps: bool = f._move0 == f.move and (f.state_frame == f._f0 or f.state_frame == f._f0 + 1)
	for n in mv.hitboxes.size():
		var h: Moves.Hitbox = mv.hitboxes[n]
		if f.state_frame < h.first or f.state_frame > h.last:
			continue
		var ax: int = f.x + f.facing * h.x * Fighter.SUB
		var ay: int = f.y + h.y * Fighter.SUB
		var bx: int = f.x + f.facing * h.x2 * Fighter.SUB
		var by: int = f.y + h.y2 * Fighter.SUB
		var was: Moves.Hitbox = _out_on(mv, h.id, f._f0) if sweeps and bx == ax and by == ay else null
		if was != null and was.x2 == was.x and was.y2 == was.y:
			var px: int = f._x0 + f._facing0 * was.x * Fighter.SUB
			var py: int = f._y0 + was.y * Fighter.SUB
			if absi(px - ax) <= SWEEP_MAX and absi(py - ay) <= SWEEP_MAX:
				bx = px
				by = py
		out.append(PackedInt32Array([ax, ay, bx, by, h.r * Fighter.SUB, n]))
	return out


## The entry with this id that was out on move frame `at`, or null.
static func _out_on(mv: Moves.Move, id: int, at: int) -> Moves.Hitbox:
	for h in mv.hitboxes:
		if h.id == id and at >= h.first and at <= h.last:
			return h
	return null


## -1 while the fight goes on (always with one fighter), the index of the last fighter with Lives, or -2 when
## the last ones lost their last Lives on the same frame (a draw for now).
func winner() -> int:
	if fighters.size() < 2:
		return -1
	var last := -2
	for i in fighters.size():
		if fighters[i].lives > 0:
			if last >= 0:
				return -1
			last = i
	return last


## One fighter per ledge: the newest grab keeps it and pushes the holder off (ledge trump).
## Two grabs on the same frame: the lower player number keeps it.
func _resolve_ledges() -> void:
	for l in 2:
		var keeper: Fighter = null
		for f in fighters:
			if f.state == Fighter.State.LEDGE_HANG and f.ledge == l and (keeper == null or f.state_frame < keeper.state_frame):
				keeper = f
		for f in fighters:
			if f != keeper and f.state == Fighter.State.LEDGE_HANG and f.ledge == l:
				f.trumped(stage)


func save_state() -> PackedInt64Array:
	var size: int = Fighter.FIELDS.size()
	var out := PackedInt64Array()
	out.resize(HEADER + fighters.size() * size)
	out[0] = frame
	out[1] = rng.state
	out[2] = fighters.size()
	for i in fighters.size():
		fighters[i].write_state(out, HEADER + i * size)
	return out


func load_state(src: PackedInt64Array) -> void:
	assert(src[2] == fighters.size(), "state is for a different player count")
	frame = src[0]
	rng.state = src[1]
	events = []
	for i in fighters.size():
		fighters[i].read_state(src, HEADER + i * Fighter.FIELDS.size())


## FNV-1a over 32-bit words of the state. Peers compare this to catch desyncs (§8.3).
func checksum() -> int:
	var h: int = FNV_OFFSET
	for v in save_state():
		h = ((h ^ (v & MASK)) * FNV_PRIME) & MASK
		h = ((h ^ ((v >> 32) & MASK)) * FNV_PRIME) & MASK
	return h
