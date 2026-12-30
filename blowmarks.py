"""blowmarks.py <game> <probe.gd>: the finishing blow's probe put into a test copy of the game."""
import sys, shutil
g = sys.argv[1]; shutil.copy(sys.argv[2], g + "/view/probe_blow.gd")
p = g + "/view/main.gd"; t = open(p, encoding="utf-8").read()
for old, new in [
    ("\tfor _n in Replays.steps():\n", "\tif _probe_blow.wait():\n\t\treturn\n\tfor _n in Replays.steps():\n"),
    ("\t\tTraining.hold_damage(sim)", "\t\t_probe_blow.blow(inputs)\n\t\tTraining.hold_damage(sim)"),
    ('\t\t\t"overlay":\n', '\t\t\t"loser":\n\t\t\t\tpicks[1] = kv[1]\n\t\t\t"blow":\n\t\t\t\t_probe_blow.percent = int(kv[1].get_slice("/", 0))\n\t\t\t\t_probe_blow.from_edge = int(kv[1].get_slice("/", 1))\n\t\t\t"overlay":\n'),
    ("func _read_args() -> void:\n", 'var _probe_blow: Node = preload("res://view/probe_blow.gd").new()\n\n\nfunc _read_args() -> void:\n\t_probe_blow.main = self\n\tadd_child(_probe_blow)\n')]:
    assert t.count(old) == 1, (old, t.count(old))
    t = t.replace(old, new)
open(p, "w", encoding="utf-8", newline="\n").write(t)
