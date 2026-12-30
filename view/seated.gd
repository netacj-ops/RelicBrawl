class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... as he sits there chilling out"): his picture
## art/ui/select/sit_<fighter>.png, turned to us, dot for dot at the select's full size, its foot on the ground; picked,
## he answers and stays so: sit_<fighter>_pick.png. Without any picture he stands, as before (Poses.answer).
## The drawing is never scaled: that doubled and dropped rows of it (the owner: "it breaks there art"). His breath in the cold air shows that he breathes.

const SETTLE := 7  # ticks from a new man's coming until he sits still
## Each one's mouth: px right of the middle and down from the top of his picture, then of the picked one
const MOUTH := {"celtic_champion": [-1, 41, -1, 41], "chief": [0, 52, 0, 42], "huscarl": [0, 29, 0, 34], "jaguar": [0, 38, 0, 39], "knight": [0, 36, 0, 55],
		"medjay": [0, 29, 0, 29], "monk": [2, 49, 2, 48], "pirate": [1, 34, 1, 47], "shinobi": [2, 31, 2, 48]}
const FOOT := {"shinobi": 11}  # rows of a picture under his feet: his ball and chain lie nearer to us
const EVERY := 210  # ticks from breath to breath
const OUT := 95  # and one hangs in the air so long
## The night is painted in already: little is taken away
const LIGHT := {"ambient": "#6f94a0", "ambient_strength": 0.06, "exposure": 1.04, "rim": "#ffa050", "rim_strength": 0.5, "rim_dir": [0.8, -0.6], "shade": 0.0}

## How many times as bright as drawn his cloth is in his other colours, where the fire paints it brighter than his sheets are (main.gd ALTS)
const CLOTH := {"shinobi": 2.0, "monk": 1.15}

static var pictures: Dictionary = {}  # "<fighter>" and "<fighter>_pick" -> its picture (FighterSelect.warm_next)


## Puts up f's picture, `since` ticks after he was picked (-1 not), `age` after he came. False when he has none: he stands.
static func play(f: FramePlayer, since: int, age := SETTLE) -> bool:
	if not pictures.has(f.warrior) or f.body == f:
		return false
	var picture: Texture2D = pictures.get(f.warrior + "_pick", pictures[f.warrior]) if since >= 0 else pictures[f.warrior]
	var size := Vector2(picture.get_size())
	f.body.texture = picture
	f.body.region_rect = Rect2(Vector2.ZERO, size)
	f.body.offset = Vector2(-roundf(size.x / 2.0), FOOT.get(f.warrior, 0) - size.y)
	f.body.scale = Vector2(0.5, 0.5)  # the select shows him at twice the game's size
	if f.body.material is ShaderMaterial:
		(f.body.material as ShaderMaterial).set_shader_parameter("ground", -f.body.offset)
		(f.body.material as ShaderMaterial).set_shader_parameter("zoom", 0.5)
	if not Transition.reduced:
		f.position.y -= roundf(3.0 * pow(clampf(1.0 - float(age) / SETTLE, 0.0, 1.0), 2.0))
	return true


## Where his mouth is from his foot, in px of the select at full size, for a man who looks `way` (1 as drawn, -1 mirrored).
static func mouth(warrior: String, picked: bool, way: float) -> Vector2:
	var m: Array = MOUTH[warrior].slice(2 if picked else 0)
	return Vector2(m[0] * way, m[1] - (pictures[warrior + "_pick"] if picked and pictures.has(warrior + "_pick") else pictures[warrior]).get_height() + FOOT.get(warrior, 0))


## Seat p's breath at tick t, 0 to 1 from the mouth until it is gone; under 0 between two.
static func breath(p: int, t: int) -> float:
	var age: int = (t + p * 83) % EVERY
	return float(age) / OUT if age < OUT else -1.0
