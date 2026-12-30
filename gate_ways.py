"""gate_ways.py <gate.mjs>: NOKEYS=1 presses nothing once frame 300 is reached; the run ends at frame 900 on both seats, or some seconds after a loss."""
import sys
p = sys.argv[1]; t = open(p, encoding="utf-8").read()
for old, new in [
    ('games.forEach(click);\nlet live = n;', 'if (!process.env.NOKEYS) games.forEach(click);\nconsole.log(process.env.NOKEYS ? "-- no click or key from here on" : "-- clicks and keys from here on");\nlet live = n, after = 0;'),
    ('  if (drop && t === seconds) {', '  if ([0, 1].every((s) => lines.some((l) => l.startsWith(`NET seat ${s} frame 900 `)))) { console.log("-- both at frame 900"); break; }\n  if (lines.some((l) => / lost seat /.test(l)) && ++after > 12) { console.log("-- ended after a loss"); break; }\n  if (process.env.NOKEYS) { await sleep(450); continue; }\n  if (drop && t === seconds) {'),
    ('"about:blank"]);', '"--disable-features=WebRtcHideLocalIpsWithMdns", "--host-resolver-rules=MAP *.workers.dev ~NOTFOUND", "about:blank"]);')]:
    assert t.count(old) == 1, (old, t.count(old)); t = t.replace(old, new)
open(p, "w", encoding="utf-8", newline="\n").write(t)
