class_name Gore
extends RunThrough
## The fight's blood. Every hard hit bleeds its own way: a blade a long spray along the blow, an axe short and heavy with
## scraps, a staff or a fist spit, at most a tooth and little blood; how much goes by the blow's size (Effects.size()).
## Weapons redden with the blows they land and drip while their man stands still, the fighters' own stains come with
## their damage (tools/art/atlas/blood_map.py, fighter_light.gdshader); a lost life washes both off. Drops stay where
## they land, on the floor and on platforms, are drawn out by who slides through them and trodden on. The player's switch
## FULL, LIGHT or OFF; OFF silences the finishing blows and every other blood too. View only.

enum {OFF, LIGHT, FULL}
const NAMES := ["off", "light", "full"]
const AXES := ["chief", "huscarl"]
const SWORD := "huscarl/fsmash"  # the Jarl's own blade, not his axe
const SHIP := "pirate/utilt"  # a ghost ship: it strikes as a ram, no blade
## By the blow's size, 1 to 5: how many drops, and the row of the long spray (-1: none).
const DROPS := {"blade": [2, 4, 7, 11, 16], "axe": [2, 5, 7, 10, 14], "blunt": [0, 0, 1, 3, 6]}
const JET := [-1, -1, 0, 1, 2]
const SCRAPS := [0, 0, 1, 3, 5]
const SPIT := [0, 2, 3, 4, 6]
const REDDEN := {"blade": 0.10, "axe": 0.12, "blunt": 0.03}  # of a weapon a size of blow
const MARKS := [0, 20, 60]  # by the mode: how many lie, the oldest go first
const LIGHT_MOST := 0.8  # LIGHT: no fighter looks worse than at 80 %
const DRIP_FROM := 0.35
const DRY := 900  # frames until a mark is dry: no foot takes from it, and it is darkest
const FADE := 90
const STRIDE := 11.0  # world px between two prints
const PRINTS := 5
const SLIDE := 2.4  # px a frame: faster than this he slides or dashes through
const POOL_FROM := 12  # px over a floor, at most, for a pool under him
const PLATE := [-3, 4]  # a platform's top, art px from its line
## What stands before a deck, left and right end in world px: no drop stays on it, a pool is pushed beside it.
const POSTS := {"quay": [[-74, -57], [24, 41], [176, 193], [288, 305], [437, 470]]}
## The cells of gore_marks: 0-7 rounder and bigger, 8-10 with a tail the way it flew, 11-14 drawn out; half of each one's width, world px.
const TAIL := 8
const SMEAR := 11
const HALF: Array[float] = [0.6, 1.0, 1.4, 2.0, 3.0, 4.0, 5.3, 7.3, 1.6, 2.7, 4.2, 2.2, 3.7, 5.5, 7.3]
const POST_TOP := -14.0  # what lies farther back than this, art px, is seen over them

const SNOW: PackedStringArray = ["fjord", "hohenwerfen"]  # it soaks round a drop and stays red
const RAIN: PackedStringArray = ["causeway", "harlech"]  # it washes the floor
const WASH := [300, 1200]  # frames until it begins to, and until nothing is left of a mark
const WATER := {"quay": 516, "harlech": 548, "causeway": 500, "fleet": 474}  # its surface before the deck, art px: what falls in clouds it
const CLOUD := 200  # frames until that is gone

static var mode := FULL
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://blood.json"  # "": nothing read or kept
static var _loaded := false

var marks: Array[Dictionary] = []  # {sheet, cell, on: the surface, x: world px from its left end, off, flip, age, gone, fine}
var _red: PackedFloat32Array = []  # each weapon's, 0 to 1
var _reds: Array[Dictionary] = []  # the last hits' {key, who, much}, till no rollback can take them back
var _steps := 0
var _fresh := false  # what lies there is to be drawn anew: a mark came, went or grew
var _soles: Array[Dictionary] = []  # {left: prints, x: the last one's}
var _still: PackedInt32Array = []  # frames each has stood
var _low := Node2D.new()  # what lies, under every fighter
var _stage: Stage


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and NAMES.has(data.get("mode")):
		mode = NAMES.find(data.mode)


static func set_mode(value: int) -> void:
	_loaded = true
	mode = value
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"mode": NAMES[mode]}))


func _init(fx: Effects) -> void:
	super(fx, null)
	load_file()
	_low.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_low.z_as_relative = false
	_low.draw.connect(_draw_low)
	add_child(_low)


func clear() -> void:
	super()
	marks.clear()
	_red.clear()
	_reds.clear()
	_low.queue_redraw()


## Hits an online rollback took back: their drops, sprays and marks go, and their red on the weapon. shortcut: a mark they
## only made bigger keeps its size.
func withdraw(keys: Array) -> void:
	if not keys.is_empty():
		var keep := func(x: Dictionary) -> bool: return x.get("key") == null or not keys.has(x.key)
		_sprays = _sprays.filter(keep)
		_drops = _drops.filter(keep)
		var lay: int = marks.size()
		for m in marks.filter(func(o: Dictionary) -> bool: return o.has("ate") and keys.has(o.key)):
			marks.append_array(m.ate)
			lay += m.ate.size()
		marks = marks.filter(keep)
		if marks.size() < lay:
			_low.queue_redraw()
		for r in _reds:
			if keys.has(r.key):
				_red[r.who] = maxf(_red[r.who] - r.much, 0.0)
		_reds = _reds.filter(keep)


## How stained fighter i's body is (1: as at 100 %) and his weapon, 0 to 1: for FramePlayer.set_gore().
func on_body(i: int, f: Fighter) -> Vector2:
	if mode == OFF:
		return Vector2.ZERO
	var hurt: float = f.percent / 100000.0
	return Vector2(hurt if mode == FULL else minf(hurt, LIGHT_MOST), sqrt(_red[i]) if i < _red.size() else 0.0)  # the first blows show most


static func kind_of(who: String, move: String, blunt: Array) -> String:
	return "blunt" if move == "" or blunt.has("%s/%s" % [who, move]) or "%s/%s" % [who, move] == SHIP else "axe" if AXES.has(who) and "%s/%s" % [who, move] != SWORD else "blade"


## Once a sim step, after Effects.step(). `shown`: each fighter's FramePlayer; `held(i)`: a finishing blow has him.
func _t_bleed(events: Array[Dictionary], sim: Sim, shown: Array, held: Callable) -> void:
	_stage = sim.stage
	var n: int = sim.fighters.size()
	if _red.size() != n:
		_red.resize(n)
		_red.fill(0.0)
		_reds.clear()
		_still.resize(n)
		_still.fill(0)
		_soles.clear()
		for i in n:
			_soles.append({left = 0, x = 0.0})
	if mode == OFF or not _fx.sheets.has("gore_bits"):  # or a fresh clone run without its pictures
		if not marks.is_empty() or not _drops.is_empty() or not _sprays.is_empty():
			clear()
		return
	for e in events:
		if e.type in ["hit", "throw"] and int(e.damage) > 0 and int(e.kb) > 0 and not StatusCues.on_armour(e, sim.fighters):
			_struck(e, sim, held)
		elif e.type == "ko":  # a lost life washes it off; Time counts none
			_wash(int(e.player))
	for i in n:
		_carry(i, sim.fighters[i], shown[i] if i < shown.size() else null)
	_age(sim)
	_steps += 1
	_reds = _reds.filter(func(r: Dictionary) -> bool: return r.at > _steps - 2 * Rollback.MAX_ROLLBACK)
	for m in marks:
		m.age += 1
		m.gone += int(m.gone > 0)
		if m.has("ate") and m.age > 10 + 2 * Rollback.MAX_ROLLBACK:
			m.erase("ate")
	var many: int = marks.size() - MARKS[mode]
	for m in marks:
		if m.gone > 0:
			many -= 1
		elif many > 0:
			m.gone = 1
			many -= 1
	var left: int = marks.size()
	var most: int = WASH[1] if _stage.id in RAIN else 1 << 30
	marks = marks.filter(func(m: Dictionary) -> bool: return m.gone < FADE and m.age < (CLOUD if m.on < 0 else most))
	if _fresh or marks.size() != left or marks.any(_changes):
		_low.queue_redraw()
	_fresh = false


## Whether mark m looks other than a step ago: it spreads by steps; what fades, dries or is washed off goes on by small ones, all together.
func _changes(m: Dictionary) -> bool:
	if m.on < 0 or m.on - 1 == Stage.MOVING.get(_stage.id, -9):  # it drifts, or its platform does
		return true
	if m.age < 0:
		return false
	return (m.age <= 4 * FloorBlood.GROW and m.age % FloorBlood.GROW == 0) or (m.gone > 0 and _steps % 3 == 0) or (m.age <= DRY + 30 and _steps % 30 == 0) \
		or (_stage.id in RAIN and m.age >= WASH[0] and _steps % 6 == 0) or (_stage.id in SNOW and m.age <= 160 and m.age % 40 == 0)


func _wash(i: int) -> void:
	if i >= 0 and i < _red.size():
		_red[i] = 0.0
		_soles[i].left = 0
		_reds = _reds.filter(func(r: Dictionary) -> bool: return r.who != i)


func _struck(e: Dictionary, sim: Sim, held: Callable) -> void:
	var who: int = int(e.attacker)
	var t: int = int(e.target)
	var whose: int = Sim.striker(e)
	if who < 0 or who >= sim.fighters.size() or t < 0 or t >= sim.fighters.size():
		return
	var by: Fighter = sim.fighters[who]
	var move: String = LineRow.moves(e, who, sim).names[int(e.move)] if e.has("move") else ""
	var kind := kind_of(_fx._kind(who), move, _fx.layers.rules.get("blunt", []))
	var size: int = Effects.size(int(e.kb), int(e.damage), int(e.get("hitlag", 0)), e.get("tags", PackedStringArray()) as PackedStringArray)
	if size == 0:
		return
	if size >= 2 and e.has("move") and "%s/%s" % [_fx._kind(who), move] != SWORD and not (kind == "blunt" and _fx._kind(who) == "pirate"):  # his cutlass is red by its own blows alone
		var much: float = minf(REDDEN[kind] * (size - 1), 1.0 - _red[whose])
		_red[whose] += much
		if e.get("key") != null:
			_reds.append({key = e.key, who = whose, much = much, at = _steps})
	if held.call(t) or RunThrough.at(by) >= 0:
		return  # they bleed by themselves
	var wound := Vector2(float(e.x), float(e.y)) / Fighter.SUB
	var way := Vector2.from_angle(-deg_to_rad(int(e.get("angle", 0)) / 100.0))
	var first := [_sprays.size(), _drops.size()]
	var full: bool = mode == FULL
	var some: int = DROPS[kind][size - 1]
	for k in some if full else ceili(some / 2.0):
		var wide: float = 0.32 if kind == "blade" else 0.75
		var go := way.rotated(_dice.randf_range(-wide, wide)) * _dice.randf_range(1.6, 2.4 + size * (0.9 if kind == "blade" else 0.55))
		_drop(wound + way * _dice.randf_range(0.0, 6.0), go - Vector2(0, 0.8))
	match kind:
		"blade":
			var row: int = JET[size - 1] if full else mini(JET[size - 1], 0)
			if row >= 0:
				_spray("gore_jet", wound, way)
				_sprays[-1].row = row
				_sprays[-1].flip_y = -1.0 if way.x < 0.0 else 1.0  # its drops sink, whichever way it flies
			elif size == 2:
				_spray("gore_burst", wound, way)
			if size >= 4 and full:
				_spray("gore_spray", wound, way.rotated(-0.35 * signf(way.x)))
			if size == 5 and full:
				_spray("gore_jet", wound, way.rotated(0.3 * signf(way.x)))
				_sprays[-1].row = 1
				_sprays[-1].flip_y = -1.0 if way.x < 0.0 else 1.0
		"axe":
			if size >= 3:
				_sprays.append({sheet = "gore_splat", at = wound - way * 3.0, angle = snappedf(way.angle() + PI / 2.0, PI / 12.0), flip = 1.0, age = 0})
			elif size == 2:
				_spray("gore_burst", wound, way)
			if size >= 4 and full:
				_spray("gore_burst", wound, way.rotated(0.4))
			for k in SCRAPS[size - 1] if full else 0:
				_bit(wound, way.rotated(_dice.randf_range(-0.8, 0.8)) * _dice.randf_range(1.5, 4.2) - Vector2(0, 1.4), k % 6)
		"blunt":
			for k in SPIT[size - 1] if full else ceili(SPIT[size - 1] / 2.0):
				_bit(wound, way.rotated(_dice.randf_range(-0.5, 0.5)) * _dice.randf_range(1.8, 4.6) - Vector2(0, 0.8), 8 + k % 2)
			if size >= 4 and full:
				_bit(wound, way.rotated(-0.2) * 3.4 - Vector2(0, 1.6), 6 + _some % 2)
	var g: Fighter = sim.fighters[t]
	var ground: int = sim.stage.landing(g.x, g.y - Fighter.SUB, g.y + POOL_FROM * Fighter.SUB)
	if kind != "blunt" and size >= 3 and full and ground >= 0:  # what runs out of him where he stood
		var pool := {sheet = "gore_marks", cell = (size + 1) if ground == 0 else 2, on = ground, x = (g.x - sim.stage.surface_end(ground, -1)) / float(Fighter.SUB) + 4.0 * signf(way.x),
			off = float(sim.frame % 7) - 2.0 if ground == 0 else 0.0, flip = 1.0 if sim.frame % 2 else -1.0, fine = false}
		_lay(pool)
		var lies: bool = not marks.is_empty() and is_same(marks[-1], pool)  # none lies on a post
		var had: Array = marks.filter(func(o: Dictionary) -> bool: return lies and not is_same(o, pool) and o.sheet == "gore_marks" and o.cell < SMEAR and o.on == ground and absf(o.x - pool.x) <= HALF[pool.cell] and absf(o.off - pool.off) <= 5.0)
		if not had.is_empty():  # it runs together with what lay there
			marks = marks.filter(func(o: Dictionary) -> bool: return not had.has(o))
			if ground == 0:
				pool.cell = mini(pool.cell + 1, TAIL - 1)
		pool.age = 10 if not had.is_empty() else -int(e.get("hitlag", 0))
		pool.key = e.get("key")
		if pool.key != null:
			pool.ate = had  # back they come if the hit is taken back
	for list: Array in [_sprays.slice(first[0]), _drops.slice(first[1])]:
		for x: Dictionary in list:
			x.key = e.get("key")
			x.wait = int(e.get("hitlag", 0))  # the freeze: the rest flies with him
			x.big = size >= 4


## A scrap, a tooth or spit, cell `cell` of gore_bits.
func _bit(from: Vector2, v: Vector2, cell: int) -> void:
	var n: int = _drops.size()
	_drop(from, v)
	if _drops.size() > n:
		_drops[-1].cell = cell


## What fighter i carries about: his weapon's drip, his soles, his slide through what lies there.
func _carry(i: int, f: Fighter, drawn: FramePlayer) -> void:
	if f.hitlag > 0:
		return
	_still[i] = _still[i] + 1 if f.state == Fighter.State.IDLE else 0
	var feet := Vector2(f.x, f.y) / Fighter.SUB
	if _red[i] >= DRIP_FROM and _still[i] > 20 and _still[i] % int(lerpf(120.0, 48.0, _red[i])) == 21 and drawn != null and drawn.tip != Vector2.ZERO:
		_drop(feet + drawn.tip / 2.0 * Vector2(f.facing, 1), Vector2.ZERO)
	if f.ground < 0 or f.ground > _stage.platforms.size():
		return
	var end: float = _stage.surface_end(f.ground, -1) / float(Fighter.SUB)
	var fast: float = f.vx / float(Fighter.SUB)
	if absf(fast) < 0.2:
		return
	for m in marks:
		if m.fine or m.on != f.ground or m.age > DRY or m.age < 12 or absf(m.off) > 9.0 or absf(m.x + end - feet.x) > 4.0 + absf(fast) / 2.0:
			continue
		if absf(fast) >= SLIDE and not m.has("drawn_out"):
			m.drawn_out = true
			var size: int = m.cell if m.cell < TAIL else m.cell - TAIL + 2
			var to: float = m.x + signf(fast) * HALF[SMEAR + size / 2]
			if size > 0 and not marks.any(func(o: Dictionary) -> bool: return o.sheet == "gore_marks" and o.cell >= SMEAR and o.on == m.on and absf(o.x - to) < 9.0 and absf(o.off - m.off) < 3.0):
				_lay({sheet = "gore_marks", cell = SMEAR + size / 2, on = f.ground, x = to, off = m.off, flip = signf(fast), fine = true})
		if _soles[i].left == 0:
			_soles[i] = {left = PRINTS, x = feet.x}
	if _soles[i].left > 0 and absf(feet.x - _soles[i].x) >= STRIDE:
		_soles[i].x = feet.x
		_soles[i].left -= 1
		_lay({sheet = "gore_bits", cell = 10 + _soles[i].left % 2, on = f.ground, x = feet.x - end, off = 1.0 + 3.0 * (_soles[i].left % 2), flip = signf(fast), fine = true, faint = 0.45 + 0.1 * _soles[i].left})


func _lay(m: Dictionary) -> void:
	_some += 1
	var end: float = _stage.surface_end(m.on, -1) / float(Fighter.SUB)
	var wide: float = 3.0 if m.fine else 9.0 if m.cell >= 5 else 6.0
	if m.on == 0:
		wide += FloorBlood.DECK.get(_stage.id, FloorBlood.EDGE)[2] / 2.0 + FloorBlood.SLANT * maxf(-m.off, 0.0) / 2.0  # the deck is narrower farther back
	m.x = clampf(m.x, wide, _stage.surface_end(m.on, 1) / float(Fighter.SUB) - end - wide)  # none hangs over an end
	if m.on == 0 and m.off > POST_TOP:
		for p: Array in POSTS.get(_stage.id, []):
			if m.x + end > p[0] - wide and m.x + end < p[1] + wide:
				if m.fine or m.cell < 5:
					return
				m.x = (p[0] - wide if m.x + end < (p[0] + p[1]) / 2.0 else p[1] + wide) - end
	m.age = 0
	m.gone = 0
	marks.append(m)
	_fresh = true


func _fly(sim: Sim, d: Dictionary) -> void:
	super(sim, d)
	var sea: float = WATER.get(_stage.id, 1 << 20) / 2.0
	if not d.down and d.at.y >= sea:
		d.down = true
		d.age = 0
		d.off = 0.0
		if not d.has("cell") and (mode == FULL or int(d.some) % 2 == 1):
			marks.append({sheet = "gore_puddles", cell = 5 + int(d.some) % 2, on = -1, x = d.at.x, y = sea * 2.0, off = 0.0, flip = 1.0, fine = true, age = 0, gone = 0})


## A drop has come down: it stays, or makes the one that is there bigger.
func _land(_sim: Sim, d: Dictionary, on: int) -> void:
	if int(d.get("cell", 0)) >= 8 or (mode == LIGHT and int(d.some) % 2 == 0):
		return  # spit dries at once
	var x: float = d.at.x - _stage.surface_end(on, -1) / float(Fighter.SUB)
	if on > 0:
		d.off = lerpf(PLATE[0], PLATE[1], fposmod(d.some * 0.618, 1.0))
	if d.has("cell"):  # a scrap or a tooth lies as it is
		_lay({sheet = "gore_bits", cell = d.cell, on = on, x = x, off = d.off, flip = 1.0, fine = true, key = d.get("key")})
		return
	for m in marks:
		if not m.fine and m.on == on and m.gone == 0 and absf(m.x - x) < maxf(5.0, HALF[m.cell] + 1.5) and absf(m.off - d.off) < 4.0:
			if m.cell >= TAIL:
				m.cell -= TAIL - 2 if on == 0 else TAIL - 1
			m.fed = m.get("fed", 0) + 1
			if m.cell < 3 or m.fed % 2 == 0:  # a pool takes more to grow
				m.cell = maxi(m.cell, mini(m.cell + 1, 6 if on == 0 else 2))
			m.age = mini(m.age, 30)
			_fresh = true
			return
	var big: bool = d.get("big", false)
	var cell: int = 3 if big and on == 0 and d.some % 3 == 0 else int(d.some) % 3 + int(big and on == 0)
	var flip: float = 1.0 if d.some % 2 == 0 else -1.0
	if absf(d.v.x) > 1.3 and d.some % 4 != 0:
		cell = TAIL + (0 if on > 0 else int(d.some) / 4 % 2 + int(big and d.some % 3 == 0))
		flip = signf(d.v.x)
	_lay({sheet = "gore_marks", cell = cell, on = on, x = x, off = d.off, flip = flip, fine = false, key = d.get("key")})


func _t__draw_low() -> void:
	for m: Dictionary in marks:
		if m.on > _stage.platforms.size() or not _fx.sheets.has(m.sheet):
			continue
		var s: Dictionary = _fx.sheets[m.sheet]
		if m.age < 0:
			continue
		var row: int = mini(m.age / FloorBlood.GROW, 3) if m.sheet != "gore_bits" else 0
		if m.on < 0:  # a cloud in the water: it spreads, thins and drifts
			var old: float = m.age / float(CLOUD)
			_low.draw_set_transform(Vector2(m.x * 2.0 + 8.0 * old, m.y).round(), 0.0, Vector2(Finisher.TEXEL, Finisher.TEXEL))
			for wide in 2:  # thin and wide under, thick and small over
				_low.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(m.cell + 1 - wide * 3, mini(int(old * 9.0), 3)) * s.cell, s.cell), Color(1.5, 1.5, 1.5, (0.45 + 0.4 * wide) * (1.0 - old)))
			continue
		var at := Vector2(m.x + _stage.surface_end(m.on, -1) / float(Fighter.SUB), _stage.surface_y(m.on) / float(Fighter.SUB)) * 2.0 + Vector2(0, m.off)
		var snow: bool = _stage.id in SNOW
		var dry: float = lerpf(1.0, 0.9 if snow else 0.62, clampf(m.age / float(DRY), 0.0, 1.0))
		var left: float = 1.0 - m.gone / float(FADE)
		if _stage.id in RAIN:
			left *= 1.0 - clampf((m.age - WASH[0]) / float(WASH[1] - WASH[0]), 0.0, 1.0)
		_low.draw_set_transform(at.round(), 0.0, Vector2(Finisher.TEXEL * m.flip, Finisher.TEXEL))
		if snow and m.sheet == "gore_marks" and m.cell < TAIL:  # the snow round it soaks slowly
			_low.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(mini(m.cell + 2, TAIL - 1), mini(m.age / 40, 3)) * s.cell, s.cell), Color(2.0, 2.0, 1.6, 0.6 * left))
		_low.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(m.cell, row) * s.cell, s.cell), Color(dry, dry, dry, m.get("faint", 1.0) * left))


func bleed(events: Array[Dictionary], sim: Sim, shown: Array, held: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_bleed(events, sim, shown, held)
	preload("res://view/_probe.gd").add("gore.bleed", Time.get_ticks_usec() - _t0)


func _draw_low() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_low()
	preload("res://view/_probe.gd").add("gore._draw_low", Time.get_ticks_usec() - _t0)
