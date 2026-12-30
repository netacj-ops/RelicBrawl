extends SceneTree
const OLD := "7021c1d8187d01e275bbfa5f6f0816c133db385f"


func _init() -> void:
	var seen: Array = []
	for round_of in 2:
		for commit: String in [OLD, "here"]:
			_other(commit)
			for id: String in ["side22", "side60", "side110", "neutral60"]:
				var got := Image.load_from_file("/tmp/still_%s_%s.png" % ["game" if commit == "here" else "v_" + commit, id])
				if got != null and commit == OLD:
					got.save_png("/tmp/r%d_%s.png" % [round_of, id])
	var one: PackedStringArray = FileAccess.get_file_as_string("/tmp/sums_v_" + OLD).split("\n")
	var two: PackedStringArray = FileAccess.get_file_as_string("/tmp/sums_game").split("\n")
	seen.append("%d and %d pictures, different: %s" % [one.size(), two.size(), range(mini(one.size(), two.size())).filter(func(k: int) -> bool: return one[k] != two[k])])
	print("FILES ", seen)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for id: String in ["side22", "side60", "side110", "neutral60"]:
		var a := Image.load_from_file("/tmp/r0_%s.png" % id)
		var again := Image.load_from_file("/tmp/r1_%s.png" % id)
		var b := Image.load_from_file("/tmp/still_game_%s.png" % id)
		if a == null or b == null or again == null:
			print("SAME ", id, " missing")
			continue
		print("SAME %s old/new %s, old/old %s" % [id, _differ(a, b), _differ(a, again)])
		b.save_png("res://_film/out/stills/%s_new.png" % id)
		a.save_png("res://_film/out/stills/%s_old.png" % id)
	quit()


## [colour values that differ, how many by more than 2, by more than 8, the most]
func _differ(a: Image, b: Image) -> Array:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var x: PackedByteArray = a.get_data()
	var y: PackedByteArray = b.get_data()
	var out := [0, 0, 0, 0]
	if x == y:
		return out
	for k in x.size():
		var d: int = absi(x[k] - y[k])
		if d > 0:
			out[0] += 1
			out[1] += int(d > 2)
			out[2] += int(d > 8)
			out[3] = maxi(out[3], d)
	return out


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
"$2" --headless --path . --import > /dev/null 2>&1; cd ..
fi
d="v_$3"; [ "$3" = here ] && { d=game; cp game/_film/one.gd game/_film/two.gd; }; s=film; [ "$3" = here ] && s=two
"$2" --path "$d" --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --write-movie /tmp/o.avi --fixed-fps 60 -s res://_film/$s.gd 2>&1 | grep -aE "^ONE|SCRIPT ERROR|SHADER ERROR|fatal" -A2 | head -30
rm -f /tmp/o.avi
""")
	f.close()
	OS.execute("bash", [game + "_film/other.sh", game, OS.get_executable_path(), commit], out, true)
	print("VERSION ", commit.left(8), " ", "".join(out))
