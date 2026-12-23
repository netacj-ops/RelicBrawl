// The loading page's piece download (tools/net/web_shell.html), run without a browser:  node tools/net/pieces_test.mjs
// It takes the page's own lines between "index.pck comes in pieces" and "engine.startGame", gives them a pretend
// server, and checks: the pieces join to the pack in order; a short piece, a piece with other content and a failed
// request are asked for again past the cache; never more than AHEAD + 1 requests at once; a piece that never comes
// shows the notice and hands the engine nothing wrong.
import { readFileSync } from "node:fs";
import { createHash, webcrypto } from "node:crypto";
import assert from "node:assert/strict";

const page = readFileSync(new URL("./web_shell.html", import.meta.url), "utf8");
const from = page.indexOf("// index.pck comes in pieces"), to = page.indexOf("engine.startGame(");
assert(from > 0 && to > from, "the page's download lines were not found");
const hex = (data) => createHash("sha256").update(data).digest("hex");

function setUp(pieces, faults) {
	const pack = Buffer.concat(pieces);
	const list = pieces.map((p) => [hex(p).slice(0, 32), p.length, hex(p).slice(0, 32)]);
	const code = page.slice(from, to).replace("@PCK_NAME@", hex(pack).slice(0, 16)).replace("@PCK_TOTAL@", String(pack.length)).replace("@PCK_LIST@", JSON.stringify(list));
	const seen = { asked: [], most: 0, now: 0, notice: "" };
	const window = { crypto: webcrypto };
	window.fetch = async (url, options) => {  // the pretend server
		const file = url.replace("pck/", ""), k = list.findIndex((p) => p[0] === file);
		const tries = seen.asked.filter((a) => a.file === file).length;
		seen.asked.push({ file, cache: options.cache });
		seen.most = Math.max(seen.most, ++seen.now);
		await new Promise((r) => setTimeout(r, 5));
		seen.now--;
		const fault = (faults[k] || [])[tries];
		if (fault === "fail") throw new TypeError("network");
		if (fault === "404" || k < 0) return new Response("not found", { status: 404 });
		if (fault === "short") return new Response(pieces[k].subarray(0, pieces[k].length - 1));
		if (fault === "other") return new Response(Buffer.from(pieces[k]).fill(250));
		return new Response(pieces[k]);
	};
	const run = new Function("window", "crypto", "displayFailureNotice", "setTimeout", code + "\nreturn window.fetch;");
	const fetchPack = run(window, webcrypto, (text) => { seen.notice = text; }, (f) => setTimeout(f, 1));  // retries wait 1 ms here
	return { pack, seen, fetchPack };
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
console.log("pieces_test: all passed");
process.exit(0);
