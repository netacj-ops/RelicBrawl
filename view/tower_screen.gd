class_name TowerScreen
extends CanvasLayer
## Conquest's tower, before each of its fights (view/ladder.gd): an old keep with an arch for every foe, one over the other. The
## beaten one's torches go out, his head of stone cracks, his banner burns and the player's own unrolls there; the eye climbs to the
## next arch, its torches catch and the next foe's head begins to glow, his name on the wall. Nobody stands here himself, the heads
## are all there is of them. Any press hurries the climb, one more begins the fight, and so does WAIT; Esc leaves. A run begins with the eye going down from the roof past all who wait (Kind.START); a lost fight ends
## here too, his own banner torn (LOST), and a cleared run, every banner unrolled and the fire on the roof in his colour (WON). It stands in the versus splash's place (view/main.gd): the next map and fighters are read under it.
## Behind it the land and the sky move (view/tower_sky.gd). The tower itself stands and only the eye travels; on it move torches, banners, sparks and smoke at the burnt ledge, mist, snow and rain.

signal done
signal back

enum Kind { START, CLIMB, LOST, WON }

const PACK := "ui/tower"  # on the web its pictures are a pack of their own (tools/net/cut_pck.py): none is named before it is here
const CARVED := Vector2i(96, 104)  # the cell of each, with room for its glow
const CARVED_FOOT := Vector2(48, 92)
const WHO: PackedStringArray = ["ronin", "knight", "huscarl", "shinobi", "medjay", "chief", "celtic_champion", "pirate", "immortal", "impi", "han_vanguard", "monk", "jaguar", "legionary"]
## The glow in a stone head, over it: the lines carved in it wake first round the eyes, then the face. COLOR: r the torches' light from
## both sides, b how much of it is seen, a the heat.
const GLOW_CODE := """shader_type canvas_item;
render_mode blend_add;
uniform float t = 0.0;
varying vec4 ink;
void vertex() { ink = COLOR; }
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 dots = vec2(textureSize(TEXTURE, 0));
	vec2 at = floor(UV * dots) + 0.5;
	vec2 down = vec2(0.0, dots.y / 4.0);
	vec4 stone = texture(TEXTURE, at / dots);
	float lum = dot(stone.rgb, vec3(0.4, 0.45, 0.15)) * stone.a;
	float heat = ink.a;
	vec3 mark = texture(TEXTURE, (at + down * 2.0) / dots).rgb;  // its lines, and their bleed
	vec2 waver = vec2(sin(at.y * 0.35 + t * 6.0) * 1.5 * heat, 0.0);  // the heat's haze, over the stone only
	vec3 eye = texture(TEXTURE, (at + waver * (1.0 - stone.a) + down * 3.0) / dots).rgb;  // how far from the eyes, the widest bleed, the eyes
	float woke = smoothstep(eye.r - 0.16, eye.r + 0.16, heat * 1.36 - 0.16 + 0.14 * (noise(at * 0.12) - 0.5));  // out of the eyes, unevenly
	float torch = 0.80 + 0.14 * noise(vec2(t * 5.0, 3.0)) + 0.10 * noise(vec2(t * 11.0, 9.0));
	float live = torch * (0.62 + 0.55 * noise(at * 0.11 + vec2(3.0, -t * 1.5)));  // never the same all over
	vec3 deep = vec3(0.95, 0.27, 0.05);
	vec3 warm = vec3(1.0, 0.46, 0.13);
	vec3 pale = vec3(1.0, 0.84, 0.55);
	vec3 glow = mix(deep, warm, mark.r) * mark.r * 0.62 + pale * (mark.r * mark.r * 0.16 + eye.b * 0.55);
	glow += warm * mark.g * (0.10 + lum * 0.75) + deep * mark.b * (0.13 + lum * 0.75) + deep * eye.g * (0.12 + lum * 0.45);
	float left = clamp((fract(at.x / (dots.x / 14.0)) - 0.5) * 2.6, -1.0, 1.0);
	vec3 side = vec3(1.0, 0.58, 0.26) * lum * (0.18 + 1.0 * pow(abs(left), 1.3)) * ink.r * torch;
	COLOR = vec4(glow * 0.88 * woke * live * (0.35 + 0.65 * heat) + side, ink.b);
}"""
const SILLS: Array[float] = [2397.0, 2249.0, 2100.0, 1951.0, 1802.0, 1653.0, 1505.0, 1230.0, 1080.0, 931.0, 782.0, 633.0, 484.0, 335.0]  # the floors a foe stands on, the lowest first: px of the painting
const ARCH := 634.0  # the arches' middle
const EYE := 372.0  # the row of the screen his floor comes to
const LEDGE := 1290.0  # the burnt ledge between the two halves
const GATE := Vector2(334, 2427)  # where the player's own head stands as the run begins
const BOWL := Vector2(481, 92)  # the fire on the roof
const TORCHES: Array[float] = [-80.0, 82.0]  # beside the arch's middle
const TORCH_UP := 74.0  # their heads over the floor
const CLOTH := Vector2i(18, 52)  # a banner, dots
const CLOTH_AT := Vector2(108, -128)  # its head, from his floor
const WALL := 190.0  # the words stand on the bare wall

const OUT := 10  # ticks: the beaten one's torches go out
const DIE := Vector2i(12, 36)  # the glow leaves his head, and it cracks
const BURN := Vector2i(30, 62)  # his banner burns from its foot
const UNROLL := Vector2i(58, 80)  # the player's comes down in its place
const CLIMB := 74  # the eye sets off
const FLOOR := 72  # ticks to the next floor
const PAST_LEDGE := 104  # the longer way over the ledge
const DOWN := Vector2i(20, 250)  # START: from the roof to the foot
const UP := Vector2i(20, 270)  # WON: and the other way
const TEAR := Vector2i(24, 80)  # LOST: his banner
const FAST := 6  # so many times quicker after a press
const LIGHTS := -34  # the next torches catch, from the eye's coming
const WAKES := Vector2i(-24, 0)  # and the head between them, out of its eyes
const FLARE := 16  # ticks it flares as the fight begins
const WORDS := 42  # ticks after the eye has come: the words are there and the ribbon goes across
const SLIDE := 48  # Squire Conquest: the heads that changed places go to their new floors
const WAIT := 360  # and the fight begins by itself

var wait := Ticker.new(Vector2(StageView.SCREEN.x / 2.0, 488.0))  # while the fighters are still being read (view/main.gd)
var _paint: Texture2D = load("res://art/ui/tower/tower.png")  # two view px a dot, as the two below
var _rims: Texture2D = load("res://art/ui/tower/edge.png")  # its outer edges, for the light from behind
var _cloth: Texture2D = load("res://art/ui/tower/banner.png")  # the cloth in grey, and beside it its gold seams
var _torches: Texture2D = load("res://art/ui/tower/torch.png")
var _carved: Texture2D = load("res://art/ui/tower/heads.png")  # a stone head of everybody, in the order of WHO; under it broken, and two rows of what glows in it (tools/art/ui/tower_art.py)
var cam := 0.0  # the painting's row at the screen's head
var _floor := 0
var _from := -1  # the beaten foe's floor; -1: the run begins here
var _come := 8  # the tick the eye is there
var _t := 0
var _clock := 0  # what flickers and drifts: not hurried by a press
var _fast := false
var _kind: Kind
var _gust := 0.0  # px the storm on the last floor has blown the snow
var _up := 0  # WON: banners unrolled
var _gone := -1  # ticks since the last press: the head flares, then it is done
var _low := false  # the words stand higher: the player's head is at the gate
var _seats: Array[Dictionary] = []
var _calm := Transition.reduced
var _sky := TowerSky.new()
var _world := Node2D.new()
var _bursts := MenuFx.Bursts.new()
var _struck := MenuFx.Bursts.new()  # before the words
var _words := Node2D.new()
var _ribbon: MenuFx.Ribbon
var _flames := Node2D.new()
var _bowl := Node2D.new()
var _heads := Node2D.new()
var _wisps := Node2D.new()
var _layers: Array[Node2D] = []
var _seals: Array[Node2D] = []  # WON
var _climb := {}  # SquireClimb.tower(): Squire Conquest's floors in place of a run's
var _land := 0  # the eye is there; the heads' slide comes before _come
var _top := 0.0  # START: where the eye sets off
var _left: Label = null  # how many are above him


## `seats`: the player's and the foe's, as VersusScreen has them; `at` the fight, from 0.
const CARD_AT := Vector2(730, 22)  # his own, right of the arches


func _init(stage_id: String, seats: Array[Dictionary], at: int, kind := Kind.START, climb := {}) -> void:
	layer = 10
	_seats = seats
	_floor = mini(at, SILLS.size() - 1)  # shortcut: a foe too many stands on the last floor, paint another when the roster has one
	_kind = kind
	_climb = climb
	_low = climb.is_empty() and (kind == Kind.START or (kind == Kind.LOST and _floor == 0))
	if kind == Kind.CLIMB:
		_from = _floor - maxi(climb.get("by", 1), 1)
		_come = CLIMB + FLOOR * (_floor - _from) + (PAST_LEDGE - FLOOR if SILLS[_from] > LEDGE and SILLS[_floor] < LEDGE else 0)
	elif kind == Kind.START:
		_come = 36 if _calm else DOWN.y
		if climb.get("by", 0) < 0:  # he fell: only from the floor he lost
			_top = eye(mini(_floor - climb.by, SILLS.size() - 1))
			_come = mini(_come, DOWN.x + FLOOR * (1 - climb.by))
	elif kind == Kind.WON and not _calm:
		_come = UP.y
	_land = _come
	if not climb.is_empty() and not (climb.slides.is_empty() and climb.fresh.is_empty()):
		_come += SLIDE - WAKES.x
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	_world.material = sharp
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_world.draw.connect(func() -> void: _world.draw_texture_rect(_paint, Rect2(Vector2.ZERO, _paint.get_size() * 2.0), false))
	add_child(_sky)
	add_child(_world)
	var lit := MenuFx.additive()
	_layer(_draw_things, sharp, _world)
	_layer(_draw_glow, lit, _world)
	var ember := ShaderMaterial.new()
	ember.shader = Transition.shader(GLOW_CODE)
	_layer(_draw_heads, ember, _world, _heads)
	_heads.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for fire: Array in [[_flames, Vector2(18, 30), _draw_flames], [_bowl, Vector2(36, 54), _draw_bowl]]:
		var burning := ShaderMaterial.new()
		burning.shader = Transition.shader(CampFire.FLAMES)
		burning.set_shader_parameter("dots", fire[1])
		_layer(fire[2], burning, _world, fire[0])
	_layer(_draw_smoke, TowerSky.smoke(), _world)
	_layer(_draw_sparks, lit, _world)
	_world.add_child(_bursts)
	add_child(_sky.front)
	_layer(_draw_air, null, self)
	_layer(_draw_wisps, TowerSky.smoke(), _world, _wisps)
	var rim := Node2D.new()
	_layer(_draw_edges.bind(rim), lit, _world, rim)
	_world.move_child(rim, 0)
	_world.move_child(_wisps, 0)  # behind the heads
	add_child(CloseView.word("CONQUEST" if climb.is_empty() else "SQUIRE CONQUEST", 36, "metal", MapScreen.LABEL_X, 61.0))
	if not climb.is_empty():
		_left = CloseView.word(SquireClimb.heading(climb.was).to_upper(), 26, "cream", MapScreen.LABEL_X, 98.0)
		add_child(_left)
	if not climb.is_empty():
		var mark := Node2D.new()
		_layer(_draw_mark.bind(mark), null, self, mark)
		mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ribbon = MenuFx.Ribbon.new(Rect2(WALL - 16.0, 452 if _low else 402, 300, 42), "FIGHT" if kind <= Kind.CLIMB else "CONTINUE")
	var name: String = "CONQUERED" if kind == Kind.WON else FighterSelect.shown(seats[1].fighter).to_upper()
	var size := 46
	while CloseView.wide(name, size) > 350.0:
		size -= 1
	_words.position.y = -100.0 if _low else 0.0  # over the head at the gate
	_words.add_child(CloseView.word("%d OF %d" % ([at + 1, maxi(Ladder.foes.size(), at + 1)] if climb.is_empty() else [climb.place, climb.all]), 24, "metal", WALL, 196.0))
	_words.add_child(CloseView.word(name, size, "cream", WALL, 246.0))
	var rows: Array = [[String(StageView.info(stage_id).get("name", stage_id)), ""], ["Time", Records.clock(Ladder.frames)], ["Stocks lost", str(Ladder.lost)], ["KOs", str(Ladder.kos)]]
	if not climb.is_empty():
		rows = [["%s, level %d" % [climb.whose, climb.level], ""], ["Rating", str(climb.rating)], ["Won, lost", "%d, %d" % [climb.won, climb.lost]]]
	elif kind == Kind.START:
		var best: Array = SoloScreen.best_of(seats[0].fighter)
		rows = [rows[0], ["Best time", best[0]], ["Stocks lost", best[1]]]
	elif kind == Kind.LOST:
		rows[0][0] = "%s holds this floor" % FighterSelect.shown(seats[1].fighter)
	elif kind == Kind.WON:
		rows = [["Every floor is yours", ""]]
		_seal("Time", Records.clock(Ladder.frames), 322.0)
		_seal("Stocks lost", str(Ladder.lost), 350.0)
	var news := PackedStringArray()  # what the records say of it
	for line in Records.notes if kind >= Kind.LOST else PackedStringArray():
		if line.begins_with("Feat"):
			news.append(line)
		elif line.contains("A new best"):
			news.append("A new best")
	_words.draw.connect(func() -> void:
		CloseView.edge(_words, WALL, WALL + CloseView.wide(name, size) + 14.0, 256.0)
		for i in rows.size():
			var y: float = 272.0 if i == 0 else 292.0 + 22.0 * i
			CloseView.say(_words, WALL, y, rows[i][0], CloseView.QUIET if i > 0 else Tempest.PLAQUE_INK)
			CloseView.say(_words, WALL + 136.0, y, rows[i][1], Tempest.CREAM)
		for i in news.size():
			CloseView.say(_words, WALL, ((604.0 if _low else 456.0) if kind == Kind.LOST else 363.0) + 16.0 * i, news[i], Tempest.PLAQUE_INK))
	_words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_words)
	if not climb.is_empty():
		PlayerCard.put(self, seats[1].get("card", {}), seats[1].get("words", ""), CARD_AT, Color.TRANSPARENT, PlayerCard.MIDDLE)
	elif kind != Kind.CLIMB:
		PlayerCard.put(self, seats[0].get("card", {}), seats[0].get("words", ""), CARD_AT, Color.TRANSPARENT, PlayerCard.MIDDLE)
	add_child(_ribbon)
	add_child(_struck)
	var foot := Node2D.new()
	foot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	foot.draw.connect(func() -> void: CloseView.hints(foot, 920.0, 515.0, "Leave" if kind != Kind.WON else "", 0.0, "Fight" if kind <= Kind.CLIMB else "Continue"))
	add_child(foot)
	_layers.append(foot)
	wait.centred = true
	if _low and kind == Kind.START:
		wait.position.x += 240.0  # beside the ribbon
	add_child(wait)
	_show()


## A number of the won run, struck in once the eye has come: a word of its own, shown by _step().
func _seal(what: String, much: String, y: float) -> void:
	var label := Node2D.new()
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.draw.connect(func() -> void: CloseView.say(label, WALL, y - 15.0, what, CloseView.QUIET))
	label.add_child(CloseView.word(much, 30, "metal", WALL + 136.0, y))
	label.hide()
	_seals.append(label)
	add_child(label)


func _layer(draw: Callable, mat: Material, on: Node, n := Node2D.new()) -> void:
	n.material = mat
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(draw)
	on.add_child(n)
	_layers.append(n)


## Where the eye stands for a floor.
static func eye(on: int) -> float:
	return clampf(SILLS[on] - EYE, 0.0, TowerSky.TALL - StageView.SCREEN.y)


## How far tick `t` is from a to b, 0 to 1.
static func _part(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	_clock += 1
	if _t > 0 or not is_instance_valid(Transition.current) or Transition.current.shot == null:  # the breeze from the last screen first
		for _n in FAST if _fast and _t < _come else 1:
			_step()
	_gone += int(_gone >= 0)
	_show()
	if _gone == FLARE:
		done.emit()
	elif _t >= _come + WORDS + WAIT and _kind != Kind.LOST:
		_go()


func _go() -> void:
	if _gone < 0:
		_gone = 0


func _step() -> void:
	_t += 1
	if _left != null and _t >= _come and _t % 6 == 0 and _climb.was != _climb.above:  # one after the other
		_climb.was += signi(_climb.above - _climb.was) * maxi(absi(_climb.above - _climb.was) / 8, 1)
		_left.text = SquireClimb.heading(_climb.was).to_upper()
		Sfx.ui("stock_pop", -6.0)
	_gust += 3.4 * _storm()
	if _from >= 0:
		match _t:
			OUT:
				Sfx.ui("whiff_light_1", -8.0)
				Sfx.ui("thump_0", -3.0)
				Sfx.ui("line_next")
			DIE.y:
				Sfx.ui("thump_1", -8.0)
			UNROLL.x:
				Sfx.ui("whiff_heavy_1", -8.0)
			CLIMB:
				Sfx.ui("storm_drift", -14.0 + 0.8 * _floor)  # the wind grows with the height
	if _kind == Kind.LOST:
		if _t == TEAR.x:
			Sfx.ui("whiff_heavy_0", -6.0)
			Sfx.ui("thump_1", -6.0)
		_ribbon.on = _t >= _come + WORDS
		return
	if _t == DOWN.x and _come > 100 and _from < 0:
		Sfx.ui("storm_drift", -8.0)
	if _storm() > 0.0 and _t == _come - 20:
		Sfx.ui("storm_pass", -6.0)
	if _kind == Kind.WON:
		var up := 0
		for on in SILLS.size():
			up += int(_unrolled(on) > 0.5)
		if up > _up:
			_up = up
			Sfx.ui("whiff_heavy_1", -14.0)
		if _t == _come:
			_bursts.add("embers", BOWL, _seats[0].colour)
		for i in _seals.size():
			if _t == _come + WORDS + 14 * i:
				_seals[i].show()
				Sfx.ui("stock_pop")
				Sfx.ui("thump_0", -4.0)
				_struck.add("snap", Vector2(WALL + 180.0, 312.0 + 28.0 * i), MenuFx.EMBER)
	elif _t == _come + WAKES.x:
		Sfx.ui("line_next")
	if _t == _come + LIGHTS or _t == _come + LIGHTS + 8:
		Sfx.ui(CampSound.FILE % "camp_whoosh" if ResourceLoader.exists(CampSound.FILE % "camp_whoosh") else "whiff_light_2", -6.0)
	_ribbon.on = _t >= _come + WORDS


func _show() -> void:
	var to: float = eye(_floor)
	if _from >= 0:
		var u: float = Transition.smooth(pow(_part(_t, CLIMB, _land), 0.85))
		if _calm:  # no travel: one floor fades into the other
			u = float(_t >= (CLIMB + _land) / 2)
			var dim: float = 1.0 - sin(PI * _part(_t, CLIMB, _land))
			_world.modulate = Color(dim, dim, dim)
		to = lerpf(eye(_from), to, u)
	elif _kind == Kind.START:
		to = to if _calm else lerpf(_top, to, Transition.smooth(_part(_t, DOWN.x, _land)))
	elif _kind == Kind.WON and not _calm:
		to = lerpf(eye(0), to, Transition.smooth(_part(_t, UP.x, UP.y)))
	elif _kind == Kind.LOST and not _calm:  # it sinks a little
		to = minf(to + _sinks() * Transition.smooth(_part(_t, 10, 70)), eye(0))
	cam = roundf(to)
	_world.position.y = -cam
	_sky.show_at(cam, _clock)
	_words.modulate.a = _part(_t, _come + 18, _come + WORDS)
	_words.visible = _words.modulate.a > 0.0
	for n in _layers:
		n.queue_redraw()


## LOST: how far the eye goes down, so that the player's own head is seen in the arch below.
func _sinks() -> float:
	return maxf(26.0, SILLS[_floor - 1] - SILLS[_floor] - 165.0) if _floor > 0 else 0.0


## The storm over the last floor, 0 to 1.
func _storm() -> float:
	return _part(_t, _come - 30, _come + 40) if _kind == Kind.CLIMB and _floor == SILLS.size() - 1 and not _calm else 0.0


## WON: how far down a floor's banner is, as the eye passes it.
func _unrolled(on: int) -> float:
	return 1.0 if _calm else Transition.smooth(_part(SILLS[on] + CLOTH_AT.y - cam, 110.0, 200.0) * _part(_t, UP.x, UP.x + 30))


## How bright a floor's torch k burns.
func _torch(on: int, k: int) -> float:
	var much := 0.0
	if _kind == Kind.LOST and on == _floor:  # they gutter
		much = 1.0 - _part(_t, 16, 60) * (0.45 + (0.0 if _calm else 0.14 * sin(_clock * 0.43 + k * 2.0) * sin(_clock * 0.17 + k)))
	elif on == _floor:
		much = _part(_t, _come + LIGHTS + 8 * k, _come + LIGHTS + 14 + 8 * k)
		much += 0.5 * sin(PI * _part(_t, _come + LIGHTS + 8 * k, _come + LIGHTS + 24 + 8 * k))  # it flares as it catches
	elif on == _from:
		much = 1.0 - _part(_t, OUT + 4 * k, OUT + 10 + 4 * k)
	return much * (1.0 - 0.25 * _storm()) * (1.0 if _calm else 1.0 + 0.07 * sin(_clock * 0.13 + k * 2.1) + 0.05 * sin(_clock * 0.31 + k * 5.0))


func _torch_at(on: int, k: int) -> Vector2:
	return Vector2(ARCH + TORCHES[k], SILLS[on] - TORCH_UP)


func _on_screen(on: int) -> bool:
	return SILLS[on] > cam - 20.0 and SILLS[on] < cam + 690.0


## `who`'s head of stone in `row` of _carved, its foot at `at`; nothing where there is none.
func _head(n: Node2D, who: String, at: Vector2, row: int, ink: Color) -> void:
	var k: int = WHO.find(who)
	if k >= 0:
		n.draw_texture_rect_region(_carved, Rect2(at - CARVED_FOOT, CARVED), Rect2(Vector2(k * CARVED.x, row * CARVED.y), CARVED), ink)


## Whose head is in a floor's arch: the foe's; the player's own in the last one he has won, and under the one he lost at.
func _who(on: int) -> String:
	if (_kind == Kind.WON and on == _floor) or (_kind == Kind.LOST and on == _floor - 1):
		return _seats[0].fighter
	var foes: PackedStringArray = Ladder.foes if _climb.is_empty() else _climb.old if _t < _land else _climb.heads
	return foes[on] if on < foes.size() else ""


## Squire Conquest: how far the heads that changed places are, 0 to 1.
func _slid() -> float:
	return float(_t >= _land) if _calm else Transition.smooth(_part(_t, _land, _land + SLIDE))


## The foot of a floor's head.
func _spot(on: int) -> Vector2:
	var y: float = SILLS[on]
	if _t >= _land and _climb.get("slides", {}).has(on):
		y = roundf(lerpf(SILLS[_climb.slides[on]], y, _slid()))
	return Vector2(ARCH, y)


## The player's own head in Squire Conquest, and how far he has gone up or down.
func _draw_mark(n: Node2D) -> void:
	var on: int = _climb.mine
	if _t < _land or on < 0 or on >= SILLS.size():
		return
	var words: String = "You" if _climb.up == 0 else "You, %s %d" % ["up" if _climb.up > 0 else "down", absi(_climb.up)]
	CloseView.say(n, ARCH + 158.0, _spot(on).y - cam - 52.0, words, Tempest.GOLD)


func _broken(on: int) -> bool:
	if not _climb.is_empty():
		return on == _from and _t >= DIE.y and _t < _land  # he lives on, a floor lower
	return on < _floor and not (_kind == Kind.LOST and on == _floor - 1) and not (on == _from and _t < DIE.y)


## The stone of a floor's head: cold above, darker as it dies, dark below.
func _stone(on: int) -> Color:
	var dark: float = float(_broken(on))
	if on == _from and (_climb.is_empty() or _t < _land):
		dark = _part(_t, DIE.x, DIE.y + 6)
	return Color(0.66, 0.66, 0.72).lerp(Color(0.42, 0.41, 0.43), dark)


## How hot a floor's head is: the one the eye comes to wakes and stays lit, never quite even; the beaten one's dies; the two above hold an ember.
func _heat(on: int) -> float:
	var breath: float = 0.84 if _calm else 0.84 + 0.08 * sin(_clock * 0.031) + 0.06 * sin(_clock * 0.083 + 1.0)
	if on == _climb.get("mine", -1) and _t >= _land:
		return 0.4 * breath * _part(_t, _land, _land + SLIDE)
	if on == _floor:
		var woke: float = 1.0 if _kind == Kind.LOST else _part(_t, _come + WAKES.x, _come + WAKES.y)  # over all of it in 0.4 s
		return woke * (lerpf(1.0, breath, _part(_t, _come, _come + 50)) + 0.45 * Transition.smooth(_part(_gone, 0, FLARE)))
	if on == _from:
		return breath * (1.0 - _part(_t, DIE.x, DIE.y))
	return 0.3 / (on - _floor) * (1.0 if _calm else 0.85 + 0.15 * sin(_clock * 0.05 + on)) if on > _floor and on <= _floor + 2 else 0.0


## Every head that glows: [whose, its foot, how hot, how bright the torches beside it].
func _lit() -> Array[Array]:
	var all: Array[Array] = []
	for on in range(maxi(mini(_floor if _from < 0 else _from, _climb.get("mine", _floor)), 0), mini(_floor + 3, SILLS.size())):
		if _heat(on) > 0.0 and _on_screen(on):
			all.append([_who(on), _spot(on), _heat(on), minf(_torch(on, 0), 1.0) if on <= _floor else 0.0])
	if _low and _kind == Kind.START:
		all.append([_seats[0].fighter, GATE, _heat(_floor), 0.3 * _heat(_floor)])
	return all


func _draw_heads() -> void:
	(_heads.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_clock / 60.0, 200.0))
	for one in _lit():
		_head(_heads, one[0], one[1], 0, Color(one[3], 0.0, 1.0, one[2]))


## Thin smoke behind a head that glows, and the last of a broken one.
func _draw_wisps() -> void:
	if _calm:
		return
	var few: int = 2 if DrawSize.low else 1
	for one in _lit():
		if one[2] > 0.4:
			for i in 6 / few:
				_wisp(one[1], i, fposmod(_clock / 150.0 + i / 6.0, 1.0), 0.17 * minf(one[2], 1.0))
	if _from >= 0:
		for i in 9 / few:
			_wisp(Vector2(ARCH, SILLS[_from]), i, _part(_t, DIE.y + i * 7, DIE.y + i * 7 + 62), 0.24)


func _wisp(at: Vector2, i: int, u: float, much: float) -> void:
	var size: float = 16.0 + 46.0 * u
	MenuFx.glow(_wisps, at + Vector2(15.0 * sin(i * 2.4) + 9.0 * sin(u * 5.0 + i) + 10.0 * u, -44.0 - 84.0 * u), Vector2(size, size * 1.25), Color("968c84"), much * sin(PI * u))


## Torches and banners.
func _draw_things() -> void:
	var n: Node2D = _layers[0]
	if _low:
		_head(n, _seats[0].fighter, GATE, 0, _stone(_floor))
	for on in SILLS.size():
		if not _on_screen(on):
			continue
		for k in 2:
			n.draw_texture_rect(_torches, Rect2(_torch_at(on, k) - Vector2(9, 0), Vector2(-18 if k == 0 else 18, 40)), false)
		_head(n, _who(on), _spot(on), int(_broken(on)), Color(_stone(on), _slid() if _t >= _land and on in _climb.get("fresh", []) else 1.0))
		if _kind == Kind.WON:
			_banner(n, on, _seats[0].colour, _unrolled(on))
		elif _kind == Kind.LOST and on == _floor - 1 and not _calm:
			_torn(n, on, _seats[0].colour, _part(_t, TEAR.x, TEAR.y))
		elif on == _from:
			_banner(n, on, _seats[1].colour, 1.0 - _part(_t, BURN.x, BURN.y))
			_banner(n, on, _seats[0].colour, Transition.smooth(_part(_t, UNROLL.x, UNROLL.y)))
		elif on < _floor:
			_banner(n, on, _seats[0].colour, 1.0)
		elif on == _floor:
			_banner(n, on, _seats[1].colour, 1.0)


## A hanging banner, `down` of its length there, its foot moving in the wind.
func _banner(n: Node2D, on: int, ink: Color, down: float) -> void:
	var rows: int = roundi(CLOTH.y * down)
	var at := Vector2(ARCH, SILLS[on]) + CLOTH_AT
	n.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(CLOTH.x * 2 + 12, 4)), Color("1a1210"))
	n.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(CLOTH.x * 2 + 12, 2)), Color("57473a"))
	if rows <= 0:
		return
	var wind: float = 0.0 if _calm else 1.0 + 0.12 * on
	for r in rows:
		var x: float = roundf(sin(_clock * 0.045 - r * 0.13 + on * 1.7) * wind * r / CLOTH.y * 1.6) * 2.0
		var to := Rect2(at + Vector2(x, r * 2), Vector2(CLOTH.x * 2, 2))
		n.draw_texture_rect_region(_cloth, to, Rect2(0, r, CLOTH.x, 1), ink.darkened(0.18))
		n.draw_texture_rect_region(_cloth, to, Rect2(CLOTH.x, r, CLOTH.x, 1), Color(0.8, 0.8, 0.8))


## His own banner as it tears: its foot falls, the rest hangs in rags.
func _torn(n: Node2D, on: int, ink: Color, u: float) -> void:
	if u <= 0.0:
		_banner(n, on, ink, 1.0)
		return
	_banner(n, on, ink, 26.0 / CLOTH.y)
	var at := Vector2(ARCH, SILLS[on]) + CLOTH_AT
	var sway: float = roundf(sin(_clock * 0.045 - 26 * 0.13 + on * 1.7) * (1.0 + 0.12 * on) * 0.8) * 2.0  # as _banner() at that row
	var fell := Vector2(roundf(13.0 * sin(u * 5.0)) * 2.0, roundf(75.0 * u * u) * 2.0)
	for c in 6:
		var cut: int = 26 + [5, 1, 7, 3, 9, 2][c]
		n.draw_texture_rect_region(_cloth, Rect2(at + Vector2(c * 6 + sway, 52), Vector2(6, (cut - 26) * 2)), Rect2(c * 3, 26, 3, cut - 26), ink.darkened(0.18))
		if u < 1.0:
			n.draw_texture_rect_region(_cloth, Rect2(at + Vector2(c * 6, cut * 2) + fell, Vector2(6, (CLOTH.y - cut) * 2)), Rect2(c * 3, cut, 3, CLOTH.y - cut), Color(ink.darkened(0.18), 1.0 - u * u))


func _fire(n: Node2D, foot: Vector2, room: Vector2, much: float, id: int, hue := MenuFx.EMBER) -> void:
	(n.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_clock / 3 / 20.0, 200.0))  # 20 drawings a second
	var r := Rect2(foot - Vector2(room.x / 2.0, room.y), room)
	var ink := Color(hue, clampf(much / 1.6, 0.0, 1.0))
	for k: float in [id + 8.0, float(id)]:
		n.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
				[Vector2(k, 0), Vector2(k + 0.999, 0), Vector2(k + 0.999, 1), Vector2(k, 1)])


func _draw_flames() -> void:
	(_flames.material as ShaderMaterial).set_shader_parameter("bend", _storm() * (0.3 + 0.1 * sin(_clock * 0.09)))
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = _torch(on, k)
			if much > 0.02:
				_fire(_flames, _torch_at(on, k) + Vector2(0, 8), Vector2(36, 60), 0.75 * much, k)


func _draw_bowl() -> void:
	if cam < 120.0:
		var won: float = _won()
		var m := _bowl.material as ShaderMaterial
		m.set_shader_parameter("tint", 0.95 * won)
		m.set_shader_parameter("bend", 0.2 * _storm())
		_fire(_bowl, BOWL + Vector2(0, 2), Vector2(72, 108), (0.7 if _calm else 0.7 + 0.06 * sin(_clock * 0.11)) + 0.4 * maxf(_storm(), won), 2, MenuFx.EMBER.lerp(_seats[0].colour, won))


## The roof's fire is his: 0 to 1.
func _won() -> float:
	return _part(_t, _come, _come + 20) if _kind == Kind.WON else 0.0


## What falls on the tower's outer edges from behind it: fire below, the clouds' light in the storm, the cold over them.
func _draw_edges(n: Node2D) -> void:
	var fire: float = 0.55 + (0.0 if _calm else 0.1 * sin(_clock * 0.11) + 0.07 * sin(_clock * 0.29))
	var storm := Color(0.34, 0.38, 0.44).lerp(Color(1.0, 1.1, 1.25), _sky.flash) * 0.7
	var rows: Array = [[0.0, Color(0.52, 0.64, 0.80)], [600.0, Color(0.44, 0.54, 0.68)], [1000.0, storm], [1500.0, storm], [1900.0, Color(1.0, 0.5, 0.2) * fire], [2544.0, Color(1.0, 0.5, 0.2) * fire]]
	for i in rows.size() - 1:
		var y: float = rows[i][0]
		var to: float = rows[i + 1][0]
		if to > cam and y < cam + StageView.SCREEN.y:
			n.draw_polygon([Vector2(0, y), Vector2(960, y), Vector2(960, to), Vector2(0, to)], [Color(rows[i][1], 1.0), Color(rows[i][1], 1.0), Color(rows[i + 1][1], 1.0), Color(rows[i + 1][1], 1.0)],
					[Vector2(0, y / 2544.0), Vector2(1, y / 2544.0), Vector2(1, to / 2544.0), Vector2(0, to / 2544.0)], _rims)


## The fires' light on the stones.
func _draw_glow() -> void:
	var n: Node2D = _layers[1]
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = _torch(on, k)
			MenuFx.glow(n, _torch_at(on, k) + Vector2(0, 10), Vector2(330, 300), MenuFx.EMBER, 0.2 * much)
			MenuFx.glow(n, _torch_at(on, k) + Vector2(0, -8), Vector2(90, 90), MenuFx.EMBER.lerp(MenuFx.PALE, 0.3), 0.3 * much)
			MenuFx.glow(n, Vector2(ARCH, SILLS[on] - 2.0), Vector2(190, 36), MenuFx.EMBER, 0.14 * much)
	for one in _lit():
		if one[2] > 0.4:
			MenuFx.glow(n, one[1] - Vector2(0, 46), Vector2(104, 140), MenuFx.EMBER, 0.2 * one[2])  # inside the arch
			MenuFx.glow(n, one[1] - Vector2(0, 3), Vector2(130, 30), MenuFx.EMBER, 0.3 * one[2])
	if cam < 200.0:
		MenuFx.glow(n, BOWL, Vector2(420, 300), MenuFx.EMBER.lerp(_seats[0].colour, _won()), 0.22 + 0.2 * maxf(_storm(), _won()))
	var flash: float = (_clock % 250) / 26.0  # far off, soft on the clouds and the stone
	if _storm() > 0.0 and flash < 1.0:
		MenuFx.glow(n, Vector2(860, cam + 110.0), Vector2(900, 560), Color("8fa3c4"), 0.24 * _storm() * pow(1.0 - flash, 2.0) * (0.6 + 0.4 * sin(flash * 14.0)))


## What smokes: the torches as they go out, and the burnt ledge; and the mist under the roof.
func _draw_smoke() -> void:
	if _calm:
		return
	var n: Node2D = _layers[5]
	if not DrawSize.low:
		for bank: Array in [[250.0, 0.22, 0.16], [400.0, -0.14, 0.12]]:
			if bank[0] - cam < 540.0:
				var x: float = fposmod(_clock * bank[1], MenuStorm.MIST_W)
				for at: float in [x - MenuStorm.MIST_W, x]:
					n.draw_texture_rect(MenuStorm.NEAR_MIST, Rect2(at, bank[0], MenuStorm.MIST_W, 120), false, Color(0.8, 0.88, 1.0, bank[2]))
	if _from >= 0:
		for k in 2:
			for i in 4:
				var u: float = _part(_t, OUT + 4 * k + 7 * i, OUT + 4 * k + 7 * i + 60)
				var size: float = 14.0 + 40.0 * u
				MenuFx.glow(n, _torch_at(_from, k) + Vector2(10.0 * u * sin(i * 2.0 + u * 4.0) + 12.0 * u, -70.0 * u), Vector2(size, size), Color("8a8580"), 0.3 * sin(PI * u))
	if DrawSize.low or absf(cam + 270.0 - LEDGE) > 560.0:
		return
	for i in 26:  # many wide soft ones, a few paler before them
		var u: float = fposmod(_clock / (460.0 + 13.0 * (i % 7)) + i * 0.37, 1.0)
		var size: float = 130.0 + 190.0 * u
		MenuFx.glow(n, Vector2(170.0 + fposmod(i * 173.0, 600.0) + 70.0 * u + 12.0 * sin(u * 5.0 + i), LEDGE + 150.0 - 270.0 * u), Vector2(size * 1.4, size), Color("9a8f88") if i % 2 == 0 else Color("5c5553"), 0.3 * sin(PI * u))


## Embers: off the torches, off the burning banner, from under the ledge and off the bowl.
func _draw_sparks() -> void:
	if _calm:
		return
	var n: Node2D = _layers[6]
	var few: int = 2 if DrawSize.low else 1
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = minf(_torch(on, k), 1.0)
			for i in 6 / few:
				_ember(n, _torch_at(on, k) + Vector2(0, -12), i + 7 * k, 60.0, much)
	for one in _lit():  # a few off every head that burns
		for i in 6 / few if one[2] > 0.4 else 0:
			_ember(n, one[1] + Vector2((i * 17) % 38 - 19, -34), i, 58.0, 0.8 * minf(one[2], 1.0))
	if _from >= 0:  # chips of the cracked one
		for i in 22 / few:
			var u: float = _part(_t, DIE.y, DIE.y + 16 + (i * 7) % 14)
			if u > 0.0 and u < 1.0:
				var side: float = (i * 29) % 37 - 18.0
				MenuFx.speck(n, Vector2(ARCH + side * (1.0 + 0.5 * u), SILLS[_from] - 3.0 - (20.0 + (i * 23) % 34) * (1.0 - u * u)), Color(0.42, 0.38, 0.34, 1.0 - u * u))
	if _kind != Kind.LOST:  # off the waking head: embers that rise, dust of its stone that sinks
		for i in 44 / few:
			var born: float = _come + LIGHTS + 18 + i * 0.8
			var u: float = _part(_t, born, born + 34.0 + (i * 7) % 20)
			if u > 0.0 and u < 1.0:
				var side: float = (i * 29) % 47 - 23.0
				var from := Vector2(ARCH + side, SILLS[_floor] - 16.0 - (i * 31) % 58)
				if i % 3 == 0:
					MenuFx.speck(n, from + Vector2(side * 0.5 * u, 24.0 * u * u), Color(0.5, 0.43, 0.36, 0.7 * (1.0 - u)))
				else:
					MenuFx.speck(n, from + Vector2(7.0 * sin(u * 5.0 + i) + side * 0.25 * u, -62.0 * u), Color(MenuFx.PALE.lerp(MenuFx.EMBER, minf(u * 1.6, 1.0)), sin(PI * minf(u + 0.15, 1.0))))
	if _from >= 0 and _t > BURN.x and _t < BURN.y + 50:  # the line the fire eats along, and what flies off it
		var left: float = 1.0 - _part(_t, BURN.x, BURN.y)
		var at := Vector2(ARCH, SILLS[_from]) + CLOTH_AT
		if left > 0.0:
			for x in CLOTH.x:
				MenuFx.speck(n, at + Vector2(x * 2 + 1, CLOTH.y * 2 * left - 2.0 * ((x * 7 + _clock / 3) % 3)), Color(MenuFx.EMBER.lerp(MenuFx.PALE, 0.5 * ((x * 5 + _clock / 4) % 3)), 0.9))
			MenuFx.glow(n, at + Vector2(CLOTH.x, CLOTH.y * 2 * left), Vector2(110, 80), MenuFx.EMBER, 0.35)
		for i in 26 / few:
			var born: float = BURN.x + i * (BURN.y - BURN.x) / 26.0
			var u: float = _part(_t, born, born + 44.0)
			if u > 0.0 and u < 1.0:
				var off := Vector2((i * 11) % (CLOTH.x * 2) + 26.0 * u + 7.0 * sin(u * 6.0 + i), CLOTH.y * 2 * (1.0 - _part(born, BURN.x, BURN.y)) - 76.0 * u)
				MenuFx.speck(n, at + off, Color(MenuFx.PALE.lerp(MenuFx.EMBER, u), 1.0 - u * u))
	if absf(cam + 270.0 - LEDGE) < 520.0:
		for i in 22 / few:
			_ember(n, Vector2(190.0 + fposmod(i * 211.0, 600.0), LEDGE + 120.0), i, 210.0, 0.8)
	if cam < 200.0:
		for i in (14 + int(16 * maxf(_storm(), _won()))) / few:
			_ember(n, BOWL + Vector2((i * 17) % 36 - 18, -14), i, 120.0, 1.0, MenuFx.EMBER.lerp(_seats[0].colour, _won()))


func _ember(n: Node2D, from: Vector2, i: int, high: float, much: float, hue := MenuFx.EMBER) -> void:
	var life: int = 70 + (i * 37) % 60 + int(high * 0.5)
	var u: float = float((_clock + i * 53) % life) / life
	MenuFx.speck(n, from + Vector2((i * 13) % 9 - 4 + 8.0 * sin(_clock * 0.04 + i * 2.0) * u + 18.0 * u, -high * u * (0.6 + 0.1 * (i % 5))), Color(hue.lerp(MenuFx.PALE, 1.0 - u), much * sin(PI * u)))


## The weather by the height: thin rain at the foot, mist and snow under the roof; and dust that the climb shakes loose.
func _draw_air() -> void:
	if _calm:
		return
	var n: Node2D = _layers[7]
	var few: int = 2 if DrawSize.low else 1
	for k in 70 / few:
		var a := fposmod(k * 0.618034, 1.0)
		var b := fposmod(k * 0.754878 + 0.31, 1.0)
		var y: float = fposmod(b * 560.0 + _clock * (0.8 + 0.9 * a) - cam, 560.0) - 10.0
		var seen: float = clampf((980.0 - cam - y) / 420.0, 0.0, 1.0)
		if seen > 0.0:
			MenuFx.speck(n, Vector2(fposmod(a * 1040.0 + _clock * (0.7 + 0.6 * b) + _gust * (0.8 + 0.4 * a) + 14.0 * sin(_clock * 0.015 + k), 1040.0) - 40.0, y), Color(0.86, 0.9, 0.95, seen * (0.35 + 0.45 * b)))
		y = fposmod(b * 580.0 + _clock * (9.0 + 3.0 * a) - cam, 580.0) - 20.0
		seen = clampf((cam + y - 1560.0) / 300.0, 0.0, 1.0)
		if seen > 0.0:
			var x: float = fposmod(a * 1040.0 - _clock * 1.6, 1040.0) - 40.0
			n.draw_line(Vector2(x, y), Vector2(x - 2.0, y + 12.0), Color(0.72, 0.76, 0.84, seen * (0.08 + 0.1 * b)), 1.0)
	if _from >= 0:
		for i in 30 / few:
			var u: float = _part(_t, CLIMB + i, CLIMB + i + 50)
			if u > 0.0 and u < 1.0:
				MenuFx.speck(n, Vector2(180.0 + fposmod(i * 197.0, 600.0) + 4.0 * sin(i + u * 5.0), fposmod(i * 83.0, 380.0) + 190.0 * u * u), Color(0.66, 0.56, 0.48, 0.6 * (1.0 - u)))


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if key != null and key.physical_keycode == KEY_F11:
		return  # full screen, main.gd's
	if key == null and pad == null and not event is InputEventMouseButton:
		return
	Menu.saw(event)
	var mine: bool = pad == null or pad.device in InputReader.seats  # a new pad's first press goes on to main.gd, which seats it
	if mine:
		get_viewport().set_input_as_handled()
	if _kind != Kind.WON and (Menu.is_back(event) or (pad != null and pad.button_index == JOY_BUTTON_BACK)):
		get_viewport().set_input_as_handled()
		back.emit()
	elif _t < _come and not _fast and _come > 100:
		_fast = true
	elif mine:
		_ribbon.light()
		_go()
	else:
		_go()  # still open while main.gd takes the press, so a Start does not also pause
