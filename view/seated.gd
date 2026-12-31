class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... as he sits there chilling out"; "make them look
## natural as they sit there"): art/ui/select/sit_<fighter>_<l|r|c>.png, drawn for that side of the fire (c: behind it, facing us) and packed
## at the ring's three sizes side by side (tools/art/ui/select_ring.py), dot for dot, his place at the middle of a cell's foot. Picked,
## he answers and stays so: ..._pick.png. Without a picture for his side he stands, as before (Poses.answer).
## The drawing is never scaled: that doubled and dropped rows of it (the owner: "it breaks there art"). His breath in the cold air shows that he breathes.

const SETTLE := 7  # ticks from a new man's coming until he sits still
const UNDER := 12  # rows of a cell below his place
const EVERY := 210  # ticks from breath to breath
const OUT := 95  # and one hangs in the air so long
## What colour his cloth is as drawn here, by night and fire, for his other colours (main.gd ALTS has the same for his sheets)
const BASE := {"knight": ["98765a"], "monk": ["d0793f"], "huscarl": ["34372c"], "medjay": ["5e544f", "dc784f"], "chief": ["93664a"], "shinobi": ["4a3a31", "887b71"],
	"celtic_champion": ["2f372d"], "jaguar": ["8a6951", "465f4e"], "pirate": ["602d2b"], "ronin": ["46232a", "38342f"], "han_vanguard": ["63292d"], "legionary": ["481c19"], "immortal": ["34382a"], "impi": ["2a201b", "685c4a"]}
## The night's blue-green on him turns old gold to olive: here it is dyed so much warmer (main.gd DYES)
const GOLD := "d0822a"

static var pictures: Dictionary = {}  # "<fighter>_l", "_r" and the same with "_pick" -> its picture (FighterSelect.warm_next)
static var _mouths: Dictionary = {}  # sit.json: from his place to his mouth, how far under his place the ground is, px at the largest size; how steep it is there


static func _name(warrior: String, side: float) -> String:
	if side == 0.0 and (pictures.has(warrior + "_c") or not pictures.has(warrior + "_l")):
		return warrior + "_c"
	return warrior + ("_l" if side <= 0.0 else "_r")


## True if he has a picture for this side of the fire (-1 left, 1 right, 0 behind it).
static func has(warrior: String, side: float) -> bool:
	return pictures.has(_name(warrior, side))


## The fire's light on a man at `feet`, for FramePlayer.set_light(), as the maps' own (view/lighting.gd): warm on its side, the night's
## blue-green on the other (both painted into his picture, softly: no bands of the shader over that, reach -1; the pulse is in shine()), more of the night's air before those farther back. Without the Lighting: a quiet warm edge.
static func light(feet: Vector2, size: float) -> Dictionary:
	var way := (SelectScene.HEARTH + Vector2(0, -34) - (feet + Vector2(0, -90) * size)).normalized()
	var level := Lighting.level()
	var out := {"ambient": "#6b8794", "ambient_strength": 0.55, "exposure": 0.8, "rim_dir": [way.x, way.y], "shade": 0.34}
	if level == Lighting.OFF:
		out.merge({"rim": "#e0964e", "rim_strength": 0.3})
	else:
		out.merge({"strong": 1.0, "reach": -1.0, "key": "#ffb469", "key_strength": 0.3, "lit": 1.12, "lit_tint": 0.5,
			"shadow_c": "#1d3440", "rim_px": 1, "outline": 0.0}, true)
	return out.merged({"haze": Color(Color("223436"), 0.03 + 0.15 * clampf((440.0 - feet.y) / 65.0, 0.0, 1.0))})


## The fire burns now as bright as `fire` for him: his lit side and its edge go with it, softly.
static func shine(m: ShaderMaterial, fire: float) -> void:
	var f: float = clampf(fire, 0.0, 1.3)
	m.set_shader_parameter("exposure", 0.76 + 0.18 * f)
	m.set_shader_parameter("lit", 0.98 + 0.3 * f)
	m.set_shader_parameter("key_strength", 0.12 + 0.24 * f)
	m.set_shader_parameter("rim_strength", 0.12 + 0.24 * f)


## Puts up f's picture for his side of the fire at size `cell` (SelectScene.cut), `since` ticks after he was picked (-1 not),
## `age` after he came. False when he has none: he stands.
static func play(f: FramePlayer, side: float, cell: int, since: int, age := SETTLE) -> bool:
	var name := _name(f.warrior, side)
	if not pictures.has(name) or f.body == f:
		return false
	var picture: Texture2D = pictures.get(name + "_pick", pictures[name]) if since >= 0 else pictures[name]
	var size := Vector2(picture.get_width() / 3.0, picture.get_height())
	f.body.texture = picture
	f.body.region_rect = Rect2(Vector2(size.x * cell, 0), size)
	f.body.offset = Vector2(-size.x / 2.0, UNDER - size.y)
	f.body.scale = Vector2(0.5, 0.5)  # the select shows him at twice the game's size
	if f.body.material is ShaderMaterial:
		var m := f.body.material as ShaderMaterial
		m.set_shader_parameter("ground", f.body.region_rect.position - f.body.offset)
		m.set_shader_parameter("region", Vector4(size.x * cell, 0, size.x, size.y))
		m.set_shader_parameter("zoom", 0.5)
	if not Transition.reduced:
		f.position.y -= roundf(3.0 * pow(clampf(1.0 - float(age) / SETTLE, 0.0, 1.0), 2.0))
	return true


## Where his mouth is from his place, px at the largest size.
static func mouth(warrior: String, side: float, picked: bool) -> Vector2:
	if _mouths.is_empty():
		_mouths = JSON.parse_string(FileAccess.get_file_as_string(SelectScene.DIR + "sit.json"))
	var m: Array = _mouths.get(_name(warrior, side) + ("_pick" if picked else ""), _mouths.get(_name(warrior, side), [0, -120]))
	return Vector2(m[0], m[1])


## The ground his feet stand on in the picture `f` shows: how far under his place it is there, px at the largest size, and how steep.
static func ground(f: FramePlayer, side: float) -> Vector2:
	mouth(f.warrior, side, false)
	var name := _name(f.warrior, side)
	var m: Array = _mouths.get(name + "_pick" if f.body.texture == pictures.get(name + "_pick") else name, [0, 0, 0, 0])
	return Vector2(m[2], m[3])


## Seat p's breath at tick t, 0 to 1 from the mouth until it is gone; under 0 between two.
static func breath(p: int, t: int) -> float:
	var age: int = (t + p * 83) % EVERY
	return float(age) / OUT if age < OUT else -1.0
