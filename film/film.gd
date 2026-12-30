extends SceneTree


func _init() -> void:
	for commit: String in ["802fd01b2fc37cde6232cb86a137b51550fe6e21", "7021c1d8187d01e275bbfa5f6f0816c133db385f"]:
		_other(commit)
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
for n in 1 2; do "$2" --path "$d" --rendering-driver opengl3 --audio-driver Dummy --resolution 320x180 -s res://_film/$s.gd < /dev/null 2>&1 | grep -aE "^START|^FIGHT|^@@ END|SCRIPT ERROR|Parse"; done
timeout 200 "$2" --debug --profiling --path "$d" --rendering-driver opengl3 --audio-driver Dummy --resolution 320x180 -s res://_film/$s.gd < /dev/null > /tmp/prof.txt 2>&1
wc -l /tmp/prof.txt;  grep -an "FRAME\|@@" /tmp/prof.txt | head -5; sed -n '/@@ FIGHT/,+45p' /tmp/prof.txt | cut -c1-160
rm -f /tmp/o.avi
""")
	f.close()
	OS.execute("bash", [game + "_film/other.sh", game, OS.get_executable_path(), commit], out, true)
	print("VERSION ", commit.left(8), " ", "".join(out))
