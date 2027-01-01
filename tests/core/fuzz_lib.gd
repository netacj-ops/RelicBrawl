extends RefCounted
## The fuzz harness of tests/core/test_fuzz.gd, from the full audit (FUZZ-4): seeded input generators (five mixes and a
## raw one), the per-frame invariant checker, a runner that records the whole input script, a script shrinker for
## hunting a failure down, and the mirror-world helpers. Not a test itself: GUT runs only test_*.gd.
## Use: const Lib := preload("res://tests/core/fuzz_lib.gd").

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const Fixture := preload("res://tests/core/combat_fixture.gd")

enum Mix { UNIFORM, BIASED, KEYBOARD, MASH, PRESSURE, RAW }
const MIX_NAMES: PackedStringArray = ["uniform", "biased", "keyboard", "mash", "pressure", "raw28"]

# Stick values around every threshold the sim reads (MVP §2.3, §4.7), both signs are drawn.
const STICKS: PackedInt32Array = [0, 23, 24, 25, 26, 31, 32, 50, 51, 63, 64, 75, 76, 83, 84, 86, 87, 88, 89, 90, 91, 94,
	95, 101, 102, 107, 108, 119, 120, 127, 127, 127]

const GROUND_ONLY: Array[int] = [S.IDLE, S.WALK, S.DASH, S.RUN, S.RUN_TURN, S.CROUCH, S.JUMPSQUAT, S.LANDING, S.ATTACK,
	S.SHIELD, S.SHIELD_STUN, S.SHIELD_DROP, S.BREAK_DOWN, S.DIZZY, S.DIZZY_END, S.ROLL_F, S.ROLL_B, S.SPOT_DODGE,
	S.KNOCKDOWN, S.DOWN_DAMAGE, S.GETUP, S.TURN, S.TURN_DASH, S.SKID, S.TEETER, S.GETUP_ROLL_F, S.GETUP_ROLL_B, S.TAUNT, S.STUCK]
const AIR_ONLY: Array[int] = [S.AIR, S.TRUMPED, S.LEDGE_HANG, S.LEDGE_CLIMB, S.LEDGE_ROLL, S.LEDGE_JUMP, S.RESPAWN, S.OUT,
	S.AIR_ATTACK, S.SHIELD_BREAK, S.AIR_DODGE, S.TUMBLE, S.HELPLESS]
const RARE: Array[int] = [S.KNOCKDOWN, S.DOWN_DAMAGE, S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B, S.LEDGE_HANG,
	S.LEDGE_CLIMB, S.LEDGE_ROLL, S.LEDGE_JUMP, S.TRUMPED, S.SHIELD_BREAK, S.BREAK_DOWN, S.DIZZY, S.DIZZY_END,
	S.RESPAWN, S.OUT, S.TEETER, S.TURN, S.TURN_DASH, S.SKID, S.RUN_TURN]

static var _real_tuning: Tuning = null
static var _real_moves: Moves = null
static var _fix_moves: Moves = null


static func state_name(s: int) -> String:
	return S.keys()[s] if s >= 0 and s < S.size() else "?%d" % s


## real: content/tuning.json and content/moves/short_sword.json, loaded as view/main.gd does. Else Tuning.new() and
## the frozen fixture moveset, as the core tests do.
static func make_sim(players: int, lives: int, real: bool, seed_value: int = 1) -> Sim:
	var sim: Sim
	if real:
		if _real_tuning == null:
			_real_tuning = Tuning.from_file()
			_real_moves = Moves.from_file()
		sim = Sim.new(players, seed_value, lives, _real_tuning, _real_moves)
	else:
		if _fix_moves == null:
			_fix_moves = Fixture.moves()
		sim = Sim.new(players, seed_value, lives, Tuning.new(), _fix_moves)
	return sim


static func content_errors() -> PackedStringArray:
	make_sim(2, 1, true)
	return _real_tuning.errors + _real_moves.errors


# ---------------------------------------------------------------------------------------------------------------
# Input generators
# ---------------------------------------------------------------------------------------------------------------

class Gen:
	const P_FIGHT := 0
	const P_SHIELD := 1
	const P_LEDGE := 2
	const P_PASSIVE := 3
	const P_RUNNER := 4
	const P_LOCK := 5
	const P_KEYS := 6
	const P_COUNT := 7
	const KEY_COUNT := 12  # left right up down mod jump attack smash shield special grab taunt

	var rng: Rng
	var mix: int
	var n: int
	var hold := PackedInt32Array()
	var cur := PackedInt32Array()
	var keys: Array[PackedInt32Array] = []
	var key_left: Array[PackedInt32Array] = []
	var prog := PackedInt32Array()
	var prog_left := PackedInt32Array()
	var side := PackedInt32Array()
	var run_sx := PackedInt32Array()
	var run_left := PackedInt32Array()
	var mash_mask := PackedInt32Array()
	var prog_visits := PackedInt32Array()
	var pin := PackedInt32Array()   # pressure: a fixed program per player, -1 = drawn at random
	var pin_side := 0               # pressure: -1 or 1 pins the ledge every P_LEDGE plays at
	var survive := 0                # permille of off-stage frames on which the CPU's way home replaces the mix's input

	func _init(mix_: int, players: int, seed_value: int) -> void:
		mix = mix_
		n = players
		rng = Rng.new(seed_value * 7919 + mix_ * 104729 + players * 31 + 17)
		hold.resize(n)
		cur.resize(n)
		cur.fill(InputFrame.NEUTRAL)
		prog.resize(n)
		prog_left.resize(n)
		side.resize(n)
		side.fill(1)
		run_sx.resize(n)
		run_left.resize(n)
		mash_mask.resize(n)
		prog_visits.resize(P_COUNT)
		pin.resize(n)
		pin.fill(-1)
		for p in n:
			var k := PackedInt32Array()
			k.resize(KEY_COUNT)
			keys.append(k)
			var l := PackedInt32Array()
			l.resize(KEY_COUNT)
			key_left.append(l)

	func next(sim: Sim) -> PackedInt32Array:
		var out := PackedInt32Array()
		out.resize(n)
		for p in n:
			match mix:
				Mix.UNIFORM:
					out[p] = _uniform(p)
				Mix.BIASED:
					out[p] = _biased(sim, p)
				Mix.KEYBOARD:
					out[p] = _keyboard(p)
				Mix.MASH:
					out[p] = _mash(p)
				Mix.PRESSURE:
					out[p] = _pressure(sim, p)
				_:
					out[p] = rng.next_u32() & 0x0FFFFFFF  # anything a peer's packet can carry (Rollback.INPUT_MASK)
			if survive > 0 and mix != Mix.PRESSURE and _off_stage(sim, p) and rng.range_int(0, 999) < survive:
				out[p] = Bot.think(sim, p, Bot.Mode.STAND)
		return out

	func _off_stage(sim: Sim, p: int) -> bool:
		var f: Fighter = sim.fighters[p]
		var st: Stage = sim.stage
		return f.ground < 0 and f.state != S.RESPAWN and f.state != S.OUT and (f.x < st.floor_left or f.x > st.floor_right or f.y > st.floor_y)

	func _stick() -> int:
		var r: int = rng.range_int(0, 99)
		if r < 20:
			return 0
		if r < 60:
			return rng.range_int(-127, 127)
		var v: int = STICKS[rng.range_int(0, STICKS.size() - 1)]
		return v if rng.chance_permille(500) else -v

	func _uniform(p: int) -> int:
		if hold[p] > 0:
			hold[p] -= 1
			return cur[p]
		var r: int = rng.range_int(0, 99)
		hold[p] = 0 if r < 55 else (rng.range_int(1, 8) if r < 90 else rng.range_int(9, 70))
		var b: int = rng.next_u32() & 0xFF
		if rng.chance_permille(600):
			b &= rng.next_u32() & rng.next_u32() & 0xFF  # sparse: each bit about 1 in 8
		cur[p] = InputFrame.pack(b, _stick(), _stick(), rng.range_int(0, 7), rng.chance_permille(500))
		return cur[p]

	func _nearest(sim: Sim, me: int) -> int:
		var best := -1
		var best_d := 0
		for i in sim.fighters.size():
			var o: Fighter = sim.fighters[i]
			if i == me or o.state == S.OUT:
				continue
			var d: int = absi(o.x - sim.fighters[me].x)
			if best < 0 or d < best_d:
				best = i
				best_d = d
		return best

	func _biased(sim: Sim, p: int) -> int:
		if hold[p] > 0:
			hold[p] -= 1
			return cur[p]
		var f: Fighter = sim.fighters[p]
		var t: int = _nearest(sim, p)
		var dir: int = f.facing
		if t >= 0 and sim.fighters[t].x != f.x:
			dir = signi(sim.fighters[t].x - f.x)
		var r: int = rng.range_int(0, 99)
		hold[p] = 0 if r < 60 else (rng.range_int(1, 6) if r < 90 else rng.range_int(7, 30))
		r = rng.range_int(0, 99)
		var mags: PackedInt32Array = [127, 127, 127, 108, 100, 86, 64, 30]
		var sx: int = 0
		if r < 70:
			sx = dir * mags[rng.range_int(0, mags.size() - 1)]
		elif r < 80:
			sx = -dir * 127
		r = rng.range_int(0, 99)
		var sy: int = 0
		if r < 10:
			sy = -127
		elif r < 20:
			sy = 127
		elif r < 30:
			sy = _stick()
		var b: int = 0
		var c: int = InputFrame.C_NONE
		if rng.chance_permille(300):
			b |= InputFrame.ATTACK
		if rng.chance_permille(80):
			b |= InputFrame.SMASH
			r = rng.range_int(0, 9)
			c = (InputFrame.C_RIGHT if dir > 0 else InputFrame.C_LEFT) if r < 6 else (InputFrame.C_UP if r < 8 else InputFrame.C_DOWN)
		if rng.chance_permille(100):
			b |= InputFrame.JUMP
		if rng.chance_permille(80):
			b |= InputFrame.SHIELD
		if rng.chance_permille(30):
			b |= InputFrame.SPECIAL
		if rng.chance_permille(20):
			b |= InputFrame.GRAB
		if rng.chance_permille(20):
			b |= InputFrame.JUMP_BOTH | InputFrame.JUMP
		cur[p] = InputFrame.pack(b, sx, sy, c, p % 2 == 0)
		return cur[p]

	## Exactly what InputReader._read_keys builds from 12 keys, each held and let go for random runs of frames.
	func _keyboard(p: int) -> int:
		var k: PackedInt32Array = keys[p]
		var l: PackedInt32Array = key_left[p]
		for i in KEY_COUNT:
			if l[i] > 0:
				l[i] -= 1
				continue
			k[i] = 1 - k[i]
			var long_hold: bool = rng.chance_permille(80)
			if k[i] == 1:
				match i:
					0, 1:
						l[i] = rng.range_int(1, 12) if not long_hold else rng.range_int(13, 90)
					2, 3:
						l[i] = rng.range_int(1, 8) if not long_hold else rng.range_int(9, 40)
					4:
						l[i] = rng.range_int(5, 60)
					6:
						l[i] = rng.range_int(1, 6) if not long_hold else rng.range_int(7, 90)
					8:
						l[i] = rng.range_int(1, 20) if not long_hold else rng.range_int(21, 420)
					_:
						l[i] = rng.range_int(1, 8) if not long_hold else rng.range_int(9, 70)
			else:
				match i:
					0, 1:
						l[i] = rng.range_int(1, 30)
					2, 3:
						l[i] = rng.range_int(4, 90)
					4:
						l[i] = rng.range_int(20, 200)
					5:
						l[i] = rng.range_int(3, 80)
					6:
						l[i] = rng.range_int(1, 40)
					7:
						l[i] = rng.range_int(15, 150)
					8:
						l[i] = rng.range_int(8, 150)
					_:
						l[i] = rng.range_int(60, 600)
		keys[p] = k
		key_left[p] = l
		return keys_to_input(k)

	static func keys_to_input(k: PackedInt32Array) -> int:
		var b: int = 0
		if k[5] == 1:
			b |= InputFrame.JUMP
		if k[6] == 1:
			b |= InputFrame.ATTACK
		if k[8] == 1:
			b |= InputFrame.SHIELD
		if k[9] == 1:
			b |= InputFrame.SPECIAL
		if k[10] == 1:
			b |= InputFrame.GRAB
		if k[11] == 1:
			b |= InputFrame.TAUNT
		var m: int = 86 if k[4] == 1 else 127
		var sx: int = (m if k[1] == 1 else 0) - (m if k[0] == 1 else 0)
		var sy: int = (m if k[3] == 1 else 0) - (m if k[2] == 1 else 0)
		var c: int = InputFrame.C_NONE
		if k[7] == 1:
			b |= InputFrame.SMASH
			c = InputFrame.C_UP if k[2] == 1 else (InputFrame.C_DOWN if k[3] == 1 else (InputFrame.C_LEFT if k[0] == 1 else (InputFrame.C_RIGHT if k[1] == 1 else InputFrame.C_NONE)))
			sy = 0
		return InputFrame.pack(b, sx, sy, c)

	## Buttons hammered on and off every frame, the stick thrown between its ends.
	func _mash(p: int) -> int:
		if hold[p] <= 0:
			hold[p] = rng.range_int(10, 120)
			mash_mask[p] = rng.next_u32() & 0x7F
			if rng.chance_permille(300):
				mash_mask[p] &= rng.next_u32() & 0x7F
			run_sx[p] = rng.range_int(0, 5)
		hold[p] -= 1
		var phase: int = hold[p] & 1
		var b: int = mash_mask[p] if phase == 0 else (rng.next_u32() & mash_mask[p] & 0x7F if rng.chance_permille(200) else 0)
		var ends: PackedInt32Array = [-127, 0, 127]
		var sx: int = 0
		var sy: int = 0
		match run_sx[p]:
			0:
				sx = 127 if phase == 0 else -127
			1:
				sy = 127 if phase == 0 else -127
			2:
				sx = ends[rng.range_int(0, 2)]
				sy = ends[rng.range_int(0, 2)]
			3:
				sx = 127 if (hold[p] / 2) & 1 == 0 else -127
			4:
				sx = 127 if phase == 0 else 0
				sy = 127 if (hold[p] / 3) & 1 == 0 else 0
			_:
				pass
		return InputFrame.pack(b, sx, sy, rng.range_int(0, 4), true)

	static func _dice(frame: int, me: int, salt: int) -> int:
		var h: int = frame * 73856093 + me * 19349663 + salt * 83492791
		h = (h ^ (h >> 13)) & 0xFFFFF
		h = (h * 1274126177) & 0x7FFFFFFF
		return (h ^ (h >> 16)) % 100

	## Scripted pressure: each fighter runs a small program for a few hundred frames, then draws another. Together they
	## make knockdowns, locks, getup options, ledge play, trumps and shield breaks far more often than noise does.
	func _pressure(sim: Sim, p: int) -> int:
		var f: Fighter = sim.fighters[p]
		if prog_left[p] <= 0:
			prog_left[p] = rng.range_int(250, 900)
			var r: int = rng.range_int(0, 99)
			if r < 22:
				prog[p] = P_FIGHT
			elif r < 34:
				prog[p] = P_SHIELD
			elif r < 56:
				prog[p] = P_LEDGE
			elif r < 70:
				prog[p] = P_PASSIVE
			elif r < 82:
				prog[p] = P_RUNNER
			elif r < 94:
				prog[p] = P_LOCK
			else:
				prog[p] = P_KEYS
			if pin[p] >= 0:
				prog[p] = pin[p]
			side[p] = -1 if f.x < 240 * SUB else 1
			if rng.chance_permille(350):
				side[p] = -side[p]
			if rng.chance_permille(250):  # a shared ledge now and then, for trumps
				for q in n:
					if q != p and prog[q] == P_LEDGE:
						side[p] = side[q]
			if pin_side != 0:
				side[p] = pin_side
			prog_visits[prog[p]] += 1
		prog_left[p] -= 1
		var press: bool = sim.frame % 2 == 0
		if f.state == S.OUT:
			return N
		if f.state == S.KNOCKDOWN and prog[p] != P_KEYS:
			return _lying(sim, p, press)
		if f.state == S.DIZZY and _dice(sim.frame / 64, p, 3) < 40:
			return InputFrame.pack(InputFrame.ATTACK | InputFrame.JUMP if press else 0, 127 if press else -127, 0)
		match prog[p]:
			P_FIGHT:
				return Bot.think(sim, p, Bot.Mode.FIGHT)
			P_SHIELD:
				if f.ground < 0:
					return Bot.think(sim, p, Bot.Mode.STAND)
				var d: int = _dice(sim.frame / 40, p, 5)
				return InputFrame.pack(InputFrame.SHIELD, (d % 3 - 1) * 100, ((d / 3) % 3 - 1) * 60)
			P_LEDGE:
				return _ledge_play(sim, p, press)
			P_PASSIVE:
				var st: Stage = sim.stage
				if f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right or f.y > st.floor_y):
					return Bot.think(sim, p, Bot.Mode.STAND)
				if f.state == S.RESPAWN:
					return Bot.think(sim, p, Bot.Mode.STAND)
				return N
			P_RUNNER:
				return _runner(sim, p, press)
			P_LOCK:
				return _locker(sim, p, press)
			_:
				return _keyboard(p)

	func _lying(sim: Sim, p: int, press: bool) -> int:
		var f: Fighter = sim.fighters[p]
		if pin[p] == P_PASSIVE:
			return N  # a lab's victim lies the whole timer, so the locker gets to him
		var d: int = _dice(sim.frame / 300, p, 11)  # one choice per knockdown, more or less
		var from: int = Fighter.DOWN_BOUND + d % 40
		if d < 25 or f.state_frame < from:
			return N  # lie the whole timer
		if d < 40:
			return InputFrame.pack(InputFrame.ATTACK if press else 0, 0, 0)
		if d < 48:
			return InputFrame.pack(InputFrame.SPECIAL if press else 0, 0, 0)
		if d < 56:
			return InputFrame.pack(InputFrame.SMASH if press else 0, 0, 0, InputFrame.C_LEFT)
		if d < 68:
			return InputFrame.pack(0, 127, 0)
		if d < 80:
			return InputFrame.pack(0, -127, 0)
		if d < 92:
			return InputFrame.pack(0, 0, -127)
		return InputFrame.pack(InputFrame.SHIELD | InputFrame.JUMP if press else 0, 0, 100)

	func _ledge_play(sim: Sim, p: int, press: bool) -> int:
		var f: Fighter = sim.fighters[p]
		var st: Stage = sim.stage
		var sd: int = side[p]
		var edge_x: int = st.floor_left if sd < 0 else st.floor_right
		var d: int = _dice(sim.frame / 48, p, 7)
		if f.state == S.RESPAWN:
			return InputFrame.pack(0, 127 * sd, 0)
		if f.state == S.LEDGE_HANG:
			var toward: int = st.ledge_side(f.ledge)
			var wait: int = Fighter.ledge_wait(f.ledge_grabs) + (d % 5) * 4
			if f.state_frame < wait:
				return N
			var fresh: bool = sim.frame % 6 < 3
			match d % 10:
				0:
					return InputFrame.pack(0, 127 * toward, 0) if fresh else N
				1:
					return InputFrame.pack(InputFrame.SHIELD if fresh else 0, 0, 0)
				2:
					return InputFrame.pack(InputFrame.JUMP if fresh else 0, 0, 0)
				3:
					return InputFrame.pack(0, -127 * toward, 0) if fresh else N
				4:
					return InputFrame.pack(0, 0, 127) if fresh else N
				5:
					return InputFrame.pack(0, 0, -127) if fresh else N
				6:
					return InputFrame.pack(0, 0, -80) if fresh else N
				_:
					return N  # hang: the timeout, or a trump
		if f.state == S.LEDGE_CLIMB or f.state == S.LEDGE_ROLL or f.state == S.LEDGE_JUMP or f.state == S.TRUMPED:
			return N
		if f.ground >= 0:
			var inside: int = (edge_x - f.x) * sd
			if d % 4 == 0 and inside < 24 * SUB:
				return InputFrame.pack(0, 60 * sd, 0)  # under teeter_stick: he teeters
			if d % 4 == 1 and inside < 40 * SUB:  # turn to face the stage, then hop off backward: a grab facing the stage
				if f.facing == sd:
					return InputFrame.pack(0, -40 * sd, 0)
				return InputFrame.pack(InputFrame.JUMP, 127 * sd, 0) if press else N
			return InputFrame.pack(0, 127 * sd, 0)
		var out_d: int = (f.x - edge_x) * sd
		var below: int = f.y - st.floor_y
		if out_d < 0:
			return InputFrame.pack(0, 127 * sd, 0)
		var sx: int = 0
		if out_d > 22 * SUB:
			sx = -127 * sd
		elif out_d < 9 * SUB:
			sx = 64 * sd
		var b: int = 0
		if below > 40 * SUB and f.vy > 0 and f.jumps_left > 0 and press:
			b = InputFrame.JUMP
		elif below > 40 * SUB and f.dodged == 0 and d % 3 == 0 and press:
			return InputFrame.pack(InputFrame.SHIELD, -127 * sd, -127)  # a directional air dodge up to the ledge
		return InputFrame.pack(b, sx, 0)

	func _runner(sim: Sim, p: int, press: bool) -> int:
		var f: Fighter = sim.fighters[p]
		var st: Stage = sim.stage
		if f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right or f.y > st.floor_y):
			return Bot.think(sim, p, Bot.Mode.STAND)
		if f.state == S.RESPAWN:
			return Bot.think(sim, p, Bot.Mode.STAND)
		if run_left[p] <= 0:
			var opts: PackedInt32Array = [127, -127, 127, -127, 0, 0, 80, -80, 60, -60, 100, -100, 127, -127]
			run_sx[p] = opts[rng.range_int(0, opts.size() - 1)]
			var r: int = rng.range_int(0, 99)
			run_left[p] = rng.range_int(1, 6) if r < 45 else (rng.range_int(7, 30) if r < 85 else rng.range_int(31, 120))
		run_left[p] -= 1
		var b: int = 0
		var r2: int = rng.range_int(0, 999)
		if r2 < 25:
			b |= InputFrame.JUMP
		elif r2 < 50:
			b |= InputFrame.SHIELD
		elif r2 < 70:
			b |= InputFrame.ATTACK
		return InputFrame.pack(b, run_sx[p], 127 if r2 > 985 else 0)

	## Lands a falling nair or fair on a lying fighter (the hits that lock at low knockback), else fights.
	func _locker(sim: Sim, p: int, press: bool) -> int:
		var f: Fighter = sim.fighters[p]
		var t: int = _nearest(sim, p)
		if t < 0:
			return N
		var g: Fighter = sim.fighters[t]
		var lying: bool = g.state == S.KNOCKDOWN or g.state == S.DOWN_DAMAGE
		if not lying:
			return Bot.think(sim, p, Bot.Mode.FIGHT)
		var dx: int = (g.x - f.x) / SUB
		if f.ground >= 0:
			if f.state == S.JUMPSQUAT:
				return N  # Jump let go before the take-off: the short hop
			if absi(dx) > 40:
				return InputFrame.pack(0, 127 * signi(dx), 0)
			if absi(dx) > 12:
				return InputFrame.pack(0, 80 * signi(dx), 0)
			return InputFrame.pack(InputFrame.JUMP if press else 0, 0, 0)
		if f.state == S.AIR and f.vy > 0:
			return InputFrame.pack(InputFrame.ATTACK if press else 0, 0, 0)  # stick at rest: nair, whose late hit locks
		return InputFrame.pack(0, 60 * signi(dx) if absi(dx) > 4 else 0, 0)


# ---------------------------------------------------------------------------------------------------------------
# The invariant checker
# ---------------------------------------------------------------------------------------------------------------

class Checker:
	var sim: Sim
	var n: int
	var label: String
	var count := 0                       # every violation
	var kinds: Dictionary = {}           # kind -> how many
	var first: Dictionary = {}           # kind -> {frame, player, msg}: the first of each kind
	var notes: Dictionary = {}           # things worth counting that are no violation
	var visits := PackedInt64Array()     # frames spent per state
	var entries := PackedInt64Array()    # times entered per state
	var max_sf := PackedInt32Array()     # the largest state_frame seen per state
	var max_stay := PackedInt32Array()   # the longest unbroken stay per state, real frames
	var max_seen: Dictionary = {}        # field -> largest absolute value seen
	var _stay := PackedInt32Array()
	var _prev_state := PackedInt32Array()
	var _prev_sf := PackedInt32Array()
	var _was_out: Array[bool] = []
	var _getup_hit: Array[bool] = []
	var _lives := PackedInt32Array()
	var _px := PackedInt32Array()
	var _py := PackedInt32Array()
	var _pkb := PackedInt32Array()
	var _ppct := PackedInt32Array()
	var _pang := PackedInt32Array()
	var _prev_state_before := PackedInt32Array()
	var _phl := PackedInt32Array()
	var _ended_at := -1
	var _end_state := PackedInt64Array()
	var move_uses := PackedInt32Array()
	var _gtab := PackedByteArray()
	var _atab := PackedByteArray()
	var hits := 0
	var shield_hits := 0
	var kos := 0
	var trumps := 0
	var crossings := 0
	var killed := 0

	func _init(sim_: Sim, label_: String) -> void:
		sim = sim_
		n = sim.fighters.size()
		label = label_
		visits.resize(S.size())
		entries.resize(S.size())
		max_sf.resize(S.size())
		max_stay.resize(S.size())
		_stay.resize(n)
		_prev_state.resize(n)
		_prev_sf.resize(n)
		_lives.resize(n)
		_px.resize(n)
		_py.resize(n)
		_pkb.resize(n)
		_ppct.resize(n)
		_pang.resize(n)
		_prev_state_before.resize(n)
		_phl.resize(n)
		move_uses.resize(Moves.NAMES.size())
		_gtab.resize(S.size())
		_atab.resize(S.size())
		for g in GROUND_ONLY:
			_gtab[g] = 1
		for a in AIR_ONLY:
			_atab[a] = 1
		for i in n:
			_prev_state[i] = sim.fighters[i].state
			_was_out.append(false)
			_getup_hit.append(false)
			_lives[i] = sim.fighters[i].lives

	func before_step() -> void:
		for i in n:
			_was_out[i] = sim.fighters[i].state == S.OUT
			_lives[i] = sim.fighters[i].lives
			_px[i] = sim.fighters[i].x
			_py[i] = sim.fighters[i].y
			_pkb[i] = sim.fighters[i].kb_speed
			_ppct[i] = sim.fighters[i].percent
			_pang[i] = sim.fighters[i].kb_angle
			_prev_state_before[i] = sim.fighters[i].state
			_phl[i] = sim.fighters[i].hitlag

	func bad(kind: String, player: int, msg: String) -> void:
		count += 1
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if not first.has(kind):
			var f: Fighter = sim.fighters[player] if player >= 0 else null
			var where: String = ""
			if f != null:
				where = " [%s sf=%d x=%d y=%d vx=%d vy=%d ground=%d hitlag=%d stun=%d kb=%d@%d move=%d]" % [
					S.keys()[f.state], f.state_frame, f.x, f.y, f.vx, f.vy, f.ground, f.hitlag, f.stun, f.kb_speed, f.kb_angle, f.move]
			first[kind] = {"frame": sim.frame - 1, "player": player, "msg": msg + where}

	func note(kind: String) -> void:
		notes[kind] = int(notes.get(kind, 0)) + 1

	func _range(kind: String, i: int, v: int, lo: int, hi: int) -> void:
		if v < lo or v > hi:
			bad(kind, i, "%s = %d, outside %d..%d" % [kind, v, lo, hi])

	func _seen(field: String, v: int) -> void:
		if absi(v) > int(max_seen.get(field, 0)):
			max_seen[field] = absi(v)

	## Call after every sim.step(). `ended_before`: winner() was not -1 before the step.
	func after_step(ended_before: bool) -> void:
		var st: Stage = sim.stage
		var t: Tuning = sim.tuning
		if ended_before:
			if _end_state != sim.save_state().slice(Sim.HEADER):
				bad("moved_after_the_end", -1, "a fighter field changed after winner() was set")
			if not sim.events.is_empty():
				bad("events_after_the_end", -1, "events after the match was over")
			return
		var hang: Array[int] = [-1, -1]
		var alive := 0
		for i in n:
			var f: Fighter = sim.fighters[i]
			var s: int = f.state
			visits[s] += 1
			if s != _prev_state[i] or f.state_frame < _prev_sf[i]:
				entries[s] += 1
				_stay[i] = 0
				if f.attacking() and f.move >= 0 and f.move < move_uses.size():
					move_uses[f.move] += 1
				if s == S.TRUMPED:
					trumps += 1
				if (s == S.HITSTUN or s == S.TUMBLE) and (_prev_state[i] == S.LEDGE_CLIMB or _prev_state[i] == S.LEDGE_ROLL):
					_getup_hit[i] = true
			_stay[i] += 1
			if _stay[i] > max_stay[s]:
				max_stay[s] = _stay[i]
			if f.state_frame > max_sf[s]:
				max_sf[s] = f.state_frame
			_prev_state[i] = s
			_prev_sf[i] = f.state_frame
			if f.lives > 0:
				alive += 1

			# --- ground and air ---
			if f.ground < 0 and _gtab[s] == 1:
				bad("ground_state_in_air", i, "a ground state with ground == -1")
			if f.ground >= 0 and _atab[s] == 1:
				bad("air_state_on_ground", i, "an air state with ground == %d" % f.ground)
			if f.ground >= 0:
				if f.ground > st.platforms.size():
					bad("ground_index", i, "ground = %d with %d thin platforms" % [f.ground, st.platforms.size()])
				elif f.y + f._lifted() != st.surface_y(f.ground) or not st.on_surface(f.ground, f.x):
					bad("grounded_off_surface", i, "grounded but not on the surface's top inside its ends")
				if f.airtime != 0:
					bad("grounded_airtime", i, "airtime %d on the ground" % f.airtime)
				if f.jumps_left != t.air_jumps:
					bad("grounded_jumps", i, "jumps_left %d on the ground" % f.jumps_left)
				if f.ledge_grabs != 0:
					bad("grounded_ledge_grabs", i, "ledge_grabs %d on the ground" % f.ledge_grabs)
				if f.fast_fall != 0 or f.dodged != 0 or f.short_hop != 0 or f.top_fall != 0 or f.boost != 0:
					bad("grounded_air_flags", i, "fast_fall %d dodged %d short_hop %d top_fall %d boost %d on the ground" % [
						f.fast_fall, f.dodged, f.short_hop, f.top_fall, f.boost])
				if f.vy != 0:
					bad("grounded_vy", i, "vy %d on the ground" % f.vy)
			# --- nobody inside the solid stage ---
			var inside: bool = (f.x + Fighter.HALF_W > st.floor_left and f.x - Fighter.HALF_W < st.floor_right
				and f.y > st.floor_y and f.y - Fighter.HEIGHT < st.floor_bottom)
			# the fall past a corner: his diamond body clears it though the 14 px box overlaps (stream 5)
			inside = inside and not (f.x > st.floor_right and Fighter.corner_clear(f.x - st.floor_right, f.y - st.floor_y, 1)) \
				and not (f.x < st.floor_left and Fighter.corner_clear(f.x - st.floor_left, f.y - st.floor_y, -1))
			if inside:
				if s == S.LEDGE_HANG and f.state_frame == 0:
					pass  # the grab's first frame is halfway to the hang point: it may graze the corner
				elif s == S.LEDGE_CLIMB or s == S.LEDGE_ROLL:
					pass  # by contract: a ledge getup's feet are inside (MVP §4.3)
				elif _getup_hit[i] and (f.hitlag > 0 or f.state_frame == 0):  # no free step yet: the freeze and its last frame
					note("inside_while_frozen_after_a_hit_on_a_ledge_getup")
				elif _getup_hit[i] and (s == S.HITSTUN or s == S.TUMBLE):
					note("inside_after_a_hit_on_a_ledge_getup_unfrozen")
					bad("inside_stage_after_getup_hit", i, "still inside the main platform on a free step after a hit on a ledge getup")
				else:
					bad("inside_stage", i, "inside the solid main platform")
			else:
				_getup_hit[i] = false
			# --- one step's move: no jump in place that is not a ledge snap, a KO or a respawn ---
			var ddx: int = absi(f.x - _px[i])
			var ddy: int = absi(f.y - _py[i])
			if s != S.RESPAWN and s != S.OUT and f.lives == _lives[i]:
				if _pkb[i] == 0 and f.kb_speed == 0:
					if s == S.LEDGE_HANG and f.state_frame <= 1:
						_seen("ledge_snap_dx_px", ddx / SUB)
						_seen("ledge_snap_dy_px", ddy / SUB)
					elif s == S.HELD and f.state_frame == 0:
						_seen("catch_snap_dx_px", ddx / SUB)  # a grab's catch puts him HOLD_X in front of his grabber (Sim._catch)
					elif f.climbing() and ddx <= 12 * SUB and ddy <= Fighter.HANG_Y:
						_seen("ledge_attack_climb_dy_px", ddy / SUB)  # a ledge attack is drawn from the corner; the Medjay is up in one step
					elif s == S.SPECIAL and f._within(f._now().pull) and ddx <= 40 * SUB and ddy <= 20 * SUB:
						_seen("chain_pull_dx_px", ddx / SUB)  # the Jaguar's chain on a ledge draws him out in five steps, then up (Fighter._climb)
					elif s == S.SPECIAL and absi(ddx - absi(f.vx)) <= (Sim.PUSH_AIR_BY_GROUND if f.ground < 0 else Sim.PUSH_GROUND_BY_AIR) and ddx <= 15 * SUB and (ddy == 0 or (f.ground < 0 and ddy == absi(f.vy) and ddy <= 16 * SUB)):
						_seen("special_step_dx_px", ddx / SUB)  # his move's own written speed: the Knight's second cut, the Immortal's vault; and the soft push of one in the air over him, or of one on the floor under him: the Shinobi's leap
					else:
						_seen("free_step_dx_px", ddx / SUB)
						_seen("free_step_dy_px", ddy / SUB)
						if ddx > 12 * SUB or ddy > 16 * SUB:
							bad("jump_in_place", i, "moved %d,%d sub-px in one step with no launch (from %d,%d)" % [f.x - _px[i], f.y - _py[i], _px[i], _py[i]])
				else:
					_seen("launched_step_dx_px", ddx / SUB)
					_seen("launched_step_dy_px", ddy / SUB)
				# the straight line of this step's move: did it pass through the solid platform on the way?
				var was_inside: bool = (_px[i] + Fighter.HALF_W > st.floor_left and _px[i] - Fighter.HALF_W < st.floor_right
					and _py[i] > st.floor_y and _py[i] - Fighter.HEIGHT < st.floor_bottom)
				# a launch that stops dead in the air in one step: only a wall or ceiling he flew INTO, or a new hit, may do that
				if (_pkb[i] >= 150 and f.kb_speed == 0 and _phl[i] == 0 and f.ground < 0 and (s == S.HITSTUN or s == S.TUMBLE)
						and not was_inside and not _hit_now(i) and not _carried(f)):
					var lx_: int = Fixed.icos(_pang[i])
					var ly_: int = Fixed.isin(_pang[i])
					var into_side: bool = (f.x <= st.floor_left - Fighter.HALF_W and lx_ > 0) or (f.x >= st.floor_right + Fighter.HALF_W and lx_ < 0)
					var into_under: bool = f.y - Fighter.HEIGHT >= st.floor_bottom and ly_ > 0
					if into_side or into_under:
						note("launch_stopped_by_a_wall_or_ceiling")
					else:
						killed += 1
						_seen("killed_launch_speed", _pkb[i])
						bad("launch_killed_moving_away", i, "a launch of %d at %d stopped dead in the air while moving away from the stage: from %d,%d to %d,%d" % [
							_pkb[i], _pang[i], _px[i], _py[i], f.x, f.y])
				# a launch only fades: by its decay, a bounce's tenth, or a stop (above); it never grows without a new hit
				if _phl[i] == 0 and f.hitlag == 0 and (s == S.HITSTUN or s == S.TUMBLE) and _prev_state_before[i] == s and _pkb[i] > 0 and not _hit_now(i):
					if f.kb_speed > _pkb[i] and not (s == S.TUMBLE and f.state_frame <= 1):
						bad("launch_grew", i, "kb_speed %d -> %d with no new hit" % [_pkb[i], f.kb_speed])
					elif f.kb_speed > 0 and _pkb[i] - f.kb_speed > 170 + _pkb[i] / 9 and not (s == S.TUMBLE and f.state_frame <= 1):
						bad("launch_dropped", i, "kb_speed %d -> %d in one free step" % [_pkb[i], f.kb_speed])
				if (ddx > 8 * SUB or ddy > 8 * SUB) and not inside and not was_inside and not (s == S.LEDGE_HANG and f.state_frame <= 1):
					var deepest := 0
					for k in range(1, 32):
						var sx_: int = _px[i] + (f.x - _px[i]) * k / 32
						var sy_: int = _py[i] + (f.y - _py[i]) * k / 32
						var depth: int = mini(mini(sx_ + Fighter.HALF_W - st.floor_left, st.floor_right - (sx_ - Fighter.HALF_W)),
							mini(sy_ - st.floor_y, st.floor_bottom - (sy_ - Fighter.HEIGHT)))
						# beside an end with the diamond body clear of its corner, as `inside` above: sliding off, not through
						if (sx_ > st.floor_right and Fighter.corner_clear(sx_ - st.floor_right, sy_ - st.floor_y, 1)) \
								or (sx_ < st.floor_left and Fighter.corner_clear(sx_ - st.floor_left, sy_ - st.floor_y, -1)):
							depth = 0
						# the same at the lower corner, for a dive that steers in under it: the diamond narrows to his head too
						var up_: int = st.floor_bottom - (sy_ - Fighter.HEIGHT)
						if (sx_ > st.floor_right and Fighter.corner_clear(sx_ - st.floor_right, up_, 1)) \
								or (sx_ < st.floor_left and Fighter.corner_clear(sx_ - st.floor_left, up_, -1)):
							depth = 0
						deepest = maxi(deepest, depth)
					if deepest > 0 and deepest <= 2 * SUB:
						note("corner_clipped_under_2_px")
					elif deepest > 0:
						_seen("crossed_stage_depth_px", deepest / SUB)
						crossings += 1
						bad("crossed_stage", i, "one step from %d,%d to %d,%d passes %d px deep through the solid platform and was not stopped (kb before %d)" % [
							_px[i], _py[i], f.x, f.y, deepest / SUB, _pkb[i]])
			# --- living fighters are inside the blast lines when the step ends ---
			if s != S.OUT and s != S.RESPAWN and st.outside_blast_zone(f):
				bad("alive_outside_blast_zone", i, "outside the blast zone after the KO check")
			if s == S.RESPAWN and (f.x != st.respawns_px[i].x * SUB or f.y != st.respawns_px[i].y * SUB or not f.intangible()):
				bad("respawn_place", i, "RESPAWN off its point or not intangible")
			if (s == S.OUT) != (f.lives <= 0):
				bad("out_and_lives", i, "state OUT %s but lives %d" % [s == S.OUT, f.lives])
			# --- a hold pairs both ways (attack audit #41) ---
			if s == S.HELD or s == S.GRAB_HOLD or s == S.GRAB_PUMMEL or (s == S.THROW and f.partner != 0):
				var p: int = f.partner - 1
				var other: Fighter = sim.fighters[p] if p >= 0 and p < sim.fighters.size() and p != i else null
				var want: Array = [S.HELD] if s != S.HELD else [S.GRAB_HOLD, S.GRAB_PUMMEL, S.THROW, S.SPECIAL]
				if other == null or other.partner != i + 1 or not other.state in want:
					bad("hold_pairing", i, "%s with partner %d, who does not hold him back" % [S.keys()[s], f.partner])
			# --- counters ---
			_range("hitlag", i, f.hitlag, 0, 30)
			_range("invuln", i, f.invuln, 0, 123)
			_range("invincibility", i, f.invincibility, 0, Fighter.RESPAWN_INVULN)
			_range("shield_hp", i, f.shield_hp, 1, t.shield_max)
			_range("shield_wait", i, f.shield_wait, 0, t.shield_regen_delay)
			_range("percent", i, f.percent, 0, 999000)
			_range("lives", i, f.lives, 0, 99)
			_range("jumps_left", i, f.jumps_left, 0, t.air_jumps)
			_range("ledge_grabs", i, f.ledge_grabs, 0, Fighter.LEDGE_GRABS_MAX)
			_range("locks", i, f.locks, 0, 2)
			_range("dodge_stale", i, f.dodge_stale, 0, Fighter.DODGE_STALE_MAX)
			_range("dodge_tick", i, f.dodge_tick, 0, Fighter.DODGE_STALE_TICK - 1)
			_range("dodge_rest", i, f.dodge_rest, 0, Fighter.DODGE_STALE_REST)
			_range("dodged", i, f.dodged, 0, 2)
			_range("guard_hits", i, f.guard_hits, 0, Fighter.GUARD_CANCEL)
			_range("charge", i, f.charge, 0, Fighter.SUN_FULL if f._moves.sun >= 0 else t.charge_max + t.charge_hold)
			_range("ledge_cooldown", i, f.ledge_cooldown, 0, Fighter.LEDGE_REGRAB)
			_range("ledge_drop", i, f.ledge_drop, 0, Fighter.LEDGE_REGRAB)
			_range("airtime", i, f.airtime, 0, Fighter.AGE_CAP)
			_range("top_fall", i, f.top_fall, 0, Fighter.AGE_CAP)
			_range("x_age", i, f.x_age, 0, Fighter.AGE_CAP)
			_range("y_age", i, f.y_age, 0, Fighter.AGE_CAP)
			_range("fast_fall", i, f.fast_fall, 0, 1)
			_range("stuck_wait", i, f.stuck_wait, 0, Fighter.STUCK_WAIT)
			_range("boost", i, f.boost, 0, t.boost_frames)
			_range("short_hop", i, f.short_hop, 0, 1)
			_range("kb_angle", i, f.kb_angle, 0, 35999)
			_range("kb_from", i, f.kb_from, 0, n)
			_range("sdi_wait", i, f.sdi_wait, -1, Fighter.SDI_WAIT)
			_range("smash_dir", i, f.smash_dir, 0, 8)
			_range("land_lag", i, f.land_lag, 1, 1001)
			_range("state_frame", i, f.state_frame, 0, 100000)
			_range("buffer_bits", i, f.buffer, 0, Fighter.BUFFER_EMPTY | Fighter.HOP_BOTH)
			_range("flicks_bits", i, f.flicks, 0, Fighter.FLICKS_EMPTY)
			_range("stale_bits", i, f.stale, 0, Combat.STALE_BITS)
			_range("hit_mask_bits", i, f.hit_mask & ~(Fighter.QUEUED | Fighter.WOKE | Fighter.LANDED | Fighter.GUARDED | ((1 << n) - 1) << Fighter.BLOCKED), 0, (1 << n) - 1)
			_range("fly_f", i, f.fly_f, 0, 1000000)
			_range("tilt_x", i, f.tilt_x, -t.shield_tilt * SUB, t.shield_tilt * SUB)
			_range("tilt_y", i, f.tilt_y, -t.shield_tilt * SUB, t.shield_tilt * SUB)
			if f.facing != 1 and f.facing != -1:
				bad("facing", i, "facing = %d" % f.facing)
			if f.hit_mask & (1 << i) != 0:
				bad("hit_mask_self", i, "his own bit is set in hit_mask")
			# stun means frames only in these states (MVP §7: elsewhere it may hold an old value)
			if s == S.HITSTUN or s == S.TUMBLE or s == S.SHIELD_STUN or s == S.KNOCKDOWN or s == S.DOWN_DAMAGE or s == S.DIZZY:
				_range("stun", i, f.stun, 0 if s != S.DIZZY else 1, 4000)
			elif f.stun < 0:
				note("stale_negative_stun_in_%s" % S.keys()[s])
			# --- speeds ---
			var vx_max: int = Fighter.GROUND_SPEED_MAX
			var own: Moves.Move = f._now() if s == S.SPECIAL else null  # a leap or a step may be faster than he runs or falls
			if own != null:
				for k in own.movement.size():
					vx_max = maxi(vx_max, maxi(own.along[k], absi(own.movement[k].z) + absi(own.fuller[k].x) + own.steer[k]))
			if s == S.AIR_DODGE and f.dodged == 2 and f.state_frame < Fighter.AIR_DODGE_PULL:
				vx_max = 1680  # a directional air dodge's pull (MVP §6.6): 1680 on its first frame
			_range("vx", i, f.vx, -vx_max, vx_max)
			var rise_max: int = maxi(f._t.full_hop_boost, 1680)
			var vy_max: int = f._t.fast_fall  # his own: a fighter file may set it (the Knight's 1615)
			if own != null:
				for k in own.rise.size():
					vy_max = maxi(vy_max, own.rise[k].x)
					rise_max = maxi(rise_max, -own.rise[k].x - own.fuller[k].y + own.steer_y[k])  # and up: the Knight's thrust
				for v in own.along:  # the Shinobi's step goes any way
					vy_max = maxi(vy_max, v)
					rise_max = maxi(rise_max, v)
			if s == S.AIR_DODGE and f.dodged == 2 and f.state_frame < Fighter.AIR_DODGE_PULL:
				vy_max = maxi(vy_max, 1680)  # the pull may point down
			_range("vy", i, f.vy, -rise_max, vy_max)
			_range("kb_speed", i, f.kb_speed, 0, 44000)
			_range("rebound", i, f.rebound, -600, 600)
			_seen("vx", f.vx)
			_seen("kb_speed", f.kb_speed)
			_seen("rebound", f.rebound)
			_seen("hitlag", f.hitlag)
			_seen("land_lag", f.land_lag if s == S.LANDING else 0)
			_seen("stun_hit", f.stun if (s == S.HITSTUN or s == S.TUMBLE) else 0)
			_seen("above_top_px", (st.blast_top - f.y) / SUB if f.y < st.blast_top else 0)
			# --- move and ledge ---
			if f.attacking() != (f.move != -1):
				bad("move_and_state", i, "move = %d in a state that is%s an attack" % [f.move, "" if f.attacking() else " not"])
			if f.attacking():
				var mv: Moves.Move = f._moves.get_move(f.move)  # each fighter's own moves: a named one has his file's
				if mv == null:
					bad("move_id", i, "attacking with move id %d" % f.move)
				elif f.state_frame >= mv.len:
					bad("attack_past_len", i, "%s at state_frame %d, len %d" % [mv.name, f.state_frame, mv.len])
				elif (mv.kind == Moves.Kind.AERIAL) != (s == S.AIR_ATTACK):
					bad("move_kind", i, "%s in %s" % [mv.name, S.keys()[s]])
			var ledge_state: bool = s == S.LEDGE_HANG or s == S.LEDGE_CLIMB or s == S.LEDGE_ROLL
			if ledge_state != (f.ledge >= 0) or f.ledge > 1:
				bad("ledge_and_state", i, "ledge = %d" % f.ledge)
			if ledge_state and (f.kb_speed != 0 or f.rebound != 0 or f.hitlag != 0):
				bad("ledge_launch", i, "kb_speed %d rebound %d hitlag %d on a ledge" % [f.kb_speed, f.rebound, f.hitlag])
			if s == S.RESPAWN and (f.kb_speed != 0 or f.rebound != 0 or f.hitlag != 0 or f.percent != 0):
				bad("respawn_fields", i, "kb_speed %d rebound %d hitlag %d percent %d in RESPAWN" % [f.kb_speed, f.rebound, f.hitlag, f.percent])
			if s == S.LEDGE_HANG:
				if hang[f.ledge] >= 0:
					bad("two_on_one_ledge", i, "players %d and %d both hang on ledge %d" % [hang[f.ledge], i, f.ledge])
				hang[f.ledge] = i
				if f.state_frame >= 1:
					var hx: int = st.ledge_x(f.ledge) - st.ledge_side(f.ledge) * Fighter.HANG_X
					if f.x != hx or f.y != st.floor_y + Fighter.HANG_Y or f.facing != st.ledge_side(f.ledge):
						bad("hang_point", i, "hanging off the hang point or facing away")
			if (s == S.AIR_DODGE) and (f.dodged < 1):
				bad("air_dodge_kind", i, "AIR_DODGE with dodged == 0")
			# the breaking hit's push carries him, level, and only fades (decision 90); a break from holding has none
			if s == S.SHIELD_BREAK:
				var broke: bool = _prev_state_before[i] != S.SHIELD_BREAK
				if f.vx != 0 or f.kb_speed < 0 or f.kb_speed > t.shield_push_max or (f.kb_speed != 0 and f.kb_angle != 0 and f.kb_angle != 18000) \
						or (broke and f.hitlag == 0 and f.kb_speed != 0) \
						or (not broke and (f.kb_speed > _pkb[i] or (_phl[i] == 0 and _pkb[i] > 0 and f.kb_speed == _pkb[i]))):
					bad("shield_break_drift", i, "SHIELD_BREAK with kb_speed %d (before %d) angle %d vx %d" % [f.kb_speed, _pkb[i], f.kb_angle, f.vx])
			# --- the longest legal stay, by state_frame at the end of a step ---
			var cap := -1
			match s:
				S.DASH:
					cap = t.dash_frames - 1
				S.TURN_DASH:
					cap = Fighter.TURN_DASH_FRAMES - 1
				S.TURN:
					cap = f._t.turn_frames - 1  # his own tuning from here: a fighter file may set these (the Knight's turn, grip, dash)
				S.RUN_TURN:
					cap = (f._t.dash_speed * 100 + f._t.traction * f._t.run_turn_brake - 1) / (f._t.traction * f._t.run_turn_brake)
				S.SKID:
					cap = (Fighter.GROUND_SPEED_MAX + f._t.traction - 1) / f._t.traction
				S.JUMPSQUAT:
					cap = t.jumpsquat_frames - 1
				S.LANDING:
					cap = f.land_lag - 1
				S.TRUMPED:
					cap = Fighter.TRUMP_FRAMES - 1
				S.LEDGE_HANG:
					cap = Fighter.LEDGE_MAX - 1
				S.LEDGE_CLIMB:
					cap = Fighter.CLIMB_FRAMES - 1
				S.LEDGE_ROLL:
					cap = Fighter.ROLL_FRAMES - 1
				S.LEDGE_JUMP:
					cap = Fighter.LEDGE_JUMP_FRAMES - 1
				S.RESPAWN:
					cap = Fighter.RESPAWN_MAX - 1
				S.SHIELD:
					cap = (t.shield_max + t.shield_drain - 1) / t.shield_drain + Fighter.SHIELD_MIN
				S.SHIELD_STUN:
					cap = Combat.SHIELDSTUN_CAP
				S.SHIELD_DROP:
					cap = Fighter.SHIELD_DROP_FRAMES - 1
				S.SHIELD_BREAK:
					cap = 80
				S.BREAK_DOWN:
					cap = Fighter.DOWN_BOUND + t.break_stand_frames - 1
				S.DIZZY:
					cap = t.dizzy_frames
				S.STUCK:
					cap = (Fighter.STUCK_MAX + Combat.HITLAG_CAP * 10) / 10
				S.DIZZY_END:
					cap = Fighter.DIZZY_END_FRAMES - 1
				S.ROLL_F, S.ROLL_B, S.SPOT_DODGE, S.AIR_DODGE:
					cap = f._dodge_frames() - 1
				S.KNOCKDOWN:
					cap = Fighter.DOWN_BOUND + t.down_frames - 1
				S.DOWN_DAMAGE:
					cap = t.lock_frames - 1
				S.GETUP:
					cap = t.getup_frames - 1
				S.GETUP_ROLL_F, S.GETUP_ROLL_B:
					cap = Fighter.TECH_ROLL_FRAMES - 1
			if cap >= 0 and f.state_frame > cap:
				bad("overstay_%s" % S.keys()[s], i, "state_frame %d past its longest %d" % [f.state_frame, cap])
			# an unbroken stay in real frames: the same, with room for freezes and a full charge
			var real_cap := -1
			match s:
				S.ATTACK:
					real_cap = 300 + t.charge_max + t.charge_hold + 200
				S.AIR, S.AIR_ATTACK, S.AIR_DODGE, S.TRUMPED, S.LEDGE_JUMP:
					real_cap = 900
				S.TUMBLE, S.HITSTUN:
					real_cap = 1500
				S.STUCK:
					real_cap = 240  # his time runs on in every freeze
			if real_cap >= 0 and _stay[i] > real_cap:
				bad("stuck_%s" % S.keys()[s], i, "%d real frames in one stay" % _stay[i])
			# the view and the hit pass read these every frame: they must never fail
			f.hurtboxes()
			f.shield_circle()
			f.charging()
			sim.hitboxes(i)
		# --- events ---
		for e: Dictionary in sim.events:
			match e.type:
				"hit":
					hits += 1
					_event_player(e, "attacker")
					_event_player(e, "target")
					if (e.attacker == e.target and not e.has("by")) or e.damage < 0 or e.kb < 0 or e.hitlag < 0 or e.part < 0 or e.part > 4:  # 3 and 4: the Ronin's arm and back leg
						bad("hit_event", int(e.target), "a hit event with wrong numbers: %s" % [e])
				"shield_hit", "parry":
					shield_hits += 1
					_event_player(e, "attacker")
					_event_player(e, "target")
				"shield_break":
					_event_player(e, "target")
				"damage":
					_event_player(e, "target")
				"rebound", "edge_slip", "land", "tech", "walljump", "bird":
					_event_player(e, "player")
				"grab", "pummel", "throw", "release", "grab_clash", "clank", "footstool", "let_go", "stuck":  # research [04], [09], [07]
					_event_player(e, "attacker")
					_event_player(e, "target")
					if e.attacker == e.target:
						bad("grab_event", int(e.target), "a fighter grabbed himself: %s" % [e])
				"shot_hit", "shot_end", "bomb_bounce", "bomb_burst", "shot_clank", "shot_turned", "caltrops", "coup", "counter", "shot_back", "rain_ball", "rain_burst", "sun_full", "sun_lost", "sun_end", "chain":  # the specials
					_event_player(e, "player")
				"horn_stands", "horn_gone", "horn_joins", "falcon_flies", "falcon_folds", "falcon_stoops", "falcon_home":  # his ghost warriors, his falcon
					_event_player(e, "player")
				"horns_shut", "soaked", "ignite", "unbroken", "caltrops_hit", "wall":  # his rum; a guard that took a blow
					_event_player(e, "player")
					_event_player(e, "target")
				"bounce":
					_event_player(e, "player")
					if int(e.surface) == 1:  # a side: only a launch that pointed INTO that side met a wall
						var bp: int = e.player
						var lx2: int = Fixed.icos(_pang[bp])
						var right_wall: bool = sim.fighters[bp].x > (st.floor_left + st.floor_right) / 2
						if (right_wall and lx2 >= 0) or (not right_wall and lx2 <= 0):
							bad("wall_bounce_moving_away", bp, "a launch of %d at %d, pointing away from the wall, bounced off the stage's corner: from %d,%d" % [
								_pkb[bp], _pang[bp], _px[bp], _py[bp]])
						else:
							note("wall_bounce_into_the_wall")
				"ko":
					kos += 1
					_event_player(e, "player")
					var k: int = e.player
					if k >= 0 and k < n and (e.lives != sim.fighters[k].lives or _lives[k] - 1 != sim.fighters[k].lives):
						bad("ko_event_lives", k, "the ko event says %d lives; before %d, now %d" % [e.lives, _lives[k], sim.fighters[k].lives])
				_:
					bad("event_type", -1, "an event of type %s" % [e.type])
		for i in n:  # the hit events' damage is exactly what the % rose by (a KO this step aside)
			var dealt := 0
			for e: Dictionary in sim.events:
				if e.type in ["hit", "pummel", "throw", "damage"] and e.target == i:
					dealt += int(e.damage)
			if sim.fighters[i].lives == _lives[i] and sim.fighters[i].percent != mini(_ppct[i] + dealt, 999000):
				bad("percent_and_events", i, "percent went %d -> %d but the hit events say +%d" % [_ppct[i], sim.fighters[i].percent, dealt])
		for i in n:
			if sim.fighters[i].lives != _lives[i] and not _has_ko(i):
				bad("lives_without_ko", i, "lives went %d -> %d with no ko event" % [_lives[i], sim.fighters[i].lives])
		# --- the winner ---
		var w: int = sim.winner()
		var expect: int = -1 if (alive >= 2 or n < 2) else -2
		if alive == 1 and n >= 2:
			for i in n:
				if sim.fighters[i].lives > 0:
					expect = i
		if w != expect:
			bad("winner", -1, "winner() = %d with %d alive" % [w, alive])
		if w != -1 and _ended_at < 0:
			_ended_at = sim.frame
			_end_state = sim.save_state().slice(Sim.HEADER)

	## By the one who launched him, who whirls or is on his "drag" frames (Sim._drag_along): that takes the launch's place.
	func _carried(f: Fighter) -> bool:
		var by: Fighter = sim.fighters[f.kb_from - 1] if f.kb_from > 0 else null
		return by != null and (by.whirling() or (by.state == S.SPECIAL and by._within(by._now().drag)))

	func _hit_now(i: int) -> bool:
		for e: Dictionary in sim.events:
			if (e.type == "hit" and e.target == i) or (e.type == "bounce" and e.player == i):
				return true
		return false

	func _has_ko(i: int) -> bool:
		for e: Dictionary in sim.events:
			if e.type == "ko" and e.player == i:
				return true
		return false

	func _event_player(e: Dictionary, key: String) -> void:
		var p: int = e.get(key, -99)
		if p < 0 or p >= n:
			bad("event_player_range", -1, "%s event with %s = %d" % [e.type, key, p])
		elif _was_out[p]:
			bad("event_names_a_dead_player", p, "%s event with %s = %d, who was OUT before the step" % [e.type, key, p])

	## After the neutral tail: every living fighter rests in IDLE or TEETER, on the ground, with nothing left running.
	func check_rest() -> void:
		if sim.winner() != -1:
			note("match_over_before_rest")
			return
		for i in n:
			var f: Fighter = sim.fighters[i]
			if f.state == S.OUT:
				continue
			if f.state != S.IDLE and f.state != S.TEETER:
				bad("not_at_rest", i, "after the neutral tail he is in %s" % S.keys()[f.state])
			elif f.vx != 0 or f.vy != 0 or f.kb_speed != 0 or f.rebound != 0 or f.hitlag != 0 or f.ground < 0:
				bad("rest_still_moving", i, "at rest but vx %d vy %d kb %d rebound %d hitlag %d" % [f.vx, f.vy, f.kb_speed, f.rebound, f.hitlag])
			elif f.shield_hp != sim.tuning.shield_max or f.dodge_stale != 0 or f.invuln != 0 or f.invincibility != 0:
				bad("rest_not_recovered", i, "at rest but shield %d dodge_stale %d invuln %d invincibility %d" % [f.shield_hp, f.dodge_stale, f.invuln, f.invincibility])

	func rare_missing() -> PackedStringArray:
		var out := PackedStringArray()
		for s in RARE:
			if visits[s] == 0:
				out.append(S.keys()[s])
		return out

	func summary() -> String:
		var parts := PackedStringArray()
		for s in S.size():
			if visits[s] > 0:
				parts.append("%s %d/%d sf<=%d stay<=%d" % [S.keys()[s], entries[s], visits[s], max_sf[s], max_stay[s]])
		return "%s: hits %d shield_hits %d kos %d trumps %d | %s" % [label, hits, shield_hits, kos, trumps, "; ".join(parts)]

	func report() -> String:
		var lines := PackedStringArray()
		for kind: String in first:
			var r: Dictionary = first[kind]
			lines.append("  %s x%d, first at frame %d player %d: %s" % [kind, kinds[kind], r.frame, r.player, r.msg])
		return "%s: %d violations\n%s" % [label, count, "\n".join(lines)]


# ---------------------------------------------------------------------------------------------------------------
# Running and shrinking
# ---------------------------------------------------------------------------------------------------------------

## Runs `frames` of the mix and then `tail` neutral frames, checking every frame. Returns {checker, script, sim}.
static func run_match(mix: int, players: int, seed_value: int, frames: int, tail: int, real: bool, lives: int = 99,
		pin: PackedInt32Array = PackedInt32Array(), pin_side: int = 0, survive: int = 0, tag: String = "", start_pct: int = 0) -> Dictionary:
	var sim: Sim = make_sim(players, lives, real)
	for f0 in sim.fighters:
		f0.percent = start_pct * 1000  # any percent is one a fighter reaches by taking hits; 0 unless a lab asks
	var gen := Gen.new(mix, players, seed_value)
	for i in mini(pin.size(), players):
		gen.pin[i] = pin[i]
	gen.pin_side = pin_side
	gen.survive = survive
	var label: String = "%s%s %dp seed %d %s lives %d" % [MIX_NAMES[mix], tag, players, seed_value, "real" if real else "fixture", lives]
	var chk := Checker.new(sim, label)
	var script: Array[PackedInt32Array] = []
	var neutral := PackedInt32Array()
	neutral.resize(players)
	neutral.fill(N)
	for f in frames + tail:
		var inputs: PackedInt32Array = gen.next(sim) if f < frames else neutral
		script.append(inputs)
		var ended: bool = sim.winner() != -1
		chk.before_step()
		sim.step(inputs)
		chk.after_step(ended)
	if tail >= 1600:
		chk.check_rest()
	return {"checker": chk, "script": script, "sim": sim, "gen": gen}


## Replays a recorded script on a fresh sim with a fresh checker. Stops at `stop_kind`'s first violation if given.
static func replay(script: Array[PackedInt32Array], players: int, real: bool, lives: int, stop_kind: String = "") -> Dictionary:
	var sim: Sim = make_sim(players, lives, real)
	var chk := Checker.new(sim, "replay")
	for f in script.size():
		var ended: bool = sim.winner() != -1
		chk.before_step()
		sim.step(script[f])
		chk.after_step(ended)
		if stop_kind != "" and chk.first.has(stop_kind):
			break
	return {"checker": chk, "sim": sim}


## Delta-debugs a script: the shortest one found that still gives a violation of `kind`. Cuts the tail after the
## first violation, then makes players neutral, then blocks of frames neutral, then single inputs simpler.
static func shrink(script: Array[PackedInt32Array], players: int, real: bool, lives: int, kind: String, budget: int = 400) -> Array[PackedInt32Array]:
	var best: Array[PackedInt32Array] = script.duplicate()
	var r: Dictionary = replay(best, players, real, lives, kind)
	if not r.checker.first.has(kind):
		return best
	best = best.slice(0, int(r.checker.first[kind].frame) + 1)
	var runs := 0
	# whole players neutral
	for p in players:
		var trial: Array[PackedInt32Array] = _copy(best)
		for f in trial.size():
			trial[f][p] = N
		runs += 1
		var tr: Dictionary = replay(trial, players, real, lives, kind)
		if tr.checker.first.has(kind):
			best = trial.slice(0, int(tr.checker.first[kind].frame) + 1)
	# blocks of frames neutral, halving the block
	var block: int = maxi(best.size() / 2, 1)
	while block >= 1 and runs < budget:
		var at := 0
		while at < best.size() and runs < budget:
			var trial: Array[PackedInt32Array] = _copy(best)
			var changed := false
			for f in range(at, mini(at + block, trial.size())):
				for p in players:
					if trial[f][p] != N:
						trial[f][p] = N
						changed = true
			if changed:
				runs += 1
				var tr: Dictionary = replay(trial, players, real, lives, kind)
				if tr.checker.first.has(kind):
					best = trial.slice(0, int(tr.checker.first[kind].frame) + 1)
			at += block
		block /= 2
	# cut leading frames where everyone is neutral and at rest is not safe (spawn landing), so keep them
	return best


static func _copy(script: Array[PackedInt32Array]) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for row in script:
		out.append(row.duplicate())
	return out


## A script as text that a test can paste: one line per frame that has a non-neutral input.
static func script_text(script: Array[PackedInt32Array]) -> String:
	var lines := PackedStringArray()
	for f in script.size():
		var parts := PackedStringArray()
		for p in script[f].size():
			var v: int = script[f][p]
			if v != N:
				parts.append("P%d b=%d sx=%d sy=%d c=%d tap=%d" % [p, InputFrame.buttons(v), InputFrame.stick_x(v), InputFrame.stick_y(v),
					InputFrame.c_dir(v), 1 if InputFrame.held(v, InputFrame.TAP_JUMP) else 0])
		if not parts.is_empty():
			lines.append("f%d: %s" % [f, "  ".join(parts)])
	return "(%d frames)\n%s" % [script.size(), "\n".join(lines)]


static func dump(sim: Sim) -> String:
	var lines := PackedStringArray()
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		lines.append("P%d %s sf=%d x=%d(%dpx) y=%d(%dpx) vx=%d vy=%d face=%d ground=%d hitlag=%d stun=%d kb=%d@%d pct=%d lives=%d move=%d ledge=%d" % [
			i, S.keys()[f.state], f.state_frame, f.x, f.x / SUB, f.y, f.y / SUB, f.vx, f.vy, f.facing, f.ground, f.hitlag, f.stun,
			f.kb_speed, f.kb_angle, f.percent, f.lives, f.move, f.ledge])
	return "\n".join(lines)


# --- the mirror world (a stage that is its own mirror must fight like one) ---

const W := 480 * SUB
# How each saved field mirrors: 0 equal, 1 negated, 2 x (W - x), 3 angle, 4 ledge, 5 flicks, 6 an input, 7 smash_dir,
# 8 player bits (hit_mask), 9 player number + 1 (kb_from, hit_by).
const HOW := {&"x": 2, &"vx": 1, &"facing": 1, &"kb_angle": 3, &"tilt_x": 1, &"rebound": 1, &"ledge": 4, &"flicks": 5,
	&"prev_input": 6, &"sdi_buf": 6, &"smash_dir": 7, &"hit_mask": 8, &"kb_from": 9,
	&"hit_by": 9}


static func norm(v: int) -> int:
	return InputFrame.pack(InputFrame.buttons(v), InputFrame.stick_x(v), InputFrame.stick_y(v), InputFrame.c_dir(v),
		InputFrame.held(v, InputFrame.TAP_JUMP))


static func mirror_input(v: int) -> int:
	var c: int = InputFrame.c_dir(v)
	if c == InputFrame.C_LEFT:
		c = InputFrame.C_RIGHT
	elif c == InputFrame.C_RIGHT:
		c = InputFrame.C_LEFT
	return InputFrame.pack(InputFrame.buttons(v), -InputFrame.stick_x(v), InputFrame.stick_y(v), c, InputFrame.held(v, InputFrame.TAP_JUMP))


static func seat(i: int, swapped: bool) -> int:
	return (i ^ 1) if swapped else i


static func mirror_value(field: StringName, v: int, swapped: bool, players: int) -> int:
	match int(HOW.get(field, 0)):
		1:
			return -v
		2:
			return W - v
		3:
			return posmod(18000 - v, 36000)
		4:
			return v if v < 0 else 1 - v
		5:
			var out: int = v & 0xF00F00  # down and up stay
			out |= ((v >> 4) & 0xF) | ((v & 0xF) << 4)
			out |= (((v >> 16) & 0xF) << 12) | (((v >> 12) & 0xF) << 16)
			return out
		6:
			return mirror_input(v) if v != 0 else 0
		7:
			return [0, 1, 2, 4, 3, 5, 6, 8, 7][v]  # left and right swap, a smash's and a tilt's (TILT_AIM)
		8:
			if not swapped:
				return v
			var m: int = v & (Fighter.QUEUED | Fighter.LANDED)
			for i in players:
				if (v >> i) & 1 != 0:
					m |= 1 << (i ^ 1)
			return m
		9:
			return v if (not swapped or v == 0) else ((v - 1) ^ 1) + 1
	return v


## The first field of fighter i (world A) that its mirror (world B) does not match, as text; "" if all match.
static func compare(a: Sim, b: Sim, swapped: bool) -> String:
	var players: int = a.fighters.size()
	for i in players:
		var fa: Fighter = a.fighters[i]
		var fb: Fighter = b.fighters[seat(i, swapped)]
		for field in Fighter.FIELDS:
			var va: int = fa.get(field)
			var vb: int = fb.get(field)
			if field == &"kb_angle" and fa.kb_speed == 0 and fb.kb_speed == 0 and not (fa.state == S.AIR_DODGE and fa.dodged == 2):
				continue  # with no launch the angle is never read; a slide of 0 writes 18000 on both sides (MVP §6.6)
			if mirror_value(field, va, swapped, players) != vb:
				return "P%d.%s: %d mirrors to %d, the mirror world has %d" % [i, field, va, mirror_value(field, va, swapped, players), vb]
	if a.winner() != (b.winner() if (not swapped or b.winner() < 0) else b.winner() ^ 1):
		return "winner %d against %d" % [a.winner(), b.winner()]
	return ""
