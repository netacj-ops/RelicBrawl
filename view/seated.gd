class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... as he sits there chilling out"): his picture
## art/ui/select/sit_<fighter>.png, turned to us, dot for dot at the select's full size, its foot on the ground, breathing; as he is
## picked his answer, sit_<fighter>_pick.png, or a nod without one. Without any picture he stands, as before (Poses.answer).

const PICK := 55  # ticks his answer lasts
const NOD := 22
const BREATH := 0.006  # of his height

static var pictures: Dictionary = {}  # "<fighter>" and "<fighter>_pick" -> its picture (FighterSelect.warm_next)


## Puts up f's picture for tick t, `since` ticks after he was picked (-1 not). False when he has none: he stands.
static func play(f: FramePlayer, since: int, t: int) -> bool:
	if not pictures.has(f.warrior) or f.body == f:
		return false
	var picture: Texture2D = pictures[f.warrior]
	if since >= 0 and since < PICK:
		picture = pictures.get(f.warrior + "_pick", picture)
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
	return true
