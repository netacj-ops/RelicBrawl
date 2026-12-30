"""words.py <out> <words of a.html> <of b.html> ...: copies of index.html that start the game with these command words (commas between them, ; for a comma)."""
import sys, re, json
t = open(sys.argv[1] + "/index.html", encoding="utf-8").read()
for name, words in zip("abcdef", sys.argv[2:]):
    new, n = re.subn(r'(const GODOT_CONFIG = \{"args":)\[\]', lambda m: m[1] + json.dumps([w.replace(";", ",") for w in words.split(",")]), t)
    assert n == 1, n
    open(sys.argv[1] + "/%s.html" % name, "w", encoding="utf-8").write(new)
