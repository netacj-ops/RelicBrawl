class_name Horns
extends RefCounted
## The Impi's ghost warriors, his "horns" (Moves.Move.horns). A press leaves one where he stands, two at most; it only stands there, and any
## blow of a foe scatters it. Called, they run straight at him, each strikes whom it meets once, and a foe struck from both sides
## within SIDES frames (by both of them, or by one and by his own blow) is held a beat and thrown up. With each spear he throws, a
## standing one throws a small one at the foe nearest to it. All of it lies in three values of Fighter that are nobody else's then,
## so nothing new is saved: a ghost each in hook_x and hook_y, what he keeps of each foe in sleeve_blow.

enum Row { AT, LIFE, REST, SPEED, RUN, AGAIN, STRIKE, SPEAR, SHUT, WITH }  # Moves.Move.horns: frame it is left on, frames it stands, frames after the last is
	# gone before there is a new one, sub-px a frame it runs, frames it runs at most, frames before a foe is shut in again; and the specials
	# whose areas are the runner's blow, the small spear, the shutting, and with whose shot they throw
enum { X, Y, LEFT, RUNS, MASK, DIR, AGE, WAY }  # a ghost as read(): feet, frames left, 1 once called, whom it struck, the way it looks, its spear's age (0: none) and way

const SUB := Fighter.SUB
const UNIT := 16  # sub-px: a place is kept in these, 15 bits across from -512 px and 15 down from -1024 px
const FROM := Vector2i(8192, 16384)
const TURN := 1000  # hundredths of a degree: and a spear's way in these
const SPEAR_LIFE := 31
const SPEAR_HAND := 22 * SUB  # over the ghost's feet
const HOME := 12 * SUB  # so near him it is with him again
const JOIN_UP := 20 * SUB
const BODY: Array[int] = [29 * SUB, 7 * SUB, 7 * SUB]  # what a foe's blow can meet: from so far up, to so far up, as wide on each side
const SIDES := 8  # frames between a blow from one side and one from the other
const REST_STEP := 4  # frames: so finely is it kept how long a foe is left alone
const SHUT_IN := 4 * SIDES
const FOE_BITS := 7
const STRIDE := 24  # frames of his drawn run: a runner's areas lie on his spear as it swings, so "from" and "to" of them count in these


## Ghost k (0 or 1) as the list above, or [] if there is none.
static func read(f: Fighter, k: int) -> PackedInt32Array:
	var v: int = f.hook_x if k == 0 else f.hook_y
	if f._moves.horns < 0 or v == 0:
		return PackedInt32Array()
	return PackedInt32Array([((v & 32767) - FROM.x) * UNIT, ((v >> 15 & 32767) - FROM.y) * UNIT, v >> 30 & 511, v >> 39 & 1, v >> 40 & 255,
		(v >> 48 & 1) * 2 - 1, v >> 49 & 31, v >> 54 & 63])


static func _keep(f: Fighter, k: int, h: PackedInt32Array) -> void:
	var v := 0
	if not h.is_empty() and h[LEFT] > 0:
		v = (clampi(h[X] / UNIT + FROM.x, 0, 32767) | clampi(h[Y] / UNIT + FROM.y, 0, 32767) << 15 | h[LEFT] << 30 | h[RUNS] << 39 | h[MASK] << 40
			| (h[DIR] + 1) / 2 << 48 | h[AGE] << 49 | h[WAY] << 54)
	if k == 0:
		f.hook_x = v
	else:
		f.hook_y = v


## How many he has out.
static func out(f: Fighter) -> int:
	return int(f.hook_x != 0) + int(f.hook_y != 0) if f._moves.horns >= 0 else 0


static func _row(f: Fighter) -> PackedInt32Array:
	return f._moves.get_move(f._moves.horns).horns


## Sub-px a frame, as they run.
static func speed(f: Fighter) -> int:
	return _row(f)[Row.SPEED]


## Which special a press gives him instead of `id`: with two out the call, with none in the air, or too soon after the last, nothing.
static func press(f: Fighter, id: int) -> int:
	if f._moves.get_move(id).calls > 0:
		return id if out(f) > 0 else -1
	if out(f) == 2:
		return f._moves.get_move(id).hold_go
	return -1 if out(f) == 0 and f.resting > 0 else id


## The herd that comes along into the end of his run: the buffalo beside him, 0 to 3; a ghost with him counts as all three, both: 4.
static func led(f: Fighter) -> int:
	var mv: Moves.Move = f._now()
	if mv == null or mv.herd.is_empty():
		return 0
	if f.charge > 0:
		return 2 + mini(f.charge, 2)
	return Array(mv.herd).filter(func(at: int) -> bool: return f.state_frame >= at).size()


## A step of everybody's ghosts, after the fighters and their shots have moved and before any blow is looked for.
static func step(sim: Sim) -> void:
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f._moves.horns < 0:
			continue
		_forget(sim, f)
		var row: PackedInt32Array = _row(f)
		var had: int = out(f)
		var now: Moves.Move = f._now() if f.state == Fighter.State.SPECIAL and f.hitlag == 0 and f.state_frame != f._f0 else null
		var shot: bool = f.shot == row[Row.WITH] and f.shot_age == 1 and f.shot_left > 0 and f.shot_owner(i) == i  # not once more when it is turned round
		for k in 2:
			var h: PackedInt32Array = read(f, k)
			if h.is_empty():
				continue
			if now != null and now.calls > 0 and f.state_frame == now.calls and h[RUNS] == 0:
				h[RUNS] = 1
				h[LEFT] = row[Row.RUN]
				h[AGE] = 0
			_go(sim, i, h, row, shot)
			if h[LEFT] > 0 and now != null and not now.herd.is_empty() and f._within(Vector2i(now.branch_from, now.branch_to)) and absi(h[X] - f.x) <= HOME and absi(h[Y] - f.y) <= JOIN_UP:
				h[LEFT] = 0
				f.charge += 1
				sim.events.append({"type": "horn_joins", "player": i, "x": h[X], "y": h[Y]})
			elif h[LEFT] > 0 and _scattered(sim, i, PackedInt32Array([h[X], h[Y] - BODY[0], h[X], h[Y] - BODY[1], BODY[2], 0, 0])):
				h[LEFT] = 0
				sim.events.append({"type": "horn_gone", "player": i, "x": h[X], "y": h[Y], "hit": true})
			_keep(f, k, h)
		# meant so: one begun before the last was gone is still placed, in spite of the wait
		if now != null and now.id == f._moves.horns and f.state_frame == row[Row.AT] and f.ground >= 0 and out(f) < 2:
			_keep(f, 0 if f.hook_x == 0 else 1, PackedInt32Array([f.x, f.y, row[Row.LIFE], 0, 0, f.facing, 0, 0]))
			sim.events.append({"type": "horn_stands", "player": i, "x": f.x, "y": f.y})
		if had > 0 and out(f) == 0:
			f.resting = row[Row.REST]


## One ghost's own step: it stands and throws, or it runs to him, whatever lies between.
static func _go(sim: Sim, i: int, h: PackedInt32Array, row: PackedInt32Array, shot: bool) -> void:
	var f: Fighter = sim.fighters[i]
	h[LEFT] -= 1
	if h[RUNS] == 1:
		var to := Vector2i(f.x - h[X], f.y - h[Y])
		var far: int = Fixed.isqrt(to.x * to.x + to.y * to.y)
		if far <= row[Row.SPEED]:  # up to him, or one who stands close to him is out of its reach
			h[LEFT] = 0
		else:
			h[X] += to.x * row[Row.SPEED] / far
			h[Y] += to.y * row[Row.SPEED] / far
			h[DIR] = signi(to.x) if to.x != 0 else h[DIR]
	else:
		if sim.stage.landing(h[X], h[Y], h[Y]) < 0:  # shortcut: a platform that moves away leaves it nothing to stand on; carry it if anyone misses it
			h[LEFT] = 0
		h[AGE] = h[AGE] + 1 if h[AGE] > 0 and h[AGE] < SPEAR_LIFE else 0
		var foe: int = _nearest(sim, i, h) if shot else -1
		if foe >= 0:
			var g: Fighter = sim.fighters[foe]
			h[AGE] = 1
			h[DIR] = signi(g.x - h[X]) if g.x != h[X] else h[DIR]
			h[WAY] = posmod(Fixed.iatan2(h[Y] - SPEAR_HAND - (g.y - SPEAR_HAND), g.x - h[X]) + TURN / 2, 36000) / TURN
	if h[LEFT] <= 0:
		sim.events.append({"type": "horn_gone", "player": i, "x": h[X], "y": h[Y], "hit": false})


## Of two as near the one on the side it looks to; still a tie, by the frame, so that no seat is the better one.
static func _nearest(sim: Sim, i: int, h: PackedInt32Array) -> int:
	var best := -1
	var least := 0
	for t in sim.fighters.size():
		var g: Fighter = sim.fighters[t]
		var far: int = absi(g.x - h[X]) + absi(g.y - h[Y])
		if t != i and not sim._mates(i, t) and g.state != Fighter.State.OUT and g.state != Fighter.State.RESPAWN and (best < 0 or far < least or (far == least and _rather(sim, h, t, best))):
			best = t
			least = far
	return best


static func _rather(sim: Sim, h: PackedInt32Array, t: int, best: int) -> bool:
	var a: bool = (sim.fighters[t].x - h[X]) * h[DIR] > 0
	var b: bool = (sim.fighters[best].x - h[X]) * h[DIR] > 0
	return a if a != b else sim.frame % 2 == 1


## A blow or a shot of a foe of i's meets `body`.
static func _scattered(sim: Sim, i: int, body: PackedInt32Array) -> bool:
	for t in sim.fighters.size():
		var g: Fighter = sim.fighters[t]
		var by: int = g.shot_owner(t)
		var meets := func(b: PackedInt32Array) -> bool: return Combat.touches(b, body)
		var cuts := func(b: PackedInt32Array) -> bool: return not g._now().hitboxes[b[5]].marked and Combat.touches(b, body)  # the Ronin's opening finds only whom he has cut
		if ((t != i and not sim._mates(i, t) and g.move >= 0 and g.attacking() and sim.hitboxes(t).any(cuts))
				or (by != i and not sim._mates(i, by) and g.shot != 0 and sim.shot_boxes(t).any(meets))):
			return true
	return false


## Where the small spear of a ghost as read() is, sub-px.
static func spear_at(f: Fighter, h: PackedInt32Array, age: int) -> Vector2i:
	var by: int = f._moves.get_move(_row(f)[Row.SPEAR]).movement[0].z * age
	return Vector2i(h[X] + by * Fixed.icos(h[WAY] * TURN) / 10000, h[Y] - SPEAR_HAND - by * Fixed.isin(h[WAY] * TURN) / 10000)


## How far a runner as read() is in his stride.
static func stride(f: Fighter, h: PackedInt32Array) -> int:
	return (_row(f)[Row.RUN] - h[LEFT]) % STRIDE


## The blows of fighter a's ghosts now, for Sim._find_hits_of: the runners' areas, and the small spears swept from where they were.
static func blows(sim: Sim, a: int) -> Array[Dictionary]:
	var f: Fighter = sim.fighters[a]
	var all: Array[Dictionary] = []
	for k in 2:
		var h: PackedInt32Array = read(f, k)
		if h.is_empty() or (h[RUNS] == 0 and h[AGE] == 0):
			continue
		var id: int = _row(f)[Row.STRIKE if h[RUNS] == 1 else Row.SPEAR]
		var mv: Moves.Move = f._moves.get_move(id)
		var boxes: Array[PackedInt32Array] = []
		if h[RUNS] == 1:
			for n in mv.hitboxes.size():
				var b: Moves.Hitbox = mv.hitboxes[n]
				if stride(f, h) < b.first or stride(f, h) > b.last:
					continue
				boxes.append(PackedInt32Array([h[X] + h[DIR] * b.x * SUB, h[Y] + b.y * SUB, h[X] + h[DIR] * b.x2 * SUB, h[Y] + b.y2 * SUB, b.r * SUB, n]))
		else:
			var at: Vector2i = spear_at(f, h, h[AGE])
			var was: Vector2i = spear_at(f, h, h[AGE] - 1)
			boxes.append(PackedInt32Array([at.x, at.y, was.x, was.y, mv.hitboxes[0].r * SUB, 0]))
		all.append({"boxes": boxes, "move": id, "mask": h[MASK] if h[RUNS] == 1 else 0, "dir": h[DIR], "x": h[X], "horn": k})
	return all


## Ghost k's blow has met fighter t, his shield too: a runner goes on, a spear is spent.
static func mark(f: Fighter, k: int, t: int) -> void:
	var h: PackedInt32Array = read(f, k)
	if h.is_empty():
		return
	h[MASK] |= h[RUNS] << t
	h[AGE] = 0
	_keep(f, k, h)


## Struck in the call, before they run, he loses them all.
static func startled(sim: Sim, t: int) -> void:
	var g: Fighter = sim.fighters[t]
	if out(g) == 0 or g._move0 < Moves.NAMES.size() or g._f0 >= g._moves.get_move(g._move0).calls:
		return
	for k in 2:
		var h: PackedInt32Array = read(g, k)
		if not h.is_empty():
			sim.events.append({"type": "horn_gone", "player": t, "x": h[X], "y": h[Y], "hit": true})
			_keep(g, k, PackedInt32Array())
	g.resting = _row(g)[Row.REST]


# What he keeps of foe t: 0 nothing; up to SHUT_IN the last blow that came, by whom and from where (a ghost's from t's left, from his right,
# his own from the left, from the right: SIDES values each) and the frames it still counts; over it: he was shut in, and is left alone
# for (value - SHUT_IN) * REST_STEP frames more.
static func _foe(f: Fighter, t: int) -> int:
	return f.sleeve_blow >> (t * FOE_BITS) & ((1 << FOE_BITS) - 1)


static func _set_foe(f: Fighter, t: int, v: int) -> void:
	f.sleeve_blow = f.sleeve_blow & ~(((1 << FOE_BITS) - 1) << (t * FOE_BITS)) | v << (t * FOE_BITS)


static func _forget(sim: Sim, f: Fighter) -> void:
	if f.sleeve_blow == 0:
		return
	for t in sim.fighters.size():
		var v: int = _foe(f, t)
		if v > SHUT_IN:
			if sim.frame % REST_STEP == 0:
				_set_foe(f, t, v - 1 if v > SHUT_IN + 1 else 0)
		elif v > 0 and sim.fighters[t].hitlag == 0:  # the freeze of the first blow does not count
			_set_foe(f, t, 0 if v % SIDES == 1 else v - 1)


## The blows of this step that moved somebody: one from each side, and at least one of them a ghost's, shuts him in.
static func met(sim: Sim, found: Array[Dictionary]) -> void:
	for r in found:
		var f: Fighter = sim.fighters[r.a]
		if f._moves.horns < 0 or r.voided or r.shield or r.get("kb", 0) == 0 or (r.thrown and r.horn < 0):
			continue
		var g: Fighter = sim.fighters[r.t]
		if not g.state in [Fighter.State.HITSTUN, Fighter.State.TUMBLE]:
			continue
		var had: int = _foe(f, r.t)
		if had > SHUT_IN:
			continue
		var now: int = int(r.a_facing < 0) if r.horn >= 0 else 2 + int(f.x > g.x)
		var was: int = (had - 1) / SIDES
		if had > 0 and was % 2 != now % 2 and mini(was, now) < 2:  # his own two alone do not
			_shut(sim, r.a, r.t)
		else:
			_set_foe(f, r.t, SIDES * (now + 1))


static func _shut(sim: Sim, a: int, t: int) -> void:
	var f: Fighter = sim.fighters[a]
	var g: Fighter = sim.fighters[t]
	var row: PackedInt32Array = _row(f)
	var h: Moves.Hitbox = f._moves.get_move(row[Row.SHUT]).hitboxes[0]
	_set_foe(f, t, SHUT_IN + row[Row.AGAIN] / REST_STEP)
	var d: int = h.damage * 100
	var shown: int = sim._hurt(t, sim._shown(d))
	var kb: int = Combat.knockback(g.percent, Combat.kb_damage(d, 100000), h.kbg, h.bkb, false, Combat.force(f.percent, f._t, g.percent, g._t), g._t)
	if Combat.launch_speed(kb, g._t) > g.kb_speed:  # his own blow threw him harder: that one stays
		g.sdi_mult = 0
		g.take_hit(kb, h.angle * 100, a + 1, signi(f.x - g.x) if f.x != g.x else -g.facing, h.hitlag)
	g.hitlag = maxi(g.hitlag, h.hitlag)
	sim._struck(t, a)
	sim.events.append({"type": "horns_shut", "player": a, "by": a, "target": t, "x": g.x, "y": g.y, "damage": shown, "kb": kb / 1000})
