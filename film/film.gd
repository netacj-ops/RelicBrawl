extends SceneTree
## Stills of the friends' screens. No server: the line only takes words put in here.

var main: Node
var f: Friends


class Quiet:
	extends Friends

	func _process(_d: float) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for k in 40:
		await process_frame
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)


func _card(t: String, c: String, w: String, n: int) -> Dictionary:
	return {"title": t, "card": c, "fighter": w, "alt": 0, "wins": n, "matches": n * 2, "kos": n * 5}


func _run() -> void:
	main = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	for k in 30:
		await process_frame
	Menu.online = true
	f = Quiet.new("ws://localhost:1")
	root.add_child(f)
	Friends.now = f
	f._same_player()
	var t: Array = Records.feats().filter(func(x: Dictionary) -> bool: return x.has("title")).map(func(x: Dictionary) -> String: return x["id"])
	f._take({"all": [{"id": 1.0, "is": "asks", "name": "Alva", "card": _card(t[3], "fjord", "huscarl", 41)}, {"id": 2.0, "is": "friends", "on": true, "mmr": 1480.0, "name": "Bo", "card": _card(t[10], "harlech", "knight", 210)},
		{"id": 3.0, "is": "friends", "on": true, "mmr": 1120.0, "name": "Tamsin", "card": _card("", "temple", "jaguar", 12)}, {"id": 4.0, "is": "friends", "on": false, "mmr": 1830.0}, {"id": 5.0, "is": "asked"}]})
	f._keep(4, "Old Harald", _card(t[20], "malbork", "monk", 388))
	f._keep(5, "Quill", _card("", "quay", "pirate", 7))
	f._put({"id": 4.0, "is": "friends", "on": false, "mmr": 1830.0})
	f._put({"id": 5.0, "is": "asked"})
	Records.entry(Profile.name_of(), true)["career"]["rivals"]["Bo"] = {"won": 7, "lost": 4, "last": 1, "at": 3}
	main._open_menu("Friends")
	await _shot("menu")
	f._take({"call": 2.0, "code": "ABCDE"})
	var list := FriendsScreen.new()
	Menu.over(main.menu, list)
	list.lines[2].grab_focus.call_deferred()
	await _shot("list")
	list._open(2)
	f.call_from = {}
	await _shot("one")
	quit()
