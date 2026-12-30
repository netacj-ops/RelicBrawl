import re, sys, json, pathlib, importlib.util
s = importlib.util.spec_from_file_location("c", "tools/net/cut_pck.py"); c = importlib.util.module_from_spec(s); s.loader.exec_module(c)
out = pathlib.Path(sys.argv[1]); _, total, pieces = c.read_list(out)
print("SIZE first %.1f MB" % (total / 1e6)); print("SIZE later " + ", ".join("%s %.1f" % (g[0], g[1] / 1e6) for g in c.read_later(out)))
pack = b"".join((out / "pck" / p[0]).read_bytes() for p in pieces); by = {}
_, _, files = c.entries(pack); names = [c.name_of(f[0]) for f in files]; at = {}
for f, n in zip(files, names):
    if n.endswith(".import"):
        for m in re.findall(rb'res://(\.godot/imported/[^"]+)', pack[f[1]:f[1] + f[2]]): at[m.decode()] = n
for f, n in zip(files, names):
    k = "/".join(at.get(n, n).split("/")[:3]); by[k] = by.get(k, 0) + f[2]
print("SIZE in first " + ", ".join("%s %.2f" % (k, v / 1e6) for k, v in sorted(by.items(), key=lambda x: -x[1])[:30]))
