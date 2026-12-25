class_name Ahead
## Reads art beside the game while a menu is up: come() has a thread read the file and says when the load() of it costs
## nothing. A large sheet read on the main thread held a press up for as long as it took. View only.

const REST_MS := 400  # after a press nothing new is begun for so long: the player comes first

static var beside := false  # true while a menu reads ahead (view/main.gd); false: whoever needs a file reads it at once
static var alone := OS.has_feature("web")  # no thread reads: in the browser it may need the main thread to go on, so a wait for it there can freeze the page
static var pressed := -REST_MS  # when the last press came, in ms
static var waits := false  # come() said no since this was last set to false
static var _asked := {}  # the files a thread reads now
static var _held: Array[Resource] = []  # the last few that came, so the load() finds them


## True when load(path) may be called: always, unless a menu reads ahead and the file is still on its way.
static func come(path: String) -> bool:
	if not _asked.has(path):
		if alone or not beside or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path) != OK:
			return true
		_asked[path] = true
	if beside and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		waits = true
		return false
	_held.append(ResourceLoader.load_threaded_get(path))
	if _held.size() > 4:
		_held.pop_front()
	_asked.erase(path)
	return true


## Waits for every file a thread still reads: the engine's list of packed files has no lock, so none may be read while
## a pack is mounted (Packs.take).
static func finish() -> void:
	for path: String in _asked:
		_held.append(ResourceLoader.load_threaded_get(path))
	_asked.clear()


## Whether the player pressed something a moment ago.
static func player_first() -> bool:
	return Time.get_ticks_msec() - pressed < REST_MS


## Every event of the window, before any screen takes it.
static func heard(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	if (stick != null and absf(stick.axis_value) > 0.5) or (stick == null and event.is_pressed()):
		pressed = Time.get_ticks_msec()
