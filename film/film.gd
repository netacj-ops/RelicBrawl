extends SceneTree


func _init() -> void:
	for commit: String in ["802fd01b2fc37cde6232cb86a137b51550fe6e21", "fb460bfb22e2ebd06031d26d8aca9fb412617d93"]:
		_other(commit)
		for n in 2:
			_profile(commit.left(8), n)
	quit()


func _other(commit: String) -> void:
	var out: Array = []
	var game := ProjectSettings.globalize_path("res://")
	var f := FileAccess.open("res://_film/other.sh", FileAccess.WRITE)
	f.store_string("""
cd "$1/.."
if [ "$3" != here ] && [ ! -d "v_$3" ]; then
git init -q "v_$3"; cd "v_$3"; git remote add origin https://github.com/netacj-ops/RelicBrawl.git
git sparse-checkout set --no-cone '/*' '!/art/reference/' '!/art/models/'
git fetch -q --depth 1 --filter=blob:none origin "$3" 2>&1 && git checkout -q FETCH_HEAD 2>&1
cp -r ../game/.godot .godot; mkdir -p _film; cp ../game/_film/one.gd _film/film.gd
"$2" --headless --path . --import > /dev/null 2>&1; cp ../game/_film/pack.gd _film/; [ -f view/drawings.gd ] && "$2" --headless --path . -s res://_film/pack.gd 2>&1 | grep -a PACKED; cd ..
fi
d="v_$3"; [ "$3" = here ] && { d=game; cp game/_film/one.gd game/_film/two.gd; }; s=film; [ "$3" = here ] && s=two
echo "$PWD/$d $s" > /tmp/where
rm -f /tmp/o.avi
""")
	f.close()
	OS.execute("bash", [game + "_film/other.sh", game, OS.get_executable_path(), commit], out, true)
	print("VERSION ", commit.left(8), " ", "".join(out))


## Runs the game with this as its debugger and adds up what each function took.
func _profile(who: String, n: int) -> void:
	var where: PackedStringArray = FileAccess.get_file_as_string("/tmp/where").strip_edges().split(" ")
	var server := TCPServer.new()
	var port: int = 6100 + randi() % 800
	server.listen(port, "127.0.0.1")
	var pid: int = OS.create_process(OS.get_executable_path(), ["--path", where[0], "--remote-debug", "tcp://127.0.0.1:%d" % port, "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "320x180", "-s", "res://_film/%s.gd" % where[1]])
	var until: int = Time.get_ticks_msec() + 170000
	while not server.is_connection_available() and Time.get_ticks_msec() < until:
		OS.delay_msec(10)
	var line := server.take_connection()
	if line == null:
		print("NO CONNECTION")
		return
	var peer := PacketPeerStream.new()
	peer.input_buffer_max_size = 1 << 24
	peer.stream_peer = line
	var names := {}
	var part := ""
	var sums := {START = {}, FIGHT = {}}
	var heads := {START = [], FIGHT = []}
	var worst: Array = []
	var on := false
	while Time.get_ticks_msec() < until and part != "END":
		line.poll()
		if line.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		if not on:
			on = true
			peer.put_var(["profiler:servers", 1, [true, [4000, false]]])
		if peer.get_available_packet_count() == 0:
			OS.delay_usec(300)
			continue
		var got: Variant = peer.get_var()
		if not got is Array or got.size() < 3:
			continue
		match String(got[0]):
			"debug_enter":
				print("STOPPED ", got[2])
				peer.put_var(["continue", 1, []])
			"output":
				for text: String in got[2][0]:
					if "@@ " in text:
						part = text.split("@@ ")[1].split(" ")[0].strip_edges()
					if "ms" in text or "ERROR" in text:
						print(text.strip_edges())
			"servers:function_signature":
				names[int(got[2][1])] = String(got[2][0]).get_file()
			"servers:profile_frame":
				if sums.has(part):
					_add(got[2], sums[part], heads[part], worst if part == "START" else null)
	OS.kill(pid)
	for key: String in sums:
		var count: int = heads[key].size()
		if count == 0:
			print("NOTHING for ", key)
			continue
		var mean := [0.0, 0.0, 0.0, 0.0]
		for h: Array in heads[key]:
			for k in 4:
				mean[k] += h[k] * 1000.0 / count
		print("@ %s run %d %s: %d pictures, ms a picture: whole %.2f process %.2f physics %.2f script %.2f" % ([who, n, key, count] + mean))
		var ids: Array = sums[key].keys()
		for by in 2:
			ids.sort_custom(func(a: int, b: int) -> bool: return sums[key][a][by + 1] > sums[key][b][by + 1])
			for id: int in ids.slice(0, [70, 45][by]):
				var s: Array = sums[key][id]
				print("%s %s %s us %s own %s calls %.2f %s" % [["OWN", "ALL"][by], who, key, String.num(s[2] * 1e6 / count, 1), String.num(s[1] * 1e6 / count, 1), float(s[0]) / count, names.get(id, id)])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for w: Array in worst.slice(0, 10):
		var top: Array = w[4]
		print("WORST %s run %d picture %d: whole %.0f process %.0f physics %.0f script %.0f: %s" % [who, n, w[5], w[0] * 1000.0, w[1] * 1000.0, w[2] * 1000.0, w[3] * 1000.0,
			", ".join(top.map(func(t: Array) -> String: return "%s %.1f x%d" % [names.get(t[0], t[0]), t[1] * 1000.0, t[2]]))])


## By name "OWN"/"ALL": [calls, own seconds, seconds with what it calls].
func _add(d: Array, sum: Dictionary, heads: Array, worst: Variant) -> void:
	heads.append([float(d[1]), float(d[2]), float(d[3]), float(d[5])])
	var at := 7
	for s in int(d[6]):
		at += 2 + int(d[at + 1])
	at += 1
	var wide: int = 5 if (d.size() - at) % 5 == 0 and (d.size() - at < 10 or d[at + 5] is int and not d[at + 4] is int) else 4
	var top: Array = []
	while at + wide <= d.size():
		var id := int(d[at])
		if not sum.has(id):
			sum[id] = [0, 0.0, 0.0]
		sum[id][0] += int(d[at + 1])
		sum[id][1] += float(d[at + 2])
		sum[id][2] += float(d[at + 3])
		top.append([id, float(d[at + 2]), int(d[at + 1])])
		at += wide
	if worst != null:
		top.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		worst.append([float(d[1]), float(d[2]), float(d[3]), float(d[5]), top.slice(0, 7), heads.size()])
