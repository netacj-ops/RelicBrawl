class_name PlayerCard
extends Control
## A player's card (Profile.card): a strip of painted cloth, torn at its ends, with his name, title and numbers on its dark side and
## his best fighter in his colour at the other end. It stands still; only he breathes. View only.

const ART := "res://art/ui/cards/%s.png"  # 320 x 56, two view px a dot; in the first pack: a map's painting comes later
const PAINTED := Vector2(640, 112)
const SMALL := Vector2(226, 34)  # his name alone, and the picture
const MIDDLE := Vector2(226, 56)  # with his title
const LARGE := Vector2(320, 80)  # with his numbers
const PLAIN := Color("5a2c27")  # the cloth of a card without a picture
const CLOTH := """
shader_type canvas_item;
uniform vec2 size;
uniform float threads = 1.0;
uniform float veil = 0.86;  // how dark it is under the words
varying vec2 at;
float hash(vec2 p) { return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float wave(float y, float s) { float i = floor(y); float f = fract(y); return mix(hash(vec2(i, s)), hash(vec2(i + 1.0, s)), f * f * (3.0 - 2.0 * f)); }
// how far a torn end goes in at dot row y: long bites, short ones in them, and now and then a loose thread that hangs out
float torn(float y, float s) {
	float a = 9.0 * wave(y / 10.3, s) + 4.5 * wave(y / 3.7, s + 5.0) + 1.6 * hash(vec2(y, s + 9.0));
	return max(0.0, floor(a - 2.0 - 5.0 * step(0.92, hash(vec2(y, s + 13.0)))));
}
void vertex() { at = VERTEX; }
void fragment() {
	vec2 d = floor(at / 2.0);
	vec2 n = floor(size / 2.0);
	float hang = floor(1.5 + 1.5 * sin(d.x * 0.085));
	float top = hang + step(0.86, hash(vec2(floor(d.x / 3.0), 1.0)));
	float foot = n.y - 4.0 + hang - floor(hash(vec2(floor(d.x / 2.0), 2.0)) * 2.6);
	float left = torn(d.y, 3.0);
	float right = n.x - 1.0 - torn(d.y, 4.0);
	vec3 c = texture(TEXTURE, UV).rgb;
	c *= 0.9 + 0.1 * sin(d.x * 0.16 + sin(d.y * 0.09) * 1.4) + 0.05 * sin(d.x * 0.41);
	c = mix(c, vec3(0.09, 0.045, 0.05), veil * (1.0 - smoothstep(0.28, 0.74, d.x / n.x)));
	float thread = step(mod(d.x, 6.0), 3.5);
	if (threads > 0.5 && (d.y == hang + 4.0 || d.y == n.y - 9.0 + hang) && thread > 0.5 && d.x > 9.0 && d.x < n.x - 9.0) { c = mix(c, vec3(0.72, 0.52, 0.27), 0.75); }
	if (d.y <= top || d.y >= foot || d.x <= left || d.x >= right) { c *= 0.42; }
	COLOR = vec4(c, d.y < top || d.y > foot || d.x < left || d.x > right ? 0.0 : 1.0) * COLOR;
}
"""

var _man: FramePlayer = null
var _clip: Control = null  # he stands in it
var _t := 0.0
var _drawn := -1
var _rare := 0  # his title's rarity
var _small := Control.new()
var _words: Array = []  # [x, y, words, ink] in the small letters


## `card`: Profile.card's or Profile.checked's; `who` his name; `room` its size; `ink` his player colour; `man` false: nobody on it.
func _init(card: Dictionary, who: String, room: Vector2, ink := Color.TRANSPARENT, man := true) -> void:
	var c: Dictionary = Profile.checked(card)
	size = room
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var id: String = c["card"]
	var tex: Texture2D = preload("res://view/_probe.gd").got(ART % id) if ResourceLoader.exists(ART % id) else null
	var dot: float = 2.0 if man and room.y >= 70.0 else maxf(maxf(room.x / 320.0, room.y / 56.0), 1.0)  # a narrow one shows as much of the picture as it can: what there is to see is on its right
	var from := Rect2(((PAINTED / 2.0 - room / dot) * Vector2(1.0, 0.25)).round(), room / dot)
	var cloth := Control.new()
	cloth.size = room
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Transition.shader(CLOTH)
	m.set_shader_parameter("size", room)
	m.set_shader_parameter("threads", 0.0 if room.y < 70.0 else 1.0)  # a low one has words there
	if room.x <= LARGE.x:
		m.set_shader_parameter("veil", 0.58)  # the words reach over all of it
	cloth.material = m
	cloth.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if dot == 2.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	cloth.draw.connect(func() -> void:
		if tex != null:
			cloth.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, room), from)
		else:
			cloth.draw_rect(Rect2(Vector2.ZERO, room), PLAIN))
	add_child(cloth)
	if man and room.y >= 70.0:
		var clip := Control.new()
		clip.position = Vector2(0, 6)
		clip.size = room - Vector2(16, 14)
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(clip)
		_clip = clip
		Packs.want(c["fighter"])  # one still downloading is fetched next
		_stand(c["fighter"], FighterSelect._main().alt_look(c["fighter"], c["alt"]))
	var low: bool = room.y < 70.0
	var line: bool = room.y < 46.0  # his name and nothing else
	var title: String = "" if line else Records.title_of(c["title"])
	_rare = Rarity.of(c["title"]) if title != "" else 0
	var at: Array = [17, roundf(room.y / 2.0) + 4.0, 0.0] if line else [17, roundf(room.y * 0.4), roundf(room.y * 0.7)] if low else [22, 27.0, 44.0, 63.0] if room.y < 90.0 else [28, 35.0, 55.0, 78.0]  # the name's size and foot, the middle of the title and of the numbers: air between them
	var big: int = at[0]
	while big > 12 and CloseView.wide(who.to_upper(), big) > room.x * 0.62:
		big -= 1
	var name := CloseView.word(who.to_upper(), big, "metal", 20.0, at[1])
	if ink.a > 0.0:
		CloseView.tint(name, ink)
	add_child(name)
	_words.append([20.0, at[2], title, Rarity.INKS[_rare]])
	var rank := -1  # his rank's, before the words
	var won := "%d win%s" % [c["wins"], "" if c["wins"] == 1 else "s"]
	if card.get("mmr") is int:  # the server's word, put on by the view: checked() lets none in from another player
		won = ("" if low else Rank.name_of(card["mmr"]) + " ") + "%d   " % card["mmr"] + won
		rank = Rank.of(card["mmr"])
	if low:
		if room.x > 300.0 and not line:
			_words.append([room.x - 20.0 - PixelLetters.wide(won), 21.0, won, Tempest.CREAM])
	else:
		_words.append([20.0 if rank < 0 else 48.0, at[2] if title == "" else at[3], won + ("" if card.get("mmr") is int else "   %d KOs" % c["kos"]), Tempest.CREAM])
	var small := _small
	small.size = room
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	small.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	small.draw.connect(func() -> void:
		if rank >= 0 and _words.size() > 1:
			Rank.draw(small, rank, Rank.SMALL, Vector2(_words[1][0] - 16.0, _words[1][1] + 4.0))
		for w: Array in _words:
			PixelLetters.say(small, w[0], w[1], w[2], w[3])
		if _rare == Rarity.LEGENDARY and not Transition.reduced:
			Rarity.say(small, _words[0][0], _words[0][1], _words[0][2], _rare, _t / 60.0))
	add_child(small)


func _stand(fighter: String, swap: Dictionary) -> void:
	_man = FramePlayer.new(fighter)
	_man.set_light(MenuStorm.LIGHT)
	_man.set_alt(swap)
	_man.scale = Vector2(-2, 2)
	var tall := 88.0  # from his feet to the top of his first drawing, game px
	var rects: Array = _man.anims.get(Poses.stand(_man), {}).get("rects", [])
	if not rects.is_empty():
		tall = -float(rects[0][6]) * _man._zoom
	_man.position = Vector2(size.x - 92.0, 4.0 + 2.0 * tall)  # his head whole, the rest as far as the cloth goes
	_clip.add_child(_man)


## A card beside other things on a screen, at `at`; none (null) for who has none: a CPU, one without a name.
static func _t_put(on: Node, card: Dictionary, who: String, at: Vector2, ink := Color.TRANSPARENT, room := SMALL) -> PlayerCard:
	if card.is_empty():
		return null
	var c := PlayerCard.new(card, who, room, ink, false)
	c.position = at.round()
	on.add_child(c)
	return c


func _ready() -> void:
	_process(0.0)


func _process(delta: float) -> void:
	_t += delta * 60.0
	if _rare == Rarity.LEGENDARY and not Transition.reduced:
		_small.queue_redraw()
	if _man != null and int(_t) / Tempest.Motion.TICKS != _drawn:
		_drawn = int(_t) / Tempest.Motion.TICKS
		if _man.came():
			var before: FramePlayer = _man
			_stand(before.warrior, before.alt)
			before.free()
		_man.play(Poses.stand(_man), int(_t))


## The cards of everybody in a room, one under the other right of the words.
class Row:
	extends Control

	const AT := Vector2(536, 60)
	const WIDE := 404.0
	var _told := []

	func _init() -> void:
		position = AT
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## `people`: NetGame.room_cards. Made anew only when somebody's changed, or his fighter's drawings came in.
	func put(people: Array) -> void:
		var now: Array = [people.duplicate(true), people.map(func(one: Array) -> bool: return Packs.missing(Profile.checked(one[2])["fighter"]))]
		if now == _told:
			return
		_told = now
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var tall: float = 98.0 if people.size() <= 4 else 48.0
		for i in people.size():
			var one: Array = people[i]
			var card := PlayerCard.new(one[2], one[1] if one[1] != "" else "P%d" % (i + 1), Vector2(WIDE, tall), FighterSelect._main().PLAYER_COLOURS[i])
			card.position.y = i * (tall + 6.0)
			add_child(card)

	## Whose card is at `at`, -1: nobody's.
	func place_at(at: Vector2) -> int:
		return get_children().find_custom(func(c: Control) -> bool: return Rect2(AT + c.position, c.size).has_point(at))


static func put(on: Node, card: Dictionary, who: String, at: Vector2, ink := Color.TRANSPARENT, room := SMALL) -> PlayerCard:
	var _t0 := Time.get_ticks_usec()
	var _r: PlayerCard = _t_put(on, card, who, at, ink, room)
	preload("res://view/_probe.gd").add("player_card.put", Time.get_ticks_usec() - _t0)
	return _r
