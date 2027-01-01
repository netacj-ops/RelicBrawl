"""The crash comparison (handoff/crash_compare.sh): the same usual match again and again on three builds.
crash.py game <A|B|C|D> <game folder>: A, D: duel.py and oath.py as in the online check; B, C: nothing.
crash.py gate <A|B|C|D> <gate.mjs>: oath.py's gate, in B and C without the ?card=; all: the pages' workers listened to as well, every page's whole console kept, the browser named, the end at frame 1500."""
import os, re, subprocess, sys

do, which, p = sys.argv[1:4]
here = os.path.dirname(os.path.abspath(__file__))


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


def run(script, *args):
    subprocess.run([sys.executable, os.path.join(here, script), *args], check=True)


if do == "game" and which in "AD":
    run("duel.py", p)
    run("oath.py", "game", p)

if do == "gate":
    run("oath.py", "gate", p)
    if which not in "AD":
        patch(p, 'page(word + "&card=" + (games.length + 1))', "page(word)")
    patch(p, "for (const s of crashed) writeFileSync(`r/crash_${process.env.OATH ? \"oath\" : \"usual\"}_${", "for (const s in said) writeFileSync(`${process.env.OUT}/page_${")
    patch(p, "const ws = new WebSocket(", "console.log(`BROWSER ${version.Browser}`);\nconst ws = new WebSocket(")
    patch(p, "for (let t = 0; t < seconds * 2; t++) {\n", """for (let t = 0; t < seconds * 2; t++) {
  const far = new Set(lines.map((l) => l.match(/^NET seat (\\d) frame (\\d+)/)).filter((m) => m && Number(m[2]) >= 1500).map((m) => m[1]));
  if (far.size + crashed.size >= n) { console.log(`-- seats at frame 1500: ${[...far].sort().join(" ")}, pages crashed: ${[...crashed].map(who).join(", ") || "none"}`); break; }
""")
    # a worker's own exception, with its wasm stack: kept in its page's console and printed whole
    patch(p, "const m = JSON.parse(e.data);\n", """const m = JSON.parse(e.data);
  if (m.method === "Target.attachedToTarget" && m.sessionId) {
    const s = m.params.sessionId;
    workers[s] = { page: m.sessionId, n: Object.keys(workers).length + 1 };
    call("Runtime.enable", {}, s); call("Runtime.evaluate", { expression: "Error.stackTraceLimit = 60" }, s);
  }
  if (workers[m.sessionId]) {
    const w = workers[m.sessionId], d = m.params?.exceptionDetails, at = new Date().toISOString().slice(11, 23);
    if (m.method === "Runtime.consoleAPICalled") (said[w.page] ??= []).push(`${at} worker ${w.n} ${m.params.type} ` + m.params.args.map((a) => a.value ?? a.description ?? "").join(" "));
    if (m.method === "Runtime.exceptionThrown") {
      (said[w.page] ??= []).push(`${at} worker ${w.n} UNCAUGHT ` + JSON.stringify(d));
      console.log(`WORKER ${w.n} of ${who(w.page)} ${at}: ${d.text} ${d.exception?.description ?? d.exception?.value ?? ""}\\n` + (d.stackTrace?.callFrames || []).map((f) => `    frame ${f.functionName || "?"} ${f.url}:${f.lineNumber + 1}:${f.columnNumber + 1}`).join("\\n"));
      crashed.add(w.page);
    }
    if (m.method) return;
  }
""")
    patch(p, "const said = {}, ", "const workers = {}; // a worker's session -> its page\nconst said = {}, ")
    patch(p, '  await call("Runtime.enable", {}, sessionId);\n', """  await call("Runtime.enable", {}, sessionId);
  await call("Target.setAutoAttach", { autoAttach: true, waitForDebuggerOnStart: false, flatten: true }, sessionId);
""")
    patch(p, "`(() => { const O = RTCPeerConnection;", "`(() => { Error.stackTraceLimit = 60; const O = RTCPeerConnection;")
    patch(p, "const shot = await call(", 'console.log(`workers heard: ${Object.keys(workers).length}`);\nconst shot = await call(')
