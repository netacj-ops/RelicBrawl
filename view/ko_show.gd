class_name KoShow
extends Node2D
## The knockouts that are more than a burst at the line, by a "ko" event's `show` (tag()): STAR, he is flung away
## in a curve into the distance, behind the map's skyline where it has one, and glints out; SCREEN, he flies at the screen, sticks, slides down it, then the
## burst from below; LIE, out of HP on his last life he drops, lies there and bursts. main.gd owns one.
## Each is one whole drawing of his own moved and sized, over the sim's frame count. STAR and SCREEN end within
## Fighter.RESPAWN_GONE, so the respawn is no later and nobody gains by the dice. View only: the sim knows nothing of it.

enum Show { BLAST, STAR, SCREEN, LIE }
const FAST := 3210  # 6 u a frame: launched over the top faster than this, always the burst (ours; Smash's limit was not found)
const LAST := 300  # and in a clock's last 5 seconds

static var on := true  # the one switch: false, every KO is the burst as before

const STAR_FLIGHT := 46  # frames he flies, then nothing for STAR_REST, then the glint: all begun before he is back
const STAR_REST := 5
const STAR_FROM := 2.1  # his size as he comes back over the top, near still, and as he is gone
const STAR_TO := 0.15
const STAR_Y := 0.24  # how far down the view he ends with no skyline to go behind: in the sky, clear of the floor
const STAR_REACH := 0.28  # how far across the view he likes to fly
const STAR_NEAR := 0.55  # the share of the flight he is still this side of the skyline
const HAZE := 0.7  # how much of the map's light lies over him at the end
const TRAIL := 11  # frames of air trail behind him
const POSE_TICKS := 3
## The drawings he turns through on the way, one every POSE_TICKS: [anim, its drawings].
const STAR_POSES := {
	"knight": [["tumble", [0, 1, 2, 3, 4, 5]], ["hurt_heavy", [0, 2, 3, 4]], ["hurt_spike", [0, 1]], ["tumble", [4, 5, 6, 0]]],
	"chief": [["tumble", [0, 1, 2, 3, 4, 5, 6, 7, 8]], ["double_jump", [1, 2, 3, 4, 5, 6, 7]]],
	"huscarl": [["tumble", [0, 1, 2, 3, 4, 5, 6, 7]], ["hurt_air", [1, 2]], ["hurt_spike", [1, 2]], ["tumble", [5, 6, 7, 8]]],
	"shinobi": [["tumble", [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]], ["double_jump", [1, 2, 3, 4, 5]], ["hurt_air", [0, 1, 2]], ["hurt_spike", [0, 1, 2]]],
	"monk": [["tumble", [0, 1, 2, 3, 4]], ["thrown", [0]], ["hurt_spike", [0, 1, 2]], ["hurt_air", [3]], ["tumble", [4, 0, 1, 2, 3, 4]]],
	"medjay": [["tumble", [0, 1, 2, 3]], ["hurt_air", [0, 1]], ["hurt_spike", [0, 1]], ["tumble", [2, 3]]],
	"jaguar": [["tumble", [0, 1, 2, 3, 4, 5]], ["double_jump", [1, 2, 3, 4, 5, 6]], ["hurt_air", [0, 1]], ["tumble", [2, 3, 4]]],
	"celtic_champion": [["tumble", [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]], ["double_jump", [1, 2, 3, 4, 5, 6]]],
	"pirate": [["tumble", [0, 1, 2, 3, 4, 5]], ["hurt_spike", [0, 1]], ["tumble", [1, 2, 3, 4, 5]]],
}
## What stands far off on each map's plate (art/stages/<id>/far.png), its top edge as [x, y] in art px: he goes behind it.
## Read off the plates by eye; a new plate needs new ones. None in view: he ends in the sky.
const RIDGES := {
	"castle": [[[720, 243], [740, 188], [800, 173], [840, 123], [870, 91], [910, 123], [940, 173], [1005, 198], [1040, 238]]],
	"causeway": [[[883, 192], [889, 69], [932, 99], [983, 105], [1035, 66], [1045, 192]]],
	"citadel": [[[435, 310], [486, 258], [533, 310]], [[752, 240], [817, 202], [910, 165], [1003, 113], [1120, 43]]],
	"cloudstep": [[[-65, 138], [10, 81], [75, 128], [80, 218]], [[790, 268], [795, 188], [850, 188], [880, 88], [912, 48], [945, 88], [950, 198]]],
	"colosseum": [[[-160, -65], [-60, 20], [60, 95], [140, 125], [180, 188], [200, 145], [320, 175], [480, 203], [580, 188], [700, 165], [790, 145], [800, 122], [900, 110], [1040, 5], [1120, -78]]],
	"fjord": [[[-160, 90], [-110, 88], [-60, 165], [30, 175], [55, 275], [130, 300]], [[530, 265], [540, 200], [578, 145], [615, 190], [650, 220], [712, 228], [716, 270], [850, 345]]],
	"hotgates": [[[-30, -82], [25, -72], [75, -12], [130, 83], [215, 88], [250, 178], [310, 183], [340, 288]]],
	"montsaintmichel": [[[590, 330], [680, 285], [705, 185], [780, 145], [833, 35], [845, 110], [935, 165], [950, 235], [1010, 250], [1100, 300]]],
	"oldstones": [[[378, 348], [388, 218], [418, 213], [425, 348]], [[-160, 173], [10, 238], [70, 238], [170, 253]]],
	"pyramid": [[[330, 156], [400, 128], [440, 102], [495, 78], [540, 98], [600, 118], [670, 128]], [[800, 120], [860, 90], [920, 54], [960, 18]]],
	"quay": [[[966, 248], [1006, 247], [1046, 248]]],
	"steppe": [[[-224, 234], [-40, 236], [134, 264], [390, 280], [492, 295]], [[830, 275], [896, 225], [953, 275]]],
	"harlech": [[[715, 285], [760, 235], [812, 175], [824, 100], [918, 100], [922, 84], [940, 84], [960, 80]]],
	"hohenwerfen": [[[0, 208], [30, 180], [32, 122], [62, 120], [64, 90], [95, 90], [97, 120], [140, 124], [152, 118], [165, 190], [185, 250], [200, 300]]],
	"grove": [[[442, 180], [446, 130], [470, 106], [505, 108], [515, 160]], [[626, 200], [632, 90], [650, 80], [680, 100], [690, 200]]],
	"swamp": [[[630, 210], [635, 119], [690, 125], [743, 100], [764, 212]]],
	"temple": [[[620, 378], [645, 145], [740, 148], [780, 191], [945, 193], [960, 260]]],
}
const SCREEN_IN := 16  # frames toward the screen, stuck to it, down it
const SCREEN_HOLD := 12
const SCREEN_DOWN := 24
const SCREEN_SIZE := 4.6  # near three quarters of the screen's height
const SCREEN_SIZE_MANY := 2.8  # two or more others still fight: under half of it
const SCREEN_ROOM := 0.24  # and only in a gap this wide between two of them, a share of the view's width: he covers nobody
const SCREEN_Y := 0.44
const SCREEN_Y_MANY := 0.26  # and over their heads, his arms and legs spread wider than the gap
const LIE_LONG := 100  # frames from the last blow to his burst
const DROP := 0.2  # world px a frame a frame: his drop to the floor
## His one drawing flat against the glass, seen from the front: packed by tools/art/ko_glass.py.
const GLASS := "res://art/fx/ko_glass/%s.png"
const GLASS_RIM := 0.3  # how much of the map's light edge it keeps: made for a small fighter, whole it is a pale outline here
const GLASS_SIZE := 1.14  # the root of its width x height, to his own height: all fill the glass alike, whatever the picture
## Without one, his most spread drawing from the fight, seen from the side: [anim, game frame].
const SPLAT := {"knight": ["hurt_heavy", 999], "chief": ["shield_break", 12],
	"huscarl": ["ko", 0], "monk": ["ko", 0]}
const LIES := {"monk": "lying"}  # else his "down_wait"

## Its own sounds (Sfx.OWN, show_<slot>; not in git, without them the older ones play), dB, and how far the KO's shared ones go under them.
const SOUND_DB := {"show_rush": 3.0, "show_glass": 8.5, "show_splash": 4.5, "show_slide": 1.0, "show_away": 0.0, "show_far": 7.5}
const UNDER_DB := -6.0

var fx: Effects
var camera: FightCamera
var _glass := {}  # fighter -> his GLASS, read before the fight
var _shows: Array[Dictionary] = []  # {show, who, name, f: the KO's frame, node, face, at: the event's world px, x: a share of the view, size, floor, tier, done}


## Marks this step's KOs with how they are shown, before anyone hears them. Off: nothing is marked, every KO is the burst.
static func tag(events: Array[Dictionary], sim: Sim) -> void:
	if on:
		for e in events:
			if e.type == "ko" and not e.has("cut"):  # another show has that one
				e["show"] = kind(e, sim)


## How a KO is shown: over the top one in three each, from the match's seed, the KO's frame and his number, never a free
## die, so both online players and a replay see the same. Read from that frame, not from now: online a KO comes late.
static func kind(e: Dictionary, sim: Sim) -> Show:
	var f: int = int(e.get("f", sim.frame - 1))
	if e.line is String:  # out of HP
		return Show.LIE if int(e.lives) <= 0 else Show.BLAST
	if int(e.line) != Sim.Line.TOP or sim.rules.sudden or -int(e.dy) > FAST or (sim.time_frames > 0 and sim.time_frames - f <= LAST):
		return Show.BLAST
	var sides := {}  # who was still in after that frame: the match's last KO is the burst
	for i in sim.fighters.size():
		if sim.fighters[i].lives > 0 or sim.fighters[i].out_frame > f:
			sides[sim._side(i)] = true
	if sides.size() < 2:
		return Show.BLAST
	var dice := Rng.new(sim.rng.state ^ (f * 7919) ^ ((int(e.player) + 1) * 104729))  # its own: the match's is only read
	for _k in 3:  # near seeds start alike
		dice.next_u32()
	return dice.range_int(Show.BLAST, Show.SCREEN) as Show


## True when this KO is shown here and not as the burst.
static func takes(e: Dictionary) -> bool:
	return on and int(e.get("show", 0)) != Show.BLAST


func clear() -> void:
	for s in _shows:
		_free(s)
	_shows.clear()
	queue_redraw()


## The glass drawings of the fight's fighters, read before it starts: none loads mid-fight.
func warm(names: PackedStringArray) -> void:
	_glass.clear()
	for who in names:
		if ResourceLoader.exists(GLASS % who):
			_glass[who] = preload("res://view/_probe.gd").got(GLASS % who)


func _free(s: Dictionary) -> void:
	s.node.queue_free()
	if s.has("glass"):
		s.glass.queue_free()


## Once a sim step, after Effects.step(): this step's events (online a KO comes once confirmed, its own frame in `f`:
## the show starts where it would be by now). dress(i, node) gives the node fighter i's light and colours.
func _t_heard(events: Array[Dictionary], sim: Sim, dress: Callable) -> void:
	for e in events:
		if e.type == "ko" and takes(e):
			_start(e, sim, dress)
	for s in _shows:
		_sounds(s, sim)
	for s in _shows.filter(func(d: Dictionary) -> bool: return sim.frame - int(d.f) > (LIE_LONG if d.show == Show.LIE else Fighter.RESPAWN_GONE)):
		_free(s)
		_shows.erase(s)
		queue_redraw()


func _t__start(e: Dictionary, sim: Sim, dress: Callable) -> void:
	var who: int = int(e.player)
	var at := Vector2(float(e.x), float(e.y)) / Fighter.SUB
	var s := {show = int(e.show), who = who, name = fx._kind(who), f = int(e.get("f", sim.frame - 1)), at = at, done = 0,
		x = clampf((at.x - fx.view.position.x) / fx.view.size.x, 0.1, 0.9), size = SCREEN_SIZE, y = SCREEN_Y, floor = INF,
		face = -1.0 if int(e.get("dx", 0)) > 0 else 1.0, layers = Sfx.ko_layers(sim.fighters, who)}
	if s.show == Show.SCREEN and _shows.any(func(d: Dictionary) -> bool: return d.show == Show.SCREEN):
		s.show = Show.STAR  # one at a time
	if s.show == Show.SCREEN:
		var others: Array[float] = []
		var soon: Rect2 = camera.framing(sim)  # the camera closes in while he comes
		for i in sim.fighters.size():
			if i != who and FightCamera._shown(sim, i):
				others.append((sim.fighters[i].x / float(Fighter.SUB) - soon.position.x) / soon.size.x)
		s.x = spot(others)
		if others.size() >= 2:
			s.size = SCREEN_SIZE_MANY
			s.y = SCREEN_Y_MANY
		if s.x < 0.0:
			s.show = Show.STAR
			s.x = clampf((at.x - fx.view.position.x) / fx.view.size.x, 0.1, 0.9)
	elif s.show == Show.LIE:
		var g: int = sim.stage.landing(int(e.x), int(e.y), 1 << 30)
		if g >= 0:
			s.floor = sim.stage.surface_y(g) / float(Fighter.SUB)
	if s.show == Show.STAR:
		var goal := behind(fx.ground, s.x, camera.framing(sim))
		s.merge({goal = goal, to = float(s.x) + (STAR_REACH if float(s.x) < 0.5 else -STAR_REACH)})
	s.node = FramePlayer.new(s.name)
	dress.call(who, s.node)
	s.node.z_index = 0 if s.show == Show.STAR else (Doll.Z_SPAN if s.show == Show.LIE else fx.z_index + 1)  # behind the fighters, among them, before everything but the HUD
	add_child(s.node)
	if s.show == Show.SCREEN and _glass.has(s.name):
		s.glass = _flat(_glass[s.name], s.node)
		var half: float = s.glass.texture.get_width() * _texel(s.glass.texture) * float(s.size) / 960.0 / 2.0  # of the view: 480 world px are 960 art px
		s.x = clampf(s.x, half, 1.0 - half)  # both hands on the screen
		add_child(s.glass)
	_shows.append(s)


## `tex`, a GLASS, in the light and colours `node` is dressed in.
static func _flat(tex: Texture2D, node: FramePlayer) -> Sprite2D:
	var flat := Sprite2D.new()
	flat.texture = tex
	flat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if node.body.material != null else CanvasItem.TEXTURE_FILTER_NEAREST  # as set_light() has it
	flat.modulate = node.modulate
	flat.z_index = node.z_index
	flat.visible = false
	if node.body.material is ShaderMaterial:
		flat.material = node.body.material.duplicate()
		flat.material.set_shader_parameter("ground", tex.get_size() * Vector2(0.5, 1.0))
		flat.material.set_shader_parameter("zoom", _texel(tex))
		var rim: Variant = flat.material.get_shader_parameter("rim_strength")
		flat.material.set_shader_parameter("rim_strength", GLASS_RIM * (float(rim) if rim != null else 0.0))
	return flat


## Art px a texel of `tex` is at size 1.
static func _texel(tex: Texture2D) -> float:
	return Fighter.HEIGHT_PX * 2.0 * GLASS_SIZE / sqrt(tex.get_width() * tex.get_height())


## Where he may hit the screen, a share of the view's width: with one other the side away from him, with more
## the middle of the widest gap between two of them (the edges are where the camera frames them); -1: no gap is wide enough.
static func spot(others: Array[float]) -> float:
	if others.is_empty():
		return 0.5
	if others.size() == 1:
		return 0.8 if others[0] < 0.5 else 0.2
	others.sort()
	var best := -1.0
	var room: float = SCREEN_ROOM
	for k in others.size() - 1:
		if others[k + 1] - others[k] >= room:
			room = others[k + 1] - others[k]
			best = (others[k] + others[k + 1]) / 2.0
	return best


## The cues, each once, as its frame comes: [frame, what].
func _sounds(s: Dictionary, sim: Sim) -> void:
	var cues: Array = [[0, "leave"], [STAR_FLIGHT + STAR_REST, "glint"]]
	if s.show == Show.SCREEN:
		cues = [[0, "leave"], [SCREEN_IN, "splat"], [SCREEN_IN + 2, "show_splash"], [SCREEN_IN + SCREEN_HOLD, "show_slide"], [SCREEN_IN + SCREEN_HOLD + SCREEN_DOWN - 6, "burst"]]
	elif s.show == Show.LIE:
		cues = [[0, "leave"], [_drop_time(s), "fall"], [LIE_LONG, "burst"]]
	while s.done < cues.size() and sim.frame - int(s.f) >= int(cues[s.done][0]):
		var what: String = cues[s.done][1]
		s.done += 1
		var at: Vector2 = s.at
		var under: float = UNDER_DB if _has(s) else 0.0
		match what:
			"leave":
				fx._play("ko", under, s.who, at)
				if _has(s):
					_own("show_rush" if s.show == Show.SCREEN else "show_away", s.who, at)
				elif s.show != Show.LIE:
					fx._play("whiff_heavy", 4.0, s.who, at)
				_layers(s, ["ko_crowd", "ko_horn"], at, under)
			"glint":
				at = _in_view(_star_end(s)) - Vector2(0.0, 3.0)  # over the edge he went behind
				if fx._sheet("shield_twinkle", at):
					fx._fx[-1].scale = 3.0  # alone in the sky it is lost at its own size
					fx._fx[-1].edge = true
					if not _has(s):
						_layers(s, ["ko_chime"], at)
				if _has(s):
					_own("show_far", s.who, at)
			"splat":
				at = _in_view(Vector2(s.x, s.y))
				_own("show_glass", s.who, at)
				fx._play("body_fall", 1.0 if _has(s) else 5.0, s.who, at, 0.8)  # his own: mail, or cloth and leather
				if not _has(s):
					fx._play("thump", 2.0, s.who, at)
				fx._shake(Effects.SHAKE_KO, Vector2.DOWN, -1)
			"show_splash", "show_slide":
				_own(what, s.who, _in_view(Vector2(s.x, s.y)))
			"fall":
				if s.floor < INF:
					fx._play("body_fall", -2.5, s.who, at)
			"burst":
				var below: bool = s.show == Show.SCREEN or s.floor == INF
				at = _in_view(Vector2(s.x, 1.0)) if below else Vector2(at.x, s.floor - Fighter.HEIGHT_PX / 4.0)
				_layers(s, ["ko_boom", "ko_chime"], at, under)
				fx.ko_burst(at, s.who, Vector2.UP if below else Vector2.ZERO)  # lying: out of his body, not a body's height over it


## Whether this one's own sounds are there.
func _has(s: Dictionary) -> bool:
	return fx.sound.takes.has({Show.SCREEN: "show_glass", Show.STAR: "show_far"}.get(s.show, ""))


func _own(slot: String, who: int, at: Vector2) -> void:
	fx._play(slot, SOUND_DB[slot], who, at)


## The KO's layers (Sfx.ko_layers) whose slots begin so, `db` over their own level.
func _layers(s: Dictionary, which: Array, at: Vector2, db := 0.0) -> void:
	if not Sfx.KO_HYPE:
		return
	for layer: Array in s.layers:
		if which.any(func(w: String) -> bool: return String(layer[0]).begins_with(w)):
			fx._play(layer[0], layer[1] + db, s.who, at if layer[2] else Vector2.INF)


## Every drawn frame: each one where the sim's frame has him. The view's shares, so the camera's moves do not carry him off.
func _t_place(sim: Sim) -> void:
	for s in _shows:
		var t: float = float(sim.frame - int(s.f))
		var node: FramePlayer = s.node
		s.t = t
		var zoom: float = fx.view.size.x / 480.0  # the camera nearer or farther: the same size on the screen (all sizes here are for a view 480 wide)
		if s.show == Show.LIE:
			var down: float = t - _drop_time(s)
			node.visible = t < LIE_LONG
			node.position = Vector2(s.at.x, minf(s.at.y + DROP * t * t / 2.0, s.floor)) * 2.0
			node.scale = Vector2(s.face, 1.0)
			if down < 0.0:
				_pose(node, "tumble", int(t))
			elif down < int(node.anims.knockdown.len) and not LIES.has(s.name):
				_pose(node, "knockdown", int(down))
			else:
				_pose(node, LIES.get(s.name, "down_wait"), int(down))
			continue
		var size := 0.0
		var mid := Vector2.ZERO
		if s.show == Show.STAR:
			var k: float = clampf(t / STAR_FLIGHT, 0.0, 1.0)
			size = _star_size(k)
			mid = _star_at(s, k)
			node.visible = t < STAR_FLIGHT
			_turn(node, s.name, int(t))
			node.set_haze(Color(_air(), HAZE * pow(k, 1.5)))
			queue_redraw()  # his trail
		else:
			var k: float = clampf(t / SCREEN_IN, 0.0, 1.0)
			var slid: float = clampf((t - SCREEN_IN - SCREEN_HOLD) / SCREEN_DOWN, 0.0, 1.0)
			size = lerpf(0.4, s.size, k * k)
			mid = Vector2(s.x, lerpf(-0.12, s.y, k) + slid * slid * 1.1)
			node.visible = slid < 1.0
			var splat: Array = SPLAT.get(s.name, ["tumble", 0])
			if k < 1.0:
				_pose(node, "tumble", int(t))
			else:
				_pose(node, splat[0], int(splat[1]))
				if s.has("glass"):
					s.glass.visible = node.visible
					node.visible = false
					s.glass.scale = Vector2(s.face, 1.0) * size * zoom * _texel(s.glass.texture)
					s.glass.position = _in_view(mid) * 2.0
		size *= zoom
		node.scale = Vector2(s.face * size, size)
		node.position = (_in_view(mid) + Vector2(0.0, Fighter.HEIGHT_PX / 2.0 * size)) * 2.0  # mid: his middle; the node is at his feet
		if s.show == Show.STAR:
			var deep := 0.0
			if t > STAR_NEAR * STAR_FLIGHT and s.goal != Vector2.INF:
				deep = (node.position.y - ridge(fx.ground, node.position.x)) / node.scale.y
			node.set_sunk(maxf(deep, 0.0))  # behind the skyline: cut off at its edge


func _pose(node: FramePlayer, anim: String, t: int) -> void:
	node.play(anim if node.anims.has(anim) else "tumble", t, false, false)


## Frames he takes to the floor under him, 0 when he stands on it; with none he falls till his burst.
func _drop_time(s: Dictionary) -> int:
	return LIE_LONG if s.floor == INF else ceili(sqrt(maxf(s.floor - s.at.y, 0.0) * 2.0 / DROP))


## The top edge of what stands far off on map `id` at x, art px; INF: open sky.
static func ridge(id: String, x: float) -> float:
	var top := INF
	for line: Array in RIDGES.get(id, []):
		for k in line.size() - 1:
			if x >= line[k][0] and x <= line[k + 1][0]:
				top = minf(top, lerpf(line[k][1], line[k + 1][1], inverse_lerp(line[k][0], line[k + 1][0], x)))
	return top


## Where he goes behind map `id`'s skyline, world px: the point nearest STAR_REACH across the view from share `from`,
## of those well inside `view` (where the camera is heading). INF: none is, he ends in the sky.
static func behind(id: String, from: float, view: Rect2) -> Vector2:
	var best := Vector2.INF
	var off := INF
	for line: Array in RIDGES.get(id, []):
		for x in range(int(line[0][0]) + 4, int(line[-1][0]) - 3, 8):  # not at its very ends: his feet would stick out
			var p := Vector2(x, ridge(id, x)) / 2.0  # 2 art px a world px
			var share: Vector2 = (p - view.position) / view.size
			var d: float = absf(absf(share.x - from) - STAR_REACH)
			if share.x > 0.08 and share.x < 0.92 and share.y > 0.12 and share.y < 0.6 and d < off:
				off = d
				best = p
	return best


## His size `k` of the way: each frame about the same share smaller, a little less at first, so he is seen.
static func _star_size(k: float) -> float:
	return STAR_FROM * pow(STAR_TO / STAR_FROM, pow(k, 1.2))


## Where he ends, as a share of the view now.
func _star_end(s: Dictionary) -> Vector2:
	return Vector2(s.to, STAR_Y) if s.goal == Vector2.INF else (s.goal - fx.view.position) / fx.view.size


## His middle `k` of the way, a share of the view: in over the top, levelling out, then down and away behind the skyline.
## Slower across the farther he is.
func _star_at(s: Dictionary, k: float) -> Vector2:
	var end := _star_end(s)
	var high: float = maxf(end.y - 0.12, 0.1)
	var y: float
	if k < 0.45:
		y = lerpf(-0.16, high, 1.0 - pow(1.0 - k / 0.45, 2.0))
	else:
		y = lerpf(high, end.y + (0.0 if s.goal == Vector2.INF else 0.03), pow((k - 0.45) / 0.55, 2.0))
	return Vector2(lerpf(float(s.x), end.x, 1.0 - pow(1.0 - k, 1.7)), y)


## The colour of the air far off: the map's own light.
func _air() -> Color:
	return Color(String(StageView.info(fx.ground).get("light", {}).get("ambient", "#808080")))


## Frame t of STAR_POSES.
func _turn(node: FramePlayer, who: String, t: int) -> void:
	var all: Array = []
	for part: Array in STAR_POSES.get(who, []):
		for n: int in part[1]:
			all.append([part[0], n])
	if all.is_empty():
		_pose(node, "tumble", t)
		return
	var now: Array = all[t / POSE_TICKS % all.size()]
	_pose(node, now[0], int(node.anims[now[0]].at[now[1]]) if node.anims.has(now[0]) else t)


## His air trail, art px: thin, whole pixels, gone TRAIL frames after he passed.
func _draw() -> void:
	for s in _shows:
		if s.show != Show.STAR:
			continue
		var light: Color = _air().lightened(0.6) if _air().get_luminance() < 0.55 else _air().darkened(0.4)  # seen on a pale sky too
		for n in range(TRAIL * 2, 0, -1):
			var t: float = float(s.get("t", 0)) - n / 2.0
			if t < 0.0 or t > STAR_FLIGHT:
				continue
			var k: float = t / STAR_FLIGHT
			var at: Vector2 = (_in_view(_star_at(s, k)) * 2.0).round()
			if k > STAR_NEAR and at.y > ridge(fx.ground, at.x):
				continue
			var wide: float = maxf(1.0, roundf(4.0 * _star_size(k)))
			draw_rect(Rect2(at - Vector2.ONE * floorf(wide / 2.0), Vector2.ONE * wide), Color(light, 0.45 * (1.0 - n / (TRAIL * 2.0 + 1.0))))


## A point of the view, in shares of it, as world px.
func _in_view(share: Vector2) -> Vector2:
	return fx.view.position + share * fx.view.size


func heard(events: Array[Dictionary], sim: Sim, dress: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_heard(events, sim, dress)
	preload("res://view/_probe.gd").add("ko_show.heard", Time.get_ticks_usec() - _t0)


func place(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_place(sim)
	preload("res://view/_probe.gd").add("ko_show.place", Time.get_ticks_usec() - _t0)


func _start(e: Dictionary, sim: Sim, dress: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__start(e, sim, dress)
	preload("res://view/_probe.gd").add("ko_show._start", Time.get_ticks_usec() - _t0)
