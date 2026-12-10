"""A fighter's move data as a markdown table for his moveset doc, beside another fighter's for comparison.

  python tools/art/fighter_check/table.py katana short_sword      # content/moves/<name>.json; prints to stdout

Frames count from 0 (Ultimate's lists count from 1: add 1). Damage in percent. Each hitbox: lowest id first.
"""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parents[3]


def moves(name):
    return json.loads((ROOT / "content/moves" / f"{name}.json").read_text(encoding="utf-8"))["moves"]


def hits(m):
    """[(frames, damage, tags)] in id order; hitboxes that share frames, damage and tags are one entry."""
    out = []
    for h in m["hitboxes"]:
        e = (f"{h['from']}-{h['to']}", h["damage"] / 10, " ".join(t for t in h["tags"] if t in ("sweetspot", "sourspot", "late", "meteor", "back")))
        if e not in out:
            out.append(e)
    return out


def row(m):
    hs = hits(m)
    span = sorted({h[0] for h in hs}, key=lambda s: int(s.split("-")[0]))
    return ", ".join(span), m["iasa"], " / ".join(f"{d:g}" + (f" ({t})" if t else "") for _, d, t in hs)


if __name__ == "__main__":
    a, b = moves(sys.argv[1]), moves(sys.argv[2])
    print(f"| Move | Hits on frames | Free to act on | Landing lag | Damage % | Launch (angle, base/growth) | {sys.argv[2]}: hits, free, damage |")
    print("|---|---|---|---|---|---|---|")
    for name, m in a.items():
        f, i, d = row(m)
        launch = "; ".join(dict.fromkeys(f"{h['angle']}, {h['bkb']}/{h['kbg']}" for h in m["hitboxes"]))
        o = "{}; {}; {}".format(*row(b[name])) if name in b else ""
        print(f"| {name} | {f} | {i} | {m.get('landing_lag', '')} | {d} | {launch} | {o} |")
