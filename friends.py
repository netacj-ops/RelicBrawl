"""Career, friends and random match in the online check, after oath.py and rated.py.
friends.py game <game folder>: in the test's copy only: the pages log which screen is open, where a button stands (window.rbFind), the menu's words, the hints, the friends' line, the search and the career; a card's numbers are given once, so that they count on.
friends.py gate <gate.mjs>: FRIENDS=1: after the first Ranked match, in place of the rest of RATED: the friends asked for on the results, the career, the menu with random match closed, Host and Join from it, the friends' list, a call, a fight,
remove, block; then against a second Worker (port 8788, made-up values, cloud.mjs in Cloudflare's place, a relay on this machine) random match. Stills go to r/still_*.png."""
import sys

do, p = sys.argv[1:3]


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


if do == "game":
    m = p + "/view/main.gd"
    patch(m, '\tif _param("card") != "":\n\t\tvar nth: int = int(_param("card"))\n\t\tPlayerNames.list[0] = "CARD%d" % nth\n',
          '\tif _param("card") != "":\n\t\tPlayerNames.list[0] = "CARD%s" % _param("card")\n\tif _param("card") != "" and int(Records.entry(PlayerNames.list[0], true)["matches"]) == 0:\n\t\tvar nth: int = int(_param("card"))\n')
    patch(m, "\t_tick_friends()\n", "\t_tick_friends()\n\t_ci_tick()\n")
    t = open(m, encoding="utf-8").read()
    open(m, "w", encoding="utf-8", newline="\n").write(t + '''

var _ci_at := ""


func _ci_tick() -> void:
	if not OS.has_feature("web") or Engine.get_physics_frames() % 6 != 0:
		return
	var at: String = "title" if title != null else "rules" if ruler != null else "fighters" if chooser != null else "stage" if picker != null else "results" if results != null else "room" if room != null else "menu" if menu != null else "fight"
	if at != _ci_at:
		_ci_at = at
		print("NET screen %s" % at)
	var word: String = str(JavaScriptBridge.eval("(() => { const w = window.rbFind || ''; window.rbFind = ''; return w; })()", true))
	if word == "":
		return
	if word.begins_with("draw "):
		RenderingServer.render_loop_enabled = word == "draw on"
		return
	var found: Button = null
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.text == word and b.is_visible_in_tree() and not b.disabled and b.get_global_transform_with_canvas().origin.x > -1000.0:  # a list keeps its other pages' lines far off the screen
			found = b
	if found == null:
		print("NET button %s: none" % word)
		return
	var mid: Vector2 = found.get_global_transform_with_canvas() * (found.size / 2.0) / get_viewport().get_visible_rect().size * Vector2(960, 540)
	print("NET button %s: at %d %d" % [word, int(mid.x), int(mid.y)])
''')
    patch(p + "/view/hud.gd", "func show_message(text: String, frames := 120) -> void:\n", 'func show_message(text: String, frames := 120) -> void:\n\tprint("NET message %s" % text)\n')
    n = p + "/view/menu.gd"
    patch(n, "func _wrong(text: String) -> void:\n", 'func _wrong(text: String) -> void:\n\tif text != "":\n\t\tprint("NET menu says %s" % text)\n')
    patch(n, "\tscene.choose(b, text)\n", '\tscene.choose(b, text)\n\tprint("NET menu line %s: %s" % [text, scene.note])\n')
    patch(p + "/view/results_screen.gd", "\t_aside_now = words\n", '\t_aside_now = words\n\tprint("NET aside %s" % JSON.stringify(words))\n')
    patch(p + "/view/call_banner.gd", "\tcode = from.code\n", '\tcode = from.code\n\tprint("NET call from %s into %s" % [from.name, from.code])\n')
    patch(p + "/net/friends.gd", "func _take(d: Dictionary) -> void:\n", 'func _take(d: Dictionary) -> void:\n\tprint("NET friends told %s" % JSON.stringify(d))\n')
    patch(p + "/net/random_match.gd", "func _take(msg: Variant) -> void:\n\tif not msg is Dictionary:\n\t\treturn\n",
          'func _take(msg: Variant) -> void:\n\tif not msg is Dictionary:\n\t\treturn\n\tprint("NET random %s" % ("found %s foe %s" % [msg.found, msg.get("foe")] if msg.has("found") else JSON.stringify(msg)))\n')
    a = p + "/view/account_screen.gd"  # never the code itself
    patch(a, "\tchosen = maxi(lines.find_custom(func(b: Button) -> bool: return b.text == at), 0)\n", '\tchosen = maxi(lines.find_custom(func(b: Button) -> bool: return b.text == at), 0)\n\tprint("NET account page on %s" % lines[chosen].text)\n')
    patch(a, "\t_shown = true\n", '\t_shown = true\n\tprint("NET code shown, %d signs" % Account.code_of(Account.key()).length())\n')
    patch(p + "/view/manage_screen.gd", '\t\t\tProfile.put(name_now, "unseen", 1 - int(p["unseen"]))\n', '\t\t\tProfile.put(name_now, "unseen", 1 - int(p["unseen"]))\n\t\t\tprint("NET seen by friends %s" % ("no" if int(p["unseen"]) == 0 else "yes"))\n')
    patch(n, "\t\tvar d: int = side(event)\n", '\t\tvar d: int = side(event)\n\t\tif key != null and key.pressed:\n\t\t\tprint("NET list key %s side %d line %s focused %s" % [OS.get_keycode_string(key.physical_keycode), d, lines[chosen].text if chosen < lines.size() else "-", chosen < lines.size() and lines[chosen].has_focus()])\n')
    patch(p + "/view/page_screen.gd", "\t\t_page = _asked.call()\n", '\t\t_page = _asked.call()\n\t\tif _page != null:\n\t\t\tprint("NET page of %s: %s" % [_name, JSON.stringify(_page)])\n')
    patch(p + "/view/room_screen.gd", 'func show_state(s: Dictionary, message := "") -> void:\n', 'func show_state(s: Dictionary, message := "") -> void:\n\tif shown.get("head") != s.head or str(shown.get("lines")) != str(s.lines):\n\t\tprint("NET room reads %s: %s" % [s.head, " / ".join(s.lines)])\n')
    patch(p + "/view/career_screen.gd", '\t_c = _p["career"]\n', '\t_c = _p["career"]\n\tprint("NET career %s" % JSON.stringify({"matches": _p["matches"], "wins": _p["wins"], "rated": _c["rated"], "last": _c["last"].size(), "rivals": _c["rivals"]}))\n')

if do == "gate":
    for a, b in [('let two = await room();\n  let m = await begin(two, "ranked");\n  await walkOff(', 'const only = process.env.FRIENDS === "oath";\n  let two = only ? [] : await room();\n  let m = only ? { offers: [{}] } : await begin(two, "ranked");\n  if (!only) await walkOff('),
                 ('let now = await ended(two, "ranked", m, 0);', 'let now = only ? [] : await ended(two, "ranked", m, 0);')]:
        patch(p, a, b)
    patch(p, "  // FRIENDS\n", r"""  if (process.env.FRIENDS) {
    const tap = async (g, k, code = "Key" + k.toUpperCase(), vk = k.toUpperCase().charCodeAt(0)) => {
      await call("Input.dispatchKeyEvent", { type: "keyDown", key: k, code, windowsVirtualKeyCode: vk }, g.sessionId); await sleep(80);
      await call("Input.dispatchKeyEvent", { type: "keyUp", key: k, code, windowsVirtualKeyCode: vk }, g.sessionId); await sleep(500); };
    const esc = (g) => tap(g, "Escape", "Escape", 27), tab = (g) => tap(g, "Tab", "Tab", 9);
    const ask = (g, word) => call("Runtime.evaluate", { expression: `window.rbFind = ${JSON.stringify(word)}` }, g.sessionId);
    const find = async (g, word) => { const from = mark(g); await ask(g, word);
      for (let i = 0; i < 12; i++) { await sleep(250); const m = all(g, /NET button (.*): (none|at (\d+) (\d+))$/, from).find((x) => x[1] === word); if (m) return m[3] ? [+m[3], +m[4]] : null; }
      return null; };
    const screen = (g) => all(g, /NET screen (\w+)/).at(-1)?.[1];
    const push = async (g, word, secs = 60) => { // a real click where the button stands
      for (const end = Date.now() + secs * 1000; Date.now() < end;) {
        if (screen(g) === "title") { await press(g, "Enter"); await sleep(1500); continue; }
        const at = await find(g, word); if (at) { await clickAt(g, ...at); return; } await sleep(500); }
      tell(false, `no button "${word}" on page ${games.indexOf(g) + 1} in ${secs} s, the screen is ${screen(g)}`); save(); browser.kill(); process.exit(1); };
    const online = async (g) => { await wait(g, /NET screen (title|menu)/, 0, 150); await push(g, "Online", 90); };
    const through = (g, re, from, secs) => wait(g, re, from, secs, async () => { // rules, fighter, stage, each as it is offered
      const at = screen(g); if (at === "fighters") { await hold(g); await sleep(300); } if (["rules", "fighters", "stage"].includes(at)) await press(g, "Enter"); await sleep(500); });
    const still = async (g, name) => { await ask(g, "draw on"); let got = "";
      for (let i = 0; i < 3 && !got; i++) { await sleep(8000); got = (await call("Page.captureScreenshot", { format: "png" }, g.sessionId)).data ?? ""; }
      if (got) writeFileSync(`r/still_${name}.png`, Buffer.from(got, "base64")); console.log(`RATED note: still ${name}: ${got ? "taken" : "not taken"}`); await ask(g, "draw off"); await sleep(500); };
    const list = (g) => { const now = new Map(); // the friends as the server told this page
      for (const m of all(g, /NET friends told (\{.*\})/)) { const d = JSON.parse(m[1]);
        if (d.all) { now.clear(); d.all.forEach((e) => now.set(e.id, e)); } else if (d.friend) d.friend.is ? now.set(d.friend.id, d.friend) : now.delete(d.friend.id); }
      return [...now.values()]; };
    const short = (g) => JSON.stringify(list(g).map((e) => ({ is: e.is, on: e.on, name: e.name, mmr: e.mmr })));
    const becomes = async (test, secs = 20) => { for (let i = 0; i < secs * 2 && !test(); i++) await sleep(500); return test(); };
    const one = (g, is, on) => { const l = list(g); return l.length === 1 && l[0].is === is && (on === undefined || l[0].on === on); };
    const both = async () => { const t = [await enter(0, "norender=1"), await enter(1, "norender=1")]; for (const g of t) { await online(g); await push(g, "Friends"); } return t; };
    const row = async (g, word) => { for (let i = 0; i < 20 && !(await find(g, word)); i++) { await clickAt(g, 150, 177); await sleep(700); } }; // the first friend's line
    const twice = async (g, word) => { await push(g, word); await sleep(600); await push(g, word); };
    const fights = async (two, from, what) => { const ok = await becomes(() => two.every((g, i) => all(g, /NET seat \d stage/, from[i]).length), 90); tell(ok, what); };

    let [host, guest] = two;
    let from = two.map(mark);
    const join = async (g, code) => { await push(g, "Online"); await clickAt(g, 150, 354); for (const c of code) await tap(g, c, (/\d/.test(c) ? "Digit" : "Key") + c, c.charCodeAt(0)); await press(g, "Enter"); };
    const oathRoom = async () => { // a room hosted from the menu's Blood Oath, joined by code, and the first seconds of its fight
      two = [await enter(0, "norender=1"), await enter(1, "norender=1")]; [host, guest] = two; from = two.map(mark);
      await wait(host, /NET screen (title|menu)/, 0, 150); await push(host, "Blood Oath", 90); await push(host, "Host");
      const line = async (g, k, names) => { await through(g, /NET fire line 3/, from[k], 180);
        for (let i = 1; i <= 3; i++) await wait(g, new RegExp(`NET picked ${names.slice(0, i).join(",")}$`), from[k], 90, async () => { const at = tile(names[i - 1]); await clickAt(g, at.x, at.y); await sleep(1500); });
        await press(g, "Enter"); };
      await line(host, 0, ["chief", "huscarl", "knight"]);
      const code = (await wait(host, /NET room (\w{5})$/, from[0], 120, async () => { if (["stage", "fighters"].includes(screen(host))) await press(host, "Enter"); await sleep(1000); }))[1];
      await wait(guest, /NET screen (title|menu)/, 0, 150); await join(guest, code);
      await line(guest, 1, ["monk", "ronin", "knight"]);
      await becomes(() => all(guest, /NET room reads .*Blood Oath/, from[1]).length, 30);
      const reads = all(guest, /NET room reads (.*)/, from[1]).map((x) => x[1]);
      tell(reads.some((l) => /Blood Oath, 3 fighters/.test(l)), `Blood Oath from the menu: the guest's room reads ${JSON.stringify(reads)}`);
      await wait(host, /lobby 2 players ready/, from[0], 120); await still(guest, "oath_guest");
      const asked = all(host, /NET fire line 3/, from[0]).length;
      tell(asked === 1, `Blood Oath from the menu: the host was asked for his line ${asked} time(s)`);
      await wait(host, /NET seat \d stage/, from[0], 60, () => press(host, "Enter"));
      await fights(two, from, "Blood Oath from the menu: the fight starts on both pages");
      for (const [i, g] of two.entries()) await wait(g, /NET seat \d frame (1[2-9]\d\d|[2-9]\d{3}) /, from[i], 180);
      const sums = two.map((g, i) => new Map(all(g, /NET seat \d frame \d+\s+check (\d+) (\w+)/, from[i]).filter((x) => x[1] !== "0").map((x) => [x[1], x[2]])));
      const shared = [...sums[0].keys()].filter((k) => sums[1].has(k)), off = shared.filter((k) => sums[0].get(k) !== sums[1].get(k));
      tell(shared.length >= 2 && !off.length, `Blood Oath from the menu: 20 s of the fight, check frames compared: ${shared.length}, mismatches: ${off.length}`);
      const bad1 = lines.filter((l) => /^DESYNC/.test(l) || !/^NET/.test(l));
      tell(!bad1.length, `desync and error lines: ${bad1.length} ${[...new Set(bad1)].slice(0, 5).join(" / ").slice(0, 600)}`);
      console.log(`RATED ${bad ? "FAILED: " + bad : "passed"}`); save(); browser.kill(); process.exit(bad ? 1 : 0);
    };
    if (process.env.FRIENDS === "oath") await oathRoom();

    // the friends, asked for on the results
    const aside = (g) => all(g, /NET aside (.*)/).at(-1)?.[1];
    tell(aside(host) === '["Add friend",true]' && aside(guest) === '["Add friend",true]', `friends: the results offer it on both pages: ${aside(host)} | ${aside(guest)}`);
    await tap(host, "f");
    await becomes(() => aside(guest) === '["Say yes: friends",true]');
    tell(aside(host) === '["Asked",false]' && aside(guest) === '["Say yes: friends",true]' && all(host, /NET message CARD2 is asked/, from[0]).length === 1 && all(guest, /NET message CARD1 wants to be your friend/, from[1]).length === 1, `friends: the host asks: ${aside(host)} | ${aside(guest)}`);
    await tap(guest, "f");
    await becomes(() => two.every((g) => aside(g) === '["Friends",false]'));
    tell(two.every((g, i) => aside(g) === '["Friends",false]' && all(g, /NET message CARD\d is your friend now/, from[i]).length === 1), `friends: the guest says yes: ${aside(host)} | ${aside(guest)}`);
    await leave(two);

    // the career, in a page opened anew
    two = [await enter(0, "norender=1"), await enter(1, "norender=1")];
    for (const [i, g] of two.entries()) {
      await wait(g, /NET screen (title|menu)/, 0, 150); await push(g, "Profile", 90); await push(g, "Career");
      const c = JSON.parse((await wait(g, /NET career (\{.*\})/, 0, 20))[1]), won = i === 0 ? 1 : 0;
      tell(c.matches === 20 * (i + 1) + 1 && c.wins === 11 * (i + 1) + won && c.rated.length === 1 && c.rated[0][0] === now[i] && c.last === 1, `career of ${i ? "the guest" : "the host"}: the ranked match counted once (before: ${20 * (i + 1)} matches, ${11 * (i + 1)} wins; MMR now ${now[i]}): ${JSON.stringify(c)}`);
      await esc(g); await esc(g);
    }
    // Manage account: seen by friends, and the written code
    [host, guest] = two;
    await push(host, "Profile"); await sleep(1500); await still(host, "profile");
    await push(host, "Manage account"); await sleep(1000); await tab(host); await push(host, "Seen by friends"); await still(host, "manage");
    const turn = async (want) => { for (let i = 0; i < 3 && all(host, /NET seen by friends (\w+)/).at(-1)?.[1] !== want; i++) { await tap(host, "ArrowRight", "ArrowRight", 39); await sleep(700); }
      return [all(host, /NET seen by friends (\w+)/).at(-1)?.[1] === want, await becomes(() => one(guest, "friends", want === "yes"))]; };
    const words = () => all(host, /NET seen by friends (\w+)/).map((x) => x[1]);
    await clickAt(host, 262, 307); await sleep(1500); await clickAt(host, 262, 307); await sleep(1500);
    tell(words().join() === "no,yes", `manage account: two clicks on the word Yes turn it to No and back: ${words().join()}`);
    for (const how of ["clicked", "by the arrows"]) {
      if (how !== "clicked") { await esc(host); await push(host, "Manage account"); await sleep(1000); await tab(host); for (let i = 0; i < 2; i++) await tap(host, "ArrowDown", "ArrowDown", 40); }
      const was = short(guest), hid = await turn("no"), gone = short(guest), back = await turn("yes");
      tell([...hid, ...back].every(Boolean), `manage account, line ${how}: Seen by friends turned to No and to Yes, and the friend's list follows: ${was} then ${gone} then ${short(guest)}; keys: ${JSON.stringify(all(host, /NET list key (.*)/).slice(-8).map((x) => x[1]))}`); }
    let clicks = 0; const on = (await wait(host, /NET account page on (.*)/, 0, 30, async () => { clicks++; await push(host, "Written code"); await sleep(2000); }))[1];
    await push(host, "Written code"); const signs = (await wait(host, /NET code shown, (\d+) signs/, 0, 15))[1];
    tell(clicks === 1 && on === "Written code" && +signs >= 26, `manage account: the written code opens on its line and is shown when pressed (${clicks} click, ${signs} signs, not logged)`);
    await esc(host); await esc(host); await esc(host);
    if (process.env.FRIENDS === "final") { // join by code and look at each other's page, then a room hosted from the menu's Blood Oath
      await push(host, "Online"); from = two.map(mark); await push(host, "Host");
      const code = (await through(host, /NET room (\w{5})$/, from[0], 180))[1];
      await join(guest, code); await through(guest, /NET screen room/, from[1], 180); await wait(host, /lobby 2 players ready/, from[0], 120);
      for (const [i, g] of two.entries()) { await tab(g); const other = `CARD${2 - i}`;
        const ok = await becomes(() => all(g, new RegExp(`NET page of ${other}: (\\{.*\\})`), from[i]).length, 15), said2 = all(g, /NET page of (.*)/, from[i]).map((x) => x[1]);
        tell(ok && /"streak"/.test(said2[0]), `pages: ${i ? "the guest" : "the host"} opens the page of ${other}, joined by code: ${said2[0]?.slice(0, 300) ?? "no answer"}`); }
      await still(host, "page_of_guest"); await still(guest, "page_of_host");
      await leave(two);
      await oathRoom();
    }
    // the menu while random match is closed, and Host and Join from it
    [host, guest] = two;
    await push(host, "Online"); from = two.map(mark);
    await push(host, "Random match"); await sleep(6000);
    const line = all(host, /NET menu line Random match: (.*)/).at(-1)?.[1], says = all(host, /NET menu says (.*)/, from[0]).map((x) => x[1]), went = all(host, /NET (screen|random) .*/, from[0]).map((x) => x[0]);
    tell(line === "Random match is closed for now" && says.includes(line) && !went.length, `closed: the line says "${line}", pressed it says ${JSON.stringify(says)}, it went to ${JSON.stringify(went)}`);
    await still(host, "menu_closed");
    from = two.map(mark);
    await push(host, "Host");
    let code = (await through(host, /NET room (\w{5})$/, from[0], 180))[1];
    await push(guest, "Online"); await clickAt(guest, 150, 354);
    for (const c of code) await tap(guest, c, (/\d/.test(c) ? "Digit" : "Key") + c, c.charCodeAt(0));
    await press(guest, "Enter");
    await through(guest, /NET screen room/, from[1], 180);
    await wait(host, /lobby 2 players ready/, from[0], 120);
    await wait(host, /NET seat \d stage/, from[0], 60, () => press(host, "Enter"));
    await fights(two, from, "Host and Join from the menu: a fight starts on both pages");
    await leave(two);

    // the list, the call, the fight
    two = await both(); [host, guest] = two;
    const seen = await becomes(() => two.every((g) => one(g, "friends", true)), 30);
    tell(seen && list(host)[0].name === "CARD2" && list(guest)[0].name === "CARD1" && list(host)[0].mmr === now[1] && list(guest)[0].mmr === now[0], `friends: both lists show the other online: ${short(host)} | ${short(guest)}`);
    await row(host, "Invite"); await still(host, "friend_page");
    from = two.map(mark);
    await push(host, "Invite");
    code = (await through(host, /NET room (\w{5})$/, from[0], 180))[1];
    const call1 = await wait(guest, /NET call from (\S+) into (\w+)/, from[1], 30);
    tell(call1[1] === "CARD1" && call1[2] === code, `friends: the call came while the list was open: ${call1[0].slice(4)}, the host: ${all(host, /NET message (.*)/, from[0]).map((x) => x[1]).join(", ")}`);
    await tap(guest, "f");
    await through(guest, /NET screen room/, from[1], 180);
    await wait(host, /lobby 2 players ready/, from[0], 120);
    await wait(host, /NET seat \d stage/, from[0], 60, () => press(host, "Enter"));
    await fights(two, from, "friends: he joins by the call and a fight starts on both pages");
    await leave(two);

    // remove
    two = await both(); [host, guest] = two;
    await becomes(() => two.every((g) => one(g, "friends")), 30);
    await row(host, "Remove"); await push(host, "Remove"); await sleep(3000);
    tell(one(host, "friends"), `friends: one press of Remove does nothing yet: ${short(host)}`);
    await push(host, "Remove");
    tell(await becomes(() => two.every((g) => list(g).length === 0)), `friends: removed, both lists are empty: ${short(host)} | ${short(guest)}`);
    await leave(two);
    // he asks again, from the other's page in the room; the guest blocks him; he asks once more
    const asks = async (g) => { await tab(g); await sleep(1500); await tap(g, "f"); };
    two = await room(); [host, guest] = two; from = two.map(mark);
    await asks(host);
    tell(await becomes(() => all(host, /NET message CARD2 is asked/, from[0]).length && all(guest, /NET message CARD1 wants to be your friend/, from[1]).length), "friends: asked again, from his page in the room");
    await leave(two);
    two = await both(); [host, guest] = two;
    await becomes(() => one(guest, "asks") && one(host, "asked"), 30);
    tell(one(guest, "asks") && one(host, "asked"), `friends: the lists then: ${short(host)} | ${short(guest)}`);
    await row(guest, "Block"); await twice(guest, "Block");
    tell(await becomes(() => one(guest, "blocked") && !list(host).length), `friends: blocked, and off the other's list as if removed: ${short(host)} | ${short(guest)}`);
    await leave(two);
    two = await room(); [host, guest] = two; from = two.map(mark);
    await asks(host); await becomes(() => all(host, /NET message CARD2 is asked/, from[0]).length); await sleep(4000);
    const heard1 = all(guest, /NET message .*friend.*/, from[1]).map((x) => x[0]), told1 = all(host, /NET message (.*)/, from[0]).map((x) => x[1]);
    tell(told1.includes("CARD2 is asked") && one(host, "asked") && !heard1.length, `friends: blocked, he asks again: he reads ${JSON.stringify(told1)}, the other hears ${JSON.stringify(heard1)}`);
    await still(host, "others_page");
    await leave(two);

    // random match, against the second Worker, two strangers with browsers of their own
    for (let i = 0; i < 2; i++) ctx.push((await call("Target.createBrowserContext")).browserContextId);
    two = [await enter(2, "norender=1", "8788"), await enter(3, "norender=1", "8788")];
    from = two.map(mark);
    for (const g of two) { await online(g); await push(g, "Random match"); }
    for (const [i, g] of two.entries()) await through(g, /NET random \{"looking"/, from[i], 180);
    const stage = (g, at) => all(g, /NET seat \d stage (\w+)/, at)[0]?.[1];
    const met = async (name) => { const f = [];
      for (const [i, g] of two.entries()) f.push(await wait(g, /NET random found (\w+) foe (\w+)/, from[i], 60));
      await fights(two, from, `random match, ${name}: the fight begins by itself`);
      const lives = two.map((g, i) => all(g, /NET lives (.*)/, from[i])[0]?.[1]), maps = two.map((g, i) => stage(g, from[i])), way = [];
      for (const g of two) way.push((await call("Runtime.evaluate", { expression: paths, awaitPromise: true, returnByValue: true }, g.sessionId)).result?.value);
      tell(f[0][1] === f[1][1] && f[0][2] === f[1][2] && lives.every((l) => l === "3 hazards false rated false") && maps[0] === maps[1], `random match, ${name}: one room for both, its fixed rules: ${f[0][1]} ${f[1][1]}, ${lives.join(" | ")}, on ${maps.join(" | ")}`);
      tell(way.every((w) => / relay>(relay|prflx) /.test(w)), `random match, ${name}: both go through the relay of this machine: ${way.join(" || ").slice(0, 300)}`);
      await walkOff(two[1], "d", () => two.every((g, i) => all(g, /NET results open/, from[i]).length));
      for (const [i, g] of two.entries()) await wait(g, /NET results open/, from[i], 5);
      tell(true, `random match, ${name}: fought to the end, the results on both pages`);
      await sleep(8000); return f[0][2]; };
    const foe = await met("first fight");
    from = two.map(mark);
    for (const g of two) await push(g, "Next opponent");
    tell(await met("Next opponent, second fight") === foe, "random match: nobody else there, so the same two again");
    from = two.map(mark);
    await push(two[0], "Never again");
    await wait(two[0], /NET message You two will not meet again/, from[0], 10);
    tell(true, "random match: Never again is taken");
    await still(two[0], "results_hint");
    from = two.map(mark);
    for (const g of two) await push(g, "Next opponent");
    for (const [i, g] of two.entries()) await wait(g, /NET random \{"looking"/, from[i], 120);
    await sleep(30000);
    const again = two.flatMap((g, i) => all(g, /NET random (found.*|.*error.*)/, from[i]).map((x) => x[0]));
    tell(!again.length, `random match: after Never again both look for 30 s and are not put together: ${JSON.stringify(again)}`);
    const bad1 = lines.filter((l) => /^DESYNC/.test(l) || !/^NET/.test(l));
    tell(!bad1.length, `desync and error lines: ${bad1.length} ${[...new Set(bad1)].slice(0, 5).join(" / ").slice(0, 600)}`);
    console.log(`RATED ${bad ? "FAILED: " + bad : "passed"}`);
    save(); browser.kill(); process.exit(bad ? 1 : 0);
  }
""")
