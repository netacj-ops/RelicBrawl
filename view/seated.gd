class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... doing a few different idols as he sits there").
## His drawings are animations in his own manifest, packed with his others: "sit" (one drawing or a slow loop), "sit_1" to "sit_3"
## (his idles, played once each, in any order, with quiet seconds between) and "sit_pick" (his answer when he is picked).
## Without "sit" he stands, as before (Poses.answer). BORROWED: who sits in drawings he has already, until his own are in.
## An act here is a list of [animation, tick, ticks to hold it].

const BORROWED := {"huscarl": {
	"sit": [["lose", 40, 60]],
	"idles": [
		[["lose", 50, 16], ["lose", 60, 34], ["lose", 50, 26], ["lose", 60, 30]],  # rubs his neck
		[["lose", 70, 70]],  # looks up
		[["lose", 8, 90]]],  # looks down
	"pick": [["lose", 22, 12], ["lose", 30, 44], ["lose", 22, 10]]}}  # laughs
const REST := Vector2i(200, 420)  # ticks of quiet between two idles
const BREATH := 0.006  # of his height

var _who := ""
var _act := -1  # the idle he plays, -1 none
var _last := -1
var _from := 0  # the tick it began
var _next := 0  # and the tick for the next


static func sits(f: FramePlayer) -> bool:
	return f.anims.has("sit") or BORROWED.has(f.warrior)


## Puts up f's drawing for tick t, `since` ticks after he was picked (-1 not). False when he has none: he stands.
func play(f: FramePlayer, since: int, t: int) -> bool:
	if not sits(f):
		return false
	if f.warrior != _who:
		_who = f.warrior
		_act = -1
		_next = t + randi_range(REST.x / 2, REST.y / 2)
	var own: bool = f.anims.has("sit")
	var pick: Array = _own(f, "sit_pick") if own else BORROWED[_who].pick
	if since >= 0 and since < long(pick):
		_act = -1
		_next = t + long(pick) + randi_range(REST.x, REST.y)
		_show(f, pick, since)
	else:
		var idles: Array = ["sit_1", "sit_2", "sit_3"].map(func(n: String) -> Array: return _own(f, n)).filter(func(a: Array) -> bool: return not a.is_empty()) if own else BORROWED[_who].idles
		if _act >= 0 and t - _from >= long(idles[_act]):
			_act = -1
			_next = t + randi_range(REST.x, REST.y)
		elif _act < 0 and t >= _next and not idles.is_empty() and not Transition.reduced:
			_act = randi() % idles.size()
			if _act == _last:  # never the same twice running
				_act = (_act + 1) % idles.size()
			_last = _act
			_from = t
		if _act >= 0:
			_show(f, idles[_act], t - _from)
		elif own:
			f.play("sit", t)
		else:
			_show(f, BORROWED[_who].sit, 0)
	if not Transition.reduced:
		f.scale.y *= 1.0 + BREATH * sin(t * 0.045)
	return true


static func long(act: Array) -> int:
	return act.reduce(func(sum: int, part: Array) -> int: return sum + int(part[2]), 0)


## One of his own animations as an act: every tick of it once.
static func _own(f: FramePlayer, anim: String) -> Array:
	return [[anim, -1, int(f.anims[anim].len)]] if f.anims.has(anim) else []


static func _show(f: FramePlayer, act: Array, age: int) -> void:
	for part: Array in act:
		if age < int(part[2]):
			f.play(part[0], age if int(part[1]) < 0 else int(part[1]))
			return
		age -= int(part[2])
