class_name SquireCard
extends Control
## A Squire's collector's card: his fighter in his player's colour before a map, his level, and what his table (view/squire.gd) knows of
## his player. Nothing on it is made up: where he knows too little it says so. The metal of its border is his level's. View only.

const ART: Texture2D = preload("res://art/ui/squire_card.png")
const NAME := Rect2(38, 29, 235, 18)  # px of the picture
const WINDOW := Rect2(42, 67, 227, 160)
const FIELD := Rect2(43, 256, 226, 117)
const FOOT := Rect2(88, 385, 136, 14)
const INK := Color("2b1a10")
const RED := Color("6e1815")
## From level, the metal's name, what it makes of the picture's gold.
const METALS: Array[Array] = [[1, "Iron", Color(0.72, 0.75, 0.8)], [10, "Bronze", Color(1.35, 0.82, 0.55)], [25, "Silver", Color(1.45, 1.5, 1.62)],
	[40, "Gold", Color(-1, 0, 0)], [50, "Gleaming gold", Color(-1, 0, 0)]]
const FEW := 3  # fights, or he is still learning
const FLOOR := 0.93  # of the window's height: where he stands
const ACTS: PackedStringArray = ["Jab", "Side attack", "Up attack", "Down attack", "Dash attack", "Side smash", "Up smash", "Down smash", "Neutral air",
	"Forward air", "Back air", "Up air", "Down air", "Special", "Side special", "Up special", "Down special", "Grab", "Jump", "Shield", "Dodge",
	"Roll in", "Roll away", "Air dodge", "Walk", "Step back", "Wait"]  # Squire.Act
const WHEN: PackedStringArray = ["", "when attacked", "against shields", "at an opening", "at the edge"]  # Squire.Foe
## The map he is painted before.
const PLACES := {"ronin": "castle", "knight": "montsaintmichel", "huscarl": "fjord", "shinobi": "castle",
	"medjay": "pyramid", "chief": "steppe", "celtic_champion": "oldstones", "pirate": "fleet", "immortal": "citadel",
	"impi": "steppe", "han_vanguard": "hotgates", "monk": "temple", "jaguar": "swamp", "legionary": "colosseum"}
const NEAR := 0.6  # view px one of the map's takes on a card of 1:1
const FRAME := """
shader_type canvas_item;
uniform vec3 metal = vec3(-1.0, 0.0, 0.0);  // below 0: the gold as it is painted
uniform float gleam = -9.0;  // where a light goes over the metal, 0 to 1 across the card
bool in_it(vec2 p, vec4 r) { return p.x >= r.x && p.y >= r.y && p.x < r.x + r.z && p.y < r.y + r.w; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 seam = floor(uv + 0.5);
	vec4 c = texture(TEXTURE, (seam + clamp((uv - seam) / max(fwidth(uv), vec2(1e-5)), -0.5, 0.5)) / size);
	float most = max(c.r, max(c.g, c.b));
	float span = max(most - min(c.r, min(c.g, c.b)), 0.001);
	float gold = clamp(((c.g - c.b) / span - 0.42) / 0.13, 0.0, 1.0) * clamp((span / max(most, 0.001) - 0.3) / 0.12, 0.0, 1.0) * clamp((most - 0.2) / 0.12, 0.0, 1.0);
	if (in_it(uv, vec4(34.0, 25.0, 243.0, 26.0)) || in_it(uv, vec4(38.0, 250.0, 236.0, 128.0)) || in_it(uv, vec4(84.0, 382.0, 144.0, 20.0))) {
		gold = 0.0;  // parchment
	}
	float l = dot(c.rgb, vec3(0.35, 0.5, 0.15));
	if (metal.r >= 0.0) { c.rgb = mix(c.rgb, min(l * metal, vec3(1.0)), gold); }
	float near = max(0.0, 1.0 - abs((floor(uv.x) + floor(uv.y) * 0.4) / (size.x + size.y * 0.4) - gleam) / 0.09);
	c.rgb += vec3(1.0, 0.95, 0.77) * l * near * gold * 1.1;
	COLOR = c;
}
"""

var _q: Squire
var _who := ""
var _k := 1.0
var _man: FramePlayer = null
var _look := {}
var _light := {}
var _clip := Control.new()
var _mat := ShaderMaterial.new()
var _t := 0.0
var _drawn := -1


## Squire `q`'s card, his player's name `who` at its foot, in that one's colour `look` (view/main.gd alt_look), `tall` px high.
func _init(q: Squire, who: String, look: Dictionary, tall := 483.0) -> void:
	_q = q
	_who = who
	_look = look
	_k = tall / ART.get_height()
	size = (ART.get_size() * _k).round()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.texture = ART
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.size = size
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat.shader = Transition.shader(FRAME)
	var m: Color = METALS[metal(q.level())][2]
	_mat.set_shader_parameter("metal", Vector3(m.r, m.g, m.b))
	frame.material = _mat
	_clip.position = (WINDOW.position * _k).round()
	_clip.size = (WINDOW.size * _k).round()
	_clip.clip_contents = true
	var words := Control.new()
	words.size = size
	words.draw.connect(_say.bind(words))
	for c: Control in [frame, _clip, words]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_paint()
	Packs.want(q.fighter)  # one still downloading is fetched next
	_stand()


## Which of METALS level `n` has.
static func metal(n: int) -> int:
	var k := 0
	while k + 1 < METALS.size() and n >= METALS[k + 1][0]:
		k += 1
	return k


## The field's lines, each [what, which].
static func lines(q: Squire) -> Array:
	var so_far: String = "%d fight%s so far" % [q.fights, "" if q.fights == 1 else "s"]
	var move: int = q.favorite()
	if q.fights < FEW or move < 0:
		return [["Still learning", so_far]]
	var habit: Vector2i = q.habit()
	var beaten: String = q.best_against()
	return [["Favorite move", ACTS[move]], ["Habit", "Still learning" if habit.x < 0 else "%s %s" % [ACTS[habit.x], WHEN[habit.y]]],
		["Best against", "Still learning" if beaten == "" else FighterSelect.shown(beaten)], ["Learning", so_far]]


## The map as the fight paints it, standing still: the far picture, and the deck he stands on.
func _paint() -> void:
	var place: String = PLACES.get(_q.fighter, "colosseum")
	_light = Lighting.of(place)
	var on := Control.new()
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var z: float = NEAR * _k
	var drawn: Array = StageView.layers(place, StageView.TRIAL_LOOKS, false, true).filter(func(l: Dictionary) -> bool: return l.file in ["far.png", "bare.png", "main.png", "main_bare.png"])
	var mid := Vector2(StageView.SCREEN.x / 2.0, 2.0 * Stage.new().floor_y / Fighter.SUB)
	for l: Dictionary in drawn:
		var tex: Texture2D = load(StageView.DIR % place + l.file)
		if tex != null:
			var at := Rect2((Vector2(l.at[0], l.at[1]) - mid) * z + _clip.size * Vector2(0.5, FLOOR), tex.get_size() * z)
			on.draw.connect(func() -> void: on.draw_texture_rect(tex, at, false))
	on.size = _clip.size
	_clip.add_child(on)


func _stand() -> void:
	_man = FramePlayer.new(_q.fighter)
	_man.set_light(_light)
	_man.set_alt(_look)
	var s: float = 2.0 * _k
	var x := 0.0
	var rects: Array = _man.anims.get(Poses.stand(_man), {}).get("rects", [])
	if not rects.is_empty():
		var r: Array = rects[0]  # sheet, its place there, its size, where that lies from his feet
		s = minf(s, _clip.size.y * 0.86 / (-float(r[6]) * _man._zoom))
		x = clampf(-(float(r[5]) + float(r[3]) / 2.0) * _man._zoom * s, -_clip.size.x * 0.12, _clip.size.x * 0.12)  # his drawing in the middle, not only his feet
	_man.scale = Vector2(s, s)
	_man.position = (_clip.size * Vector2(0.5, FLOOR) + Vector2(x, 0.0)).round()
	_clip.add_child(_man)


func _process(delta: float) -> void:
	_t += delta * 60.0
	if metal(_q.level()) == METALS.size() - 1 and not Transition.reduced:
		_mat.set_shader_parameter("gleam", fposmod(_t / 60.0, Rarity.TURN) * 0.5 - 0.2)
	if int(_t) / Tempest.Motion.TICKS != _drawn:
		_drawn = int(_t) / Tempest.Motion.TICKS
		if _man.came():
			_man.free()
			_stand()
		_man.play(Poses.stand(_man), int(_t))


## `text` in the cut letters, at most `z` high and no wider than `room`, its foot on y; `to` 1: it ends at x, 0.5: its middle.
func _cut(on: Control, x: float, y: float, text: String, z: float, room: float, ink: Color, to := 0.0) -> float:
	var n := int(z)
	var face: Font = Tempest.crisp()
	while n > 7 and face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room:
		n -= 1
	var wide: float = face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	on.draw_string(face, Vector2(x - wide * to, y).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, ink)
	return wide


func _say(on: Control) -> void:
	var r := Rect2(NAME.position * _k, NAME.size * _k)
	var end: float = _cut(on, r.end.x - 7.0 * _k, r.end.y - 3.5 * _k, "Level %d" % _q.level(), 15.0 * _k, r.size.x, RED, 1.0)
	_cut(on, r.position.x + 6.0 * _k, r.end.y - 3.5 * _k, FighterSelect.shown(_q.fighter).to_upper(), 17.0 * _k, r.size.x - end - 20.0 * _k, INK)
	r = Rect2(FIELD.position * _k, FIELD.size * _k)
	var told: Array = lines(_q)
	var pitch: float = r.size.y / 4.0
	var y: float = r.get_center().y - pitch * told.size() / 2.0
	for l: Array in told:
		PixelLetters.say(on, roundf(r.position.x + 10.0 * _k), roundf(y + pitch * 0.25), l[0], RED, Color.TRANSPARENT)
		_cut(on, r.position.x + 10.0 * _k, y + pitch * 0.87, l[1], 14.0 * _k, r.size.x - 18.0 * _k, INK)
		y += pitch
	r = Rect2(FOOT.position * _k, FOOT.size * _k)
	_cut(on, r.get_center().x, r.end.y - 2.5 * _k, _who + ("    %d W  %d L" % [_q.won, _q.fights - _q.won] if _q.fights > 0 else ""), 12.0 * _k, r.size.x - 8.0 * _k, INK, 0.5)
