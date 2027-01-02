class_name Packs
## Title first on the web (tools/net/cut_pck.py `first`, tools/net/web_shell.html): the game starts with a first pack
## that holds everything but the fighters' own folders, and the page fetches one pack a fighter behind it. Here the
## game mounts each pack as it arrives and knows which fighters are still on their way. Anywhere else (the desktop
## game, a web export in one pack) `on` stays false and every fighter is here.

const EVERY := 20  # drawn frames between two looks at the page (view/main.gd)

static var on := false  # this page fetches packs behind the game
static var stalled := false  # the connection dropped: the page goes on asking by itself, where it stopped
static var came := 0  # bytes come in behind the game, of any pack: it grows while the line is alive
static var gone := false  # a newer version went up, or a pack would not mount: the rest needs a fresh page
static var waits := ""  # what a fight waits for, in words (view/main.gd sets it, view/transition.gd shows it); "" nothing
static var _packs: Dictionary = {}  # "fighter/<id>", "title/<pair>" (a fight of view/title_screen.gd) or "song/<map>" (view/music.gd) -> [bytes, bytes in, 1 once its file is written, the file]
static var _here: Dictionary = {}  # the groups mounted
static var _tried: Dictionary = {}  # each pack is mounted once
static var _looked := false


## Looks at the page; the fighters whose packs came in whole since the last look, mounted now; "finish": the finishing blow's sounds.
static func poll() -> PackedStringArray:
	_looked = true
	if not OS.has_feature("web"):
		return PackedStringArray()
	var text := str(JavaScriptBridge.eval("window.relicPacks ? window.relicPacks.state() : ''", true))
	if text == "":
		return PackedStringArray()  # a game in one pack has no such page part; parsing "" prints an error
	var got: Variant = JSON.parse_string(text)
	return take(got) if got is Dictionary else PackedStringArray()


## The page's state (laterPacks().state() in the shell), taken in: see poll().
static func take(state: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	on = true
	_packs = state.get("packs", {})
	stalled = bool(state.get("stalled", false))
	came = int(state.get("came", 0))
	gone = gone or bool(state.get("gone", false))
	for group: String in _packs:
		if int(_packs[group][2]) == 1 and not _tried.has(group):
			if TitleScreen.reading:
				return out  # its thread reads files now, and mounting must have them alone: at the next look
			Ahead.finish()
			_tried[group] = true
			if ProjectSettings.load_resource_pack(String(_packs[group][3]), false):
				_here[group] = true
				if group.begins_with("fighter/") or group == "sound/finish":  # the title looks for its fights itself
					out.append(group.get_slice("/", 1))
					return out  # one a look: five at once stood still for seconds
			else:
				push_error("Packs: %s would not mount" % group)
				gone = true
	return out


## True while fighter `id`'s files are still on their way: he is not to be shown or picked, nor stood in for.
static func missing(id: String) -> bool:
	return coming("fighter/" + id)


## True while the pack `group` is not mounted yet; one the page does not know is in the first pack.
static func coming(group: String) -> bool:
	if not _looked:
		poll()  # the first fighter is made before the first frame
	return on and _packs.has(group) and not _here.has(group)


## Those of `ids` still on their way.
static func late(ids: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids:
		if missing(id) and not id in out:
			out.append(id)
	return out


## Every fighter still on his way.
static func left() -> PackedStringArray:
	var all := PackedStringArray()
	for group: String in _packs:
		all.append(group.get_slice("/", 1))
	return late(all)


## Fighter `id` is wanted now: his pack is fetched next.
static func want(id: String) -> void:
	hurry("fighter/" + id)


## The pack `group` is fetched next.
static func hurry(group: String) -> void:
	if coming(group) and OS.has_feature("web"):
		JavaScriptBridge.eval("window.relicPacks.want('%s')" % group.c_escape())


## How much of these fighters' packs is in, 0 to 100.
static func part(ids: PackedStringArray) -> int:
	var all := 0.0
	var got := 0.0
	for id in ids:
		var p: Array = _packs.get("fighter/" + id, [])
		if p.size() >= 2:
			all += float(p[0])
			got += float(p[1])
	return int(100.0 * got / all) if all > 0.0 else 100


## What to say while `ids` are waited for, in the pixel font's letters (FighterSelect.PIXELS has no %); "" if none is late.
static func words(ids: PackedStringArray) -> String:
	var waited: PackedStringArray = late(ids)
	if waited.is_empty():
		return ""
	if gone:
		return "A NEW VERSION IS OUT: PLEASE REFRESH THE PAGE"
	return ("NO CONNECTION: IT GOES ON BY ITSELF, %d OF 100" if stalled else "LOADING %d OF 100") % part(waited)
