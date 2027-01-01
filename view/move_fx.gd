class_name MoveFx
extends Node2D
## What a fighter's own movement leaves in the air (up and side specials): a drawn wake bent along the path he really
## took, and bursts where he leaves the ground, turns or lands. content/move_fx.json says which move shows what; the
## pictures are drawn sheets in art/fx/move/ (tools/art/fx/move/cut.py). A fighter without an entry shows nothing.
## Read from the fighters' state alone, a child of Effects. View only: the sim never sees it.

const DIR := "res://art/fx/move/"
const RULES := "res://content/move_fx.json"
const ART := Effects.ART
const GRID := preload("res://art/shaders/art_grid.gdshader")
const STEP := 3.0  # world px between the ribbon's joints
const JUMP := 40.0  # a longer way in one tick is a rollback or a respawn, no flight
const FLUTTER := 3  # ticks a drawing of the wake stays
const FADE := 9.0  # art px a tick the wake falls behind once its move is over
const OPENS := 40.0  # art px over which its ends narrow
const LOW := 3072  # a bomb goes off "on the ground" up to so far over a floor, 12 px
const HIDE := {"knight": "armour", "huscarl": "armour", "ronin": "armour", "han_vanguard": "armour", "immortal": "armour", "legionary": "armour", "impi": "bare", "gladiator": "bare", "chief": "bare", "monk": "bare", "jaguar": "bare"}  # what a scratch tears at ("skin"); any other wears cloth
const SAME := {"burst": "tortoise", "break": "tortoise", "fall": "tortoise", "hold": "tortoise"}  # other pictures of one beast
const HANDS_OVER := 6.0  # ticks in which an animal that caught its foe comes to its own place by him
const CROWD := 0.65  # with three or more alive: this much of a wake's length

var sheets: Dictionary = {}
var rules: Dictionary = {}  # "fighter/move" -> its entries
var grains: Dictionary = {}  # name -> how loose bits fly (_grains): content/move_fx.json, "grains"
var back := Node2D.new()  # under every fighter
var _still: Dictionary = {}  # fighter number -> ticks he has stood still in blows of this move: a trail that `runs` goes on at half its pace
var ghosts := Node2D.new()  # the spirit animals: over `back`, under every fighter too
static var told := {}  # the title's spirits, grains and sheets, read once a run
var spirits: Dictionary = {}  # name -> its settings (view/spirit.gd): content/spirits.json
var air := Color.WHITE  # the light of the picture the animals stand in, if not a fight (view/title_screen.gd)
var _beasts: Array = []  # [canvas item, its material], one for each Beast drawn at once
var rain := Callable()  # Sim.rain_balls, set by the fight: the Medjay's six fire balls are one shot
var trail := Callable()  # Finisher.trail, set by the fight: how strong a blade's own trail shows in the finishing hold
var _fx: Effects
var _wakes: Dictionary = {}  # "fighter number/move/entry" -> {rule, points: Array[Vector3] (world px, z 1: before him), off, live, side, spin}
var _bursts: Array[Dictionary] = []  # {rule, at, side, age, who, id, colour}
var _chases: Array[Dictionary] = []  # {rule, target, left, id, key}: a wake behind one he has struck
var _men: Array[Vector2] = []  # where each fighter stands, world px
var _was: Array = []  # each fighter's [move, its frame] a step ago
var _strewn: Dictionary = {}  # "fighter number/move/entry" -> {last, frame, n}: pieces laid on his way
var _shots: Array = []  # each fighter's [shot, its age, its height] a step ago
var _fires: Dictionary = {}  # fighter number -> Burning: who burns, and what of it is still in the air
var _flames: Array[Node2D] = [Node2D.new(), Node2D.new()]  # behind every fighter, before them
var _clock := 0
var _drawn := false
static var built := 0  # ribbons built in script so far: tests count them
static var calls := 0  # draw calls for the pictures so far
var _run: Texture2D = null  # pictures of one sheet that follow each other go to the graphics card as one mesh (_flush)
var _run_idx := PackedInt32Array()
var _run_verts := PackedVector2Array()
var _run_cols := PackedColorArray()
var _run_uvs := PackedVector2Array()


func _init(fx: Effects) -> void:  # null: the title's, which is told what to draw
	_fx = fx
	if fx == null and not told.is_empty():
		sheets = listed()
		spirits = told.spirits
		grains = told.grains
	else:
		_read_files()
		if fx == null:
			told = {"spirits": spirits, "grains": grains}
	var grid := ShaderMaterial.new()
	grid.shader = GRID
	for n: Node2D in [self, back]:
		n.material = grid
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.z_as_relative = false  # over the stage, under every fighter (they start at z 1)
	back.draw.connect(_draw_on.bind(back, true))
	add_child(back)
	ghosts.material = ShaderMaterial.new()
	ghosts.material.shader = preload("res://art/shaders/spirit.gdshader")
	ghosts.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghosts.draw.connect(_draw_spirits)
	back.add_child(ghosts)
	for k in 2:
		_flames[k].draw.connect(func() -> void:
			for fire: Burning in _fires.values():
				fire.draw(_flames[k], k == 1))
		[back, self][k].add_child(_flames[k])


func _read_files() -> void:
	sheets = Effects.load_sheets(DIR)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	take(data.moves if data is Dictionary else {})
	grains = data.get("grains", {}) if data is Dictionary else {}
	for g: Dictionary in grains.values():  # read once, not for every bit in every picture
		g.cols = g.cols.map(func(c: String) -> Color: return Color(c))
		if g.has("odd"):
			g.odd[1] = Color(String(g.odd[1]))
	var own: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/spirits.json"))
	spirits = own.spirits if own is Dictionary else {}
	Beast.stuffs = own.get("stuffs", {}) if own is Dictionary else {}
	Beast.gaits = own.get("gaits", {}) if own is Dictionary else {}


## What draws by what, for the title alone: kept from one opening to the next, as it took a tenth of a second each time. The
## fighters' own pictures are never in what is kept. `anew`: more sheets have arrived.
static func listed(anew := false) -> Dictionary:
	if anew or not told.has("sheets"):
		told.sheets = Effects.load_sheets(DIR)
	var out := {}
	for name: String in told.sheets:
		out[name] = told.sheets[name].duplicate()
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for beast: Array in _beasts:
			RenderingServer.free_rid(beast[0])


## The entries of `moves` that are not switched off. `all`: those too, for the clips and the tests.
func take(moves: Dictionary, all := false) -> void:
	rules = {}
	for m: String in moves:
		var on: Array = moves[m].filter(func(r: Dictionary) -> bool: return all or not r.get("off", false))
		if not on.is_empty():
			rules[m] = on


## Before a match: a fighter's own large sheets ("who" in fx.json, read ahead by main.gd) are held only while he is in it.
func keep(fighters: PackedStringArray) -> void:
	for s: Dictionary in sheets.values():
		if s.who != "":
			s.tex = load(s.path) if s.who in fighters else null
	for how: Dictionary in spirits.values():  # their grains are made now, not at the first lion of the fight
		if how.has("gait") and sheets.has(how.sheet) and sheets[how.sheet].tex != null:
			Beast.grains(how, _rich())


## The next of a fighter's beasts that has no grains yet gets them, one a call, as his art is read ahead (main.gd _warm_next):
## keep() then finds them made.
func warm_next(fighter: String) -> bool:
	for how: Dictionary in spirits.values():
		if how.has("gait") and sheets.has(how.sheet) and sheets[how.sheet].who == fighter and not Beast.made(how, _rich()):
			Beast.grains(how, _rich())
			return true
	return false


## Whether "fighter/move" shows a burst that takes the place of its older drawn layer.
func replaces(move: String) -> bool:
	return rules.get(move, []).any(func(r: Dictionary) -> bool: return r.get("instead", false) and sheets.has(r.sheet))


## Once a sim step, after the fighters moved.
func follow(fighters: Array) -> void:
	_clock += 1
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return not (b.rule.get("ride", false) or b.rule.get("loop", false) or b.rule.has("roll")))  # made anew below
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return not b.rule.has("charge") or (fighters[b.who].state == Fighter.State.SPECIAL and fighters[b.who].state_frame <= fighters[b.who]._now().hold_at + (0 if b.rule.get("flat", false) else 1)))  # let go or struck: gone; `flat` lies on his drawn blade, which has moved on
	for b in _bursts:
		if b.rule.has("spirit") and not b.has("shot") and fighters[b.who].charging():  # the animal strikes with the blow, however long he holds it
			continue
		if b.rule.has("charge"):  # drawn to his hand, wherever he drifts
			b.at = Vector2(fighters[b.who].x, fighters[b.who].y) / Fighter.SUB + _spot(b.rule.at, 0, fighters[b.who].facing)
		var lands: bool = b.rule.has("spirit") and b.has("move") and _was[b.who] != null and fighters[b.who].state_frame == _was[b.who][1] + 1  # the tick of his blow: the animal is where it strikes, not a tick short of it, all through the stillness
		if lands or b.rule.has("on") or (b.rule.get("runs", false) and _clock % int(b.rule.runs) == 0) or not _fx._frozen(b.who, fighters):  # a blow's own glint, a shot's fire and smoke play out in the blow's stillness
			b.age += 1
		elif b.rule.has("spirit") and b.get("rest", Vector2(b.age, 0)).x == b.age:
			b.rest = Vector2(b.age, b.get("rest", Vector2.ZERO).y + 0.6)  # its loose grains fly on, a little slower
	var were := _men.duplicate()
	_men.assign(fighters.map(func(f: Fighter) -> Vector2: return Vector2(f.x, f.y) / Fighter.SUB))
	for b in _bursts:
		if b.rule.has("with") and b.who < were.size():  # swung as he moves, it goes along with him, less and less over so many ticks
			b.at += (_men[b.who] - were[b.who]) * maxf(0.0, 1.0 - float(b.age) / float(b.rule.with))
		if b.has("target"):
			b.at = _men[b.target] + _spot(b.rule.stays, 0, b.side)
		if b.rule.has("spirit"):
			var how: Dictionary = spirits[b.rule.spirit]
			if b.has("shot"):  # it is what he let go: stopped short, it goes with it
				var of: Fighter = fighters[b.who]
				if b.has("left") or (b.age < int(how.go[0]) and (of.shot != b.shot or of.shot_left <= 0)):
					b.left = float(b.get("left", 1.0)) - 0.12
				elif b.rule.get("falls", false) and of.shot == b.shot and of.shot_left > 0:
					b.at.y = float(of.shot_y) / Fighter.SUB
			elif b.has("move") and not b.has("handed") and _state(fighters[b.who]) != b.move and (b.has("left") or b.age < int(how.go[0])):  # he was stopped, or landed: it strikes no more and goes
				if how.has("gait") and not b.has("left") and b.age >= int(how.come[1]) and not rules.get("%s/%s" % [_fx._kind(b.who), _state(fighters[b.who])], []).any(func(r: Dictionary) -> bool: return r.get("grips", false) or r.has("after")):
					Beast.breaks_up(how, b)
				else:
					b.left = float(b.get("left", 1.0)) - 0.12
			elif b.age < int(how.get("with", 0)) and (not b.rule.get("grips", false) or fighters[b.who].partner > 0):  # let go, it stays where it held him
				b.at = _men[b.who] + _spot(b.rule.at, 0, b.side)
				if b.rule.get("grips", false) and fighters[b.who].partner > 0:  # it has hold of the one he caught
					b.at.x = _men[fighters[b.who].partner - 1].x
				b.at += b.get("off", Vector2.ZERO) * (1.0 - smoothstep(0.0, HANDS_OVER, float(b.age)))
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.age < int(b.rule.ticks[-1]))
	for w: Dictionary in _wakes.values():
		w.live = false
	_was.resize(fighters.size())
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var doing := _state(f)
		var before: Array = _was[i] if _was[i] != null else ["", 0]
		if doing == "landing" and f.land_lag > Fighter.HEAVY_LANDING_FRAMES:  # an air attack's own landing: "dair_land"
			var own: String = before[0] if before[0].ends_with("air_land") or before[0] == "helpless_land" else before[0] + "_land"
			doing = own if rules.has("%s/%s" % [_fx._kind(i), own]) else doing
		if before.size() > 2 and f.state == Fighter.State.AIR and f.jumps_left < before[2] and f.vy < 0:
			_mark(i, f, "double_jump")
		if before.size() > 3 and before[3] == 1 and f.resting == 0:  # his special with a rest is his again
			_mark(i, f, "special_back")
		_was[i] = [doing, f.state_frame, f.jumps_left, f.resting]
		_still[i] = 0 if doing != before[0] or f.state_frame < before[1] else _still.get(i, 0) + int(_fx._frozen(i, fighters))
		var entries: Array = rules.get("%s/%s" % [_fx._kind(i), doing], []) if doing != "" else []
		for k in entries.size():
			var r: Dictionary = entries[k]
			if r.has("on") or not sheets.has(r.sheet) or (r.has("in") and (f.ground >= 0) != (r["in"] == "ground")) or (r.has("rich") and not _rich()) or (r.has("full") and f.charge < f._t.charge_max):
				continue
			if r.has("pet") and not f.pet_home():
				continue
			if r.has("aim") and not float(f.aim) in r.aim:  # by where the stick sent it
				continue
			if r.has("steps") and (f.charge < int(r.steps[0]) or f.charge > int(r.steps[1])):  # by how long he held it
				continue
			var id := "%d/%s" % [i, r["as"]] if r.has("as") else "%d/%s/%d" % [i, doing, k]
			if r.get("ride", false):
				var gone: int = f.state_frame - int(r.from) + (int(_still[i]) / 2 if r.get("runs", false) else 0)
				if f.state_frame >= int(r.from) and gone < int(r.ticks[-1]):
					var b := {rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), side = f.facing,
						age = gone, who = i, id = id, colour = Color.WHITE, turn = float(r.get("turn", 0.0)) if r.get("flat", false) else rad_to_deg(atan2(f.vy, f.vx * f.facing))}
					if r.get("flat", false) and trail.is_valid():
						b.left = trail.call(i)
					if r.has("hand"):  # the Jaguar's chain: from where it holds, a ledge or the one he caught, to his fist, cut to that length
						if r.has("held") and f.partner == 0:
							continue
						var hook := Vector2(f.hook_x, f.hook_y) / Fighter.SUB
						if r.has("held"):
							hook = Vector2(fighters[f.partner - 1].x, fighters[f.partner - 1].y) / Fighter.SUB + _spot(r.held, 0, f.facing)
						var way: Vector2 = hook - Vector2(f.x, f.y) / Fighter.SUB - _hand(r.hand, f.state_frame, f.facing)
						b.merge({at = hook, turn = rad_to_deg(atan2(way.y, way.x * f.facing)), reach = way.length(),
							frame = _clock / 3 % int(sheets[r.sheet].frames)}, true)  # it lives on while the move waits for a far one
					_bursts.append(b)
			elif r.has("charge"):  # while he holds the move: [from which charge, a burst every so many ticks]
				if f.state_frame == f._now().hold_at and f.charge >= int(r.charge[0]) and (f.charge - int(r.charge[0])) % int(r.charge[1]) == 0 and not _fx._frozen(i, fighters):
					_shed(i, f, r, "%s/%d" % [id, f.charge])
			elif r.has("every"):  # shed along his way: it stays where it fell
				var n := f.state_frame - int(r.from)
				if n >= 0 and f.state_frame <= int(r.to) and n % int(r.every) == 0 and not _fx._frozen(i, fighters) and (r.get("in") != "ground" or _over_floor(f, r)):
					_shed(i, f, r, "%s/%d" % [id, n])
			elif r.has("strew"):
				_strew(i, f, r, id)
			elif r.get("loop", false):
				if f.state_frame < int(r.get("from", 0)) or f.state_frame > int(r.get("to", 9999)):
					continue
				_bursts.append({rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), side = f.facing, age = _clock % int(r.ticks[-1]),
					who = i, id = id, colour = Color.WHITE})
			elif r.has("ticks"):
				_burst(i, f, r, id, before[0] == doing and before[1] <= f.state_frame and before[1] >= int(r.from))
			elif f.state_frame >= int(r.from) and f.state_frame <= int(r.to):
				_wake(i, f, r, id, _fx._frozen(i, fighters))
		_shot(i, f)
		if f._moves != null and f._moves.horns >= 0:
			_horns(i, f)
		if f._moves != null and f._moves.falcon >= 0:
			_falcon(i, f)
		if f._moves != null and f._moves.soaks:
			_wet(i, f, fighters)
	_burn(fighters)
	for c in _chases:
		_wake(c.target, fighters[c.target], c.rule, c.id, false)
		if not _fx._frozen(c.target, fighters):
			c.left -= 1
	_chases = _chases.filter(func(c: Dictionary) -> bool: return c.left > 0)
	for o: Dictionary in _wakes.values() + _bursts:
		_wane(o, fighters)
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.get("left", 1.0) > 0.01)
	_voices()
	for id: String in _wakes.keys():
		var w: Dictionary = _wakes[id]
		w.erase("strip")  # it moved on: _ribbon() builds it anew, once
		if w.get("left", 1.0) <= 0.01:
			_wakes.erase(id)
			continue
		if not w.live:
			w.off += float(w.rule.get("fade", FADE))
			if w.off >= _length(w.rule):
				_wakes.erase(id)
	var any: bool = not (_wakes.is_empty() and _bursts.is_empty() and _fires.is_empty())
	if any or _drawn:
		queue_redraw()
		back.queue_redraw()
		ghosts.queue_redraw()
		for n in _flames:
			n.queue_redraw()
	_drawn = any


## The one rule for every spirit animal's sounds: fighter's "<beast>_come" as it gathers, "<beast>_go" as it goes. One that takes over from
## another picture of the same beast (there by tick 0) does not come again, nor has that one gone. Without the files: silent.
func _voices() -> void:
	var beasts := _bursts.filter(func(b: Dictionary) -> bool: return b.rule.has("spirit"))
	for b: Dictionary in beasts:
		var how: Dictionary = spirits[b.rule.spirit]
		if not b.has("came") and b.age >= int(how.come[0]):
			b.came = true
			if int(how.come[1]) > 0 and not b.has("left"):
				_fx.beast(_beast(b) + "_come", b.who, b.at)
		b.gone = b.get("gone", 0) + int(b.has("left") or b.age >= int(how.go[0]))
	for b: Dictionary in beasts:
		if b.gone == 1 and not beasts.any(func(o: Dictionary) -> bool: return o.gone == 0 and o.who == b.who and _beast(o) == _beast(b)):
			_fx.beast(_beast(b) + "_go", b.who, b.at)


## "lg_wolf_drag" is the wolf.
static func _beast(b: Dictionary) -> String:
	var name: String = b.rule.spirit.get_slice("_", 1)
	return SAME.get(name, name)


## The beast of fighter i that strikes now: the one whose blow is nearest; "" without one.
func striker(i: int) -> String:
	var out := ""
	var near := 9999
	for b: Dictionary in _bursts:
		if b.rule.has("spirit") and b.who == i and absi(b.age - int(spirits[b.rule.spirit].hit)) < near:
			near = absi(b.age - int(spirits[b.rule.spirit].hit))
			out = _beast(b)
	return out


## `over`: it fades within so many ticks once its last frame is past; `with`: gone at once when the move breaks off.
func _wane(o: Dictionary, fighters: Array) -> void:
	if not o.rule.has("over"):
		return
	var f: Fighter = fighters[o.who]
	var runs: bool = _state(f) == o.move
	if runs and f.state_frame <= int(o.rule.to):
		o.left = 1.0
	elif o.rule.get("with", false) and not runs:
		o.left = 0.0
	else:
		o.left = float(o.get("left", 1.0)) - 1.0 / float(o.rule.over)


## A blow landed at world point `at`: the entries of that move whose `on` is one of its tags ("sweetspot").
func hit(e: Dictionary, at: Vector2, fighters: Array) -> void:
	var i := int(e.get("attacker", -1))
	if i < 0 or i >= fighters.size() or fighters[i]._moves == null or (not e.has("move") and fighters[i].state != Fighter.State.SPECIAL):
		return
	var names: PackedStringArray = fighters[i]._moves.names
	var id := int(e.get("move", fighters[i].move))  # a special that throws the one it held: he is still in it
	var tags := (e.get("tags", PackedStringArray()) as PackedStringArray).duplicate()
	tags.append("heavy" if Effects.size(int(e.get("kb", 0)), int(e.get("damage", 0)), int(e.get("hitlag", 0)), tags) >= 4 else "light")
	tags.append("blow")
	tags.append("size%d" % clampi((Effects.size(int(e.get("kb", 0)), int(e.get("damage", 0)), int(e.get("hitlag", 0)), tags) + 1) / 2 - int(not _rich()), 1, 3))  # his own drawn burst, in three sizes; a size less in Simple light
	var move := "%s/%s" % [_fx._kind(i), names[id] if id >= 0 and id < names.size() else ""]
	for r: Dictionary in rules.get(move, []) + ([] if replaces(move) else rules.get(_fx._kind(i) + "/hit", [])):  # a move with a drawn hit of its own: not his general one too
		if r.has("rich") and not _rich():
			continue
		if r.has("foe") and sheets.has(r.sheet) and tags.has(r.on):
			_chases.append({rule = r, target = int(e.target), left = int(r.foe), id = "foe/%d" % int(e.target), key = _fx._key})
		elif r.has("on") and sheets.has(r.sheet) and tags.has(r.on):
			_bursts.append({rule = r, at = at, side = fighters[i].facing, age = 0, who = i, id = "hit/%d" % i, colour = Color.WHITE, key = _fx._key})
			if r.has("stays"):  # on the one he struck, at this place of him, wherever he goes; the next one there takes its place
				_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.get("target", -1) != int(e.target) or b.who != i)
				_bursts[-1].merge({target = int(e.target), at = Vector2(fighters[e.target].x, fighters[e.target].y) / Fighter.SUB + _spot(r.stays, 0, fighters[i].facing)}, true)
			if r.get("along", false):  # turned the way he sends him
				var way: float = int(e.get("angle", 0)) / 100.0
				_bursts[-1].side = 1 if cos(deg_to_rad(way)) >= -0.01 else -1
				_bursts[-1].turn = -way if _bursts[-1].side > 0 else way - 180.0


## What fighter i throws off at world point `at` when the sim says so: the entries "fighter/<event>" ("unbroken").
func event(what: String, i: int, at: Vector2, side: int) -> void:
	for r: Dictionary in rules.get("%s/%s" % [_fx._kind(i), what], []):
		if sheets.has(r.sheet):
			_bursts.append({rule = r, at = at + _spot(r.at, 0, side), side = side, age = 0, who = i, id = "%s/%d" % [what, i], colour = Color.WHITE, key = _fx._key})


## A rollback took these events back.
func withdraw(keys: Array) -> void:
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.get("key") == null or not keys.has(b.key))
	_chases = _chases.filter(func(c: Dictionary) -> bool: return not keys.has(c.key))


## What a bomb he has thrown shows on its own way (Moves.Move.bomb), and what it goes off as: rules by the names of those two moves.
## A burst begins at its `from`, or at each of them by turns (every second one mirrored with "swap"); "lands": when it comes down on a floor.
## `roll`: so many drawings a turn, it turns as far as it has gone (on its hitbox's radius); any others are for its sparks.
func _shot(i: int, f: Fighter) -> void:
	_shots.resize(maxi(_shots.size(), i + 1))
	var was: Array = _shots[i] if _shots[i] != null else [0, 0, 0]
	_shots[i] = [f.shot, f.shot_age, f.shot_y]
	if f.shot == 0 or f.shot_left <= 0:
		return
	var mv: Moves.Move = f._moves.get_move(f.shot)
	var name: String = f._moves.names[f.shot] if f.shot < f._moves.names.size() else ""
	var at := Vector2(f.shot_x, f.shot_y) / Fighter.SUB
	var low: bool = _fx.stage != null and _fx.stage.landing(f.shot_x, f.shot_y, f.shot_y + LOW) >= 0
	var entries: Array = rules.get("%s/%s" % [_fx._kind(i), name], [])
	if name == "rain":
		_rain(i, f, entries)
		return
	for k in entries.size():
		var r: Dictionary = entries[k]
		if r.has("on") or not sheets.has(r.sheet) or (r.has("in") and low != (r["in"] == "ground")) or (r.get("floor", false) and not low) or f.pet_charge() < int(r.get("gathered", 0)):
			continue
		var id := "%d/%s/%d" % [i, name, k]
		var here := at + _spot(r.at, f.shot_age, f.shot_dir)
		if r.has("skin") and (HIDE.get(_fx._kind(f.hook_x), "cloth") != r.skin or (r.skin == "bare" and not Finisher.shows())):
			continue
		if r.get("ride", false):  # by the shot's own age: it waits when the shot does
			var age: int = f.shot_age * int(r.ticks[-1]) / (f.shot_age + f.shot_left) if r.get("fits", false) else f.shot_age  # `fits`: the shorter it flies, the faster it runs through
			if age < int(r.ticks[-1]):
				_bursts.append({rule = r, at = here, side = f.shot_dir, age = age, who = -1, id = id, colour = Color.WHITE})
		elif r.has("roll"):
			var turns: int = r.roll
			var more: int = int(sheets[r.sheet].frames) / turns
			var angle: float = f.shot_x / float(mv.bomb[5] * Fighter.SUB) / TAU * turns
			_bursts.append({rule = r, at = here, side = 1, age = 0, who = -1, id = id, colour = Color.WHITE, frame = posmod(roundi(angle), turns) * more + f.shot_age / 2 % more})
		elif r.has("ticks") and not r.get("loop", false):
			var past: int = was[1] if was[0] == f.shot and was[1] <= f.shot_age else -1
			var begins: Array = r.from if r.get("from") is Array else [int(r.get("from", 0))]
			if r.has("every"):
				begins = range(int(r.from), f.shot_age + 1, int(r.every))
			var n: int = begins.rfind_custom(func(t: int) -> bool: return t > past and t <= f.shot_age)
			if r.get("lands", false):
				n = 0 if low and was[2] < f.shot_y and _fx.stage.landing(f.shot_x, f.shot_y, f.shot_y) >= 0 else -1
			if n >= 0:
				_bursts.append({rule = r, at = here, side = f.shot_dir, age = 0 if r.has("lands") else f.shot_age - int(begins[n]), who = -1, id = id,
					over = r.get("swap", false) and n % 2 == 1, row = n % int(sheets[r.sheet].rows),
					colour = Color(String(r.colour)) if r.has("colour") else Effects.GROUNDS[_fx.ground][1] if r.get("tint", false) and Effects.GROUNDS.has(_fx.ground) else Color.WHITE})
				if r.has("spirit"):
					_bursts[-1].merge({who = i, shot = f.shot}, true)
		elif r.get("loop", false):
			_bursts.append({rule = r, at = here, side = f.shot_dir, age = _clock % int(r.ticks[-1]), who = -1, id = id, colour = Color.WHITE})
		elif f.shot_age >= int(r.get("from", 0)) and f.shot_age <= int(r.get("to", 9999)):
			_lay(here, r, id, f.shot_dir, false)


## The Medjay's fire balls, each where the sim has it: entry 0 as it leaves his hand, 1 in flight, 2 its burst on the floor.
func _rain(i: int, f: Fighter, entries: Array) -> void:
	var drawn := entries.filter(func(r: Dictionary) -> bool: return not r.has("on") and sheets.has(r.sheet))
	if drawn.size() < 3 or not rain.is_valid():
		return
	for b: PackedInt32Array in rain.call(i):  # [which, x, y, ticks it has flown, ticks since it burst or -1]
		var r: Dictionary = drawn[2 if b[4] >= 0 else (0 if b[3] < int(drawn[0].ticks[-1]) else 1)]
		_bursts.append({rule = r, at = Vector2(b[1], b[2]) / Fighter.SUB, side = f.shot_dir, age = b[4] if b[4] >= 0 else b[3] % int(r.ticks[-1]), who = -1, id = "%d/rain/%d" % [i, b[0]], colour = Color.WHITE})


## A drawn piece every `strew` art px of the way he goes from frame `from` to `to`, turned along it, every second one upside down;
## each lies where he was and goes through its stages. So a long way is one dark streak and nothing is stretched.
func _strew(i: int, f: Fighter, r: Dictionary, id: String) -> void:
	if f.state_frame < int(r.from) or f.state_frame > int(r.to):
		return
	var at := Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing)
	var s: Dictionary = _strewn.get(id, {})
	if not s.is_empty() and f.state_frame == s.frame and _clock == s.clock + 1:  # a blow holds him still: no rollback, his trail stays
		s.clock = _clock
		return
	if s.is_empty() or f.state_frame <= s.frame:
		_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id or b.age > 20)  # a rollback lays them again
		s = {last = at, frame = f.state_frame, n = 0}
		_strewn[id] = s
	s.frame = f.state_frame
	s.clock = _clock
	var step: float = float(r.strew) * ART
	while s.last.distance_to(at) >= step:
		var way: Vector2 = s.last.direction_to(at)
		s.last += way * step
		s.n += 1
		_bursts.append({rule = r, at = s.last, side = f.facing, age = 0, who = i if r.has("over") else -1, move = _was[i][0], id = id, colour = Color.WHITE,
			turn = 0.0 if r.get("flat", false) else rad_to_deg(atan2(way.y, way.x * f.facing)), over = s.n % 2 == 0 and not r.get("flat", false)})


## What he does, by the names of the rules: his move, else his state ("dash", "jumpsquat", "roll_f", "landing").
func _state(f: Fighter) -> String:
	var doing := _fx._doing(f)
	return doing if doing != "" else String(Fighter.State.find_key(f.state)).to_lower()


## The bursts of something that is no state of its own, where he is now.
func _mark(i: int, f: Fighter, what: String) -> void:
	pop(i, what, Vector2(f.x, f.y) / Fighter.SUB, f.facing)


## The same at world point `at`; a rollback that takes its event (`key`) back takes it too.
func pop(i: int, what: String, at: Vector2, side: int, key: Variant = null) -> void:
	for r: Dictionary in rules.get("%s/%s" % [_fx._kind(i), what], []):
		if sheets.has(r.sheet):
			_bursts.append({rule = r, at = at + _spot(r.at, 0, side), side = side, age = 0, who = i if key == null else -1, id = "%d/%s" % [i, what], colour = Color.WHITE, key = key})


## A shield breaks round world point `at`: its glass in the player's `colour`, its rim as drawn.
func shatter(at: Vector2, colour: Color, key: Variant) -> void:
	for r: Dictionary in rules.get("any/shield_break", []):
		if sheets.has(r.sheet):
			_bursts.append({rule = r, at = at, side = 1, age = 0, who = -1, id = "shatter", colour = colour if r.get("own", false) else Color.WHITE, key = key})


## What his running ghost warriors shed (core/horns.gd): "horn_runs", every so many ticks, where each is.
func _horns(i: int, f: Fighter) -> void:
	for k in 2:
		var h: PackedInt32Array = Horns.read(f, k)
		if h.is_empty() or h[Horns.RUNS] == 0:
			continue
		for r: Dictionary in rules.get("%s/horn_runs" % _fx._kind(i), []):
			if h[Horns.LEFT] % int(r.every) == 0 and sheets.has(r.sheet):
				var id := "horn/%d/%d/%d" % [i, k, h[Horns.LEFT]]
				_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id)  # a rollback, or a still blow, lets them go again
				_bursts.append({rule = r, at = Vector2(h[Horns.X], h[Horns.Y]) / Fighter.SUB + _spot(r.at, 0, h[Horns.DIR]), side = h[Horns.DIR], age = 0, who = -1, id = id, colour = Color.WHITE})


const HEAD_DOWN := 41.0  # degrees: how far down her head points in the drawing of her folding


## The Immortal's falcon where the sim has her (core/falcon.gd): "falcon" has her pictures in Falcon.Mode order from FLY on, then what she sheds.
func _falcon(i: int, f: Fighter) -> void:
	var h: PackedInt32Array = Falcon.read(f)
	var mode: int = h[Falcon.MODE]
	var row: PackedInt32Array = Falcon.row(f)
	var out: bool = mode >= Falcon.Mode.FLY and mode <= Falcon.Mode.STOOP
	var entries: Array = rules.get("%s/falcon" % _fx._kind(i), [])
	var id := "falcon/%d/%d" % [i, mode]
	var her: Dictionary = {}
	for b in _bursts:
		if b.id == id:
			her = b
		elif String(b.id).begins_with("falcon/%d/" % i) and b.rule.has("spirit"):  # she has turned to the next, or is gone home
			b.left = float(b.get("left", 1.0)) - 0.2
	if not out or entries.size() < mode or not sheets.has(entries[mode - 1].sheet):
		return
	var at := Vector2(h[Falcon.X], h[Falcon.Y]) / Fighter.SUB
	if her.is_empty():
		her = {rule = entries[mode - 1], who = i, id = id, colour = Color.WHITE}
		_bursts.append(her)
	her.merge({at = at, side = h[Falcon.DIR], age = [row[Falcon.Row.LIFE], row[Falcon.Row.FOLD], Falcon.FAR][mode - 1] - h[Falcon.LEFT]}, true)
	her.erase("left")
	var to := Vector2((h[Falcon.TX] - h[Falcon.X]) * h[Falcon.DIR], h[Falcon.TY] - h[Falcon.Y])
	if mode == Falcon.Mode.FOLD:  # her head is drawn down already: she turns the rest of the way as her wings close
		her.turn = (rad_to_deg(to.angle()) - HEAD_DOWN) * her.age / row[Falcon.Row.FOLD]
	elif mode == Falcon.Mode.STOOP and to.length() > Fighter.SUB:
		her.turn = rad_to_deg(to.angle())
	for r: Dictionary in entries.slice(Falcon.Mode.STOOP):
		if h[Falcon.LEFT] % int(r.every) == 0 and sheets.has(r.sheet):
			var bit := "falcon/%d/bit/%d" % [i, h[Falcon.LEFT]]
			_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != bit)
			_bursts.append({rule = r, at = at + _spot(r.at, 0, h[Falcon.DIR]), side = h[Falcon.DIR], age = 0, who = -1, id = bit, colour = Color.WHITE})


## His rum on each foe (Fighter.wet): "soaked", at the foe's feet, bits every so often. One alight burns (view/burning.gd).
func _wet(i: int, f: Fighter, fighters: Array) -> void:
	for t in fighters.size():
		var left: int = f.wet(t)
		if left < 0 and not _fires.has(t):
			_fires[t] = Burning.new(t)
		if left <= 0:
			continue
		var g: Fighter = fighters[t]
		for r: Dictionary in rules.get("%s/soaked" % _fx._kind(i), []):
			var b := {rule = r, at = Vector2(g.x, g.y) / Fighter.SUB + _spot(r.at, 0, g.facing), side = g.facing, age = 0, who = -1, id = "wet/%d/%d" % [t, left], colour = Color.WHITE}
			if left % int(r.every) != 0:
				continue
			_bursts = _bursts.filter(func(o: Dictionary) -> bool: return o.id != b.id or o.rule != r)  # a rollback lets them go again
			_bursts.append(b)


## How long fighter t still burns, whoever lit him: 0, he does not.
static func alight(t: int, fighters: Array) -> int:
	var left := 0
	if fighters[t].lives > 0 and fighters[t].state != Fighter.State.OUT:
		for f: Fighter in fighters:
			left = maxi(left, -f.wet(t)) if f._moves != null and f._moves.soaks else left
	return left


func _burn(fighters: Array) -> void:
	for t: int in _fires.keys():
		var left: int = alight(t, fighters) if t < fighters.size() else 0
		var rows: Array[PackedInt32Array] = []
		if left > 0:
			rows = fighters[t].hurtboxes()
		if not _fires[t].step(_men[t] if t < _men.size() else Vector2.ZERO, rows, left, _rich(), CROWD if _fx._alive >= 3 else 1.0):
			_fires.erase(t)


## He stands, and there is floor where the rule's dust would lie: none in the air past a ledge.
func _over_floor(f: Fighter, r: Dictionary) -> bool:
	return f.ground >= 0 and (_fx.stage == null or _fx.stage.on_surface(f.ground, f.x + int(_spot(r.at, f.state_frame, f.facing).x * Fighter.SUB)))


## A burst starts on its frame and stays where he was. `past`: this step is further on in the same move.
func _burst(i: int, f: Fighter, r: Dictionary, id: String, past: bool) -> void:
	if past or f.state_frame < int(r.from) or f.state_frame > int(r.from) + 2:
		return
	if r.get("floor", false) and not _over_floor(f, r):
		return
	var at: Vector2 = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, 0, f.facing)
	if r.has("below"):  # what the air pressed down blows off a floor no more than so many art px under it
		var down := _deck(at)
		if down > float(r.below):
			return
		at.y += down * ART
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id or b.age > 8)  # a rollback starts it again: the first goes
	_bursts.append({rule = r, at = at, side = -f.facing if r.get("back", false) else f.facing, age = f.state_frame - int(r.from), who = i, id = id, move = _was[i][0],
		big = 1.0 + float(r.get("grow", 0)) / 100.0 * minf(float(f.charge) / f._t.charge_max, 1.0), colour = _floor_colour(r),
		turn = rad_to_deg(atan2(f.vy, f.vx * f.facing)) if r.get("way", false) else float(r.get("turn", 0.0))})  # `way`: turned along his flight. `grow`: % bigger at a full charge, as its hit area (Moves.Hitbox.grow)
	if r.get("deck", false):
		_bursts[-1].deck = _deck(_bursts[-1].at)
	if r.has("spirit") and (r.get("grips", false) or r.has("after")) and spirits[r.spirit].has("gait"):
		_take_over(_bursts[-1], f)


## Art px from world point `at` down to the nearest floor or platform below it; INF: none.
func _deck(at: Vector2) -> float:
	var near := INF
	if _fx.stage != null:
		for g in _fx.stage.platforms.size() + 1:
			var down: float = _fx.stage.surface_y(g) / float(Fighter.SUB) - at.y
			if down >= 0.0 and _fx.stage.on_surface(g, int(at.x * Fighter.SUB)):
				near = minf(near, down)
	return near * 2.0


## One of the sheet's rows by turns, let go at his place of this frame. A rollback lets it go again: the first goes.
func _shed(i: int, f: Fighter, r: Dictionary, id: String) -> void:
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id or b.age > 8)
	_bursts.append({rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), side = f.facing, age = 0, who = i, id = id, move = _was[i][0],
		row = (f.state_frame - int(r.get("from", 0))) / int(r.get("every", 1)) % int(sheets[r.sheet].rows), colour = _floor_colour(r)})


func _floor_colour(r: Dictionary) -> Color:
	return Effects.GROUNDS[_fx.ground][1] if r.get("tint", false) and Effects.GROUNDS.has(_fx.ground) else Color.WHITE


## A step further along his path.
func _wake(i: int, f: Fighter, r: Dictionary, id: String, frozen: bool) -> void:
	_lay(Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), r, id, f.facing, frozen)
	_wakes[id].merge({who = i, move = _was[i][0]}, true)


func _lay(at: Vector2, r: Dictionary, id: String, side: int, frozen: bool) -> void:
	var w: Dictionary = _wakes.get(id, {})
	if w.is_empty() or w.off > 0.0 or w.last.distance_to(at) > JUMP:
		w = {rule = r, points = [] if r.has("coil") else [Vector3(at.x, at.y, 0.0)], off = 0.0, side = side, spin = deg_to_rad(float(r.coil[2])) if r.has("coil") else 0.0, last = at}
		_wakes[id] = w
	w.live = true
	w.rule = r
	w.erase("strip")
	if frozen:
		return
	if r.has("coil"):  # wound round him: [half its width, ticks a turn, where it begins], both halves of a turn known apart
		var steps := 6
		for s in steps:
			w.spin += TAU / float(r.coil[1]) / steps
			var c: Vector2 = w.last.lerp(at, float(s + 1) / steps) + Vector2(cos(w.spin) * side, sin(w.spin) * 0.28) * float(r.coil[0]) * ART
			w.points.append(Vector3(c.x, c.y, float(sin(w.spin) > 0.0)))
	elif w.last.distance_to(at) > 0.5:
		w.points.append(Vector3(at.x, at.y, 0.0))
	w.last = at
	var most := int(_length(r) * ART) + 8  # points it can ever need: he moves over a px between two
	if w.points.size() > most:
		w.points = w.points.slice(-most)


## World px from his ground point: `at` is art px, facing right, one place or [frame, x, y] by the move's frames.
static func _spot(at: Array, frame: int, facing: int) -> Vector2:
	var p := Vector2(at[0], at[1]) if not at[0] is Array else Vector2(at[0][1], at[0][2])
	if at[0] is Array:
		for k in at.size():
			p = Vector2(at[k][1], at[k][2])
			if frame <= int(at[k][0]):
				if k > 0:
					p = Vector2(at[k - 1][1], at[k - 1][2]).lerp(p, inverse_lerp(float(at[k - 1][0]), float(at[k][0]), float(frame)))
				break
	return Vector2(p.x * facing, p.y) * ART


## His fist in the drawing of this frame: [[frame it begins, x, y], ...], art px from his ground point. World px.
static func _hand(at: Array, frame: int, facing: int) -> Vector2:
	var p: Array = at[0]
	for q: Array in at:
		p = q if frame >= int(q[0]) else p
	return Vector2(float(p[1]) * facing, float(p[2])) * ART


func _length(r: Dictionary) -> float:
	return sheets[r.sheet].cell.x * sheets[r.sheet].px * float(r.get("scale", 1.0)) * (CROWD if _fx != null and _fx._alive >= 3 else 1.0)


## Added to u: tells the shader (GRID) whose pixels the picture lies on, two of his to a texel: 0.886 art px. The shared dust and chips are cut at 1.1.
## 8 more: a sheet with a colour table. Only for sheets with boxes that this file draws, not for a wake or a spirit animal.
static func _grid(s: Dictionary, scale := 1.0) -> float:
	var texel: float = s.px * scale
	return (0.0 if s.px == 1.0 else 2.0 if texel > 1.0 else 4.0) + (8.0 if s.table else 0.0)


## Every layer is drawn; else only the main shapes ("rich" in an entry, "simple" in a recipe).
static func _rich() -> bool:
	return Lighting.level() == Lighting.FULL and not Transition.reduced


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	for w: Dictionary in _wakes.values():
		if behind or w.rule.has("coil"):
			_ribbon(canvas, w, behind)
	for b in _bursts:
		if bool(b.rule.get("behind", true)) == behind and not b.rule.has("spirit"):
			_picture(canvas, b)
	_flush(canvas)


## The animal has caught its foe, or goes on in his next move (`after`: the one it was): its next drawing begins where the one
## before stood, and only the loose grains of that one stay.
func _take_over(b: Dictionary, f: Fighter) -> void:
	if b.rule.get("grips", false) and f.partner > 0:
		b.at.x = _men[f.partner - 1].x
	for old in _bursts:
		if old != b and old.who == b.who and old.rule.has("spirit") and old.rule.spirit == b.rule.get("after", old.rule.spirit) and not old.has("handed") and old.age < int(spirits[old.rule.spirit].go[0]):
			old.handed = old.age
			old.erase("left")
			var was := Spirit.place(spirits[old.rule.spirit], old.age)
			var own := Spirit.place(spirits[b.rule.spirit], 0.0)
			b.off = Spirit._put(old, Vector2(was.x, was.y)) - Spirit._put(b, Vector2(own.x, own.y))
			b.at += b.off


func _draw_spirits() -> void:
	var rich := _rich()
	var n := 0
	for beast: Array in _beasts:
		RenderingServer.canvas_item_clear(beast[0])
	for b in _bursts:
		if not b.rule.has("spirit") or sheets[b.rule.sheet].tex == null:
			continue
		var foes := range(_men.size()).filter(func(i: int) -> bool: return i != b.who).map(func(i: int) -> Vector2: return _men[i])
		if spirits[b.rule.spirit].has("gait"):  # each its own canvas item: the shader is told its way
			if n == _beasts.size():
				var made := RenderingServer.canvas_item_create()
				var mat := ShaderMaterial.new()
				mat.shader = Beast.SHADER
				mat.set_shader_parameter("air", Vector3(air.r, air.g, air.b))
				RenderingServer.canvas_item_set_parent(made, ghosts.get_canvas_item())
				RenderingServer.canvas_item_set_material(made, mat.get_rid())
				RenderingServer.canvas_item_set_custom_rect(made, true, Rect2(-1e5, -1e5, 2e5, 2e5))  # the shader moves what is in it
				_beasts.append([made, mat])
			Beast.draw(_beasts[n][0], _beasts[n][1], sheets[b.rule.sheet], spirits[b.rule.spirit], b, foes, rich)
			n += 1
			calls += 2
			continue
		var m := Spirit.mesh(sheets[b.rule.sheet], spirits[b.rule.spirit], b, foes, rich)
		if not m[0].is_empty():
			calls += 1
			RenderingServer.canvas_item_add_triangle_array(ghosts.get_canvas_item(), m[0], m[1], m[2], m[3], PackedInt32Array(), PackedFloat32Array(), sheets[b.rule.sheet].tex.get_rid())


## The wake's drawing laid along his path, its right end at him. One mesh, one draw call. A coil is drawn twice a frame,
## its far half behind him and its near half before him: both from the one strip built this tick (_strip).
func _ribbon(canvas: Node2D, w: Dictionary, behind: bool) -> void:
	var s: Dictionary = sheets[w.rule.sheet]
	if not w.has("strip"):
		w.strip = _strip(w, s)
	var m: Array = w.strip
	if m.is_empty():
		return
	var open: bool = w.rule.has("coil")
	var near: PackedFloat32Array = m[2]
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for j in near.size():
		var c := Color(1, 1, 1, float(m[3]) * (0.0 if open and (near[j] > 0.5) == behind else 1.0))
		cols.append_array([c, c])
		var n := j * 2 + 2
		if n >= 4 and (not open or c.a > 0.0):
			idx.append_array([n - 4, n - 3, n - 2, n - 3, n - 1, n - 2])
	if idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, m[0], cols, m[1], PackedInt32Array(), PackedFloat32Array(), s.tex.get_rid())


## The ribbon's joints from his end back: [corners, their place in the picture, which half of a turn each joint is on, its strength],
## or [] when there is nothing to draw yet.
func _strip(w: Dictionary, s: Dictionary) -> Array:
	built += 1
	var pts := _smooth(w.points)
	if pts.size() < 2:
		return []
	var long := _length(w.rule)
	var half: float = s.cell.y * s.px * float(w.rule.get("wide", w.rule.get("scale", 1.0))) * ART / 2.0
	var row: int = int(_clock / FLUTTER) % int(s.rows)
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var near := PackedFloat32Array()
	var all := 0.0  # art px of the path, and how far along it from his end
	for k in pts.size() - 1:
		all += Vector2(pts[k].x, pts[k].y).distance_to(Vector2(pts[k + 1].x, pts[k + 1].y)) / ART
	var way := 0.0
	var narrow := 0.35 if w.live else 0.0
	for k in range(pts.size() - 1, -1, -1):
		var p := Vector2(pts[k].x, pts[k].y)
		if k < pts.size() - 1:
			way += p.distance_to(Vector2(pts[k + 1].x, pts[k + 1].y)) / ART
		var u: float = way + w.off
		var on := Vector2(pts[mini(k + 1, pts.size() - 1)].x, pts[mini(k + 1, pts.size() - 1)].y) - Vector2(pts[maxi(k - 1, 0)].x, pts[maxi(k - 1, 0)].y)
		var side: Vector2 = Vector2(on.y, -on.x).normalized() * w.side
		var wide: float = half * minf(lerpf(narrow, 1.0, smoothstep(0.0, OPENS, way)), smoothstep(0.0, OPENS, all - way))  # it opens out behind him; neither end is cut off square
		var x: float = 1.0 - minf(u / long, 1.0) + _grid(s)
		verts.append_array([p + side * wide, p - side * wide])
		uvs.append_array([Vector2(x, float(row) / s.rows), Vector2(x, float(row + 1) / s.rows)])
		near.append(pts[k].z)
		if u >= long:
			break
	return [verts, uvs, near, float(w.rule.get("strength", 1.0)) * float(w.get("left", 1.0))]


## His path without corners: each point eased between its neighbours, then joints every STEP.
static func _smooth(points: Array) -> Array[Vector3]:
	var soft: Array[Vector3] = []
	for k in points.size():
		var p: Vector3 = points[k]
		if k > 0 and k < points.size() - 1:
			var q: Vector3 = (points[k - 1] + p * 2.0 + points[k + 1]) / 4.0
			p = Vector3(q.x, q.y, p.z)
		soft.append(p)
	var out: Array[Vector3] = []
	for k in soft.size() - 1:
		var a := soft[maxi(k - 1, 0)]
		var b := soft[k]
		var c := soft[k + 1]
		var d := soft[mini(k + 2, soft.size() - 1)]
		var n := maxi(1, ceili(Vector2(b.x, b.y).distance_to(Vector2(c.x, c.y)) / STEP))
		if n == 1:  # the joint itself: a coil's are all this close
			out.append(b)
			continue
		for j in n:
			var q := b.cubic_interpolate(c, a, d, float(j) / n)
			out.append(Vector3(q.x, q.y, b.z))
	if not soft.is_empty():
		out.append(soft[-1])
	return out


## Loose bits, each on its own path, worked out from its age alone: a rollback or a freeze needs no memory of them. The recipe
## (art px, ticks, texels): n; box, where they begin, or ball [ahead, radius]: all over a disc; aim (degrees up from ahead), spread; v, drag, fall (less than 0: they rise);
## life, wait; cols, from birth to death; pic [first, how many, "life"/"turn"/"one"] of the sheet, or size [at birth, at death] of a
## square one; "in": they come in from there to the middle, faster and faster; uneven: some up to so many texels smaller; rest: so far down is the floor, there they hop once and lie. stay: ticks each hangs still before it flies; tail: so many
## squares after it along its way, `run` of it there from birth; odd [n, colour]: one in n. With `arc` in the entry [half its width, half its
## height, degrees up from ahead it begins and ends at, ticks the blade takes] they begin along that arc and fly on along it, or by `aim`;
## n is for 100 art px of it, lanes: how far inside it they run at its middle. simple: this share of n in Simple light.
func _grains(canvas: Node2D, b: Dictionary, s: Dictionary) -> void:
	var g: Dictionary = grains[b.rule.grains]
	if not b.has("bits"):  # once a burst
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([b.id, b.rule.grains, 0 if b.rule.get("ride", false) else roundi(b.at.x)])  # one that rides is made anew each tick: the same bits
		b.bits = []
		var arc: Array = b.rule.get("arc", [])
		var many := float(g.n) * (1.0 if arc.is_empty() else absf(deg_to_rad(float(arc[3]) - float(arc[2]))) * (float(arc[0]) + float(arc[1])) / 200.0)
		many = ceilf(many * (CROWD if _fx != null and _fx._alive >= 3 else 1.0) * (1.0 if _rich() else float(g.get("simple", 1.0))))
		for k in int(many):
			var way := deg_to_rad(float(g.get("aim", 0)) + dice.randf_range(-1, 1) * float(g.get("spread", 0)))
			var from := Vector2(dice.randf_range(-1, 1) * g.box[0], dice.randf_range(-1, 1) * g.box[1]) / 2.0 if g.has("box") else Vector2.ZERO
			if g.has("ball"):
				from = Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * float(g.ball[1]) + Vector2(float(g.ball[0]), 0)
			var v := Vector2(cos(way), -sin(way)) * dice.randf_range(g.v[0], g.v[1])
			if g.get("both", false) and k % 2 == 1:
				v.x = -v.x
			var life: float = dice.randf_range(g.life[0], g.life[1])
			var wait: int = dice.randi_range(g.wait[0], g.wait[1]) if g.has("wait") else 0
			var on := Vector3.ZERO  # its place on the arc: angle, how far inside, the way round; z 0: it flies straight
			if not arc.is_empty():
				var u := (k + dice.randf()) / many
				on = Vector3(deg_to_rad(lerpf(arc[2], arc[3], u)), float(g.lanes[dice.randi() % g.lanes.size()]) * sin(PI * u), 0.0 if g.has("aim") else signf(float(arc[3]) - float(arc[2])))
				from = _on_arc(arc, on, 0.0)
				wait += int(u * int(arc[4]))
			if g.has("rim"):  # evenly round, outward from a circle this wide
				from = Vector2.from_angle(TAU * (k + dice.randf()) / many)
				v = from * v.length()
				from *= float(g.rim)
			b.bits.append([from, v, life, wait, dice.randi(), dice.randf_range(g.stay[0], g.stay[1]) if g.has("stay") else 0.0, on])
	var big: float = float(b.rule.get("scale", 1.0)) * float(b.get("big", 1.0))
	var drag: float = float(g.get("drag", 1.0))
	var fall: float = float(g.get("fall", 0.0))
	var texel: float = s.px * ART
	var tail: int = g.get("tail", 0)
	var turned := deg_to_rad(float(b.get("turn", b.rule.get("turn", 0.0))))
	for bit: Array in b.bits:
		var age: float = b.age - bit[3]
		if age < 0.0 or age >= bit[2]:
			continue
		var u: float = age / bit[2]
		var lies := false
		var flown: float = maxf(age - bit[5], 0.0)
		var p := _flight(bit[0], bit[1], flown, drag, fall)
		if g.get("in", false):
			p = (bit[0] as Vector2).rotated((bit[4] % 7 - 3) * 0.12 * u) * (1.0 - u * u)
		if g.has("rest"):
			var down: float = sqrt(2.0 * maxf(float(g.rest) - bit[0].y, 0.0) / fall)  # near enough for a throw that is all but level
			if age >= down:
				var hop: float = minf((age - down) / 9.0, 1.0)
				p = Vector2(_flight(bit[0], bit[1], down, drag, fall).x + bit[1].x * 3.0 * hop, float(g.rest) - 14.0 * hop * (1.0 - hop))
				lies = hop >= 1.0
		if p.y > b.get("deck", INF):  # it runs on along the floor
			p = Vector2(p.x + (p.y - b.deck) * (1.0 if bit[1].x >= 0.0 else -1.0), b.deck)
		var pic := 0
		var size: Vector2
		if g.has("pic"):
			var many := int(g.pic[1])
			pic = int(g.pic[0]) + bit[4] / many % int(g.get("kinds", 1)) * many + (mini(int(u * many), many - 1) if g.pic[2] == "life" else bit[4] % many if g.pic[2] == "one" or lies else (int(age) / 3 + bit[4]) % many)
			size = Vector2(s.rects[pic][2], s.rects[pic][3])
		else:
			size = Vector2.ONE * maxf(1.0, roundf(lerpf(g.size[0], g.size[1], u)) - bit[4] / 7 % (int(g.get("uneven", 0)) + 1))
		var c: Color = g.cols[mini(int(u * g.cols.size()), g.cols.size() - 1)] * b.colour
		if g.has("odd") and bit[4] % int(g.odd[0]) == 0:
			c = g.odd[1] * b.colour
		c.a = float(g.get("strength", 1.0)) * (1.0 if u < 0.6 else 0.7 if u < 0.8 else 0.4)
		var far: float = (p - bit[0]).length() + (float(g.get("run", 0)) if flown > 0.0 or not g.has("stay") else 0.0)
		var gap: float = size.x * s.px / big
		var last: int = mini(tail, int(far / gap)) if tail > 0 else 0
		var from := 0
		while from <= last:  # shortcut: a tail is straight, so it is for bits with no `fall`. It is a row of squares, each a step fainter, drawn as one
			var thin: bool = from * 2 > tail  # these are a texel smaller than their distance: a dotted end, in one piece where the sheet has the strip for it
			var dots: Array = s.dots[int(size.x) - 2] if thin and size.x >= 2.0 and s.dots.size() > int(size.x) - 2 else []
			var to: int = mini(last, tail / 2) if not thin else mini(last, from + 6) if not dots.is_empty() or size.x < 2.0 else from
			if bit[6].z != 0.0:
				to = mini(to, from + tail / 4)
			var small: Vector2 = size if not thin else (size - Vector2.ONE).max(Vector2.ONE)
			var ends: Array[Vector2] = []
			for j: int in [from, to]:
				var q: Vector2 = _on_arc(b.rule.arc, bit[6], far - j * gap) if bit[6].z != 0.0 else p - bit[1].normalized() * j * gap
				q = q.rotated(turned)
				ends.append(((b.at + Vector2(q.x * b.side, q.y) * big * ART) / texel - small / 2.0).round() * texel)
			if from == to:
				_quad(canvas, s, pic, ends[0], small * texel, Color(c, c.a * (1.0 - float(from) / (tail + 1))))
			else:
				_streak(canvas, s, pic, ends[0], ends[1], small * texel, Color(c, c.a * minf(1.0 - (from - 0.5) / (tail + 1), 1.0)), Color(c, c.a * (1.0 - (to + 0.5) / (tail + 1))), Rect2(dots[0], dots[1], (to - from + 1) * size.x - 1.0, size.x - 1.0) if not dots.is_empty() else Rect2())
			from = to + 1


## Art px from the arc's middle, `far` art px along it from where the bit began.
static func _on_arc(arc: Array, on: Vector3, far: float) -> Vector2:
	var a: float = on.x + on.z * far / maxf(arc[0], arc[1])
	return Vector2(cos(a) * (float(arc[0]) - on.y), -sin(a) * (float(arc[1]) - on.y))


static func _flight(from: Vector2, v: Vector2, age: float, drag: float, fall: float) -> Vector2:
	return from + v * (age if drag >= 1.0 else (1.0 - pow(drag, age)) / (1.0 - drag)) + Vector2(0.0, fall * age * age / 2.0)


## Drawing `pic` of a sheet with boxes, upright on the art grid.
func _quad(canvas: Node2D, s: Dictionary, pic: int, at: Vector2, size: Vector2, c: Color) -> void:
	if _run != s.tex:
		_flush(canvas)
		_run = s.tex
	var box: Array = s.rects[pic]
	var all: Vector2 = s.tex.get_size()
	var uv := Rect2(Vector2(box[0], box[1]) / all, Vector2(box[2], box[3]) / all)
	uv.position.x += _grid(s)
	var n := _run_verts.size()
	_run_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	_run_verts.append_array([at, at + Vector2(size.x, 0), at + size, at + Vector2(0, size.y)])
	_run_cols.append_array([c, c, c, c])
	_run_uvs.append_array([uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)])


## The squares from the one at `a` to the one at `b` (their upper left corners) in one piece, `ca` fading to `cb`. `strip`: texels of the sheet that lie along it.
func _streak(canvas: Node2D, s: Dictionary, pic: int, a: Vector2, b: Vector2, size: Vector2, ca: Color, cb: Color, strip: Rect2) -> void:
	_quad(canvas, s, pic, a, size, ca)
	var n := _run_verts.size() - 4  # its corners: upper left, upper right, lower right, lower left
	var way := b - a
	var far: Array = ([1, 2] if way.x > 0.0 else [0, 3]) if absf(way.x) >= absf(way.y) else ([2, 3] if way.y > 0.0 else [0, 1])
	for k: int in far:
		_run_verts[n + k] += way
		_run_cols[n + k] = cb
	if strip.size != Vector2.ZERO:
		var all: Vector2 = s.tex.get_size()
		var level: bool = absf(way.x) >= absf(way.y)
		for k in 4:
			var on := Vector2(float(k in far), float(k >= 2 if level else k in [1, 2]))
			_run_uvs[n + k] = (strip.position + strip.size * on) / all + Vector2(_grid(s), 0)


func _picture(canvas: Node2D, b: Dictionary) -> void:
	var s: Dictionary = sheets[b.rule.sheet]
	if s.tex == null:
		return  # keep()
	if b.rule.has("grains"):
		_grains(canvas, b, s)
		return
	var k := 0
	while k < b.rule.ticks.size() - 2 and b.age >= int(b.rule.ticks[k + 1]):
		k += 1
	k = mini(int(b.get("frame", k)), int(s.frames) - 1)
	var big: float = ART * s.px * float(b.rule.get("scale", 1.0)) * float(b.get("big", 1.0))
	var turn := Transform2D(deg_to_rad(float(b.get("turn", b.rule.get("turn", 0.0)))), Vector2.ZERO)  # degrees down from ahead
	var verts := PackedVector2Array()
	var box: Array = s.rects[k] if not s.get("rects", []).is_empty() else []
	var size: Vector2 = s.cell if box.is_empty() else Vector2(box[2], box[3])
	var anchor: Vector2 = s.anchor if box.is_empty() else -Vector2(box[4], box[5])
	if b.has("reach"):  # it is held at its right end: what is too long is cut off at the left
		var kept: float = minf(size.x, float(b.reach) / big)
		box = [box[0] + size.x - kept, box[1], kept, size.y]
		anchor.x -= size.x - kept
		size.x = kept
	if b.has("deck") and not box.is_empty():  # nothing of it under the floor
		size.y = clampf(anchor.y + float(b.deck) * ART / big, 0.0, size.y)
		box = [box[0], box[1], size.x, size.y]
	for c: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var p: Vector2 = turn * ((c - anchor) * big * Vector2(1, -1 if b.get("over", false) else 1))
		verts.append(b.at + Vector2(p.x * b.side, p.y))
	var l: float = float(k) / s.frames + _grid(s, float(b.rule.get("scale", 1.0)))
	var r: float = float(k + 1) / s.frames + _grid(s, float(b.rule.get("scale", 1.0)))
	var top: float = float(b.get("row", 0)) / s.rows
	var low: float = top + 1.0 / s.rows
	if not box.is_empty():
		var all: Vector2 = s.tex.get_size()
		var more: float = _grid(s, float(b.rule.get("scale", 1.0)))
		l = box[0] / all.x + more
		r = (box[0] + box[2]) / all.x + more
		top = box[1] / all.y
		low = (box[1] + box[3]) / all.y
	var strength: Array = b.rule.get("strength", [])
	var c := Color(b.colour, (float(strength[k]) if k < strength.size() else 1.0) * float(b.get("left", 1.0)))
	if _run != s.tex:
		_flush(canvas)
		_run = s.tex
	var n := _run_verts.size()
	_run_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	_run_verts.append_array(verts)
	_run_cols.append_array([c, c, c, c])
	_run_uvs.append_array([Vector2(l, top), Vector2(r, top), Vector2(r, low), Vector2(l, low)])


## The pictures gathered since the last: one mesh, one draw call. The Knight's down B sheds 14 from one sheet at a time,
## each its own call before (the owner: "lag things on the knight for his special abilities").
func _flush(canvas: Node2D) -> void:
	if _run != null:
		calls += 1
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _run_idx, _run_verts, _run_cols, _run_uvs, PackedInt32Array(), PackedFloat32Array(), _run.get_rid())
	_run = null
	_run_idx = PackedInt32Array()
	_run_verts = PackedVector2Array()
	_run_cols = PackedColorArray()
	_run_uvs = PackedVector2Array()


func clear() -> void:
	_wakes.clear()
	_bursts.clear()
	_chases.clear()
	_was.clear()
	_strewn.clear()
	_shots.clear()
	_fires.clear()
	for n in _flames:
		n.queue_redraw()
	queue_redraw()
	back.queue_redraw()
	ghosts.queue_redraw()
