// The runner's own rooms Worker is up once it answers anything: this script has no page origin, so it is refused; the game pages have one.
for (let i = 0; i < 60; i++) {
  const got = await new Promise((r) => { try { const w = new WebSocket("ws://localhost:8787/room/new"); setTimeout(() => { r(""); w.close(); }, 3000);
    w.onopen = () => w.send(JSON.stringify({ hello: "probe", seats: 8 })); w.onmessage = (e) => { r(e.data); w.close(); }; w.onerror = (e) => { if (i % 10 === 0) console.log("error:", e.message, e.error?.cause?.message ?? ""); r(""); }; } catch { r(""); } });
  if (got) { console.log("own rooms answer:", got.slice(0, 200)); process.exit(0); }
  await new Promise((r) => setTimeout(r, 1000));
}
process.exit(1);
