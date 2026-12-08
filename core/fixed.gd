class_name Fixed
extends RefCounted
## Integer trig and square root (MVP §6.4), so every machine computes the same launch.
## Angles in hundredths of a degree (0 = right, 9000 = up); sine and cosine in ten-thousandths.

# round(sin(d) x 10000) for d = 0 to 90 degrees. Between two whole degrees the value moves in a straight line.
const SIN: Array[int] = [
	0, 175, 349, 523, 698, 872, 1045, 1219, 1392, 1564,
	1736, 1908, 2079, 2250, 2419, 2588, 2756, 2924, 3090, 3256,
	3420, 3584, 3746, 3907, 4067, 4226, 4384, 4540, 4695, 4848,
	5000, 5150, 5299, 5446, 5592, 5736, 5878, 6018, 6157, 6293,
	6428, 6561, 6691, 6820, 6947, 7071, 7193, 7314, 7431, 7547,
	7660, 7771, 7880, 7986, 8090, 8192, 8290, 8387, 8480, 8572,
	8660, 8746, 8829, 8910, 8988, 9063, 9135, 9205, 9272, 9336,
	9397, 9455, 9511, 9563, 9613, 9659, 9703, 9744, 9781, 9816,
	9848, 9877, 9903, 9925, 9945, 9962, 9976, 9986, 9994, 9998,
	10000,
]


static func isin(cdeg: int) -> int:
	var a: int = posmod(cdeg, 36000)
	if a <= 9000:
		return _q(a)
	if a <= 18000:
		return _q(18000 - a)
	if a <= 27000:
		return -_q(a - 18000)
	return -_q(36000 - a)


static func icos(cdeg: int) -> int:
	return isin(cdeg + 9000)


## The angle of (x, y), y up: 0 to 35999, and 0 when both are 0. Mirrors exactly: iatan2(y, -x) = 18000 - iatan2(y, x).
static func iatan2(y: int, x: int) -> int:
	if x == 0 and y == 0:
		return 0
	var ax: int = absi(x)
	var ay: int = absi(y)
	var lo := 0
	var hi := 9000
	while lo < hi:  # the largest angle whose tangent is at most ay / ax
		var mid: int = (lo + hi + 1) / 2
		if _q(mid) * ax <= _q(9000 - mid) * ay:
			lo = mid
		else:
			hi = mid - 1
	if x >= 0 and y >= 0:
		return lo
	if x < 0 and y >= 0:
		return 18000 - lo
	if x < 0:
		return 18000 + lo
	return posmod(36000 - lo, 36000)


## The largest s with s * s <= n (0 for n below 0).
static func isqrt(n: int) -> int:
	if n < 2:
		return maxi(n, 0)
	var s := 1  # first guess 2^k with n < 4^k, so it starts above the root
	var m := n
	while m > 0:
		m = m / 4
		s = s * 2
	var t: int = (s + n / s) / 2
	while t < s:
		s = t
		t = (s + n / s) / 2
	return s


static func _q(a: int) -> int:  # 0 <= a <= 9000
	var i: int = a / 100
	var f: int = a % 100
	return SIN[i] if f == 0 else SIN[i] + (SIN[i + 1] - SIN[i]) * f / 100
