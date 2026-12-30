// The loading page's own script (Loader in tools/net/web_shell.html), run without a browser:  node tools/net/loader_test.mjs
// It checks: the glow never goes back and never runs ahead of the bytes; an unknown size shows no number; a silent download says how long;
// a failure stays and is not covered by a late hide; hide takes the screen away once.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";

const page = readFileSync(new URL("./web_shell.html", import.meta.url), "utf8");
const from = page.indexOf("const Loader = (() => {"), to = page.indexOf("</script>", from);
assert(from > 0 && to > from, "the page's Loader was not found");

function open() {
	const at = {}, beats = [], later = [];
	let clock = 0, letters = "";
	const pen = { drawImage: (img, x) => { if (img?.letters) letters += "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.' cpu:,/"[x / 6]; }, fillRect() {} };
	const made = () => { const has = new Set(), vars = {}; return { style: { setProperty: (k, v) => { vars[k] = v; } }, vars, has, classList: { add: (...c) => c.forEach((x) => has.add(x)),
		toggle: (c, on) => (on ? has.add(c) : has.delete(c)) }, setAttribute() {}, getContext: () => pen, replaceChildren(...c) { this.kids = c; }, remove() { this.gone = true; }, offsetTop: 0 }; };
	const document = { getElementById: (id) => (at[id] ??= made()), createElement: made };
	class Image { complete = true; naturalWidth = 288; letters = true; }
	const Loader = new Function("document", "Image", "performance", "innerWidth", "innerHeight", "addEventListener", "setInterval", "clearInterval", "setTimeout",
		page.slice(from, to) + "\nreturn Loader;")(document, Image, { now: () => clock }, 960, 540, () => {}, (f) => beats.push(f), () => { beats.length = 0; }, (f) => later.push(f));
	return { Loader, at, later, beats, wait: (ms) => { clock += ms; letters = ""; beats.forEach((f) => f()); return letters; } };
}

for (const search of ["", "?a=1&shim=off"]) {  // the cut (SCISSOR_TEST) is known without asking the browser while the card keeps up, until the context is lost; ?shim=off asks as before
	const asked = [], set = [], heard = {}, live = new Set();
	let done = true;
	class GL { enable(k) { set.push(k); } disable(k) { set.push(-k); } getParameter(k) { asked.push(k); return 7; }
		fenceSync() { const f = {}; live.add(f); return f; } deleteSync(f) { live.delete(f); } getSyncParameter() { return done ? 37145 : 37144; } }
	const at = page.indexOf("(function(P){var how=");
	new Function("window", "WebGL2RenderingContext", "location", "addEventListener", page.slice(at, page.indexOf("</script>", at)))({ WebGL2RenderingContext: GL }, GL, { search }, (e, f) => { heard[e] = f; });
	const gl = new GL(), cut = () => gl.getParameter(3089), all = [cut()];
	gl.enable(3089); all.push(cut()); gl.disable(3042); all.push(cut()); gl.disable(3089); all.push(cut(), gl.getParameter(36006));
	assert.deepEqual(all, search ? [7, 7, 7, 7, 7] : [7, true, true, false, 7]);
	assert.deepEqual(set, [3089, -3042, -3089], "every order goes through");
	assert.deepEqual(asked, search ? [3089, 3089, 3089, 3089, 36006] : [3089, 36006]);
	assert(live.size <= 2, "no fence is left behind");
	done = false;
	assert.equal(cut(), 7, "a slow card: asked, and so waited for");
	assert.equal(live.size, 0);
	done = true;
	assert.equal(cut(), search ? 7 : false);
	heard.webglcontextlost?.(); assert.equal(cut(), 7); gl.enable(3089); heard.webglcontextrestored?.(); assert.equal(cut(), 7, "after a lost context nothing is known");
}

{  // bytes in, glow on
	const { Loader, at, wait } = open();
	Loader.progress(5, 0);
	assert.equal(at.load.vars["--p"], undefined, "unknown size: no number");
	Loader.progress(30, 100);
	assert.equal(at.load.vars["--p"], 0.3);
	assert.equal(at.num.kids.length, 3, "3, 0 and %");
	Loader.progress(20, 100);
	assert.equal(at.load.vars["--p"], 0.3, "never back");
	assert(wait(160).includes("D"), "the line is written");
	assert(wait(6000).includes("WWAAIITTIINNGG"), "a silent download says that it waits");  // each letter twice: its shadow and itself
	Loader.progress(100, 100);
	assert.equal(at.load.vars["--p"], 1);
	assert(at.load.has.has("full"));
	Loader.hide(); Loader.hide();
	assert(at.load.has.has("gone"));
}
{  // a broken download
	const { Loader, at, later, beats } = open();
	Loader.progress(30, 100);
	Loader.fail("Part of the game did not arrive (3 of 9).\nCheck your connection.");
	assert(at.load.has.has("failed") && beats.length === 0, "said, and the ticker stands still");
	Loader.progress(60, 100); Loader.hide();
	assert(!at.load.has.has("gone") && at.load.vars["--p"] === 0.3 && later.length === 0, "it stays");
}
{  // hidden first: a late error does not come back over the game
	const { Loader, at } = open();
	Loader.progress(100, 100); Loader.hide(); Loader.fail("late");
	assert(!at.load.has.has("failed"));
}
console.log("loader_test: all passed");
