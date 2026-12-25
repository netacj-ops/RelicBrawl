class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... as he sits there chilling out"): his picture
## art/ui/select/sit_<fighter>.png, turned to us, dot for dot at the select's full size, its foot on the ground, breathing; picked,
## he answers and stays so: sit_<fighter>_pick.png. Without any picture he stands, as before (Poses.answer).

const NOD := 22
const SETTLE := 7  # ticks from a new man's coming until he sits still
const BREATH := 0.006  # of his height
## The night is painted in already: little is taken away
const LIGHT := {"ambient": "#6f94a0", "ambient_strength": 0.06, "exposure": 1.04, "rim": "#ffb468", "rim_strength": 0.5, "rim_dir": [0.8, -0.6], "shade": 0.0, "contact": 0.55}

static var pictures: Dictionary = {}  # "<fighter>" and "<fighter>_pick" -> its picture (FighterSelect.warm_next)


## Puts up f's picture for tick t, `since` ticks after he was picked (-1 not), `age` after he came. False when he has none: he stands.
static func play(f: FramePlayer, since: int, t: int, age := SETTLE) -> bool:
	if not pictures.has(f.warrior) or f.body == f:
		return false
	var picture: Texture2D = pictures.get(f.warrior + "_pick", pictures[f.warrior]) if since >= 0 else pictures[f.warrior]
	var size := Vector2(picture.get_size())
	f.body.texture = picture
	f.body.region_rect = Rect2(Vector2.ZERO, size)
	f.body.offset = Vector2(-roundf(size.x / 2.0), -size.y)
	f.body.scale = Vector2(0.5, 0.5)  # the select shows him at twice the game's size
	if f.body.material is ShaderMaterial:
		(f.body.material as ShaderMaterial).set_shader_parameter("ground", -f.body.offset)
		(f.body.material as ShaderMaterial).set_shader_parameter("zoom", 0.5)
	if not Transition.reduced:
		f.scale.y *= 1.0 + BREATH * sin(t * 0.045) - (0.022 * sin(PI * since / NOD) if since >= 0 and since < NOD else 0.0)
		f.position.y -= roundf(3.0 * pow(clampf(1.0 - float(age) / SETTLE, 0.0, 1.0), 2.0))
	return true
