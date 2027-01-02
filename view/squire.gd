class_name Squire
extends RefCounted
## A player's Squire: a fighter who learns from the one who plays him. Two counts a cell (situation x choice): how often his
## player chose it (style), and what the next 90 frames brought (score). A choice is drawn by style x success; where
## he knows little, and for everything that is not a choice (the way home, throws, get-ups), he is the CPU (view/bot.gd).
## For fights on one device only: he remembers, so a rollback match never asks him. Nothing here touches the sim or its rng.

enum Act { JAB, FTILT, UTILT, DTILT, DASH_ATTACK, FSMASH, USMASH, DSMASH, NAIR, FAIR, BAIR, UAIR, DAIR, NSPECIAL, SSPECIAL, USPECIAL,
	DSPECIAL, GRAB, JUMP, SHIELD, SPOT, ROLL_IN, ROLL_OUT, AIR_DODGE, WALK, BACK, WAIT }  # new ones at the end, with a new VERSION: a cell's number in the file is situation * ACTS + Act
enum Foe { FREE, ATTACKING, SHIELDING, OPEN, OFF }
enum Me { GROUND, AIR, LEDGE, OFF }

const S := Fighter.State
const SUB := Fighter.SUB
const VERSION := 2      # 1 had no fights, won and beaten
const ACTS := 27
const SITS := 4 * 3 * 5 * 4 * 3 * 2
const MAX_BYTES := 8192
const MAX_CELLS := 1200
const MAX_LEVEL := 50
const HALF := MAX_LEVEL / 2
const FULL := 31        # his player's count of a cell goes to here and then halves in that whole situation, so old habits fade
const TRIES := 127      # and a score's to here: then the new ones slowly push the old out
const FINE := 32        # the running score is kept this much finer than the saved one
const LIMIT := 511      # tenths of a %: a choice's best and worst score
const LATER := 90       # frames a choice is judged by
const STEP := 4         # tenths of a %: so much more brought, and a choice weighs twice as much
const ENOUGH := 6       # choices seen, or he looks wider
const KO := 250         # tenths of a % a Life is worth
const EDGE := 50        # and being over the stage with the foe off it
const REACT := 12       # frames: no Squire sees what the foe began sooner than this,
const REACT_SLOW := 24  # and the slowest no later
const MOVE_TIME := 16   # frames a walk, a step back or a wait lasts before the next choice
const TRY_TIME := 10    # frames an attack is pressed for
const MAX_EXP := 1000000
const MAX_FIGHTS := 99999
const HURT := Vector2i(40000, 90000)  # thousandths of a %
const ON_FLOOR: Array[int] = [Act.JAB, Act.FTILT, Act.UTILT, Act.DTILT, Act.DASH_ATTACK, Act.FSMASH, Act.USMASH, Act.DSMASH, Act.NSPECIAL,
	Act.SSPECIAL, Act.USPECIAL, Act.DSPECIAL, Act.GRAB, Act.JUMP, Act.SHIELD, Act.SPOT, Act.ROLL_IN, Act.ROLL_OUT, Act.WALK, Act.BACK, Act.WAIT]
const IN_AIR: Array[int] = [Act.NAIR, Act.FAIR, Act.BAIR, Act.UAIR, Act.DAIR, Act.NSPECIAL, Act.SSPECIAL, Act.DSPECIAL, Act.JUMP, Act.AIR_DODGE,
	Act.WALK, Act.BACK, Act.WAIT]
const CARRIES: Array[int] = [Act.DASH_ATTACK, Act.SSPECIAL, Act.USPECIAL, Act.DSPECIAL, Act.ROLL_IN]  # want floor ahead
const MOVES: Array[int] = [Act.WALK, Act.BACK, Act.WAIT, Act.SHIELD]  # held for their time, never "nothing came of it"
const ROOM := 110  # px of it
## What beats a habit of the foe's.
const ANSWERS := {Act.SHIELD: [Act.GRAB], Act.SPOT: [Act.GRAB, Act.WAIT], Act.GRAB: [Act.JUMP, Act.FTILT], Act.JUMP: [Act.UTILT, Act.USMASH],
	Act.ROLL_IN: [Act.DSMASH, Act.DTILT], Act.ROLL_OUT: [Act.WALK, Act.DASH_ATTACK], Act.WALK: [Act.FTILT, Act.DTILT], Act.WAIT: [Act.GRAB, Act.FSMASH],
	Act.JAB: [Act.SHIELD], Act.FTILT: [Act.SHIELD], Act.DTILT: [Act.SHIELD], Act.DASH_ATTACK: [Act.SHIELD], Act.FSMASH: [Act.SHIELD, Act.BACK]}


## What one seat has just done, in this fight only.
class Seen:
	var state := -1
	var move := -1
	var frame := 0
	var jumps := 0
	var still := 0          # frames on his feet without beginning anything
	var sit := 0            # his situation when he last could choose,
	var start := 0          # as he began to do nothing but move,
	var from := 0           # and as he began what he began in this frame
	var last := -1          # his last choice,
	var before := -1        # and the one before it
	var began := -1         # the choice he began in this frame, or -1
	var foe := PackedInt32Array()  # what his foe was doing, newest last


var fighter := ""
var learned := 0         # choices he has learned from
var react := REACT       # frames his player takes to answer an attack
var charge: Array[int] = [0, 0, 0]  # frames he holds his side, up and down smash
var paused := false
var fights := 0          # finished with him by his player, and how many of them won,
var won := 0
var beaten: Dictionary = {}  # and over whom: fighter -> times
var open := true         # others may fight him (view/squire_climb.gd), and what the server has of him:
var rev := 0             # the number of his save there,
var sent := 0            # what was sent last,
var stood := Vector3i.ZERO  # his place, and his fights held and lost there, as his player last saw them
var seen := {}           # who stood at which place round him as his player last saw the tower: id -> place
var told := 1            # the level he was last told to have: a new metal is news once (view/squire_keep.gd), never saved
var _style := PackedInt32Array()
var _tries := PackedInt32Array()
var _score := PackedInt32Array()
var _pairs := PackedInt32Array()  # what follows what
# of this fight, never saved
var _sim := 0
var _at := -1
var _seen: Dictionary = {}    # seat -> Seen
var _habits := PackedInt32Array()
var _waiting: Array[PackedInt32Array] = []  # choices still to be judged: cell, frame, seat's %, foe's %, lives, foe's lives, foe's seat
var _pick := -1               # -1: as the CPU
var _until := 0
var _did := false
var _saw := -1                # what he last took the foe to be doing
var _kept := InputFrame.NEUTRAL
var _book: Squire = null      # who learns from what this one tries: himself if null, else this one stays as he is
var _own := false            # he learns from this fight of his own: his next choice is to be judged


func _init(who := "") -> void:
	fighter = who
	_style.resize(SITS * ACTS)
	_tries.resize(SITS * ACTS)
	_score.resize(SITS * ACTS)
	_pairs.resize(ACTS * ACTS)
	_habits.resize(20 * ACTS)


## 1 to 50, by what he has learned from: about 12,000 choices, some 25 fights, for the last one.
func level() -> int:
	return clampi(1 + Fixed.isqrt(learned / 5), 1, MAX_LEVEL)


## The frames he sees the foe's moves late: his player's own, never under REACT, more at a low level.
func reaction() -> int:
	return clampi(maxi(react, REACT + (MAX_LEVEL - level()) / 4), REACT, REACT_SLOW)


## A finished fight of his player's, against fighters `over` if it was won.
func count_fight(win: bool, over: Array) -> void:
	if fights >= MAX_FIGHTS:
		return
	fights += 1
	won += int(win)
	for who: String in over:
		if win and who in Sim.fighter_list():
			beaten[who] = mini(beaten.get(who, 0) + 1, MAX_FIGHTS)


## The attack his player chooses most (Act), -1: too few seen.
func favorite() -> int:
	var n := PackedInt32Array()
	n.resize(ACTS)
	for i in _style.size():
		n[i % ACTS] += _style[i]
	var top := 0
	for a in range(1, Act.GRAB + 1):
		if n[a] > n[top]:
			top = a
	return top if n[top] >= 10 else -1


## What his player does on the ground far more often than else while the foe does something: (Act, Foe); (-1, -1): nothing clear yet.
func habit() -> Vector2i:
	var n := PackedInt32Array()  # Foe x Act
	n.resize(5 * ACTS)
	for i in _style.size():
		if i / ACTS / 60 % 4 == Me.GROUND:
			n[i / ACTS / 12 % 5 * ACTS + i % ACTS] += _style[i]
	var sums := PackedInt32Array()
	for foe in 5:
		sums.append(0)
		for a in ACTS:
			sums[foe] += n[foe * ACTS + a]
	var all: int = sums[0] + sums[1] + sums[2] + sums[3] + sums[4]
	var out := Vector2i(-1, -1)
	var clearest := 10  # more of a hundred
	for foe in range(1, 5):
		for a in ACTS:
			var here: int = n[foe * ACTS + a]
			if a in [Act.WALK, Act.WAIT] or here < 6 or sums[foe] < 15:
				continue
			var ever := 0
			for other in 5:
				ever += n[other * ACTS + a]
			var more: int = here * 100 / sums[foe] - ever * 100 / all
			if more > clearest:
				clearest = more
				out = Vector2i(a, foe)
	return out


## The fighter his player has beaten most, "" none.
func best_against() -> String:
	var out := ""
	for who: String in Sim.fighter_list():
		if beaten.get(who, 0) > beaten.get(out, 0):
			out = who
	return out


static func foe_does(sim: Sim, t: Fighter) -> int:
	if t.x < sim.stage.floor_left or t.x > sim.stage.floor_right or t.y > sim.stage.floor_y or t.state == S.LEDGE_HANG:
		return Foe.OFF
	if t.shielding():
		return Foe.SHIELDING
	if t.attacking():
		return Foe.OPEN if Bot._lag(t) > 0 else Foe.ATTACKING
	return Foe.OPEN if t.stun > 0 or t.state in [S.HITSTUN, S.TUMBLE, S.KNOCKDOWN, S.DIZZY, S.STUCK, S.HELPLESS] else Foe.FREE


## The small number a moment is filed under. `doing`: what he takes the foe to be doing (Foe), -1 = what the foe does now.
static func situation(sim: Sim, me: int, doing := -1) -> int:
	var f: Fighter = sim.fighters[me]
	var foe: int = Bot._target(sim, me)
	var t: Fighter = sim.fighters[foe if foe >= 0 else me]
	var d: int = absi(t.x - f.x) / SUB
	var near: int = Bot._reach(f)
	var far: int = maxi(Bot._far(f._moves.get_move(Act.FSMASH + 2)), near + 10)  # where only his longest blows land
	var dist: int = 0 if d <= near else (1 if d <= far else (2 if d <= far + 60 else 3))
	var dy: int = (t.y - f.y) / SUB
	var high: int = 1 if absi(dy) <= 25 else (0 if dy < 0 else 2)
	var place: int = Me.GROUND if f.ground >= 0 else Me.AIR
	if f.state == S.LEDGE_HANG:
		place = Me.LEDGE
	elif f.ground < 0 and (f.x < sim.stage.floor_left or f.x > sim.stage.floor_right or f.y > sim.stage.floor_y):
		place = Me.OFF
	var hurt: int = int(f.percent >= HURT.x) + int(f.percent >= HURT.y)
	return ((((int(t.percent >= HURT.y) * 3 + hurt) * 4 + place) * 5 + (doing if doing >= 0 else foe_does(sim, t))) * 3 + high) * 4 + dist


## What fighter `me` has begun since `was`, as an Act, or -1. Walks, steps back and waits count once in MOVE_TIME.
static func action(sim: Sim, me: int, was: Seen) -> int:
	var f: Fighter = sim.fighters[me]
	var foe: int = Bot._target(sim, me)
	var toward: int = signi(sim.fighters[foe].x - f.x) if foe >= 0 else f.facing
	if was.state == -1:
		return -1
	if f.state == was.state and f.move == was.move and f.state_frame >= was.frame and f.jumps_left >= was.jumps:
		if was.still < MOVE_TIME or not can_choose(f):
			return -1
		var x: int = InputFrame.stick_x(f.prev_input)
		return Act.WAIT if absi(x) < 30 else (Act.WALK if x * toward > 0 else Act.BACK)
	match f.state:
		S.ATTACK, S.AIR_ATTACK:
			if f.move == 1 or f.move == 2 or f.move > 14:
				return -1  # the jab goes on; the get-up attack is no choice of his
			return Act.JAB if f.move == 0 else f.move - 2
		S.SPECIAL:
			return Act.NSPECIAL + f.move - Moves.NAMES.size() if f.move >= Moves.NAMES.size() and f.move < Moves.NAMES.size() + 4 and was.state != S.SPECIAL else -1
		S.GRAB:
			return Act.GRAB
		S.JUMPSQUAT:
			return Act.JUMP if was.state != S.JUMPSQUAT else -1
		S.SHIELD:
			return Act.SHIELD if was.state != S.SHIELD_STUN and was.state != S.SHIELD else -1
		S.SPOT_DODGE:
			return Act.SPOT
		S.AIR_DODGE:
			return Act.AIR_DODGE
		S.ROLL_F, S.ROLL_B:
			return Act.ROLL_IN if (f.facing if f.state == S.ROLL_F else -f.facing) == toward else Act.ROLL_OUT
		S.AIR:
			return Act.JUMP if f.jumps_left < was.jumps and was.state == S.AIR else -1
	return -1


## He can choose now.
static func can_choose(f: Fighter) -> bool:
	return f.hitlag == 0 and f.stun == 0 and (f.state in Bot.ACT_STATES or f.state == S.DASH or f.state == S.AIR)


## Looks at seat `me` and his foe, once a frame however often it is asked.
func _watch(sim: Sim, me: int) -> void:
	if sim.get_instance_id() != _sim or sim.frame < _at:
		_sim = sim.get_instance_id()
		_at = -1
		_seen.clear()
		_waiting.clear()
		_habits.fill(0)
		_pick = -1
		_until = 0
		_kept = InputFrame.NEUTRAL
	var foe: int = Bot._target(sim, me)
	if sim.frame == _at or foe < 0:
		return
	_at = sim.frame
	for i: int in [me, foe]:
		var s: Seen = _seen.get_or_add(i, Seen.new())
		var f: Fighter = sim.fighters[i]
		var t: int = foe if i == me else me
		s.began = action(sim, i, s)
		if s.began >= 0:
			s.before = s.last
			s.last = s.began
			s.from = s.start if s.began >= Act.WALK else s.sit
			if i == foe:
				_habits[_face(s.from) * ACTS + s.began] += 1
		s.still = s.still + 1 if can_choose(f) and s.began < 0 else 0
		s.state = f.state
		s.move = f.move
		s.frame = f.state_frame
		s.jumps = f.jumps_left
		s.foe.append(foe_does(sim, sim.fighters[t]))
		if s.foe.size() > REACT_SLOW + 1:
			s.foe.remove_at(0)
		if can_choose(f):
			s.sit = situation(sim, i, s.foe[maxi(s.foe.size() - 1 - REACT, 0)])
		if s.still == 0:
			s.start = s.sit


## Distance and what he faces: what a habit of the foe's hangs on.
static func _face(sit: int) -> int:
	return sit % 4 + sit / 12 % 5 * 4


## Once a frame, before the sim's step, for the seat he learns from: his player's, or (`own`) the one he plays himself. What
## he does himself teaches him what works, not how his player plays.
func learn(sim: Sim, seat: int, own := false) -> void:
	_watch(sim, seat)
	var foe: int = Bot._target(sim, seat)
	if foe < 0 or not _seen.has(seat) or paused:
		return
	_own = own
	var s: Seen = _seen[seat]
	var f: Fighter = sim.fighters[seat]
	var t: Fighter = sim.fighters[foe]
	if s.began >= 0:
		var cell: int = s.from * ACTS + s.began
		if _book == null:
			learned = mini(learned + 1, MAX_EXP)
		if not own:
			_count(cell)
			if s.before >= 0:
				_pairs[s.before * ACTS + s.began] = mini(_pairs[s.before * ACTS + s.began] + 1, 255)
			if (s.began == Act.SHIELD or s.began == Act.SPOT or s.began == Act.ROLL_OUT) and t.attacking() and t.state_frame <= 40:
				react = (react * 7 + clampi(t.state_frame, REACT, REACT_SLOW) + 4) / 8
		if not own:  # his own are judged from the moment he chooses, see _think
			_waiting.append(PackedInt32Array([cell, sim.frame, f.percent, t.percent, f.lives, t.lives, foe]))
	if not own and f.state == S.ATTACK and f.move >= 7 and f.move <= 9 and f.state_frame == f._now().charge + 1 and f.hitlag == 0:
		charge[f.move - 7] = (charge[f.move - 7] * 3 + mini(f.charge, 60) + 2) / 4
	while not _waiting.is_empty() and (sim.frame - _waiting[0][1] >= LATER or sim.winner() != -1):
		_judge(sim, seat, _waiting.pop_front())


func _count(cell: int) -> void:
	_style[cell] += 1
	if _style[cell] > FULL:
		var from: int = cell / ACTS * ACTS
		for i in range(from, from + ACTS):
			_style[i] /= 2


func _judge(sim: Sim, seat: int, w: PackedInt32Array) -> void:
	var f: Fighter = sim.fighters[seat]
	var t: Fighter = sim.fighters[w[6]]
	var got: int = (t.percent - w[3]) / 100 if t.lives >= w[5] else KO
	got -= (f.percent - w[2]) / 100 if f.lives >= w[4] else KO
	got += EDGE * (int(foe_does(sim, t) == Foe.OFF) - int(foe_does(sim, f) == Foe.OFF))
	var into: Squire = _book if _book != null else self
	var n: int = mini(into._tries[w[0]] + 1, TRIES)
	into._tries[w[0]] = n
	into._score[w[0]] += (clampi(got, -LIMIT, LIMIT) * FINE - into._score[w[0]]) / n


## His choice there, an Act, or -1: what the CPU would do. `dice` 0 to 9999, `after`: his last choice, `habit`: what the foe usually does now.
func choose(sit: int, acts: Array[int], dice: int, after := -1, habit := -1) -> int:
	var style := PackedInt32Array()
	var tries := PackedInt32Array()
	var score := PackedInt32Array()
	var seen := 0
	var sum := 0
	var tried := 0
	var left := Vector2i.ZERO  # left to the CPU: how often, and what it brought in all
	for wide in 3:  # the moment itself; knowing little of it, those like it at any height; then whatever the foe does
		style.resize(0)
		style.resize(ACTS)
		tries.resize(0)
		tries.resize(ACTS)
		score.resize(0)
		score.resize(ACTS)
		seen = 0
		sum = 0
		tried = 0
		left = Vector2i.ZERO
		for near in _like(sit, wide):
			var k: int = 2 if near == sit else 1
			var slot: int = near * ACTS + _cpu_slot(sit)
			left += Vector2i(_tries[slot], _score[slot] / FINE * _tries[slot]) * k
			for a in acts:
				var c: int = near * ACTS + a
				if _tries[c] + _style[c] == 0:
					continue
				style[a] += _style[c] * k
				tries[a] += _tries[c] * k
				score[a] += _score[c] / FINE * _tries[c] * k
				seen += _style[c] * k
				tried += _tries[c] * k
				sum += _score[c] / FINE * _tries[c] * k
		if tried >= ENOUGH:
			break
	if tried < ENOUGH:
		return -1
	var mean: int = (sum + left.y) / (tried + left.x)
	var lv: int = level()
	var weight := PackedInt32Array()
	var all: int = 600 * ENOUGH / (ENOUGH + tried) + 2 * lv + 8 * maxi(lv - HALF, 0)  # the CPU's share: it shrinks as he knows more
	if left.x > 0:
		all = _by_score(all, left.y - mean * left.x, left.x)
	var cpu: int = all
	var follow := 0  # how often anything came after his last choice
	if after >= 0:
		for a in acts:
			follow += _pairs[after * ACTS + a]
	var squares := 0
	for a in acts:
		squares += style[a] * style[a]
	var like: int = mini(MAX_LEVEL - lv, HALF)  # to level HALF his player's favorites weigh by their square: nearer to him, but easier to read, so it ends at the last level
	for a in acts:
		var w: int = (1000 * style[a] * style[a] / maxi(squares, 1) * like + 1000 * style[a] / maxi(seen, 1) * (HALF - like)) / HALF + 4  # a little for what his player never does
		if follow > 0 and style[a] > 0:
			w += 300 * _pairs[after * ACTS + a] / follow
		w = _by_score(w, score[a] - mean * tries[a], tries[a])
		if habit >= 0 and ANSWERS.has(habit) and a in ANSWERS[habit]:
			w *= 2
		weight.append(w)
		all += w
	var at: int = dice * all / 10000 - cpu
	for i in weight.size():
		if at < 0:
			break
		at -= weight[i]
		if at < 0:
			return acts[i]
	return -1


## `weight` times two for so many tenths of a % that it brings more than the rest, half for so many less. Drawn to none while seldom tried, and at
## a low level: first he plays as his player does, then better.
func _by_score(weight: int, sum: int, tries: int) -> int:
	var step: int = clampi(sum / (tries + 16) * level() * level() / (MAX_LEVEL * MAX_LEVEL * STEP), -6, 6)
	return weight << step if step >= 0 else weight >> -step


## `sit` and the situations like it: at another damage of his; `wide` 1: and of the foe's, and at any height; 2: and whatever the foe does.
static func _like(sit: int, wide: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for damage in 6 if wide > 0 else 3:
		var d: int = damage if wide > 0 else sit / 720 * 3 + damage
		for foe in Foe.OFF if wide > 1 else 1:
			var e: int = foe if wide > 1 else sit / 12 % 5
			for high in 3 if wide > 0 else 1:
				out.append(((d * 4 + sit / 60 % 4) * 5 + e) * 12 + (high if wide > 0 else sit / 4 % 3) * 4 + sit % 4)
	return out


## Where "left to the CPU" keeps its score: an act nobody can choose there.
static func _cpu_slot(sit: int) -> int:
	return Act.NAIR if sit / 60 % 4 == Me.GROUND else Act.JAB


## What the foe does most in such a moment, if that is clear by now (three times, and half of all), else -1.
func _habit(face: int) -> int:
	var all := 0
	var best := 0
	for a in ACTS:
		var n: int = _habits[face * ACTS + a]
		all += n
		if n > _habits[face * ACTS + best]:
			best = a
	var top: int = _habits[face * ACTS + best]
	return best if top >= 3 and top * 2 >= all else -1


## The input he gives, as Bot.think: once a frame, before the sim's step.
func think(sim: Sim, seat: int) -> int:
	_watch(sim, seat)
	_kept = _think(sim, seat)
	return _kept


func _think(sim: Sim, seat: int) -> int:
	var f: Fighter = sim.fighters[seat]
	var foe: int = Bot._target(sim, seat)
	if foe < 0 or f.state == S.OUT:
		return InputFrame.NEUTRAL
	var st: Stage = sim.stage
	var t: Fighter = sim.fighters[foe]
	var lv: int = level()
	var over: bool = f.x >= st.floor_left and f.x <= st.floor_right and f.y <= st.floor_y
	var cpu: int = Bot.think(sim, seat, Bot.Mode.FIGHT, clampi(1 + lv / 5, 1, 9) if over else 9)
	var s: Seen = _seen[seat]
	if s.began >= 0:
		_did = true
		if not can_choose(f):
			_until = 0
	if f.state == S.ATTACK and f.move >= 7 and f.move <= 9 and f.charging() and f.charge < charge[f.move - 7]:
		return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.c_dir(_kept))
	var late: int = reaction()
	if over and f.ground >= 0 and _unseen(sim, seat, t, late) and InputFrame.buttons(cpu) & (InputFrame.SHIELD | InputFrame.SPECIAL) != 0 and not f.shielding() and f.state != S.SPECIAL:
		cpu = _kept if InputFrame.buttons(_kept) & (InputFrame.SHIELD | InputFrame.SPECIAL) == 0 else InputFrame.NEUTRAL  # the CPU has seen the blow at once: he has not yet, and goes on
	if _pick == Act.SHIELD and sim.frame < _until and (f.state in Bot.ACT_STATES or f.state == S.SHIELD):
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)
	if _pick == Act.JUMP and f.state == S.JUMPSQUAT and t.y < f.y - 30 * SUB:
		return InputFrame.pack(InputFrame.JUMP, 40 * signi(t.x - f.x), 0)  # held: a full hop
	var open: bool = t.state == S.RESPAWN or t.invincible() or t.state == S.LEDGE_HANG
	if not over or not can_choose(f) or open or foe_does(sim, t) == Foe.OFF or (Stage.OPEN_LEFT.has(st.id) and f.x < st.blast_left + Bot.OPEN_ROOM * SUB):
		_pick = -1
		if can_choose(f):
			_until = 0
		return cpu
	var toward: int = signi(t.x - f.x) if t.x != f.x else f.facing
	var ahead: int = (st.floor_right - f.x if toward > 0 else f.x - st.floor_left) / SUB
	var behind: int = (f.x - st.floor_left if toward > 0 else st.floor_right - f.x) / SUB
	var sees: int = s.foe[maxi(s.foe.size() - 1 - late, 0)]
	if sees != _saw and (_pick == -1 or _pick in MOVES):
		_until = 0  # something new: he thinks again
	_saw = sees
	if sim.frame >= _until:
		var fail: bool = _pick >= 0 and not _did and not _pick in MOVES  # nothing came of it: the CPU for a while
		var sit: int = situation(sim, seat, sees)
		var dice: int = (Bot._dice(sim.frame * 16, seat + 16, Bot._salt(sim)) * 100 + Bot._dice(sim.frame * 16, seat + 32, Bot._salt(sim)))
		_pick = -1 if fail else choose(sit, _can(f, ahead, behind), dice, s.last, _habit(_face(situation(sim, foe))))
		if _own and not fail:
			_waiting.append(PackedInt32Array([sit * ACTS + (_pick if _pick >= 0 else _cpu_slot(sit)), sim.frame, f.percent, t.percent, f.lives, t.lives, foe]))
			_own = false
		_did = false
		_until = sim.frame + (MOVE_TIME if _pick in MOVES or _pick == -1 else (24 if _pick == Act.DASH_ATTACK else TRY_TIME))
	return cpu if _pick == -1 else _press(sim, f, t, _pick, toward, ahead, behind)


## The foe's attack or shot is on its way and he cannot have seen it yet.
static func _unseen(sim: Sim, me: int, t: Fighter, late: int) -> bool:
	return ((Bot._threat(sim, me) >= 0 and Bot._threat(sim, me, late) < 0) or (Bot._shot_comes(sim, me, 0) and not Bot._shot_comes(sim, me, late))
		or (Bot._countering(t, 0) and not Bot._countering(t, late)))


## What he may choose here: nothing that could carry him off the stage.
static func _can(f: Fighter, ahead: int, behind: int) -> Array[int]:
	var out: Array[int] = []
	if f.ground < 0 and (ahead < Bot.AERIAL_ROOM or behind < Bot.AERIAL_ROOM):
		return out
	for a: int in ON_FLOOR if f.ground >= 0 else IN_AIR:
		if ((a in CARRIES and ahead < ROOM) or (a == Act.JUMP and (ahead < Bot.AERIAL_ROOM or (f.ground < 0 and f.jumps_left == 0))) or ((a == Act.BACK or a == Act.ROLL_OUT) and behind < Bot.GETUP_ROOM)
				or (a >= Act.NSPECIAL and a <= Act.DSPECIAL and Bot._special(f, a - Act.NSPECIAL) == null)):
			continue
		out.append(a)
	return out


## The input that begins `act`.
static func _press(sim: Sim, f: Fighter, t: Fighter, act: int, toward: int, ahead: int, behind: int) -> int:
	var press: bool = sim.frame % 2 == 0
	var fresh: bool = sim.frame % 8 < 4
	var run: bool = f.state == S.DASH or f.state == S.RUN
	var turn: int = 0 if f.facing == toward else 40 * toward
	match act:
		Act.DASH_ATTACK:
			var strike: bool = press and (f.state == S.RUN or (f.state == S.DASH and f.state_frame >= Fighter.DASH_ATTACK_FROM))
			return InputFrame.pack(InputFrame.ATTACK if strike else 0, 127 * toward, 0) if run or fresh else InputFrame.NEUTRAL
		Act.FSMASH:
			return Bot._tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT)
		Act.USMASH, Act.DSMASH:
			return Bot._tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP if act == Act.USMASH else InputFrame.C_DOWN)
		Act.FTILT:
			return InputFrame.pack(InputFrame.ATTACK if press else 0, 60 * toward, 0)
		Act.FAIR, Act.BAIR:
			return Bot._tap(press, InputFrame.ATTACK, 127 * (f.facing if act == Act.FAIR else -f.facing), 0)
		Act.JAB, Act.NAIR:
			return Bot._tap(press, InputFrame.ATTACK, turn if act == Act.JAB else 0, 0)
		Act.UTILT, Act.DTILT, Act.UAIR, Act.DAIR:
			return Bot._tap(press, InputFrame.ATTACK, 0, {Act.UTILT: -80, Act.DTILT: 80, Act.UAIR: -127, Act.DAIR: 127}[act])
		Act.NSPECIAL, Act.SSPECIAL, Act.USPECIAL, Act.DSPECIAL:
			return Bot._tap(press, InputFrame.SPECIAL, 127 * toward if act == Act.SSPECIAL else (0 if act == Act.USPECIAL else turn), {Act.USPECIAL: -127, Act.DSPECIAL: 127}.get(act, 0))
		Act.GRAB:
			return Bot._tap(press, InputFrame.GRAB, turn, 0)
		Act.JUMP:
			return Bot._tap(press, InputFrame.JUMP, 60 * toward, 0)
		Act.SHIELD:
			return InputFrame.pack(InputFrame.SHIELD, 0, 0)
		Act.SPOT, Act.ROLL_IN, Act.ROLL_OUT, Act.AIR_DODGE:
			return Bot._tap(press, InputFrame.SHIELD, {Act.ROLL_IN: 127, Act.ROLL_OUT: -127}.get(act, 0) * toward, 127 if act == Act.SPOT else 0)
		Act.BACK:
			return InputFrame.pack(0, -80 * toward, 0) if behind >= Bot.DROP_ROOM else InputFrame.NEUTRAL
		Act.WALK:
			if ahead < Bot.DROP_ROOM:
				return InputFrame.NEUTRAL
			if absi(t.x - f.x) > Bot.RUN_FROM * SUB:
				return InputFrame.pack(0, 127 * toward, 0) if run or fresh else InputFrame.NEUTRAL
			return InputFrame.pack(0, 80 * toward, 0)
	return InputFrame.NEUTRAL


## Everything he keeps, at most MAX_BYTES of JSON: whole numbers, and his fighter's name. A cell is one number: its distance from the cell
## before it, then 10 bits of score, 7 of tries, 5 of style. When it is too much, what his player did least goes first, and before that
## what he only tried himself.
func to_data() -> Dictionary:
	var pairs: Array = []
	for i in _pairs.size():
		if _pairs[i] >= 4 and pairs.size() < 100:
			pairs.append(i << 8 | _pairs[i])
	var out := {"v": VERSION, "fighter": fighter, "exp": learned, "react": react, "charge": charge.duplicate(), "pairs": pairs, "cells": [],
		"fights": fights, "won": won, "beaten": beaten.duplicate()}
	var known := PackedInt64Array()  # the best known first
	for i in _style.size():
		if _style[i] + _tries[i] > 0:
			known.append(((FULL - _style[i]) * (TRIES + 1) + TRIES - _tries[i]) << 20 | i)
	known.sort()
	var fits := 0
	var most: int = mini(known.size(), MAX_CELLS)
	while fits < most:
		var n: int = (fits + most + 1) / 2
		out.cells = _cells(known.slice(0, n))
		if JSON.stringify(out).length() <= MAX_BYTES:
			fits = n
		else:
			most = n - 1
	out.cells = _cells(known.slice(0, fits))
	return out


func _cells(known: PackedInt64Array) -> Array:
	var at: Array = Array(known).map(func(k: int) -> int: return k & 0xFFFFF)
	at.sort()
	var out: Array = []
	var before := -1
	for i: int in at:
		out.append((i - before) << 22 | (clampi(_score[i] / FINE, -LIMIT, LIMIT) + 512) << 12 | _tries[i] << 5 | _style[i])
		before = i
	return out


static func _whole(v: Variant, lo: int, hi: int) -> bool:
	return (v is int or (v is float and v == floorf(v))) and v >= lo and v <= hi


## The Squire kept in `d`, or null if anything in it is not as to_data() writes it: it may come from another player.
static func from_data(d: Variant) -> Squire:
	if not d is Dictionary or not d.has_all(["v", "fighter", "exp", "react", "charge", "pairs", "cells"]) or not _whole(d.v, 1, VERSION):
		return null
	var old: bool = d.v == 1
	if d.size() != (7 if old else 10) or not old and not d.has_all(["fights", "won", "beaten"]):
		return null
	if not d.fighter is String or not d.fighter in Sim.fighter_list():
		return null
	if not _whole(d.exp, 0, MAX_EXP) or not _whole(d.react, REACT, REACT_SLOW) or not (d.charge is Array and d.pairs is Array and d.cells is Array):
		return null
	if d.charge.size() != 3 or d.pairs.size() > 100 or d.cells.size() > MAX_CELLS:
		return null
	var out := Squire.new(d.fighter)
	out.learned = int(d.exp)
	out.react = int(d.react)
	out.told = out.level()
	if not old:
		if not _whole(d.fights, 0, MAX_FIGHTS) or not _whole(d.won, 0, int(d.fights)) or not d.beaten is Dictionary:
			return null
		out.fights = int(d.fights)
		out.won = int(d.won)
		for who: Variant in d.beaten:
			if not who is String or not who in Sim.fighter_list() or not _whole(d.beaten[who], 1, MAX_FIGHTS):
				return null
			out.beaten[who] = int(d.beaten[who])
	for i in 3:
		if not _whole(d.charge[i], 0, 60):
			return null
		out.charge[i] = int(d.charge[i])
	var at := -1
	for v: Variant in d.pairs:
		if not _whole(v, 0, (ACTS * ACTS << 8) - 1) or int(v) >> 8 <= at or int(v) & 255 < 4:
			return null
		at = int(v) >> 8
		out._pairs[at] = int(v) & 255
	at = -1
	for v: Variant in d.cells:
		if not _whole(v, 1 << 22, (SITS * ACTS + 1) << 22):
			return null
		at += int(v) >> 22
		var score: int = (int(v) >> 12 & 1023) - 512
		if at >= SITS * ACTS or score < -LIMIT or int(v) & 4095 == 0:
			return null
		out._score[at] = score * FINE
		out._tries[at] = int(v) >> 5 & 127
		out._style[at] = int(v) & 31
	return out if old or out.to_data().cells.size() == d.cells.size() else null  # too big: to_data() would have left some out
