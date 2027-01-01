class_name TowerScreen
extends CanvasLayer
## Conquest's tower, before each of its fights (view/ladder.gd): an old keep with an arch for every foe, one over the other. The
## beaten one's torches go out, his banner burns and the player's own unrolls there; the eye climbs to the next arch, its torches
## catch and the next foe stands in their light, his name on the wall. Any press hurries the climb, one more begins the fight, and
## so does WAIT; Esc leaves. It stands in the versus splash's place (view/main.gd): the next map and fighters are read under it.
## The painting stands still and only the eye travels; on it move torches, banners, sparks and smoke at the burnt ledge, mist, snow and rain.

signal done
signal back

const TOWER: Texture2D = preload("res://art/ui/tower/tower.png")  # two view px a dot, as the two below
const BANNER: Texture2D = preload("res://art/ui/tower/banner.png")  # the cloth in grey, and beside it its gold seams
const TORCH: Texture2D = preload("res://art/ui/tower/torch.png")
const SILLS: Array[float] = [2397.0, 2249.0, 2100.0, 1951.0, 1802.0, 1653.0, 1505.0, 1230.0, 1080.0, 931.0, 782.0, 633.0, 484.0, 335.0]  # the floors a foe stands on, the lowest first: px of the painting
const ARCH := 634.0  # the arches' middle
const EYE := 372.0  # the row of the screen his floor comes to
const LEDGE := 1290.0  # the burnt ledge between the two halves
const BOWL := Vector2(481, 92)  # the fire on the roof
const TORCHES: Array[float] = [-80.0, 82.0]  # beside the arch's middle
const TORCH_UP := 74.0  # their heads over the floor
const CLOTH := Vector2i(18, 52)  # a banner, dots
const CLOTH_AT := Vector2(108, -128)  # its head, from his floor
const WALL := 190.0  # the words stand on the bare wall

const OUT := 10  # ticks: the beaten one's torches go out
const SINK := Vector2i(16, 48)  # he goes back into the dark
const BURN := Vector2i(14, 46)  # his banner burns from its foot
const UNROLL := Vector2i(44, 66)  # the player's comes down in its place
const CLIMB := 62  # the eye sets off
const FLOOR := 72  # ticks to the next floor
const PAST_LEDGE := 104  # the longer way over the ledge
const FAST := 6  # so many times quicker after a press
const WORDS := 26  # ticks after the eye has come: the words are there and the ribbon goes across
const WAIT := 360  # and the fight begins by itself

var wait := Ticker.new(Vector2(StageView.SCREEN.x / 2.0, 488.0))  # while the fighters are still being read (view/main.gd)
var cam := 0.0  # the painting's row at the screen's head
var _floor := 0
var _from := -1  # the beaten foe's floor; -1: the run begins here
var _come := 8  # the tick the eye is there
var _t := 0
var _clock := 0  # what flickers and drifts: not hurried by a press
var _fast := false
var _seats: Array[Dictionary] = []
var _calm := Transition.reduced
var _world := Node2D.new()
var _foe: FramePlayer
var _beaten: FramePlayer = null
var _bursts := MenuFx.Bursts.new()
var _words := Node2D.new()
var _ribbon := MenuFx.Ribbon.new(Rect2(WALL - 16.0, 402, 300, 42), "FIGHT")
var _flames := Node2D.new()
var _bowl := Node2D.new()
var _layers: Array[Node2D] = []


## `seats`: the player's and the foe's, as VersusScreen has them; `at` the fight, from 0; `beaten` the foe before him, "": the climb begins here.
func _init(stage_id: String, seats: Array[Dictionary], at: int, beaten := "") -> void:
	layer = 10
	_seats = seats
	_floor = mini(at, SILLS.size() - 1)  # shortcut: a foe too many stands on the last floor, paint another when the roster has one
	if beaten != "" and _floor > 0:
		_from = _floor - 1
		_come = CLIMB + (PAST_LEDGE if SILLS[_from] - SILLS[_floor] > 200.0 else FLOOR)
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	_world.material = sharp
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_world.draw.connect(func() -> void: _world.draw_texture_rect(TOWER, Rect2(Vector2.ZERO, TOWER.get_size() * 2.0), false))
	add_child(_world)
	var lit := MenuFx.additive()
	_layer(_draw_things, sharp, _world)
	_layer(_draw_glow, lit, _world)
	if _from >= 0:
		_beaten = _man(beaten, _from)
	_foe = _man(seats[1].fighter, _floor)
	_foe.set_alt(seats[1].get("alt", {}))
	for fire: Array in [[_flames, Vector2(18, 30), _draw_flames], [_bowl, Vector2(36, 54), _draw_bowl]]:
		var burning := ShaderMaterial.new()
		burning.shader = Transition.shader(CampFire.FLAMES)
		burning.set_shader_parameter("dots", fire[1])
		_layer(fire[2], burning, _world, fire[0])
	_layer(_draw_smoke, null, _world)
	_layer(_draw_sparks, lit, _world)
	_world.add_child(_bursts)
	_layer(_draw_air, null, self)
	add_child(CloseView.word("CONQUEST", 36, "metal", MapScreen.LABEL_X, 61.0))
	var name: String = FighterSelect.shown(seats[1].fighter).to_upper()
	var size := 46
	while CloseView.wide(name, size) > 350.0:
		size -= 1
	_words.add_child(CloseView.word("%d OF %d" % [at + 1, maxi(Ladder.foes.size(), at + 1)], 24, "metal", WALL, 196.0))
	_words.add_child(CloseView.word(name, size, "cream", WALL, 246.0))
	var rows: Array = [[String(StageView.info(stage_id).get("name", stage_id)), ""], ["Time", Records.clock(Ladder.frames)], ["Stocks lost", str(Ladder.lost)], ["KOs", str(Ladder.kos)]]
	_words.draw.connect(func() -> void:
		CloseView.edge(_words, WALL, WALL + CloseView.wide(name, size) + 14.0, 256.0)
		for i in rows.size():
			var y: float = 272.0 if i == 0 else 292.0 + 22.0 * i
			CloseView.say(_words, WALL, y, rows[i][0], CloseView.QUIET if i > 0 else Tempest.PLAQUE_INK)
			CloseView.say(_words, WALL + 136.0, y, rows[i][1], Tempest.CREAM))
	_words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_words)
	add_child(_ribbon)
	var foot := Node2D.new()
	foot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	foot.draw.connect(func() -> void: CloseView.hints(foot, 920.0, 515.0, "Leave", 0.0, "Fight"))
	add_child(foot)
	_layers.append(foot)
	wait.centred = true
	add_child(wait)
	_show()


func _layer(draw: Callable, mat: Material, on: Node, n := Node2D.new()) -> void:
	n.material = mat
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(draw)
	on.add_child(n)
	_layers.append(n)


func _man(fighter: String, on: int) -> FramePlayer:
	var f := MenuStorm.man(_world, fighter, ARCH, true)
	f.position.y = SILLS[on]
	return f


## Where the eye stands for a floor.
static func eye(on: int) -> float:
	return clampf(SILLS[on] - EYE, 0.0, TOWER.get_height() * 2.0 - StageView.SCREEN.y)


## How far tick `t` is from a to b, 0 to 1.
static func _part(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	_clock += 1
	if _t > 0 or not is_instance_valid(Transition.current) or Transition.current.shot == null:  # the breeze from the last screen first
		for _n in FAST if _fast and _t < _come else 1:
			_step()
	_show()
	if _t >= _come + WORDS + WAIT:
		done.emit()


func _step() -> void:
	_t += 1
	if _from >= 0:
		match _t:
			OUT:
				Sfx.ui("whiff_light_1", -8.0)
				Sfx.ui("thump_0", -3.0)
			UNROLL.x:
				Sfx.ui("whiff_heavy_1", -8.0)
			CLIMB:
				Sfx.ui("storm_drift", -14.0 + 0.8 * _floor)  # the wind grows with the height
	if _t == _come - 8 or _t == _come:
		Sfx.ui(CampSound.FILE % "camp_whoosh" if ResourceLoader.exists(CampSound.FILE % "camp_whoosh") else "whiff_light_2", -6.0)
	if _t == _come + 10:
		_bursts.add("land", Vector2(ARCH, SILLS[_floor] - 6.0), MenuFx.DUST)
		Sfx.ui("land_1", -6.0)
	_ribbon.on = _t >= _come + WORDS


func _show() -> void:
	var to: float = eye(_floor)
	if _from >= 0:
		var u: float = Transition.smooth(pow(_part(_t, CLIMB, _come), 0.85))
		if _calm:  # no travel: one floor fades into the other
			u = float(_t >= (CLIMB + _come) / 2)
			var dim: float = 1.0 - sin(PI * _part(_t, CLIMB, _come))
			_world.modulate = Color(dim, dim, dim)
		to = lerpf(eye(_from), to, u)
		var gone: float = 1.0 - _part(_t, SINK.x, SINK.y)
		_beaten.modulate = Color(gone, gone, gone, minf(gone * 2.0, 1.0))
		_beaten.visible = gone > 0.0
		_beaten.play("lose" if _beaten.anims.has("lose") else Poses.stand(_beaten), _t)
	cam = roundf(to)
	_world.position.y = -cam
	var seen: float = _part(_t, _come - 2, _come + 24)  # out of the dark
	_foe.modulate = Color(seen, seen, seen, minf(seen * 3.0, 1.0))
	Poses.answer(_foe, _t - _come - 30, _clock)
	_words.modulate.a = _part(_t, _come + 4, _come + WORDS)
	_words.visible = _words.modulate.a > 0.0
	for n in _layers:
		n.queue_redraw()


## How bright a floor's torch k burns.
func _torch(on: int, k: int) -> float:
	var much := 0.0
	if on == _floor:
		much = _part(_t, _come - 8 + 8 * k, _come + 8 * k + 6)
		much += 0.5 * sin(PI * _part(_t, _come - 8 + 8 * k, _come + 16 + 8 * k))  # it flares as it catches
	elif on == _from:
		much = 1.0 - _part(_t, OUT + 4 * k, OUT + 10 + 4 * k)
	return much * (1.0 if _calm else 1.0 + 0.07 * sin(_clock * 0.13 + k * 2.1) + 0.05 * sin(_clock * 0.31 + k * 5.0))


func _torch_at(on: int, k: int) -> Vector2:
	return Vector2(ARCH + TORCHES[k], SILLS[on] - TORCH_UP)


func _on_screen(on: int) -> bool:
	return SILLS[on] > cam - 20.0 and SILLS[on] < cam + 690.0


## Torches and banners.
func _draw_things() -> void:
	var n: Node2D = _layers[0]
	for on in SILLS.size():
		if not _on_screen(on):
			continue
		for k in 2:
			n.draw_texture_rect(TORCH, Rect2(_torch_at(on, k) - Vector2(9, 0), Vector2(-18 if k == 0 else 18, 40)), false)
		if on == _from:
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
		n.draw_texture_rect_region(BANNER, to, Rect2(0, r, CLOTH.x, 1), ink.darkened(0.18))
		n.draw_texture_rect_region(BANNER, to, Rect2(CLOTH.x, r, CLOTH.x, 1), Color(0.8, 0.8, 0.8))


func _fire(n: Node2D, foot: Vector2, room: Vector2, much: float, id: int) -> void:
	(n.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_clock / 3 / 20.0, 200.0))  # 20 drawings a second
	var r := Rect2(foot - Vector2(room.x / 2.0, room.y), room)
	var ink := Color(MenuFx.EMBER, clampf(much / 1.6, 0.0, 1.0))
	for k: float in [id + 8.0, float(id)]:
		n.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
				[Vector2(k, 0), Vector2(k + 0.999, 0), Vector2(k + 0.999, 1), Vector2(k, 1)])


func _draw_flames() -> void:
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = _torch(on, k)
			if much > 0.02:
				_fire(_flames, _torch_at(on, k) + Vector2(0, 8), Vector2(36, 60), 0.75 * much, k)


func _draw_bowl() -> void:
	if cam < 120.0:
		_fire(_bowl, BOWL + Vector2(0, 2), Vector2(72, 108), 0.7 if _calm else 0.7 + 0.06 * sin(_clock * 0.11), 2)


## The fires' light on the stones.
func _draw_glow() -> void:
	var n: Node2D = _layers[1]
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = _torch(on, k)
			MenuFx.glow(n, _torch_at(on, k) + Vector2(0, 10), Vector2(330, 300), MenuFx.EMBER, 0.2 * much)
			MenuFx.glow(n, _torch_at(on, k) + Vector2(0, -8), Vector2(90, 90), MenuFx.EMBER.lerp(MenuFx.PALE, 0.3), 0.3 * much)
			MenuFx.glow(n, Vector2(ARCH, SILLS[on] - 2.0), Vector2(190, 36), MenuFx.EMBER, 0.14 * much)
	if cam < 200.0:
		MenuFx.glow(n, BOWL, Vector2(420, 300), MenuFx.EMBER, 0.22)


## What smokes: the torches as they go out, and the burnt ledge.
func _draw_smoke() -> void:
	if _calm:
		return
	var n: Node2D = _layers[4]
	if _from >= 0:
		for k in 2:
			for i in 4:
				var u: float = _part(_t, OUT + 4 * k + 7 * i, OUT + 4 * k + 7 * i + 60)
				var size: float = 14.0 + 40.0 * u
				MenuFx.glow(n, _torch_at(_from, k) + Vector2(10.0 * u * sin(i * 2.0 + u * 4.0) + 12.0 * u, -70.0 * u), Vector2(size, size), Color("8a8580"), 0.3 * sin(PI * u))
	if DrawSize.low or absf(cam + 270.0 - LEDGE) > 560.0:
		return
	for i in 9:
		var u: float = fposmod(_clock / 420.0 + i * 0.37, 1.0)
		var size: float = 90.0 + 130.0 * u
		MenuFx.glow(n, Vector2(210.0 + fposmod(i * 173.0, 560.0) + 60.0 * u, LEDGE + 130.0 - 230.0 * u), Vector2(size * 1.3, size), Color("4a4441"), 0.2 * sin(PI * u))


## Embers: off the torches, off the burning banner, from under the ledge and off the bowl.
func _draw_sparks() -> void:
	if _calm:
		return
	var n: Node2D = _layers[5]
	var few: int = 2 if DrawSize.low else 1
	for on: int in [_from, _floor]:
		for k in 2 if on >= 0 else 0:
			var much: float = minf(_torch(on, k), 1.0)
			for i in 6 / few:
				_ember(n, _torch_at(on, k) + Vector2(0, -12), i + 7 * k, 60.0, much)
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
		for i in 14 / few:
			_ember(n, BOWL + Vector2((i * 17) % 36 - 18, -14), i, 120.0, 1.0)


func _ember(n: Node2D, from: Vector2, i: int, high: float, much: float) -> void:
	var life: int = 70 + (i * 37) % 60 + int(high * 0.5)
	var u: float = float((_clock + i * 53) % life) / life
	MenuFx.speck(n, from + Vector2((i * 13) % 9 - 4 + 8.0 * sin(_clock * 0.04 + i * 2.0) * u + 18.0 * u, -high * u * (0.6 + 0.1 * (i % 5))), Color(MenuFx.EMBER.lerp(MenuFx.PALE, 1.0 - u), much * sin(PI * u)))


## The weather by the height: thin rain at the foot, mist and snow under the roof; and dust that the climb shakes loose.
func _draw_air() -> void:
	if _calm:
		return
	var n: Node2D = _layers[6]
	var few: int = 2 if DrawSize.low else 1
	for k in 70 / few:
		var a := fposmod(k * 0.618034, 1.0)
		var b := fposmod(k * 0.754878 + 0.31, 1.0)
		var y: float = fposmod(b * 560.0 + _clock * (0.8 + 0.9 * a) - cam, 560.0) - 10.0
		var seen: float = clampf((980.0 - cam - y) / 420.0, 0.0, 1.0)
		if seen > 0.0:
			MenuFx.speck(n, Vector2(fposmod(a * 1040.0 + _clock * (0.7 + 0.6 * b) + 14.0 * sin(_clock * 0.015 + k), 1040.0) - 40.0, y), Color(0.86, 0.9, 0.95, seen * (0.35 + 0.45 * b)))
		y = fposmod(b * 580.0 + _clock * (9.0 + 3.0 * a) - cam, 580.0) - 20.0
		seen = clampf((cam + y - 1560.0) / 300.0, 0.0, 1.0)
		if seen > 0.0:
			var x: float = fposmod(a * 1040.0 - _clock * 1.6, 1040.0) - 40.0
			n.draw_line(Vector2(x, y), Vector2(x - 2.0, y + 12.0), Color(0.72, 0.76, 0.84, seen * (0.08 + 0.1 * b)), 1.0)
	if not DrawSize.low:
		for bank: Array in [[250.0, 0.22, 0.16], [400.0, -0.14, 0.12]]:
			if bank[0] - cam < 540.0:
				var x: float = fposmod(_clock * bank[1], MenuStorm.MIST_W)
				for at: float in [x - MenuStorm.MIST_W, x]:
					n.draw_texture_rect(MenuStorm.NEAR_MIST, Rect2(at, bank[0] - cam, MenuStorm.MIST_W, 120), false, Color(0.8, 0.88, 1.0, bank[2]))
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
	if Menu.is_back(event) or (pad != null and pad.button_index == JOY_BUTTON_BACK):
		get_viewport().set_input_as_handled()
		back.emit()
	elif _t < _come and not _fast and _from >= 0:
		_fast = true
	elif mine:
		_ribbon.light()
		done.emit()
	else:
		done.emit.call_deferred()  # still open while main.gd takes the press, so a Start does not also pause
