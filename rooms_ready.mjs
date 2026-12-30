// The runner's own rooms Worker answers a hello with a room code, or this fails.
for (let i = 0; i < 60; i++) {
  const got = await new Promise((r) => { try { const w = new WebSocket("ws://localhost:8787/room/new"); setTimeout(() => { r(""); w.close(); }, 3000);
    w.onopen = () => w.send(JSON.stringify({ hello: "probe", seats: 8 })); w.onmessage = (e) => { r(e.data); w.close(); }; w.onerror = (e) => { if (i % 10 === 0) console.log("error:", e.message, e.error?.cause?.message ?? ""); r(""); }; } catch { r(""); } });
  if (/"code"/.test(got)) { console.log("own rooms answer:", got.replace(/"code":"\w+"/, '"code":"..."').slice(0, 300)); process.exit(0); }
  if (got) console.log("said:", got.slice(0, 200));
  await new Promise((r) => setTimeout(r, 1000));
}
process.exit(1);
