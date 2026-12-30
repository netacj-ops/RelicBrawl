class_name Buried
extends Node2D
## A fighter driven into the floor (Fighter.State.STUCK): the floor bursts, he stands in a hole with its back edge behind him and
## its front edge before him, each press shakes stones loose and breaks it wider, and he comes out in a hail of slabs. The sheets
## are drawn pictures (art/fx/buried/, cut by tools/art/fx/buried/cut.py), grey, in the colour of the map's floor. All of it
## is read off the fighters' state, so a rollback cannot double it. A child of Effects. View only.

const DIR := "res://art/fx/buried/"
const ART := Effects.ART
const WOOD: PackedStringArray = ["quay", "fleet"]  # floors of planks: pictures of their own
## What the grey pictures are multiplied by, near the tone of each map's drawn deck.
const STONE := {"castle": Color("9aa4c0"), "causeway": Color("a87868"), "citadel": Color("8c98ac"), "cloudstep": Color("b2c0b4"),
	"colosseum": Color("f2a562"), "fjord": Color("a9c0da"), "hotgates": Color("e6ac78"), "montsaintmichel": Color("a9c094"),
	"oldstones": Color("a8b0b6"), "pyramid": Color("b4b09a"), "quay": Color("a8825e"), "steppe": Color("cfb988"), "swamp": Color("96ac84"), "temple": Color("ffe2b0"),
	"harlech": Color("aaa68c"), "hohenwerfen": Color("b2b8c4"), "malbork": Color("a47258"), "grove": Color("93a07a"), "fleet": Color("8c7c6a")}
const WIDER := [0.6, 0.28]  # the share of his time left at which the hole breaks wider, and at which he is nearly out
const BURST: PackedInt32Array = [0, 1, 3, 6, 9, 13, 18]  # ticks its drawings start on, and its end
const STAYS := 26  # ticks the empty hole lies there, then it goes in FADE steps of 5
const FADE: PackedFloat32Array = [0.75, 0.5, 0.25]
const TOO_SHORT := 8  # ticks: a rollback took the blow back, no hail
const STRAIN := 7  # ticks a press shows
const PLUNGE: PackedFloat32Array = [5.0, 5.0, 3.0, 1.0]  # world px deeper than he will stand, from the end of the freeze
const SHEDS := 16  # ticks the dirt falls off him once he is out
const DRIPS := 13  # ticks between two crumbs that come loose by themselves
const PULL := 0.24  # world px a tick, each tick
const MOST := 72  # pieces in the air and on the floor, all holes together
const LIES := 34  # ticks a piece lies before it goes

var sheets: Dictionary = {}
var own: Array[bool] = [false, false, false, false, false, false, false, false]  # who has a drawing for it (main.gd): his hands and his weapon lie on the front edge
var _fx: Effects
var _holes: Dictionary = {}  # fighter -> {at, most, was, stage, age, since, strain, out, burst, dice}
var _bits: Array[Dictionary] = []  # {who, row, n, at, go, down, turn, spin, age, life, front, lies}
var _layers: Array[Node2D] = []  # pieces()' layers, in its order
var _drawn := false


func _init(fx: Effects) -> void:
	_fx = fx
	sheets = Effects.load_sheets(DIR)
	use_parent_material = true
	for k in range(-1, 2 * MatchRules.SEATS):
		var n := Node2D.new()
		n.use_parent_material = true
		n.z_as_relative = false
		n.z_index = 0 if k < 0 else Doll.layer(k % MatchRules.SEATS) + (3 if k < MatchRules.SEATS else -3)
		n.draw.connect(_draw_on.bind(n, k))
		add_child(n)
		_layers.append(n)


func clear() -> void:
	_holes.clear()
	_bits.clear()
	_redraw()


## A press shows: he pushes.
func strains(i: int) -> bool:
	return _holes.has(i) and _holes[i].out < 0 and _holes[i].strain > 0


## World px he is deeper than he will stand: he goes in too far and comes up again. Not in a drawing of his own: his weapon lies on the edge.
func plunge(i: int) -> float:
	return PLUNGE[_holes[i].since] if _holes.has(i) and not own[i] and _holes[i].out < 0 and _holes[i].since < PLUNGE.size() else 0.0


## Once a step, after the events.
func follow(fighters: Array) -> void:
	for i in fighters.size():
		_one(i, fighters[i], _fx._frozen(i, fighters))
	for i: int in _holes.keys():
		if i >= fighters.size() or _holes[i].out >= STAYS + 5 * FADE.size():
			_holes.erase(i)
	for b in _bits:
		if not (b.who < fighters.size() and _fx._frozen(b.who, fighters) and b.age > 2):
			_fall(b)
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	if _drawn or not _holes.is_empty() or not _bits.is_empty():
		_drawn = not _holes.is_empty() or not _bits.is_empty()
		_redraw()


func _one(i: int, f: Fighter, frozen: bool) -> void:
	var at := Vector2(f.x, f.y) / Fighter.SUB
	var stuck: bool = f.state == Fighter.State.STUCK and f.lives > 0 and _fx.over == 0  # the winner comes out
	if stuck and (not _holes.has(i) or _holes[i].out >= 0 or _holes[i].at != at):
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([f.x, f.y, i])
		_holes[i] = {at = at, most = maxi(f.stun, 1), was = f.stun, stage = 0, age = 0, since = 0, strain = 0, out = -1, burst = 0, dice = dice}
		_throw(i, 0, 3, 2.6)
		_throw(i, 1, 5, 3.2)
		_throw(i, 2, 7, 3.8)
		_throw(i, 3, 6, 2.8)
		return
	if not _holes.has(i):
		return
	var h: Dictionary = _holes[i]
	h.age += 1
	if stuck:
		h.strain = maxi(h.strain - 1, 0)
		if not frozen:
			h.since += 1
			h.burst += 1
		if h.was - f.stun > 10:
			_press(i, h)
		h.was = f.stun
		var left: float = float(f.stun) / h.most
		var stage: int = 2 if left <= WIDER[1] else (1 if left <= WIDER[0] else 0)
		if stage > h.stage:
			h.stage = stage
			_throw(i, 1, 1 + stage, 2.0)
			_throw(i, 2, 3, 2.4)
		if h.since > 0 and h.since % DRIPS == 0:
			_throw(i, 3, 1, 0.6)
		return
	if h.out < 0:
		if h.age < TOO_SHORT:
			_holes.erase(i)
			return
		h.stage = 2
		h.burst = 1
		_throw(i, 0, 4, 3.4)
		_throw(i, 1, 6, 3.8)
		_throw(i, 2, 8, 4.2)
		_fx._floor("land_dust", h.at)
	h.out += 1
	h.burst += 1
	if h.out < SHEDS and h.out % 2 == 0 and f.lives > 0:  # the dirt falls off him
		_bit(i, 3, at + Vector2(h.dice.randf_range(-7.0, 7.0), h.dice.randf_range(-26.0, -8.0)), Vector2(h.dice.randf_range(-0.3, 0.3), 0.2), h.dice)


func _press(i: int, h: Dictionary) -> void:
	h.strain = STRAIN
	_throw(i, 3, 2 + h.stage, 1.8)
	_throw(i, 2, 1 + h.stage, 2.0 + 0.4 * h.stage)
	if h.stage == 2:
		_throw(i, 1, 1, 2.2)
	if h.dice.randi() % 2 == 0:
		_fx._floor("footstool_puff", h.at + Vector2(h.dice.randf_range(-12.0, 12.0), 0.0), Color(1, 1, 1, 0.35 + 0.15 * h.stage))


## `many` pieces of a size (rows of the slabs' sheet: 0 slabs, 1 middling, 2 chips; 3 a crumb) off the rim, away to its side.
func _throw(i: int, row: int, many: int, hard: float) -> void:
	var d: RandomNumberGenerator = _holes[i].dice
	for k in many:
		var side: float = d.randf_range(-1.0, 1.0)
		side = signf(side) * (0.55 + 0.45 * absf(side))  # past his face, not over it
		_bit(i, row, _holes[i].at + Vector2(side * 20.0, -2.0), Vector2(side * hard * d.randf_range(0.2, 0.85), -hard * d.randf_range(0.4, 1.05)), d)


func _bit(who: int, row: int, at: Vector2, go: Vector2, d: RandomNumberGenerator) -> void:
	if _bits.size() >= MOST:
		_bits.pop_front()
	var down: float = d.randf_range(-5.0, 6.0)  # how far before (or behind) the floor's line it comes down: the deck is deep
	_bits.append({who = who, row = row, n = d.randi(), at = at, go = go, down = _holes[who].at.y + down, turn = d.randi() % 4,
		spin = d.randi_range(4, 9) * (-1 if go.x < 0 else 1), age = 0, life = 400, front = down >= 0.0, lies = false})


func _fall(b: Dictionary) -> void:
	b.age += 1
	if b.lies:
		return
	b.go.y += PULL
	b.at += b.go
	if b.age % absi(b.spin) == 0:
		b.turn += signi(b.spin)
	if b.go.y > 0.0 and b.at.y >= b.down and b.at.y < b.down + 12.0 and (_fx.stage == null or _fx.stage.on_surface(0, int(b.at.x * Fighter.SUB))):
		b.at.y = b.down
		if b.go.y > 1.6 and b.row < 3:  # one hop, lower
			b.go = Vector2(b.go.x * 0.5, -b.go.y * 0.3)
		else:
			b.lies = true
			b.life = b.age + LIES + int(b.n) % 12


func _redraw() -> void:
	for n in _layers:
		n.queue_redraw()


func _draw_on(canvas: Node2D, layer: int) -> void:
	for p: Array in pieces(layer):
		canvas.draw_set_transform(p[3], p[4], Vector2(ART, ART))
		canvas.draw_texture_rect_region(p[0], Rect2(p[2], p[1].size), p[1], p[5])
	canvas.draw_set_transform(Vector2.ZERO)


## What shows now as [picture, region, offset, world px, turn, colour]; `layer`: -1 behind everybody, 0 to 7 just before
## that fighter, 8 to 15 just behind him, so that a front edge hides nobody else.
func pieces(layer: int) -> Array:
	var out := []
	var who: int = layer if layer < MatchRules.SEATS else layer - MatchRules.SEATS
	var wood: bool = WOOD.has(_fx.ground)
	var tone: Color = STONE.get(_fx.ground, Color.WHITE)
	var hole: Dictionary = sheets.get("hole_wood" if wood else "hole_stone", {})
	var burst: Dictionary = sheets.get("burst_wood" if wood else "burst_stone", {})
	for i: int in _holes:
		if who >= 0 and i != who:
			continue
		var h: Dictionary = _holes[i]
		var pale: float = 1.0 if h.out < STAYS else FADE[mini((h.out - STAYS) / 5, FADE.size() - 1)]
		if not hole.is_empty() and (who < 0 or own[i] == (layer >= MatchRules.SEATS)):  # two rows: the back slabs and the pit, the front slabs; the third one is full of rubble
			var cell: int = 2 if h.out >= 0 else mini(h.stage, 1)
			out.append([hole.tex, Rect2(Vector2(cell, 0 if who < 0 else 1) * hole.cell, hole.cell), -hole.anchor, h.at, 0.0, Color(tone, pale)])
		if layer >= MatchRules.SEATS and h.burst < BURST[BURST.size() - 1] and not burst.is_empty():
			var k := 0
			while h.burst >= BURST[k + 1]:
				k += 1
			out.append([burst.tex, Rect2(Vector2(burst.cell.x * k, 0), burst.cell), -burst.anchor, h.at, 0.0, tone])
	for b in _bits if layer < MatchRules.SEATS else []:
		var s: Dictionary = sheets.get("crumbs" if b.row == 3 else ("slabs_wood" if wood else "slabs_stone"), {})
		if (b.who if b.front else -1) != who or s.is_empty():
			continue
		out.append([s.tex, Rect2(Vector2(posmod(b.n, s.frames), b.row % 3) * s.cell, s.cell), -s.anchor, (b.at / ART).round() * ART,  # on the art's own pixels
				posmod(b.turn, 4) * PI / 2.0, Color(tone, 1.0 if b.life - b.age > 8 else 0.5)])
	return out
