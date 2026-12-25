class_name Seated
extends RefCounted
## How a fighter sits at the select's camp fire (the owner: "sitting on the stump ... doing a few different idols as he sits there").
## His pictures are art/ui/select/sit_<fighter>.png, turned to us, dot for dot at the select's full size, their foot on the ground;
## and, once they are drawn, the same name with one of ALSO after it: he looks aside, a gesture in two drawings, his answer to a pick.
## Without that last one he nods. Without any picture he stands, as before (Poses.answer).

const ALSO := ["", "_look", "_g1", "_g2", "_pick"]
const LOOK := [["_look", 90]]  # an act: [picture, ticks] one after the other
const GESTURE := [["_g1", 14], ["_g2", 60], ["_g1", 14]]
const PICK := 60  # ticks his answer lasts
const NOD := 22
const REST := Vector2i(200, 420)  # ticks of quiet between two idles
const BREATH := 0.006  # of his height

static var pictures: Dictionary = {}  # "<fighter><also>" -> its picture (FighterSelect.warm_next)

var _act: Array = []  # the idle he plays, [] none
var _from := 0  # the tick it began
var _next := randi_range(REST.x / 2, REST.y / 2)  # and the tick for the next


## Puts up f's picture for tick t, `since` ticks after he was picked (-1 not). False when he has none: he stands.
func play(f: FramePlayer, since: int, t: int) -> bool:
	if not pictures.has(f.warrior) or f.body == f:
		return false
	var also := ""
	if since >= 0 and since < PICK and pictures.has(f.warrior + "_pick"):
		also = "_pick"
		_act = []
	elif not _act.is_empty():
		var age: int = t - _from
		for part: Array in _act:
			if age < int(part[1]):
				also = part[0]
				break
			age -= int(part[1])
		if also == "":
			_act = []
			_next = t + randi_range(REST.x, REST.y)
	elif t >= _next and not Transition.reduced:
		_act = [LOOK, GESTURE].pick_random()
		_from = t
	_pose(f, pictures.get(f.warrior + also, pictures[f.warrior]))
	if not Transition.reduced:
		f.scale.y *= 1.0 + BREATH * sin(t * 0.045) - (0.022 * sin(PI * since / NOD) if also == "" and since >= 0 and since < NOD else 0.0)
	return true


static func _pose(f: FramePlayer, picture: Texture2D) -> void:
	var size := Vector2(picture.get_size())
	f.body.texture = picture
	f.body.region_rect = Rect2(Vector2.ZERO, size)
	f.body.offset = Vector2(-roundf(size.x / 2.0), -size.y)
	f.body.scale = Vector2(0.5, 0.5)  # the select shows him at twice the game's size
	if f.body.material is ShaderMaterial:
		(f.body.material as ShaderMaterial).set_shader_parameter("ground", -f.body.offset)
		(f.body.material as ShaderMaterial).set_shader_parameter("zoom", 0.5)
