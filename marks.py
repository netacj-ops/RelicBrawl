"""marks.py <game>: lines in the console that say where the game is (test copy only)."""
import sys
def put(path, pairs):
    t = open(path, encoding="utf-8").read()
    for old, new in pairs:
        assert t.count(old) == 1, (path, old, t.count(old))
        t = t.replace(old, new)
    open(path, "w", encoding="utf-8", newline="\n").write(t)
g = sys.argv[1]
put(g + "/view/main.gd", [
    ("func _open_results() -> void:\n", 'func _open_results() -> void:\n\tprint("TEST results")\n'),
    ("func _open_versus() -> void:\n", 'func _open_versus() -> void:\n\tprint("TEST versus opens")\n'),
    ("func _end_versus() -> void:\n", 'func _end_versus() -> void:\n\tprint("TEST versus over")\n'),
    ('\t_still = Packs.coming("map/" + id)\n', '\t_still = Packs.coming("map/" + id)\n\tprint("TEST map %s, its pack still to come: %s" % [id, _still])\n'),
    ("\t\t\t_still = false\n", '\t\t\t_still = false\n\t\t\tprint("TEST map alive")\n')])
put(g + "/view/packs.gd", [("\t\t\t\t_here[group] = true\n", '\t\t\t\t_here[group] = true\n\t\t\t\tprint("TEST mounted ", group)\n')])
