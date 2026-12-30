class_name MonkeyProps
extends FighterProps
## Blackbeard's monkey, a layer of its own over his drawings. Each of his drawings says how it holds on and where ("seat":
## [how, x, y, side]); between two ways of holding it goes by drawings of its own. Thrown it flies, rides the one it struck,
## runs home and climbs him. From the sim's state alone; nothing is written back.

const BLOWS: PackedStringArray = ["punch", "kick"]  # its own blows run by his move's ticks
const REACHES := 4  # ticks from his fist to the ledge
const HAULS := 10  # the tick of the pull on which it stands up there and heaves
const CLINGS := 18.0  # view px: it hangs before the one it rides, not inside him; made up over CLINGS ticks when it has pushed off
const STRIPS := {"monkey": "pet_fly", "monkey_air": "pet_fly", "monkey_on": "pet_on", "monkey_off": "pet_off", "monkey_ball": "pet_ball", "monkey_up": "pet_up",
	"monkey_down": "pet_head", "monkey_spring": "pet_spring", "monkey_back": "pet_back"}
const SPRUNG := 18.0  # ticks after it sprang off a head in which it comes from there to where the rules have it
## While he holds it: from which charge, ticks a drawing, and the drawings by turns [strip, which one], "" its usual one.
const WILD := [[0, 14, [["", 0], ["pet_cling", 0]]], [18, 9, [["pet_cling", 0], ["pet_stand", 10], ["", 0], ["pet_lean_f", 0]]],
	[40, 6, [["pet_stand", 10], ["pet_stand", 5], ["pet_cling", 0], ["pet_punch", 1]]], [60, 4, [["pet_punch", 5], ["pet_punch", 5], ["pet_punch", 5], ["pet_stand", 10], ["pet_stand", 5], ["pet_punch", 1]]]]
const HAND := {"throw": [Vector2(28, -183), Vector2(28, -182)], "hang": [Vector2(45, -196), Vector2(49, -197)]}  # px of his drawing: where it holds on to his raised hand, and stands on it
var fighters: Array[Fighter] = []  # all of them, from main.gd: it sits on another's head
const NECK: PackedStringArray = ["neck", "flat"]
const COMES := 4  # ticks from where it ran to the foot it climbs from
const FOOT := 42.0  # view px that foot is ahead of him
const LEAD := {"nspecial": Vector2(50, -15), "nspecial_air": Vector2(45, 22)}  # view px: where his open hand is, from where the sim lets it go; it is made up over LEADS ticks
const LEADS := 16.0
var _who: FramePlayer  # his own drawing
var _pet: FramePlayer
var _tail: FramePlayer  # what of it is behind him
var _over: FramePlayer  # his fist closed on it, his blade before it
var _lies := "pet_miss"  # how it comes down: on its hands; shaken off somebody on its back (pet_home), after its push on its feet (pet_land)
var _high := 0.0  # view px: its height a step ago
var _rises := false  # up beside the edge of the stage
var _how := ""  # how it held on in the drawing before; "": it was away
var _link := ""  # the strip it goes from one hold to the next by, "" none
var _link_t := 0
var _from := Vector2.ZERO  # where that began, px of his drawing from his ground point
var _held := Vector2.ZERO
var _climb := -1  # ticks it has climbed him, -1 not
var _ran := Vector2.ZERO  # where it came from
var _leap := -1  # ticks since it began to jump up to him who does not stand still, -1 not
var _led := Vector2.ZERO
var _top := Vector2.ZERO  # view px: from where the rules have it to the top of the head it sits on


func _init(who: FramePlayer) -> void:
	super("")
	_who = who
	_tail = _player(-1)
	_pet = _player(1)
	_over = _player(2)
	hide_all()


func _player(above: int) -> FramePlayer:
	var n := FramePlayer.new(_who.warrior)
	n.z_as_relative = false
	n.set_meta("above", above)
	add_child(n)
	return n


func hide_all() -> void:
	for n: FramePlayer in [_tail, _pet, _over]:
		n.visible = false


func set_light(light: Dictionary) -> void:
	# its tail and fingers are two or three px thin: the map's bright outline at a man's strength would be all of them
	var thin: Dictionary = light.duplicate()
	thin.rim_px = 1
	for part: String in ["key_strength", "rim_strength"]:
		thin[part] = float(light.get(part, 0.0)) * 0.35
	_pet.set_light(thin)
	_tail.set_light(thin)
	_over.set_light(light)


## Without it he stands with his far hand at his belt, until it comes to climb him.
func in_hand(f: Fighter, anim: String, t: int) -> Array:
	return ["idle_away", t] if anim == "idle" and _climb < 0 and not f.pet_home() and not _comes(f) else [anim, t]


## It is on its way home and near enough to climb up.
func _comes(f: Fighter) -> bool:
	var mv: Moves.Move = f._moves.get_move(f.shot)
	return f.shot_left >= 0 and mv.name == "monkey_home" and f.shot_age >= mv.runs.x and _near(Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0)


## [strip, frame] of the monkey away from him. `runs`: the frame of its way home it gets up on.
static func away(move: String, age: int, runs: int, lies: String) -> Array:
	if move != "monkey_home":
		return [STRIPS[move], age]
	return ["pet_run", age - runs] if age >= runs else [lies, age]


## The top of a fighter as he is drawn now, view px: the highest of his body's circles.
static func top_of(g: Fighter) -> Vector2:
	var best := Vector2(g.x, g.y)
	for h in g.hurtboxes():
		for k: int in [0, 2]:
			if h[k + 1] - h[4] < best.y:
				best = Vector2(h[k], h[k + 1] - h[4])
	return best / Fighter.SUB * 2.0


## The strip that joins two ways of holding on, "" for two at the same place.
static func link(was: String, now: String) -> String:
	if was == now or now == "throw" or now in BLOWS:
		return ""
	if was == "":
		return "pet_quick" if now in NECK or now == "coat" else "pet_caught"  # just home: in his hand at once
	if now == "coat":
		return "pet_in"
	if was == "coat":
		return "pet_out"
	if (was in NECK) == (now in NECK):
		return ""
	return "pet_to_neck" if now in NECK else "pet_to_arm"


func show_for(f: Fighter, _at: Vector2, _anim: String, _t: float, _entry: Dictionary, frame: int) -> void:
	hide_all()
	var steps: int = frame - _seen if _seen >= 0 else 0
	var fresh: bool = _seen < 0 or steps < 0 or steps > 4  # a new match, or he was not drawn: it simply sits
	_seen = frame
	if fresh:
		steps = 0
		_climb = -1
		_link = ""
	if _who.shown.is_empty():
		return
	var stands: bool = _who.shown[0] == "idle"
	if not f.pet_home():
		_how = ""
		var mv: Moves.Move = f._moves.get_move(f.shot)
		if f.shot_left < 0:
			return
		_lies = {"monkey_on": "pet_home", "monkey_off": "pet_land"}.get(mv.name, _lies if mv.name == "monkey_home" else "pet_miss")
		var p := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
		if stands and (_climb >= 0 or _comes(f)):
			if _climb < 0:
				_ran = p
			_climb += maxi(steps, int(_climb < 0))
			_climbs()
			return
		_climb = -1
		var strip: Array = away(mv.name, f.shot_age, mv.runs.x, _lies)
		if STRIPS.get(mv.name) == "pet_fly":
			if f.shot_age <= 1:
				_led = LEAD.get(_who.shown[0], Vector2.ZERO)
			p += _led * Vector2(f.shot_dir, 1) * maxf(1.0 - f.shot_age / LEADS, 0.0)
		_leap = _leap + steps if _leap >= 0 else 0 if strip[0] == "pet_run" and absi(f.x - f.shot_x) <= Sim.PET_NEAR and f.shot_y < f.y - Sim.PET_NEAR / 2 else -1
		if _leap >= 0 and mv.name == "monkey_home":
			strip = ["pet_leap", _leap]
		if steps > 0:
			_rises = strip[0] == "pet_run" and p.y < _high - 8.0
			_high = p.y
		if _rises and strip[0] == "pet_run":
			strip = ["pet_leap", 4]
		p.x -= CLINGS * f.shot_dir * (1.0 if mv.name == "monkey_on" else maxf(1.0 - f.shot_age / CLINGS, 0.0) if mv.name == "monkey_off" else 0.0)
		if mv.name == "monkey_down" and f.hook_x < fighters.size():
			_top = top_of(fighters[f.hook_x]) - p
			p += _top
		elif mv.name == "monkey_spring":
			p += _top * maxf(1.0 - f.shot_age / SPRUNG, 0.0)
		_pet.z_index = Doll.Z_SPAN * 5 - 1  # as every thrown thing: over the fighters
		_put(_pet, strip[0], strip[1], p, f.shot_dir)
		return
	_leap = -1
	if _climb >= 0:
		_climb += steps
		if stands and _climb < COMES + int(_pet.anims.pet_climb.len):
			_climbs()
			return
		_how = "stand" if stands else ""
		_climb = -1
	var e: Dictionary = _who.anims.get(_who.shown[0], {})
	if not e.has("seat"):
		return
	var seat: Array = e.seat[_who.shown[1]]
	var how: String = seat[0]
	var to := Vector2(seat[1], seat[2])
	if how == "haul":  # it holds the ledge and heaves him up: it stays there while he moves
		var fist: Vector2 = _who.position + to * _who._zoom * _who.scale
		_how = ""
		_link = ""
		_pet.z_index = _who.z_index + 1
		var t: int = maxi(f.state_frame, HAULS) if f.state_frame >= REACHES and f.y < f.hook_y else f.state_frame  # it hangs down over the edge only to one below it
		_put(_pet, "pet_haul", t, fist.lerp(Vector2(f.hook_x, f.hook_y) / Fighter.SUB * 2.0, minf(float(f.state_frame) / REACHES, 1.0)).round(), -f.facing)
		return
	if how != _how and not fresh:
		_link = link(_how, how)
		_link_t = 0
		_from = _held if _how != "" else to
	elif _link != "":
		_link_t += steps
	_how = how
	_held = to
	if _link != "" and _link_t < int(_pet.anims[_link].len):
		var n: int = _pet.anims[_link].frames
		var k: int = FramePlayer.frame_at(_pet.anims[_link], _link_t)
		if _link != "pet_in" and _link != "pet_out":
			_held = _from.lerp(to, float(k + 1) / n).round()  # one step a drawing
		_on_him(_link, _link_t, _held, int(seat[3]))
		if _link == "pet_to_neck" or _link == "pet_to_arm":
			_pet.z_index = _who.z_index - 1  # round behind his head, never before his face
		return
	_link = ""
	if how == "coat":
		return
	if f.state == Fighter.State.SPECIAL and f.charge > 0 and HAND.has(how) and f.state_frame == f._now().hold_at and _held_up(f.charge, how, int(seat[3])):
		_overlay(_who.shown[0], int(e.at[_who.shown[1]]))
		return
	if how == "throw":
		_on_him("pet_throw", f.state_frame, to, int(seat[3]))
		_overlay("nspecial", f.state_frame)
	else:
		_on_him("pet_" + how, f.state_frame if how in BLOWS or how == "reach" else frame, to, int(seat[3]))
		if how == "hang":
			_overlay(_who.shown[0], int(e.at[_who.shown[1]]))


## The drawing of it on his hand after so many ticks of holding: wilder the more it gathers.
static func wild(charge: int) -> Array:
	var row: Array = WILD[0]
	for r: Array in WILD:
		row = r if charge >= r[0] else row
	return row[2][(charge - int(row[0])) / int(row[1]) % row[2].size()]


func _held_up(charge: int, how: String, side: int) -> bool:
	var one: Array = wild(charge)
	if one[0] == "":
		return false
	_on_him(one[0], int(_pet.anims[one[0]].at[one[1]]), HAND[how][int(one[0] != "pet_cling")], side)
	return true


## Where it can leave off running and be at that foot in COMES ticks: before him, or past him from behind.
func _near(p: Vector2) -> bool:
	var ahead: float = (p.x - _who.position.x) * signf(_who.scale.x)
	return absf(p.y - _who.position.y) < FOOT and ahead > -Sim.PET_NEAR * 2.0 / Fighter.SUB and ahead < FOOT + 28.0


## Up him in one go, though the rules count it home sooner.
func _climbs() -> void:
	var side := int(signf(_who.scale.x))
	if _climb < COMES:
		var foot: Vector2 = _who.position + Vector2(FOOT * side, 0)
		var p: Vector2 = Vector2(_ran.x, foot.y).lerp(foot, float(_climb + 1) / COMES)
		_pet.z_index = _who.z_index + 1
		_put(_pet, "pet_run", _climb, p.round(), -1 if foot.x < _ran.x else 1, _who.modulate.a)
		return
	_on_him("pet_climb", _climb - COMES, Vector2.ZERO, 1)
	_overlay("idle", int(_who.anims.idle.at[_who.shown[1]]))


## A strip laid on him at `p`, px of his drawing from his ground point.
func _on_him(strip: String, t: int, p: Vector2, side: int) -> void:
	var at: Vector2 = _who.position + p * _who._zoom * _who.scale
	for n: FramePlayer in [_pet, _tail]:
		n.z_index = Doll.Z_SPAN * 5 - 1 if strip.trim_prefix("pet_") in BLOWS else _who.z_index + int(n.get_meta("above"))  # its fists go over the one they strike
		_put(n, strip + ("_b" if n == _tail else ""), t, at, side * int(signf(_who.scale.x)), _who.modulate.a)


func _overlay(anim: String, t: int) -> void:
	_over.z_index = _who.z_index + 2
	_put(_over, "pet_over_" + anim, t, _who.position, int(signf(_who.scale.x)), _who.modulate.a)
