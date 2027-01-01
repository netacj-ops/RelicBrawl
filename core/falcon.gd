class_name Falcon
extends RefCounted
## The Immortal's saker (Moves.Move.falcon). He throws her off his arm; she circles over the nearest foe and hurts nobody. His next press
## (Moves.Move.calls) folds her wings, and she stoops to where that foe was as he let go, no homing after it. Any blow of a foe sends her home.
## All of her lies in Fighter.hook_x and hook_y, which are nobody else's then, so nothing new is saved.

enum Row { AT, LIFE, REST, AGAIN, HIGH, SPEED, FOLD, STOOP, CALL, STRIKE }  # Moves.Move.falcon: frame she leaves on, frames she circles, frames till she can
	# fly again, the same after a stoop, px over the foe, sub-px a frame, frames her wings take to fold, sub-px a frame of the stoop; and the
	# specials that call her and whose first area is her blow
enum Mode { HOME, FLY, FOLD, STOOP, REST }
enum { X, Y, MODE, LEFT, CHARGE, DIR, MASK, TX, TY }  # her as read(): her middle, frames left of the mode, how long he held the call, the way she looks,
	# whom she struck, and where she stoops to. X, Y and DIR stand where Horns has them

const SUB := Fighter.SUB
const HORN := 2  # her blow's "horn" in a hit record: the Impi's ghosts are 0 and 1
const HAND := Vector2i(14, -34)  # px: off his shield arm
const OUT := 14  # frames she flies ahead and up at first
const CLIMB := 3 * SUB
const ROUND := 30  # px: half as wide is her circle
const TURN := 600  # hundredths of a degree a frame
const AIM_UP := 16 * SUB  # over the foe's feet
const BODY := 8 * SUB
const FAR := 60  # frames a stoop lasts at most


static func read(f: Fighter) -> PackedInt32Array:
	var v: int = f.hook_x
	var to: int = f.hook_y
	return PackedInt32Array([((v & 32767) - Horns.FROM.x) * Horns.UNIT, ((v >> 15 & 32767) - Horns.FROM.y) * Horns.UNIT, v >> 30 & 7, v >> 33 & 511, v >> 42 & 63,
		(v >> 48 & 1) * 2 - 1, v >> 49 & 255, ((to & 32767) - Horns.FROM.x) * Horns.UNIT, ((to >> 15 & 32767) - Horns.FROM.y) * Horns.UNIT])


static func _keep(f: Fighter, h: PackedInt32Array) -> void:
	f.hook_x = 0
	f.hook_y = 0
	if h[MODE] == Mode.REST:
		f.hook_x = Mode.REST << 30 | h[LEFT] << 33
	elif h[MODE] != Mode.HOME:
		f.hook_x = _place(h[X], h[Y]) | h[MODE] << 30 | h[LEFT] << 33 | mini(h[CHARGE], 63) << 42 | (h[DIR] + 1) / 2 << 48 | h[MASK] << 49
		f.hook_y = _place(h[TX], h[TY])


static func _place(x: int, y: int) -> int:
	return clampi(x / Horns.UNIT + Horns.FROM.x, 0, 32767) | clampi(y / Horns.UNIT + Horns.FROM.y, 0, 32767) << 15


static func mode(f: Fighter) -> int:
	return f.hook_x >> 30 & 7 if f._moves.falcon >= 0 else int(Mode.HOME)


static func row(f: Fighter) -> PackedInt32Array:
	return f._moves.get_move(f._moves.falcon).falcon


## What his neutral special is now: the throw, the call while she circles, -1 while she rests or is on her way down.
static func press(f: Fighter) -> int:
	match mode(f):
		Mode.HOME:
			return f._moves.falcon
		Mode.FLY:
			return row(f)[Row.CALL]
	return -1


## A step of everybody's falcon, where Horns.step is.
static func step(sim: Sim) -> void:
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f._moves.falcon < 0:
			continue
		var r: PackedInt32Array = row(f)
		var now: Moves.Move = f._now() if f.state == Fighter.State.SPECIAL and f.hitlag == 0 and f.state_frame != f._f0 else null
		var h: PackedInt32Array = read(f)
		if h[MODE] == Mode.HOME:
			if now != null and now.id == f._moves.falcon and f.state_frame == r[Row.AT]:
				h = PackedInt32Array([f.x + f.facing * HAND.x * SUB, f.y + HAND.y * SUB, Mode.FLY, r[Row.LIFE], 0, f.facing, 0, 0, 0])
				_keep(f, h)
				_tell(sim, i, "falcon_flies", h)
			continue
		if f.state == Fighter.State.RESPAWN or f.state == Fighter.State.OUT:  # his fall takes her home
			if h[MODE] != Mode.REST:
				_tell(sim, i, "falcon_home", h)
			h[MODE] = Mode.HOME
			_keep(f, h)
			continue
		h[LEFT] -= 1
		if h[MODE] == Mode.REST:
			h[MODE] = Mode.REST if h[LEFT] > 0 else Mode.HOME
			_keep(f, h)
			continue
		if h[MODE] == Mode.FLY:
			var on: Vector2i = _over(sim, i, h)
			_fly(h, r, on)
			if f.state == Fighter.State.SPECIAL and f.move == r[Row.CALL] and f.state_frame < f._now().calls:  # not `now`: the hold keeps him on one frame
				h[LEFT] = maxi(h[LEFT], 1)  # she waits for the call he has begun
			if now != null and now.id == r[Row.CALL] and f.state_frame == now.calls:
				h[MODE] = Mode.FOLD
				h[LEFT] = r[Row.FOLD]
				h[CHARGE] = f.charge
				h[TX] = on.x
				h[TY] = on.y - AIM_UP
				h[DIR] = signi(h[TX] - h[X]) if h[TX] != h[X] else h[DIR]
				_tell(sim, i, "falcon_folds", h)
		elif h[MODE] == Mode.FOLD and h[LEFT] == 0:
			h[MODE] = Mode.STOOP
			h[LEFT] = FAR
			_tell(sim, i, "falcon_stoops", h)
		elif h[MODE] == Mode.STOOP and h[LEFT] > 0:
			var to := Vector2i(h[TX] - h[X], h[TY] - h[Y])
			var far: int = Fixed.isqrt(to.x * to.x + to.y * to.y)
			if far <= r[Row.STOOP]:  # there: her last frame
				h[X] = h[TX]
				h[Y] = h[TY]
				h[LEFT] = 1
			else:
				h[X] += to.x * r[Row.STOOP] / far
				h[Y] += to.y * r[Row.STOOP] / far
		var struck: bool = h[LEFT] > 0 and Horns._scattered(sim, i, PackedInt32Array([h[X], h[Y], h[X], h[Y], BODY, 0, 0]))
		if struck or h[LEFT] <= 0:
			_tell(sim, i, "falcon_home", h, struck)
			h[LEFT] = r[Row.AGAIN] if h[MODE] == Mode.STOOP and not struck else r[Row.REST]
			h[MODE] = Mode.REST
		_keep(f, h)


## Whose feet she circles over: the foe nearest to her, or his own while there is none.
static func _over(sim: Sim, i: int, h: PackedInt32Array) -> Vector2i:
	var foe: int = Horns._nearest(sim, i, h)
	var g: Fighter = sim.fighters[foe if foe >= 0 else i]
	return Vector2i(g.x, g.y)


static func _fly(h: PackedInt32Array, r: PackedInt32Array, on: Vector2i) -> void:
	if r[Row.LIFE] - h[LEFT] <= OUT:
		h[X] += h[DIR] * r[Row.SPEED]
		h[Y] -= CLIMB
		return
	var turn: int = h[LEFT] * TURN % 36000
	var to := Vector2i(on.x + ROUND * SUB * Fixed.icos(turn) / 10000 - h[X], on.y - r[Row.HIGH] * SUB + ROUND / 4 * SUB * Fixed.isin(turn) / 10000 - h[Y])
	var far: int = maxi(Fixed.isqrt(to.x * to.x + to.y * to.y), 1)
	var by: int = mini(far, r[Row.SPEED])
	h[X] += to.x * by / far
	h[Y] += to.y * by / far
	h[DIR] = signi(to.x) if absi(to.x) > SUB else h[DIR]


static func _tell(sim: Sim, i: int, what: String, h: PackedInt32Array, hit := false) -> void:
	sim.events.append({"type": what, "player": i, "x": h[X], "y": h[Y], "hit": hit})


## Her blow now, as Horns.blows: from where she was to where she is.
static func blows(sim: Sim, a: int) -> Array[Dictionary]:
	var f: Fighter = sim.fighters[a]
	var out: Array[Dictionary] = []
	if mode(f) != Mode.STOOP:
		return out
	var h: PackedInt32Array = read(f)
	var r: PackedInt32Array = row(f)
	var to := Vector2i(h[TX] - h[X], h[TY] - h[Y])
	var far: int = Fixed.isqrt(to.x * to.x + to.y * to.y)
	var by: Vector2i = to * r[Row.STOOP] / far if far > 0 and h[LEFT] < FAR else Vector2i.ZERO
	var boxes: Array[PackedInt32Array] = [PackedInt32Array([h[X], h[Y], h[X] - by.x, h[Y] - by.y, f._moves.get_move(r[Row.STRIKE]).hitboxes[0].r * SUB, 0])]
	out.append({"boxes": boxes, "move": r[Row.STRIKE], "mask": h[MASK], "dir": h[DIR], "x": h[X], "horn": HORN, "charge": h[CHARGE]})
	return out


## She has met fighter t, or his shield: it was her one blow.
static func mark(f: Fighter, t: int) -> void:
	var h: PackedInt32Array = read(f)
	h[MASK] |= 1 << t
	h[LEFT] = 1
	_keep(f, h)
