class_name Combat
extends RefCounted
## Every formula of MVP §5 and §6, in integers and in the order written there. No state.
## Units: % and damage in thousandths, knockback (KB) in thousandths, angles in hundredths of a degree,
## trig in ten-thousandths, stale and rage factors in hundred-thousandths, speeds in sub-pixels per frame.

# Ultimate's fixed rules (MVP §3.3, "Not tunable").
const STALE: Array[int] = [9000, 8545, 7635, 6790, 5945, 5035, 4255, 3345, 2500]
const FRESH := 105000
const STALE_BITS := 0x7FFFFFFFFFFFFFFF  # 9 slots of 7 bits: the move's id + 1 in 6, then the shield bit
const KB_CAP := 2500000
const HITLAG_CAP := 30
const HITLAG_CAP_CROUCH := 20     # for a crouch-cancelling victim
const SHIELDSTUN_CAP := 60
const STICK_DEAD := 24            # DI, LSI and SDI read an axis as 0 below this ...
const STICK_FULL := 120           # ... and as full above this
const SDI_PUSH := 1071            # 2 u, whatever the tilt
const GLANCE := 54                # a touch shallower than 0.1 u is a glancing blow: no touch


## B: the hitbox's damage (tenths of a %) in thousandths of a %, after the charge and the short-hop x0.85.
## Pass charge 0 for a move that does not charge and short_hop true only for an aerial out of a short hop.
static func charged(damage: int, charge: int, short_hop: bool, t: Tuning) -> int:
	var b: int = damage * 100
	var c: int = mini(charge, t.charge_max)
	b = b * (t.charge_max * 1000 + c * (t.charge_mult - 1000)) / (t.charge_max * 1000)
	if short_hop:
		b = b * 85 / 100
	return b


## S: 105000 if the move is not in the queue, else 100000 less its slots' weights (x0.85 for a shield entry).
## skip_newest leaves out slot 0, which holds this very use once it has connected.
static func stale_factor(queue: int, move: int, skip_newest: bool) -> int:
	var sum := 0
	var found := false
	for slot in range(1 if skip_newest else 0, STALE.size()):
		var entry: int = (queue >> (7 * slot)) & 127
		if (entry & 63) == move + 1:
			found = true
			sum += STALE[slot] * 85 / 100 if (entry & 64) != 0 else STALE[slot]
	return 100000 - sum if found else FRESH


static func push_stale(queue: int, move: int, on_shield: bool) -> int:
	assert(move >= 0 and move < Moves.MAX_IDS, "a stale id needs 6 bits beside the shield bit")
	var entry: int = (move + 1) | (64 if on_shield else 0)
	return ((queue & ((1 << 56) - 1)) << 7) | entry  # the oldest slot drops off first: nothing runs over 63 bits


## D = B * S / 100000.
static func staled(b: int, s: int) -> int:
	return b * s / 100000


## d: the damage with only 0.3 of the stale or fresh change, for knockback.
static func kb_damage(b: int, s: int) -> int:
	return b * (700000 + 3 * s) / 1000000


## x1.0 at 35 % or less, x1.1 at 150 % or more.
static func rage(attacker_percent: int) -> int:
	return 100000 + (clampi(attacker_percent, 35000, 150000) - 35000) * 10000 / 115000


const SUN_LAUNCH := 150  # percent: the knockback dealt with the sun's power (Fighter.powered)


## Whether a fighter with this damage and tuning has his aura (the Shaolin from 170 %, until that life ends).
static func aura(percent: int, t: Tuning) -> bool:
	return t.aura_from > 0 and percent >= t.aura_from * 1000


## What knockback() takes as rage: the attacker's rage times the aura of either one. Two auras do not add up: the
## larger counts. Both percents as before the blow. `leads`: the blow leads into the next (a jab, the first half of a
## tilt): rage alone, or the foe would be gone before the next one. `sun`: the attacker has the sun's power, which counts as an aura.
static func force(a_percent: int, a_t: Tuning, v_percent: int, v_t: Tuning, leads := false, sun := false) -> int:
	if leads:
		return rage(a_percent)
	return rage(a_percent) * maxi(SUN_LAUNCH if sun else 100, maxi(a_t.aura_launch if aura(a_percent, a_t) else 100, v_t.aura_launch if aura(v_percent, v_t) else 100)) / 100


## KB after launch_rate, crouch cancel and rage, capped. p: the target's % after this frame's hits (no 1v1 x1.2).
static func knockback(p: int, d: int, kbg: int, bkb: int, crouch: bool, rage: int, t: Tuning) -> int:
	var inner: int = p * (2000 + d) * 14 / (1000 * (t.weight + 100))
	var kb: int = (inner + 18000) * kbg / 100 + bkb * 1000
	kb = kb * t.launch_rate / 100
	if crouch:
		kb = kb * 85 / 100
	kb = kb * rage / 100000
	return mini(kb, KB_CAP)


## Ultimate's set knockback: the formula above with the target at 10 % and d = set_kb, no rage. The same at any %.
static func set_knockback(set_kb: int, kbg: int, bkb: int, crouch: bool, t: Tuning) -> int:
	return knockback(10000, set_kb * 1000, kbg, bkb, crouch, 100000, t)


## The hit path's knockback: the hitbox's set knockback if it has one, else knockback(). d: kb_damage.
static func hit_knockback(h: Moves.Hitbox, p: int, d: int, crouch: bool, rage: int, t: Tuning) -> int:
	if h.steady:
		return h.bkb * 1000
	if h.set_kb > 0:
		return set_knockback(h.set_kb, h.kbg, h.bkb, crouch, t)
	return knockback(p, d, h.kbg, h.bkb, crouch, rage, t)


## Heavy armour: a hit on frame `frame` of the target's move `mv` whose knockback is at most the move's armour_kb
## moves him not at all (he still takes the damage and the hitlag). mv null: he is not attacking.
static func armoured(kb: int, mv: Moves.Move, frame: int) -> bool:
	return mv != null and frame >= mv.armour_from and frame <= mv.armour_to and kb <= mv.armour_kb * 1000


## The Sakurai angle (361), decided by the victim.
static func sakurai(kb: int, grounded: bool) -> int:
	if not grounded:
		return 3800
	if kb <= 60000:
		return 0
	if kb >= 88000:
		return 3800
	return (kb - 60000) * 3800 / 28000


## The JSON angle (degrees, or 361) in hundredths, before the flip.
static func launch_angle(angle: int, kb: int, grounded: bool) -> int:
	if angle == 361:
		return sakurai(kb, grounded)
	if angle == 0 and kb >= 120000:
		return 3200
	return angle * 100


## To world space. side = signi(T.x - A.x), read only by a POS flip; 0 means A's facing.
static func world_angle(angle: int, flip: int, facing: int, side: int) -> int:
	var s: int = facing
	if flip == Moves.Flip.B:
		s = -facing
	elif flip == Moves.Flip.POS and side != 0:
		s = side
	return posmod(angle if s > 0 else 18000 - angle, 36000)  # a 360 from the file is 0


static func launch_speed(kb: int, t: Tuning) -> int:
	return kb * t.launch_speed / 1000000


static func hitstun(kb: int, t: Tuning) -> int:
	return maxi(kb * t.hitstun_factor / 1000000, 5) - 1


## The speed-up's rate in thousandths of a frame, for a tumble of F = f0 frames at progress f (thousandths).
static func balloon_rate(f0: int, f: int) -> int:
	var mag: int = 1000 + 100 * clampi(f0 - 30, 0, 50)
	return mag * clampi(f - 300 * f0, 0, 700 * f0) / (700 * f0)


## A tumble's hitstun after the speed-up: Ultimate's routine, run to its end.
static func balloon_hitstun(f: int) -> int:
	var left: int = f * 1000
	var n := 0
	var m: int = 1000 + 100 * clampi(f - 30, 0, 50)
	while m > 1000:
		m = balloon_rate(f, left)
		left -= maxi(m, 1000)
		n += 1
	return n + (left + 999) / 1000 - 1


## The freeze, the same for both fighters but for the crouch-cancel cap. d: D, staled, no 1v1 x1.2.
## players: fighters at the start of the match. mult: the hitbox's hitlag in hundredths.
static func hitlag(d: int, mult: int, on_shield: bool, players: int, crouch: bool, victim: bool, t: Tuning) -> int:
	var m: int = maxi(mult, 100) if on_shield else mult
	var s: int = 67 if on_shield else 100
	var h: int = (d * 65 + 600000) * m * s / 1000000000
	h = mini(h, HITLAG_CAP_CROUCH if crouch and victim else HITLAG_CAP)
	if h > 10:
		var pc: int = 1000 if players <= 2 else (925 if players == 3 else 862)
		h = h * (20000 - (h - 10) * (1000 - pc)) / 20000
	if crouch:
		h = h * 67 / 100
	return h * t.hitlag_scale / 100


## Frames of shieldstun, at most 60. kind: Moves.Kind (an aerial means a hitbox of AIR_ATTACK). thrown: a thrown weapon's.
static func shieldstun(d: int, kind: int, t: Tuning, thrown := false) -> int:
	return mini((_shield_s(d, kind, t, thrown) + 2000) / 1000, SHIELDSTUN_CAP)


## The defender's pushback speed, away from the attacker.
static func shield_push(d: int, kind: int, t: Tuning, thrown := false) -> int:
	return mini((_shield_s(d, kind, t, thrown) + 3000) * t.shield_push / 1000, t.shield_push_max)


## The attacker's pushback speed; the caller gives it the sign (away from the defender).
static func shield_rebound(d: int, t: Tuning) -> int:
	return d * t.shield_rebound / 10000 + t.shield_rebound_add


## A dodge's length at stale level `stale`, rounded up. rate: % slower per level.
static func dodge_frames(base: int, rate: int, stale: int) -> int:
	return (base * (100 + rate * stale) + 99) / 100


## The launch angle bent by the victim's stick, at most di_max either way.
static func di(angle: int, sx: int, sy: int, t: Tuning) -> int:
	var x: int = _axis(sx)
	var y: int = _axis(-sy)
	var cross: int = (y * Fixed.icos(angle) - x * Fixed.isin(angle)) / 10000
	cross = clampi(cross, -1000, 1000)
	return posmod(angle + t.di_max * cross / 1000, 36000)


## The launch speed after LSI: up to x1.095 with the stick up, down to x0.92 with it down. Not near vertical.
static func lsi(speed: int, angle: int, sy: int) -> int:
	if (angle >= 6500 and angle <= 11500) or (angle >= 24500 and angle <= 29500):
		return speed
	var y: int = _axis(-sy)
	if y > 0:
		return speed * (1000 + 95 * y / 1000) / 1000
	if y < 0:
		return speed * (1000 - 80 * (0 - y) / 1000) / 1000
	return speed


## One SDI push in sub-pixels, screen y (down is +): always 2 u along the stick, times the hitbox's SDI strength
## in hundredths (shield SDI passes 100: Ultimate ignores the move's strength there).
static func sdi(sx: int, sy: int, strength: int = 100) -> Vector2i:
	var x: int = _axis(sx)
	var y: int = _axis(sy)
	var l: int = Fixed.isqrt(x * x + y * y)
	if l == 0:
		return Vector2i.ZERO
	x = x * 1000 / l
	y = y * 1000 / l
	return Vector2i(SDI_PUSH * strength / 100 * x / 1000, SDI_PUSH * strength / 100 * y / 1000)


## The touch test of §5: hit = [ax, ay, bx, by, r, ...], hurt = [ax, ay, bx, by, r, ...], capsules in sub-pixels.
## A touch shallower than GLANCE is a glancing blow: no touch.
static func touches(hit: PackedInt32Array, hurt: PackedInt32Array) -> bool:
	var hr: int = hit[4]
	var tr: int = hurt[4]
	if mini(hit[0], hit[2]) - hr > maxi(hurt[0], hurt[2]) + tr or mini(hurt[0], hurt[2]) - tr > maxi(hit[0], hit[2]) + hr:
		return false
	if mini(hit[1], hit[3]) - hr > maxi(hurt[1], hurt[3]) + tr or mini(hurt[1], hurt[3]) - tr > maxi(hit[1], hit[3]) + hr:
		return false
	if hr + tr <= GLANCE:
		return false
	# Relative to the hurtbox's first point, in units of 8 sub-pixels, so no product passes 10^18.
	var r: int = (hr + tr - GLANCE) / 8
	var r2: int = r * r
	var ax: int = (hit[0] - hurt[0]) / 8
	var ay: int = (hit[1] - hurt[1]) / 8
	var bx: int = (hit[2] - hurt[0]) / 8
	var by: int = (hit[3] - hurt[1]) / 8
	var cx: int = (hurt[2] - hurt[0]) / 8
	var cy: int = (hurt[3] - hurt[1]) / 8
	if _side(0, 0, cx, cy, ax, ay) * _side(0, 0, cx, cy, bx, by) < 0 and _side(ax, ay, bx, by, 0, 0) * _side(ax, ay, bx, by, cx, cy) < 0:
		return true
	return (_within(ax, ay, 0, 0, cx, cy, r2) or _within(bx, by, 0, 0, cx, cy, r2)
			or _within(0, 0, ax, ay, bx, by, r2) or _within(cx, cy, ax, ay, bx, by, r2))


static func _shield_s(d: int, kind: int, t: Tuning, thrown := false) -> int:  # shieldstun in thousandths of a frame
	var tk: int = 725 if kind == Moves.Kind.SMASH else (330 if kind == Moves.Kind.AERIAL else (290 if thrown else 1000))
	return d * t.shieldstun_factor * tk / 1000000


static func _axis(v: int) -> int:  # thousandths
	if absi(v) < STICK_DEAD:
		return 0
	if absi(v) > STICK_FULL:
		return 1000 * signi(v)
	return v * 1000 / STICK_FULL


## Which side of the line a to b the point p is on: -1, 0 or 1.
static func _side(ax: int, ay: int, bx: int, by: int, px: int, py: int) -> int:
	return signi((bx - ax) * (py - ay) - (by - ay) * (px - ax))


## Whether p is within sqrt(r2) of the line a to b. No division, no root.
static func _within(px: int, py: int, ax: int, ay: int, bx: int, by: int, r2: int) -> bool:
	var dx: int = bx - ax
	var dy: int = by - ay
	var wx: int = px - ax
	var wy: int = py - ay
	var t: int = wx * dx + wy * dy
	var l2: int = dx * dx + dy * dy
	if l2 == 0 or t <= 0:
		return wx * wx + wy * wy <= r2
	if t >= l2:
		return (px - bx) * (px - bx) + (py - by) * (py - by) <= r2
	return (wx * wx + wy * wy) * l2 - t * t <= r2 * l2
