class_name Ticker
extends Control
## The one sign that the game waits and is alive, the same everywhere (the owner, 2026-12-23: "a little ticker, so you can tell
## if like the game froze"): five links of the Shinobi's chain, a hot one moving along. Beside it what is waited for, and
## from SAY_AFTER s on the seconds. The running game draws it: frozen, it stands still. It never shows progress.

const LINKS: Texture2D = preload("res://art/ui/loader/tick.png")  # five drawings of 45 x 13, one under the other
const CELL := Vector2(45, 13)
const BEAT_MS := 160  # a link's turn
const SAY_AFTER := 4
const ROOM := 106.0  # from the chain's left to the words

var ink := Tempest.CREAM
var centred := false  # about its own place, else from there on
var bare := false  # the chain without words
var what := ""  # "": nobody waits
var _since := 0
var _drawn := -1


func _init(at := Vector2.ZERO) -> void:
	position = at
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


## What is waited for now. The seconds begin again only when it is something else.
func say(now_what: String) -> void:
	if now_what == what:
		return
	what = now_what
	_since = Time.get_ticks_msec()
	visible = what != ""
	queue_redraw()


## Whole seconds waited for it.
func waited() -> int:
	return (Time.get_ticks_msec() - _since) / 1000


func words() -> String:
	return what if waited() < SAY_AFTER else "%s, %d s" % [what, waited()]


static func beat() -> int:
	return Time.get_ticks_msec() / BEAT_MS


func _process(_delta: float) -> void:
	if visible and beat() != _drawn:
		_drawn = beat()
		queue_redraw()


func _draw() -> void:
	var text := words()
	var x: float = roundf(-(ROOM + MapScreen._width(text)) / 2.0) if centred else 0.0
	draw_texture_rect_region(LINKS, Rect2(Vector2(x, -6), CELL * 2.0), Rect2(Vector2(0, beat() % 5 * CELL.y), CELL))
	if not bare:
		CloseView.say(self, x + ROOM, 0.0, text, ink)
