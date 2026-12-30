"""bbmarks.py <game> <bb.gd>: the Blackbeard probe and the marks that say where the game is, in a test copy of the game."""
import sys, shutil, pathlib, runpy
g = sys.argv[1]; shutil.copy(sys.argv[2], g + "/view/probe_bb.gd")
p = g + "/view/main.gd"; t = open(p, encoding="utf-8").read()
for old, new in [
    ("\tfor _n in Replays.steps():\n", "\tif _probe_bb.wait():\n\t\treturn\n\tfor _n in Replays.steps():\n"),
    ("\t\tTraining.hold_damage(sim)", "\t\t_probe_bb.feed(inputs)\n\t\tTraining.hold_damage(sim)"),
    ('\t\t\t"overlay":\n', '\t\t\t"who":\n\t\t\t\tfor k in kv[1].split("+").size():\n\t\t\t\t\tpicks[k] = kv[1].split("+")[k]\n\t\t\t"probe":\n\t\t\t\t_probe_bb.mode = kv[1]\n\t\t\t"overlay":\n'),
    ("func _read_args() -> void:\n", 'var _probe_bb: Node = preload("res://view/probe_bb.gd").new()\n\n\nfunc _read_args() -> void:\n\t_probe_bb.main = self\n\tadd_child(_probe_bb)\n')]:
    assert t.count(old) == 1, (old, t.count(old))
    t = t.replace(old, new)
open(p, "w", encoding="utf-8", newline="\n").write(t)
sys.argv = ["marks.py", g]; runpy.run_path(str(pathlib.Path(__file__).with_name("marks.py")))
