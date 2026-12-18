extends GutTest
## MVP §10, test_combat_math.gd: every formula of §6 through Combat and Fixed, with the exact numbers of §6.8.

var t: Tuning
var fsmash: int = Moves.id_of("fsmash")
var ftilt: int = Moves.id_of("ftilt")


func before_each() -> void:
	t = Tuning.new()


func test_trig_table() -> void:
	var sines := {0: 0, 3000: 5000, 9000: 10000, 18000: 0, 27000: -10000, 3850: 6225, 4567: 7152, 31000: -7660}
	for a: int in sines:
		assert_eq(Fixed.isin(a), sines[a], "isin(%d)" % a)
	var cosines := {0: 10000, 6000: 5000, 9000: 0, 4567: 6987}
	for a: int in cosines:
		assert_eq(Fixed.icos(a), cosines[a], "icos(%d)" % a)
	var wrong := PackedStringArray()  # one assert for 72 001 angles keeps the log short
	for a in range(-36000, 36001):
		var s: int = Fixed.isin(a)
		if Fixed.isin(-a) != -s or Fixed.isin(18000 - a) != s or Fixed.icos(18000 - a) != -Fixed.icos(a) \
				or absi(s - roundi(sin(deg_to_rad(a / 100.0)) * 10000)) > 2:
			wrong.append(str(a))
	assert_eq(wrong.size(), 0, "angles that break a mirror or stray from the sine: %s" % ", ".join(wrong.slice(0, 10)))


func test_iatan2_and_isqrt() -> void:
	assert_eq(Fixed.iatan2(957, 1182), 3899)
	assert_eq(Fixed.iatan2(1, 0), 9000)
	assert_eq(Fixed.iatan2(0, -5), 18000)
	assert_eq(Fixed.iatan2(-957, -1182), 21899)
	assert_eq(Fixed.iatan2(0, 0), 0)
	assert_eq(Fixed.iatan2(8033, 510), 8636)
	var wrong := PackedStringArray()
	for x in range(-50, 51):
		for y in range(-50, 51):
			if (x != 0 or y != 0) and Fixed.iatan2(y, -x) != posmod(18000 - Fixed.iatan2(y, x), 36000):
				wrong.append("(%d, %d)" % [x, y])
	assert_eq(wrong.size(), 0, "iatan2 does not mirror at %s" % ", ".join(wrong.slice(0, 10)))
	assert_eq(Fixed.isqrt(2312973), 1520)
	assert_eq(Fixed.isqrt(64789189), 8049)
	assert_eq(Fixed.isqrt(0), 0)
	wrong.clear()
	for n in 1000001:
		if not _is_root(Fixed.isqrt(n), n):
			wrong.append(str(n))
	for k in 100:
		var n: int = 1000001 + k * 999999990 + k * k * 7  # spread up to 10^11
		if not _is_root(Fixed.isqrt(n), n):
			wrong.append(str(n))
	assert_eq(wrong.size(), 0, "isqrt is wrong for %s" % ", ".join(wrong.slice(0, 10)))


func _is_root(s: int, n: int) -> bool:
	return s * s <= n and n < (s + 1) * (s + 1)


func test_knockback_example_fsmash_at_60() -> void:
	var b: int = Combat.charged(150, 0, false, t)
	assert_eq(b, 15000, "B")
	var s: int = Combat.stale_factor(0, fsmash, false)
	assert_eq(s, 105000, "S, fresh")
	assert_eq(Combat.staled(b, s), 15750, "D")
	assert_eq(Combat.kb_damage(b, s), 15225, "d")
	var kb: int = Combat.knockback(75750, 15225, 58, 30, false, 100000, t)
	assert_eq(kb, 93414, "KB")
	assert_eq(Combat.launch_angle(361, kb, true), 3800)
	assert_eq(Combat.launch_speed(kb, t), 1500)
	assert_eq(Combat.hitstun(kb, t), 36)
	assert_eq(Combat.balloon_hitstun(37), 34)
	assert_eq(Combat.hitlag(15750, 100, false, 2, false, true, t), 16)


func test_knockback_example_jab_at_0() -> void:
	var b: int = Combat.charged(25, 0, false, t)
	var s: int = Combat.stale_factor(0, Moves.id_of("jab1"), false)
	var d: int = Combat.staled(b, s)
	assert_eq(d, 2625, "D")
	assert_eq(d * 12 / 10, 3150, "shown, 1v1")
	assert_eq(Combat.kb_damage(b, s), 2537, "d")
	var kb: int = Combat.knockback(2625, 2537, 20, 25, false, 100000, t)
	assert_eq(kb, 28766, "KB")
	assert_eq(Combat.launch_angle(361, kb, true), 0)
	assert_eq(Combat.launch_speed(kb, t), 462)
	var stun: int = Combat.hitstun(kb, t)
	assert_eq(stun, 10)
	assert_lt(stun + 1, t.tumble_frames, "no tumble")
	assert_eq(Combat.hitlag(d, 100, false, 2, false, true, t), 7)


func test_example_usmash_at_100() -> void:
	var b: int = Combat.charged(130, 0, false, t)
	var s: int = Combat.stale_factor(0, Moves.id_of("usmash"), false)
	assert_eq(Combat.staled(b, s), 13650, "D")
	assert_eq(Combat.kb_damage(b, s), 13195, "d")
	var kb: int = Combat.knockback(113650, 13195, 80, 40, false, 100000, t)
	assert_eq(kb, 151106, "KB")
	assert_eq(Combat.launch_angle(88, kb, true), 8800)
	assert_eq(Combat.launch_speed(kb, t), 2427)
	assert_eq(Combat.hitstun(kb, t), 59)
	assert_eq(Combat.balloon_hitstun(60), 42)
	assert_eq(Combat.balloon_rate(60, 60000), 4000, "the first moving step's rate")
	assert_eq(Combat.hitlag(13650, 100, false, 2, false, true, t), 14)


func test_example_modifiers() -> void:
	var s: int = Combat.stale_factor(Combat.push_stale(0, fsmash, false), fsmash, false)
	assert_eq(s, 91000, "S, used once")
	assert_eq(Combat.staled(15000, s), 13650, "D")
	assert_eq(Combat.kb_damage(15000, s), 14595, "d")
	var r: int = Combat.rage(100000)
	assert_eq(r, 105652, "rage at 100 %")
	var kb: int = Combat.knockback(73650, 14595, 58, 30, true, r, t)
	assert_eq(kb, 80877, "KB, crouching")
	assert_eq(Combat.launch_angle(361, kb, true), 2833)
	assert_eq(Combat.hitstun(kb, t), 31)
	assert_eq(Combat.balloon_hitstun(32), 31)
	assert_eq(Combat.hitlag(13650, 100, false, 4, true, true, t), 8, "the victim")
	assert_eq(Combat.hitlag(13650, 100, false, 4, true, false, t), 8, "the attacker")


func test_sakurai_angle() -> void:
	assert_eq(Combat.sakurai(60000, true), 0)
	assert_eq(Combat.sakurai(88000, true), 3800)
	assert_eq(Combat.sakurai(74000, true), 1900)
	assert_eq(Combat.sakurai(1, false), 3800)
	assert_eq(Combat.launch_angle(0, 119999, true), 0)
	assert_eq(Combat.launch_angle(0, 120000, true), 3200)
	assert_eq(Combat.launch_angle(180, 200000, true), 18000)


func test_flipper() -> void:
	var F: int = Moves.Flip.F
	var B: int = Moves.Flip.B
	var POS: int = Moves.Flip.POS
	assert_eq(Combat.world_angle(3800, F, 1, 1), 3800)
	assert_eq(Combat.world_angle(3800, F, -1, 1), 14200)
	assert_eq(Combat.world_angle(3800, B, 1, 1), 14200)
	assert_eq(Combat.world_angle(3800, B, -1, 1), 3800)
	assert_eq(Combat.world_angle(3800, POS, 1, -1), 14200)
	assert_eq(Combat.world_angle(27000, F, -1, 1), 27000)
	assert_eq(Combat.world_angle(0, F, -1, 1), 18000)
	assert_eq(Combat.world_angle(36000, F, 1, 1), 0, "every angle through posmod (MVP §13)")


func test_hitlag_matches_ultimate() -> void:
	var plain := {15000: 15, 30000: 25, 21000: 19, 2500: 7, 9000: 11, 15750: 16}
	for d: int in plain:
		assert_eq(Combat.hitlag(d, 100, false, 2, false, true, t), plain[d], "D %d" % d)
	assert_eq(Combat.hitlag(15750, 100, true, 2, false, true, t), 10, "on a shield")
	assert_eq(Combat.hitlag(30000, 100, false, 3, false, true, t), 23, "3 fighters")
	assert_eq(Combat.hitlag(30000, 100, false, 4, false, true, t), 22, "4 fighters")
	assert_eq(Combat.hitlag(999000, 100, false, 4, false, true, t), 25, "the cap, 4 fighters")
	assert_eq(Combat.hitlag(15000, 50, false, 2, false, true, t), 7, "mult 50")
	assert_eq(Combat.hitlag(15000, 50, true, 2, false, true, t), 10, "mult 50 on a shield")
	assert_eq(Combat.hitlag(999000, 100, false, 2, true, true, t), 13, "crouch cancel, victim (cap 20)")
	assert_eq(Combat.hitlag(999000, 100, false, 2, true, false, t), 20, "crouch cancel, attacker")
	# Today's crouch-cancel freeze, pinned: the victim's cap 20 comes before x0.67 (so 13), the attacker's 30 cap
	# does not. Ultimate's 20 may only be 30 x 0.67 (FINAL_PLAN N08): change it only with a source.
	var crouch := {2500: [4, 4], 15750: [10, 10], 21000: [12, 12], 30000: [13, 16], 999000: [13, 20]}
	for d: int in crouch:
		assert_eq([Combat.hitlag(d, 100, false, 2, true, true, t), Combat.hitlag(d, 100, false, 2, true, false, t)],
				crouch[d], "crouch cancel, D %d: victim, attacker" % d)
	t.set_value(&"hitlag_scale", 0)
	for d in [2500, 15000, 999000]:
		assert_eq(Combat.hitlag(d, 100, false, 2, false, true, t), 0, "hitlag_scale 0, D %d" % d)


func test_shield_example() -> void:
	var d := 15750
	var shield_damage: int = d * t.shield_damage / 100
	assert_eq(shield_damage, 18742)
	assert_eq(t.shield_max - shield_damage, 31258, "shield_hp")
	assert_eq(Combat._shield_s(d, Moves.Kind.SMASH, t), 9135, "s")
	assert_eq(Combat.shieldstun(d, Moves.Kind.SMASH, t), 11)
	assert_eq(Combat.shield_push(d, Moves.Kind.SMASH, t), 582)
	assert_eq(Combat.hitlag(d, 100, true, 2, false, true, t), 10, "the defender")
	assert_eq(Combat.hitlag(d, 100, true, 2, false, false, t), 10, "the attacker")
	assert_eq(Combat.shield_rebound(d, t), 350)
	for kind in [Moves.Kind.JAB, Moves.Kind.TILT, Moves.Kind.DASH, Moves.Kind.SMASH, Moves.Kind.AERIAL]:
		assert_eq(Combat.shieldstun(999000, kind, t), 60, "the cap, kind %d" % kind)


func test_charge_damage() -> void:
	assert_eq(Combat.charged(150, 0, false, t), 15000)
	assert_eq(Combat.charged(150, 30, false, t), 18000)
	assert_eq(Combat.charged(150, 60, false, t), 21000)
	assert_eq(Combat.charged(150, 180, false, t), 21000, "held past charge_max")
	assert_eq(Combat.charged(95, 0, true, t), 8075, "short-hop aerial")


func test_stale_queue() -> void:
	assert_eq(Combat.stale_factor(0, fsmash, false), 105000, "empty")
	var one: int = Combat.push_stale(0, fsmash, false)
	assert_eq(Combat.stale_factor(one, fsmash, false), 91000)
	assert_eq(Combat.stale_factor(one, ftilt, false), 105000, "another move is fresh")
	assert_eq(Combat.stale_factor(one, fsmash, true), 105000, "skip_newest")
	assert_eq(Combat.stale_factor(Combat.push_stale(0, fsmash, true), fsmash, false), 92350, "from a shield")
	var q := 0
	for i in 9:
		q = Combat.push_stale(q, fsmash, false)
	assert_eq(Combat.stale_factor(q, fsmash, false), 46950, "nine")
	assert_eq(Combat.stale_factor(Combat.push_stale(q, fsmash, false), fsmash, false), 46950, "a tenth")
	q = Combat.push_stale(Combat.push_stale(Combat.push_stale(0, fsmash, false), ftilt, false), fsmash, false)
	assert_eq(Combat.stale_factor(q, fsmash, false), 83365)
	assert_eq(Combat.stale_factor(q, ftilt, false), 91455)


func test_rage() -> void:
	var rages := {0: 100000, 35000: 100000, 100000: 105652, 150000: 110000, 999000: 110000}
	for p: int in rages:
		assert_eq(Combat.rage(p), rages[p], "rage at %d" % p)


func test_knockback_cap_and_crouch() -> void:
	assert_eq(Combat.knockback(999000, 100000, 300, 300, false, 100000, t), 2500000)
	assert_eq(Combat.knockback(75750, 15225, 58, 30, true, 100000, t), 79401)


func test_balloon_knockback() -> void:
	var stuns := {32: 31, 36: 33, 37: 34, 58: 41, 60: 42, 80: 49, 100: 61, 120: 74}
	for f: int in stuns:
		assert_eq(Combat.balloon_hitstun(f), stuns[f], "F %d" % f)
	var f := 37000
	for want in [1700, 1588, 1484, 1386, 1295, 1210, 1131, 1057]:
		var m: int = Combat.balloon_rate(37, f)
		assert_eq(m, want)
		f -= maxi(m, 1000)
	assert_lte(Combat.balloon_rate(37, f), 1000, "then 1000 or less")


func test_di_bends_at_most_di_max() -> void:
	var cases := [[3800, 0, -127, 4567], [0, 127, 0, 0], [9000, -127, 0, 9974], [9000, 127, 0, 8026], [0, 0, -127, 974],
		[4500, -127, -127, 5474], [14200, 0, -127, 13433], [3800, 23, 0, 3800], [3800, 60, 0, 3501]]
	for c in cases:
		assert_eq(Combat.di(c[0], c[1], c[2], t), c[3], "di(%d, %d, %d)" % [c[0], c[1], c[2]])
	var wrong := PackedStringArray()
	var sticks := [-127, -60, 0, 60, 127]
	for a in range(0, 36000, 500):
		for sx: int in sticks:
			for sy: int in sticks:
				var bent: int = Combat.di(a, sx, sy, t)
				var bend: int = posmod(bent - a + 18000, 36000) - 18000
				if absi(bend) > t.di_max or Combat.di(posmod(18000 - a, 36000), -sx, sy, t) != posmod(18000 - bent, 36000):
					wrong.append("(%d, %d, %d)" % [a, sx, sy])
	assert_eq(wrong.size(), 0, "DI bends too far or does not mirror at %s" % ", ".join(wrong.slice(0, 10)))


func test_lsi() -> void:
	assert_eq(Combat.lsi(1500, 4567, -127), 1642)
	assert_eq(Combat.lsi(1500, 4567, 127), 1380)
	assert_eq(Combat.lsi(1500, 9000, -127), 1500)
	assert_eq(Combat.lsi(1500, 27000, 127), 1500)
	assert_eq(Combat.lsi(1500, 30000, 127), 1380)
	assert_eq(Combat.lsi(1500, 4567, 0), 1500)


func test_sdi_push() -> void:
	assert_eq(Combat.sdi(127, 0), Vector2i(1071, 0))
	assert_eq(Combat.sdi(-127, 0), Vector2i(-1071, 0))
	assert_eq(Combat.sdi(127, 127), Vector2i(757, 757))
	assert_eq(Combat.sdi(-127, -127), Vector2i(-757, -757))
	assert_eq(Combat.sdi(0, -127), Vector2i(0, -1071))
	assert_eq(Combat.sdi(89, 0), Vector2i(1071, 0), "2 u, whatever the tilt")
	assert_eq(Combat.sdi(63, 63), Vector2i(757, 757), "2 u, whatever the tilt")


func test_touch_is_capsule_distance_less_the_glance() -> void:
	for sign_x in [1, -1]:
		var near := PackedInt32Array([3776 * sign_x, 0, 3776 * sign_x, 0, 1792, 0, 0])
		var far := PackedInt32Array([3800 * sign_x, 0, 3800 * sign_x, 0, 1792, 0, 0])
		assert_true(Combat.touches(PackedInt32Array([0, 0, 0, 0, 2048, 0]), near), "3776 away touches")
		assert_false(Combat.touches(PackedInt32Array([0, 0, 0, 0, 2048, 0]), far), "3800 away is a glancing blow")
	var body := PackedInt32Array([0, 1792, 0, -1792, 1792, 0, 0])
	assert_true(Combat.touches(PackedInt32Array([-20000, -3776, 20000, -3776, 256, 0]), body), "a swept hit")
	assert_false(Combat.touches(PackedInt32Array([-20000, -3800, 20000, -3800, 256, 0]), body), "a swept hit just above")
	assert_true(Combat.touches(PackedInt32Array([-20000, 0, 20000, 0, 256, 0]), PackedInt32Array([0, -20000, 0, 20000, 256, 0, 0])),
		"two lines that cross")


func test_dodge_frames_stale_like_ultimate() -> void:
	assert_eq(Combat.dodge_frames(29, 6, 0), 29, "a fresh forward roll")
	assert_eq(Combat.dodge_frames(29, 6, 5), 38, "fully stale")
	assert_eq(Combat.dodge_frames(34, 10, 5), 51, "back roll, fully stale")
	assert_eq(Combat.dodge_frames(25, 6, 5), 33, "spot dodge, fully stale")
