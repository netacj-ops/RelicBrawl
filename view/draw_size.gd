class_name DrawSize
extends Node
## The size the game is drawn at. The layout is always 960 x 540; the picture has the window's own pixels, so finely
## drawn fighters keep their detail. At most LINES high: a taller window gets a whole fraction of its own size (1440
## lines: 720), which it enlarges evenly. A PC that stays slow gets the old way, 960 x 540 enlarged; a fight's first seconds
## do not count, they load. After a stretch at full pace the size goes back up at the next fight's start, each time after a longer one. If the smaller
## picture turns out no faster, the size was not to blame and it goes back up too, also at the next fight's start: in a fight it changes once at most. A window under 960 x 540 always has the old way. Nothing here reads the sim.

const VIEW := Vector2(960, 540)
const LINES := 1080
const SLOW := 0.0185  # seconds a picture: under 54 a second; on a slower screen 1.1 of its own pictures
const PATIENCE := 3  # slow seconds in a row before the step down
const GAIN := 0.92  # stepped down for PATIENCE seconds, a picture must take under this share of its time before
const SETTLE := 3.0  # a new fight's first seconds say nothing of this computer's speed: it still loads
const GOOD := 10  # seconds in a row at full pace before a stepped-down picture goes back up
const LONGER := 3  # after each step down that followed, this many times as many: a slow PC does not flicker
const WORSE := 1.25  # where it did not: this much slower again before the next step down

static var held := false  # the picture stays large however slow: for measuring (main.gd _for_this_visit)
static var low := false  # static, as the settings below: kept across main.gd's new scene after an online session
static var _up := false  # the way back up is due: taken when the next fight starts, never in the middle of one (sharp, soft, sharp read as a fault)
static var _wait := GOOD  # the seconds at full pace before the next way up
static var _slow := SLOW  # kept for the visit: a size that was not to blame is not tried again each fight, which would leave every fight soft from its sixth second
static var _before := 0.0  # a picture's time before the step down, while the smaller size is on trial
var screen := DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate() >= 24.0 else 60.0  # pictures a second; the browser does not say, and Windows may say 1
var busy := false  # main.gd is reading art: these pictures do not count
var covered := false  # a menu, the camp, the versus screen, the loading screen or the tempest is up (main.gd): nor these, no fight is seen
var _at := 0  # the clock at the last picture
var _seen := Vector2i.ZERO  # the window size and `low` the picture was last fitted to
var _seen_low := false
var _time := 0.0  # the second being measured
var _pictures := 0
var _settle := 0.0  # seconds of SETTLE left
var _good := 0  # seconds in a row at full pace while stepped down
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
	if now - _at < 500000:  # longer is a hidden page or a stall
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
	if busy or covered or held:
		return
	if _settle > 0.0:
		_settle -= delta
		return
	_time += delta
	_pictures += 1
	if _time < 1.0:
		return
	var mean: float = _time / _pictures
	_time = 0.0
	_pictures = 0
	if low and not _up and _before == 0.0:
		_good = _good + 1 if mean <= maxf(_slow, 1.1 / screen) else 0  # this PC's own pace: a browser held at 50 never shows 54
		if _good >= _wait:
			_up = true
			_wait *= LONGER
			_good = 0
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
			_up = true
			_slow = _before * WORSE
		_before = 0.0
	_start_over()


## A new fight starts, or what covered its start has gone (main.gd).
func new_fight() -> void:
	if _up or _before > 0.0:  # due, or a trial the last fight's end cut short: it starts sharp and may be tried again
		low = false
		_up = false
	_start_over()
	_time = 0.0
	_pictures = 0
	_settle = SETTLE
	_before = 0.0


func _start_over() -> void:
	_run = 0
	_best = INF
