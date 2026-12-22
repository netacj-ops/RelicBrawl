class_name DrawSize
extends Node
## The size the game is drawn at. The layout is always 960 x 540; the picture has the window's own pixels, so finely
## drawn fighters keep their detail. At most LINES high: a taller window gets a whole fraction of its own size (1440
## lines: 720), which it enlarges evenly. A PC that stays slow gets the old way for the rest of the run, 960 x 540
## enlarged, with a new try at the next two fights. If the smaller picture turns out no faster, the size was not to blame and
## it goes back up. A window under 960 x 540 always has the old way. Nothing here reads the sim.

const VIEW := Vector2(960, 540)
const LINES := 1080
const SLOW := 0.0185  # seconds a picture: under 54 a second; on a slower screen 1.1 of its own pictures
const PATIENCE := 3  # slow seconds in a row before the step down
const GAIN := 0.92  # stepped down for PATIENCE seconds, a picture must take under this share of its time before
const WORSE := 1.25  # where it did not: this much slower again before the next step down

static var low := false  # static, as the settings below: kept across main.gd's new scene after an online session
static var _tries := 2  # new tries still to come
static var _slow := SLOW
static var _before := 0.0  # a picture's time before the step down, while the smaller size is on trial
var screen := DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate() >= 24.0 else 60.0  # pictures a second; the browser does not say, and Windows may say 1
var busy := false  # main.gd is reading art: these pictures do not count
var _at := 0  # the clock at the last picture
var _seen := Vector2i.ZERO  # the window size and `low` the picture was last fitted to
var _seen_low := false
var _time := 0.0  # the second being measured
var _pictures := 0
var _run := 0  # slow seconds in a row, or seconds on trial
var _best := INF  # a picture's time in the best of them: one hitch decides nothing


## [the enlargement of the layout the picture is drawn at, the whole number it is then enlarged by]; [1.0, 0] is the old way.
static func fit(window: Vector2, stepped_down: bool) -> Array:
	var k: float = minf(window.x / VIEW.x, window.y / VIEW.y)
	if stepped_down or k <= 1.0:
		return [1.0, 0]
	var by: int = ceili(k * VIEW.y / LINES - 0.001)
	return [k / by, by]


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()  # not the delta: the engine shortens a very slow picture's
	if not busy and now - _at < 500000:  # longer is a hidden page or a stall
		judge((now - _at) / 1e6)
	_at = now
	var root: Window = get_tree().root
	if root.size == _seen and low == _seen_low:
		return
	_seen = root.size
	_seen_low = low
	var how := fit(root.size, low)
	root.oversampling_override = how[0] if how[1] > 1 else 0.0  # the letters' own size; 0: Godot works it out
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if how[1] > 0 else Window.CONTENT_SCALE_MODE_VIEWPORT
	if how[1] > 1:  # Godot has no setting for this: the same layout in a smaller picture, shown on the same place
		var px: Vector2 = (VIEW * how[0]).floor()
		RenderingServer.viewport_set_size(root.get_viewport_rid(), int(px.x), int(px.y))
		RenderingServer.viewport_set_global_canvas_transform(root.get_viewport_rid(), Transform2D(0.0, px / VIEW, 0.0, Vector2.ZERO))


## One picture's time.
func judge(delta: float) -> void:
	_time += delta
	_pictures += 1
	if _time < 1.0:
		return
	var mean: float = _time / _pictures
	_time = 0.0
	_pictures = 0
	if _before == 0.0 and (low or mean <= maxf(_slow, 1.1 / screen)):
		_start_over()
		return
	_run += 1
	_best = minf(_best, mean)
	if _run < PATIENCE:
		return
	if not low:
		low = true
		_before = _best
	else:
		if _best > _before * GAIN:
			low = false
			_slow = _before * WORSE
		_before = 0.0
	_start_over()


## A new fight starts (main.gd): the one moment a stepped-down picture may go back up, under the cloud.
func new_fight() -> void:
	_start_over()
	if low and _tries > 0:
		low = false
		_tries -= 1
		_before = 0.0


func _start_over() -> void:
	_run = 0
	_best = INF
