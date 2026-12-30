// The loading page's piece download (tools/net/web_shell.html), run without a browser:  node tools/net/pieces_test.mjs
// It takes the page's own lines between "index.pck comes in pieces" and "engine.startGame", gives them a pretend
// server, and checks: the pieces join to the pack in order; a short piece, a piece with other content and a failed
// request are asked for again past the cache; never more than AHEAD + 1 requests at once; a piece that never comes
// shows the notice and hands the engine nothing wrong. And the packs behind the title (laterPacks): each is written
// whole into the engine's files, the one wanted goes next, a dropped line goes on by itself, a piece that is gone
// (a newer version went up) says so and writes nothing.
import { readFileSync } from "node:fs";
import { createHash, webcrypto } from "node:crypto";
import assert from "node:assert/strict";

const page = readFileSync(new URL("./web_shell.html", import.meta.url), "utf8");
const from = page.indexOf("// index.pck comes in pieces"), to = page.indexOf("engine.startGame(");
assert(from > 0 && to > from, "the page's download lines were not found");
const hex = (data) => createHash("sha256").update(data).digest("hex");

function setUp(pieces, faults, later = []) {
	const pack = Buffer.concat(pieces);
	const list = pieces.map((p) => [hex(p).slice(0, 32), p.length, hex(p).slice(0, 32)]);
	const code = page.slice(from, to).replace("@PCK_NAME@", hex(pack).slice(0, 16)).replace("@PCK_TOTAL@", String(pack.length)).replace("@PCK_LIST@", JSON.stringify(list)).replace("@PCK_LATER@", JSON.stringify(later.map(([group, parts]) =>
		[group, Buffer.concat(parts).length, hex(Buffer.concat(parts)).slice(0, 16), parts.map((p) => [hex(p).slice(0, 32), p.length, hex(p).slice(0, 32)])])));
	const behind = new Map(later.flatMap(([, parts]) => parts.map((p) => [hex(p).slice(0, 32), p])));
	const seen = { asked: [], most: 0, now: 0, notice: "", files: new Map() };
	const window = { crypto: webcrypto };
	window.fetch = async (url, options) => {  // the pretend server
		const file = url.replace("pck/", ""), k = list.findIndex((p) => p[0] === file);
		const tries = seen.asked.filter((a) => a.file === file).length;
		seen.asked.push({ file, cache: options.cache });
		seen.most = Math.max(seen.most, ++seen.now);
		await new Promise((r) => setTimeout(r, 5));
		seen.now--;
		const fault = (faults[k] || faults[file] || [])[tries];
		if (behind.has(file) && !fault) return new Response(behind.get(file));
		if (fault === "fail") throw new TypeError("network");
		if (fault === "404" || k < 0) return new Response("not found", { status: 404 });
		if (fault === "short") return new Response(pieces[k].subarray(0, pieces[k].length - 1));
		if (fault === "other") return new Response(Buffer.from(pieces[k]).fill(250));
		return new Response(pieces[k]);
	};
	const run = new Function("window", "crypto", "displayFailureNotice", "setTimeout", "engine", code + "\nreturn Object.assign(window.fetch, { runs });");
	const engine = { copyToFS: (path, data) => seen.files.set(path, Buffer.from(data)) };
	const fetchPack = run(window, webcrypto, (text) => { seen.notice = text; }, (f) => setTimeout(f, 1), engine);  // retries wait 1 ms here
	return { pack, seen, fetchPack, window };
}

// What a read gives once the notice is up ("waits": nothing). On a busy computer the four tries take their time: 10 s at most.
async function afterNotice(seen, read) {
	for (let k = 0; k < 1000 && seen.notice === ""; k++) await new Promise((r) => setTimeout(r, 10));
	return Promise.race([read, new Promise((r) => setTimeout(() => r("waits"), 50))]);
}

const pieces = Array.from({ length: 9 }, (_, k) => Buffer.alloc(1000 + 37 * k, k + 1));

{  // a clean download
	const { pack, seen, fetchPack } = setUp(pieces, {});
	const got = Buffer.from(await (await fetchPack("index.pck")).arrayBuffer());
	assert(got.equals(pack), "the pieces join to the pack");
	assert.equal(seen.asked.length, pieces.length);
	assert(seen.most > 1 && seen.most <= 5, "some at once, never more than AHEAD + 1: " + seen.most);
}
{  // every kind of bad piece once, then good
	const { pack, seen, fetchPack } = setUp(pieces, { 1: ["short"], 3: ["other"], 4: ["fail"], 6: ["404", "short", "other"] });
	const got = Buffer.from(await (await fetchPack("index.pck")).arrayBuffer());
	assert(got.equals(pack), "bad pieces are fetched again and the pack is whole");
	assert.equal(seen.asked.length, pieces.length + 6);
	const again = seen.asked.filter((a, n) => seen.asked.findIndex((b) => b.file === a.file) !== n);
	assert(again.every((a) => a.cache === "reload"), "a second try goes past the browser's cache");
	assert.equal(seen.notice, "");
}
{  // a piece that never comes: the notice, and the stream gives nothing after the good pieces before it
	const { seen, fetchPack } = setUp(pieces, { 2: ["other", "other", "other", "other"] });
	const reader = (await fetchPack("index.pck")).body.getReader();
	const first = await reader.read(), second = await reader.read();
	assert(Buffer.from(first.value).equals(pieces[0]) && Buffer.from(second.value).equals(pieces[1]));
	const third = await afterNotice(seen, reader.read());
	assert.equal(third, "waits", "nothing wrong is handed on");
	assert.match(seen.notice, /did not arrive \(2 of 9\)/);
}
{  // a page of an older version after a new one went up: its piece is gone (404), never another's content
	const { seen, fetchPack } = setUp(pieces, { 0: ["404", "404", "404", "404"] });
	const reader = (await fetchPack("index.pck")).body.getReader();
	assert.equal(await afterNotice(seen, reader.read()), "waits");
	assert.match(seen.notice, /refresh the page/);
}
const until = async (what) => { for (let n = 0; n < 400 && !what(); n++) await new Promise((r) => setTimeout(r, 5)); assert(what(), "it never happened"); };
const partsOf = (seed, count) => Array.from({ length: count }, (_, k) => Buffer.alloc(700 + 11 * k, seed + k));
{  // the packs behind the title: started by the first pack's last piece, written whole once the engine runs, the wanted one next
	const a = partsOf(40, 6), b = partsOf(60, 2), c = partsOf(80, 3);
	const { seen, fetchPack, window } = setUp(pieces, { [hex(a[4]).slice(0, 32)]: ["fail", "short"] }, [["fighter/a", a], ["fighter/b", b], ["fighter/c", c]]);
	assert.equal(window.relicPacks, undefined, "nothing is fetched behind before the first pack is in");
	await (await fetchPack("index.pck")).arrayBuffer();
	window.relicPacks.want("fighter/c");
	await until(() => JSON.parse(window.relicPacks.state()).packs["fighter/c"][1] === Buffer.concat(c).length);
	assert.equal(seen.files.size, 0, "no file before the engine runs");
	fetchPack.runs();
	await until(() => Object.values(JSON.parse(window.relicPacks.state()).packs).every((p) => p[2] === 1));
	const state = JSON.parse(window.relicPacks.state());
	for (const [group, parts] of [["fighter/a", a], ["fighter/b", b], ["fighter/c", c]])
		assert(seen.files.get(state.packs[group][3]).equals(Buffer.concat(parts)), group + " is written whole");
	assert.deepEqual([...seen.files.keys()], ["fighter/a", "fighter/c", "fighter/b"].map((g) => state.packs[g][3]), "the wanted pack came next");
	assert(!state.stalled && !state.gone);
	assert(state.came >= Buffer.concat([...pieces, ...a, ...b, ...c]).length, "every byte is counted as it comes");
}
{  // the line drops: it says so, goes on asking, and goes on by itself when the line is back
	const a = partsOf(40, 2), name = hex(a[1]).slice(0, 32);
	const { seen, fetchPack, window } = setUp(pieces, { [name]: Array(12).fill("fail") }, [["fighter/a", a]]);
	await (await fetchPack("index.pck")).arrayBuffer();
	fetchPack.runs();
	await until(() => JSON.parse(window.relicPacks.state()).stalled);
	assert.equal(seen.files.size, 0);
	await until(() => JSON.parse(window.relicPacks.state()).packs["fighter/a"][2] === 1);
	assert(!JSON.parse(window.relicPacks.state()).stalled && seen.files.size === 1);
}
{  // a newer version went up meanwhile: the piece is gone; the game is told, and nothing of the pack is written
	const a = partsOf(40, 2);
	const { seen, fetchPack, window } = setUp(pieces, { [hex(a[0]).slice(0, 32)]: Array(50).fill("404") }, [["fighter/a", a]]);
	await (await fetchPack("index.pck")).arrayBuffer();
	fetchPack.runs();
	await until(() => JSON.parse(window.relicPacks.state()).gone);
	assert.equal(seen.files.size, 0);
}
console.log("pieces_test: all passed");
process.exit(0);
