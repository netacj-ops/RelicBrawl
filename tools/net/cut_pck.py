"""Cuts a web export's index.pck into the pieces the loading page fetches (tools/net/web_shell.html), for
Cloudflare's 25 MiB a file. Each piece is named by its own content and cut where a file inside the pack ends, so a
piece whose files did not change keeps its name from one update to the next and a returning player's browser
already has it. tools/net/export_web.sh runs it; it opens no picture and no sound, only byte ranges.

    python tools/net/cut_pck.py <export folder>            cut, check, write the list into index.html, remove index.pck
    python tools/net/cut_pck.py <export folder> old        the former way: 4 MiB pieces named <pack's hash>.000 and on
    python tools/net/cut_pck.py <export folder> first [repo]   title first: a first pack the game starts with, and one pack a
                                                           fighter that the page fetches behind the title (view/packs.gd)
    python tools/net/cut_pck.py --check <export folder>    a finished export: every listed piece is there, whole, and they join to the pack
    python tools/net/cut_pck.py --against <older export> <export folder>   MB a player who has the older one still fetches
    python tools/net/cut_pck.py --self-test
"""
import hashlib
import json
import pathlib
import re
import struct
import sys

OLD_PIECE = 4 * 1024 * 1024
BIG = 256 * 1024  # a file this large is a piece of its own
MOST = 8 * 1024 * 1024  # no piece is larger (Cloudflare: 25 MiB a file)
RUN = 64  # small files: a new piece starts at about one file in RUN, picked by that file's own content
FILES_MOST = 5000  # pieces at most (Cloudflare: 20,000 files a Worker version on the free plan)
LIST = re.compile(r"pieces: JSON\.parse\('(\[.*?\])'\)")
LATER = re.compile(r"LATER = JSON\.parse\('(\[.*?\])'\)")
# Title first. Everything is in the first pack but the fighters' own folders (art/frames/<id>/, art/fx/<id>/) and own
# sounds (art/sfx/own/<id>_*): nine tenths of a fighter's weight. The still maps and the shared music stay
# in the first pack; each map's song (art/music/<map>/song.ogg) is a pack of its own, and what lives of a map with its win screen (living()) another. These few files of a fighter's folders are read as the game starts and stay in it too:
FIRST_ALSO = {"art/fx/monk/aura.png", "art/fx/monk/aura.json", "art/frames/huscarl/carry.json"}
# The title's first fight (PAIRS in view/title_screen.gd) shows the Legionary's beasts and trails: they come with it, not with him.
FIRST_ALSO |= {"art/fx/move/%s.png" % n for n in ("lg", "lg_beasts", "lg_dust2", "lg_fine", "lg_fine2", "lg_wheel")}
# The title opens on the first of its recorded fights (PAIRS in view/title_screen.gd); these come behind it, each a pack of its own:
TITLE_LATER = {"ronin_knight", "han_vanguard_chief", "impi_monk"}
# Large sheets of one fighter lie among everybody's in art/fx/move/: by how their names begin (main.gd's _packs_in lists them anew)
OWN_SHEETS = {"rn": "ronin", "vg": "han_vanguard", "lg": "legionary", "ip": "impi", "im": "immortal", "mdj": "medjay", "bb": "pirate", "jag": "jaguar", "hl": "celtic_champion"}
# In two packs: a fight above needs them ("sheets" in its .json), and so does the fighter, whichever arrives first. The same bytes are the same piece.
TWICE = {"art/fx/move/%s.png" % n: "title/" + fight for fight, sheets in {"ronin_knight": ("rn", "rn_ash", "rn_beasts"),
    "han_vanguard_chief": ("vg", "vg_beasts", "vg_low"), "impi_monk": ("ip_beasts", "ip_dust")}.items() for n in sheets}


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def file_starts(pack: bytes) -> list[int]:
    """Where each file inside a Godot pack starts, in bytes from the pack's start; [] for a pack it cannot read."""
    try:
        if pack[:4] != b"GDPC":
            return []
        version, = struct.unpack_from("<I", pack, 4)
        base, = struct.unpack_from("<Q", pack, 24)
        at = struct.unpack_from("<Q", pack, 32)[0] if version >= 3 else 32 + 16 * 4  # the directory: at the end since v3
        count, = struct.unpack_from("<I", pack, at)
        at += 4
        starts = set()
        for _ in range(count):
            length, = struct.unpack_from("<I", pack, at)
            at += 4 + length
            offset, size = struct.unpack_from("<QQ", pack, at)
            at += 16 + 16 + 4  # offset, size, md5, flags
            if base + offset + size > len(pack):
                return []
            starts.add(base + offset)
        return sorted(starts)
    except struct.error:
        return []


def cuts(pack: bytes) -> list[tuple[int, int]]:
    """The pieces as (from, to): whole files only, a big file alone, small ones in runs that end where the next
    file's content says so (not at a count: one file more or less then moves one border, not all after it)."""
    edges = [0] + [s for s in file_starts(pack) if 0 < s < len(pack)] + [len(pack)]
    out = []
    start = 0
    for k in range(1, len(edges)):
        here = edges[k]
        if here == len(pack):
            out.append((start, here))
            break
        was_big = here - edges[k - 1] >= BIG
        next_big = edges[k + 1] - here >= BIG
        marked = hashlib.sha256(pack[here:here + 4096]).digest()[0] < 256 // RUN
        if here > start and (was_big or next_big or marked or here - start >= OLD_PIECE):
            out.append((start, here))
            start = here
    whole = []
    for a, b in out:  # a file over MOST, or a pack that could not be read: even cuts
        step = OLD_PIECE if len(edges) == 2 else MOST
        whole += [(c, min(c + step, b)) for c in range(a, b, step)]
    return whole


def write_list(folder: pathlib.Path, name: str, total: int, pieces: list, later: list = []) -> None:
    page = folder / "index.html"
    text = page.read_text(encoding="utf-8")
    for mark, value in [("@PCK_NAME@", name), ("@PCK_TOTAL@", str(total)), ("@PCK_LIST@", json.dumps(pieces, separators=(",", ":"))),
            ("@PCK_LATER@", json.dumps(later, separators=(",", ":")))]:
        if text.count(mark) != 1:
            sys.exit("cut_pck: index.html has %d of %s, not one (is tools/net/web_shell.html the shell?)" % (text.count(mark), mark))
        text = text.replace(mark, value)
    page.write_text(text, encoding="utf-8", newline="\n")


def read_list(folder: pathlib.Path) -> tuple[str, int, list]:
    text = (folder / "index.html").read_text(encoding="utf-8")
    found = LIST.search(text)
    name = re.search(r"name: '([0-9a-f]+)'", text)
    total = re.search(r"total: \+'(\d+)'", text)
    if not (found and name and total):
        sys.exit("cut_pck: %s/index.html has no piece list (an export from before update 13?)" % folder)
    return name.group(1), int(total.group(1)), json.loads(found.group(1))


def read_later(folder: pathlib.Path) -> list:
    """The packs fetched behind the title: [[group, bytes, the pack's hash, pieces], ...]; [] for an export in one pack."""
    found = LATER.search((folder / "index.html").read_text(encoding="utf-8"))
    return json.loads(found.group(1)) if found else []


def entries(pack: bytes) -> tuple[int, int, list]:
    """A pack's file base, where its directory starts, and its files as [path bytes, start, size, md5, flags], in the
    directory's order. Only the plain kind the web export writes (v3 or later, nothing encrypted)."""
    version, = struct.unpack_from("<I", pack, 4)
    flags, = struct.unpack_from("<I", pack, 20)
    if pack[:4] != b"GDPC" or version < 3 or flags != 2:
        sys.exit("cut_pck: this pack (version %d, flags %d) is not one this script can split: export without `first`" % (version, flags))
    base, directory = struct.unpack_from("<QQ", pack, 24)
    count, = struct.unpack_from("<I", pack, directory)
    at = directory + 4
    out = []
    for _ in range(count):
        length, = struct.unpack_from("<I", pack, at)
        path = pack[at + 4:at + 4 + length]
        at += 4 + length
        offset, size = struct.unpack_from("<QQ", pack, at)
        out.append([path, base + offset, size, pack[at + 16:at + 32], struct.unpack_from("<I", pack, at + 32)[0]])
        at += 36
    return base, directory, out


def name_of(path: bytes) -> str:
    return path.rstrip(b"\0").decode("utf-8").removeprefix("res://")


def living(folder: str, stage: dict, names: set) -> set:
    """What only a fight shows of a map (StageView.living_files, and its loops' first sheets): the rest of it stands still without them."""
    out = set()
    for l in stage.get("layers", []):
        if "alive" in l:
            out |= {l["alive"].get(k) for k in ("mask", "sky")} | {l["alive"].get("clouds", {}).get("file")}
        if "loop" in l:
            stem = re.escape(folder + l["file"].removesuffix("0.png"))
            out |= {l["file"], l["loop"]["palette"]} | {n.removeprefix(folder) for n in names if re.fullmatch(stem + r"\d+\.png", n)}
    return {folder + f for f in out - {l["file"] for l in stage.get("layers", []) if "loop" not in l} if f}


def group_of(source: str, fighters: set, maps: dict = {}) -> str:
    """The pack a file of the game goes in: "" the first, "fighter/<id>", "title/<pair>", "song/<map>", "map/<map>", "air/maps", "sound/..." or "ui/tower"."""
    plain = source.removesuffix(".import")
    if plain in maps:
        return "map/" + maps[plain]
    song = re.fullmatch(r"art/music/([a-z0-9_]+)/song\.ogg", plain)
    if song:
        return "song/" + song.group(1)
    if plain.startswith("art/ui/tower/"):  # Conquest's (view/tower_screen.gd)
        return "ui/tower"
    if plain in FIRST_ALSO:
        return ""
    if plain.startswith("art/sfx/own/air_"):  # the maps' own air (view/ambience.gd): a map without it yet is silent
        return "air/maps"
    early = re.match(r"art/sfx/own/(camp|finish)_", plain)  # the select's night and the finishing blow: till then quiet, or the shared blows
    if early:
        return "sound/" + early.group(1)
    fight = re.fullmatch(r"art/ui/title/([a-z0-9_]+?)(?:_light)?\.(?:png|json)", plain)
    if fight:
        return "title/" + fight.group(1) if fight.group(1) in TITLE_LATER else ""
    sheet = re.fullmatch(r"art/fx/move/([a-z]+)(?:_[a-z0-9_]+)?\.png", plain)
    if sheet and sheet.group(1) in OWN_SHEETS:
        who = OWN_SHEETS[sheet.group(1)]
        return "fighter/" + who if who in fighters else ""
    found = re.match(r"art/(?:frames|fx)/([a-z0-9_]+)/", plain)
    if plain.startswith("art/sfx/own/"):  # <fighter>_<slot>_<n>: names have a "_" of their own
        own = [f for f in fighters if plain.startswith("art/sfx/own/%s_" % f)]
        return "fighter/" + max(own, key=len) if own else ""
    if found:
        return "fighter/" + found.group(1) if found.group(1) in fighters else ""
    return ""


def split(pack: bytes) -> dict:
    """The pack as several: {"": the first, "fighter/<id>": ..., "title/<pair>": ...}, each a whole pack of its own
    with the same header, its files' bytes as they were (their padding too) and a directory of its files only."""
    base, directory, files = entries(pack)
    names = [name_of(f[0]) for f in files]
    fighters = {n.split("/")[2] for n in names if re.fullmatch(r"art/frames/([a-z0-9_]+)/\1\.json", n)}
    made = {}  # an imported file (.godot/imported/...) goes where its source goes: the .import beside the source names it
    for f, n in zip(files, names):
        if n.endswith(".import"):
            for target in re.findall(r'path(?:\.\w+)?="res://([^"]+)"', pack[f[1]:f[1] + f[2]].decode("utf-8", "replace")):
                made[target] = n
    maps: dict = {}  # a map's file -> the map: what of it lives, and its picture on the win screen
    plain = {n.removesuffix(".import") for n in names}
    for f, n in zip(files, names):
        found = re.fullmatch(r"(art/stages/([a-z0-9_]+)/)stage\.json", n)
        if found:
            close = {"art/ui/close/%s%s.png" % (found.group(2), bare) for bare in ("", "_bare")} - {"art/ui/close/dusk.png"}  # the menus' own plate
            maps |= {p: found.group(2) for p in living(found.group(1), json.loads(pack[f[1]:f[1] + f[2]]), plain) | close}
    starts = sorted({f[1] for f in files}) + [directory]
    after = {s: starts[k + 1] for k, s in enumerate(starts[:-1])}
    groups: dict = {}
    twice = 0
    for f, n in zip(files, names):
        source = made.get(n, n)
        groups.setdefault(group_of(source, fighters, maps), []).append(f)
        if source.removesuffix(".import") in TWICE:
            groups.setdefault(TWICE[source.removesuffix(".import")], []).append(f)
            twice += 1
    out = {}
    for group, mine in groups.items():
        head = bytearray(pack[:base])
        data = bytearray()
        listing = bytearray(struct.pack("<I", len(mine)))
        for path, start, size, md5, flags in mine:
            listing += struct.pack("<I", len(path)) + path + struct.pack("<QQ", len(data), size) + md5 + struct.pack("<I", flags)
            data += pack[start:after[start]] if size else b""  # with its padding, so the next file starts as evenly as before
        struct.pack_into("<Q", head, 32, base + len(data))
        out[group] = bytes(head + data + listing)
        back = entries(out[group])  # read back as the engine would: every file's bytes are the ones it had
        assert all(out[group][b[1]:b[1] + b[2]] == pack[m[1]:m[1] + m[2]] for b, m in zip(back[2], mine)), group
    assert sum(len(v) for v in groups.values()) == len(files) + twice and "" in out
    return out


def check_sources(repo: pathlib.Path, pack: bytes) -> None:
    """No script, scene or theme may name by its full path (a preload) a file that is not in the first pack."""
    _, _, files = entries(pack)
    fighters = {m.group(1) for m in (re.fullmatch(r"art/frames/([a-z0-9_]+)/\1\.json", name_of(f[0])) for f in files) if m}
    title = re.search(r'const PAIRS: PackedStringArray = \["([a-z0-9_]+)"', (repo / "view/title_screen.gd").read_text(encoding="utf-8"))
    if title is None or title.group(1) in TITLE_LATER:
        sys.exit("cut_pck: the title's first fight must be in the first pack (TITLE_LATER)")
    bad = []
    for e in json.loads((repo / "art/fx/move/fx.json").read_text(encoding="utf-8"))["fx"].values():
        group = group_of("art/fx/move/" + e["file"], fighters)
        if group and group != "fighter/" + e.get("who", ""):  # another's match would wait for nothing and draw nothing
            sys.exit("cut_pck: art/fx/move/%s goes to %s, but fx.json gives it to \"%s\" (OWN_SHEETS)" % (e["file"], group, e.get("who", "")))
    for kind in ["*.gd", "*.tscn", "*.tres"]:
        for file in list(repo.glob("view/**/" + kind)) + list(repo.glob("core/**/" + kind)) + list(repo.glob("net/**/" + kind)) + list(repo.glob("art/ui/**/" + kind)):
            for line in file.read_text(encoding="utf-8", errors="replace").splitlines():
                for path in re.findall(r'(?:preload\(|path=|static var[^"]*)"res://(art/[^"%]+\.[a-z0-9]+)"', line):
                    if group_of(path, fighters):
                        bad.append("%s names %s, which is in %s" % (file, path, group_of(path, fighters)))
    if bad:
        sys.exit("cut_pck: read as the game starts but not in the first pack (add to FIRST_ALSO):\n  " + "\n  ".join(bad))


def cut_first(folder: pathlib.Path, repo: pathlib.Path | None) -> None:
    pack = (folder / "index.pck").read_bytes()
    if repo is not None:
        check_sources(repo, pack)
    packs = split(pack)
    (folder / "pck").mkdir()

    def pieces_of(data: bytes) -> list:
        out = []
        for a, b in cuts(data):
            part = data[a:b]
            (folder / "pck" / digest(part)[:32]).write_bytes(part)
            out.append([digest(part)[:32], len(part), digest(part)[:32]])
        return out

    first = packs.pop("")
    # the small ones first: three fighters can be picked within seconds, then the title's other fights, then the rest; the
    # game moves the one wanted to the front
    order = sorted(packs.items(), key=lambda p: len(p[1]))
    men = [p for p in order if p[0].startswith("fighter/")]
    songs = [p for p in order if p[0].startswith("song/")]  # last: until one is here the shared piece plays (view/music.gd)
    air = [p for p in order if p[0].startswith("air/")]  # after them: nothing waits for it
    maps = [p for p in order if p[0].startswith("map/")]  # till one is here the map stands still
    order = men[:3] + [p for p in order if p not in men + maps + songs + air] + men[3:] + maps + songs + air
    later = [[group, len(data), digest(data)[:16], pieces_of(data)] for group, data in order]
    write_list(folder, digest(first)[:16], len(first), pieces_of(first), later)
    check(folder, first)
    (folder / "index.pck").unlink()
    print("cut_pck: title first: the first pack %.1f MB, then %d packs, %.1f MB (largest %s %.1f MB)" % (len(first) / 1e6, len(later),
        sum(p[1] for p in later) / 1e6, max(later, key=lambda p: p[1])[0], max(p[1] for p in later) / 1e6))


def cut(folder: pathlib.Path, old: bool) -> None:
    pack = (folder / "index.pck").read_bytes()
    name = digest(pack)[:16]
    (folder / "pck").mkdir()
    pieces = []
    if old:
        ranges = [(a, min(a + OLD_PIECE, len(pack))) for a in range(0, len(pack), OLD_PIECE)]
    else:
        ranges = cuts(pack)
        if not file_starts(pack):
            print("cut_pck: WARNING: this pack's file list could not be read: even 4 MiB cuts, named by content. A returning player fetches more.")
    for n, (a, b) in enumerate(ranges):
        part = pack[a:b]
        file = "%s.%03d" % (name, n) if old else digest(part)[:32]
        (folder / "pck" / file).write_bytes(part)  # two equal pieces share one file
        pieces.append([file, len(part), digest(part)[:32]])
    write_list(folder, name, len(pack), pieces)
    check(folder, pack)
    (folder / "index.pck").unlink()
    files = len({p[0] for p in pieces})
    print("cut_pck: %s, %d bytes, %d pieces in %d files, largest %.1f MB%s" % (name, len(pack), len(pieces), files, max(p[1] for p in pieces) / 1e6, " (the former way)" if old else ""))


def check(folder: pathlib.Path, pack: bytes | None = None) -> None:
    """Every listed piece is on the disk with its size and content, nothing else is in pck/, and joined they are the pack."""
    name, total, pieces = read_list(folder)
    joined = hashlib.sha256()
    size = 0
    for file, length, want in pieces:
        if not re.fullmatch(r"[0-9a-f.]+", file):
            sys.exit("cut_pck: a piece named %r" % file)
        part = (folder / "pck" / file).read_bytes()
        if len(part) != length or digest(part)[:32] != want:
            sys.exit("cut_pck: piece %s is not what the page lists" % file)
        if length > MOST:
            sys.exit("cut_pck: piece %s is %d bytes, over %d" % (file, length, MOST))
        joined.update(part)
        size += length
    listed = {p[0] for p in pieces}
    for group, length, whole, parts in read_later(folder):
        data = b"".join((folder / "pck" / p[0]).read_bytes() for p in parts)
        if len(data) != length or digest(data)[:16] != whole or any(digest((folder / "pck" / p[0]).read_bytes())[:32] != p[2] or p[1] > MOST for p in parts):
            sys.exit("cut_pck: the pieces of %s are not what the page lists" % group)
        entries(data)  # it reads as a pack
        listed |= {p[0] for p in parts}
        if not re.fullmatch(r"[a-z]+/[a-z0-9_]+", group):
            sys.exit("cut_pck: a pack named %r" % group)
    extra = {p.name for p in (folder / "pck").iterdir()} - listed
    if extra:
        sys.exit("cut_pck: files in pck/ the page does not list: %s" % ", ".join(sorted(extra)[:5]))
    if size != total or joined.hexdigest()[:16] != name or (pack is not None and joined.hexdigest() != digest(pack)):
        sys.exit("cut_pck: the pieces do not join to the pack %s" % name)
    if len(pieces) > FILES_MOST:
        sys.exit("cut_pck: %d pieces, over %d" % (len(pieces), FILES_MOST))


def against(older: pathlib.Path, folder: pathlib.Path) -> None:
    had = {p[2] for p in read_list(older)[2]} | {p[2] for g in read_later(older) for p in g[3]}
    _, total, pieces = read_list(folder)
    pieces = pieces + [p for g in read_later(folder) for p in g[3]]
    total += sum(g[1] for g in read_later(folder))
    fetch = sum(p[1] for p in pieces if p[2] not in had)
    print("cut_pck: of %.1f MB a player who has %s fetches %.1f MB (%d of %d pieces)" % (total / 1e6, older, fetch / 1e6, sum(p[2] not in had for p in pieces), len(pieces)))


def self_test() -> None:
    def pack_of(files: list[bytes]) -> bytes:  # a v2-style pack: header, directory, then the files
        directory = struct.pack("<I", len(files))
        at = 0
        for k, f in enumerate(files):
            path = ("res://f%d" % k).encode()
            directory += struct.pack("<I", len(path)) + path + struct.pack("<QQ", at, len(f)) + bytes(16) + struct.pack("<I", 0)
            at += len(f)
        head = b"GDPC" + struct.pack("<4I", 2, 4, 7, 2) + struct.pack("<I", 2)
        base = 32 + 64 + len(directory)
        return head + struct.pack("<Q", base) + bytes(64) + directory + b"".join(files)

    def content(seed: int, size: int) -> bytes:
        block = hashlib.sha256(b"%d" % seed).digest()  # cheap: the same 32 bytes over and over, different for each seed
        return (block * (size // 32 + 1))[:size]

    who = {"knight", "celtic_champion"}
    assert [group_of("art/sfx/own/%s_hit_1.wav" % n, who) for n in ("celtic_champion", "knight", "finish", "camp", "show")] == ["fighter/celtic_champion", "fighter/knight", "sound/finish", "sound/camp", ""]
    assert [group_of("art/ui/%s.png.import" % n, who) for n in ("tower/far", "ranks/1_24")] == ["ui/tower", ""]
    assert [group_of("art/music/%s.ogg" % n, who) for n in ("quay/song", "main_theme/full")] == ["song/quay", ""]
    assert [group_of("art/fx/move/%s.png.import" % n, who | {"ronin"}) for n in ("rn", "rn_ash", "hl", "jag", "tip")] == ["fighter/ronin", "fighter/ronin", "fighter/celtic_champion", "", ""]
    files = [content(k, 300 + 7 * k) for k in range(400)] + [content(1000, 300_000), content(1001, 9_000_000)]
    a = pack_of(files)
    b = pack_of(files[:200] + [content(5000, 500)] + files[200:])  # one small file more in the middle
    for pack in [a, b, b"not a pack" * 1000]:
        got = cuts(pack)
        assert got[0][0] == 0 and got[-1][1] == len(pack) and all(x[1] == y[0] for x, y in zip(got, got[1:])), "pieces must tile the pack"
        assert all(0 < y - x <= MOST for x, y in got), "no empty piece, none over MOST"
    names_a = {digest(a[x:y]) for x, y in cuts(a)}
    kept = sum(y - x for x, y in cuts(b) if digest(b[x:y]) in names_a)
    assert kept > 0.95 * len(b), "one small file more must leave nearly every piece as it was: %d of %d" % (kept, len(b))
    LIVE = ["stages/quay/moves", "stages/quay/sky", "stages/quay/sea_0", "stages/quay/sea_1", "stages/quay/p", "ui/close/quay"]
    # title first: a pack as the web export writes it (v3: the directory at the end, 32-byte padding)
    named = {"view/main.gdc": b"code", "art/frames/chief/chief.json": b"{}", "art/frames/chief/sheet_0.png.import": b'path="res://.godot/imported/sheet_0.png-ab.ctex"',
        ".godot/imported/sheet_0.png-ab.ctex": content(1, 5000), "art/sfx/own/chief_hit_0.wav.import": b'path="res://.godot/imported/chief_hit_0.wav-cd.sample"',
        ".godot/imported/chief_hit_0.wav-cd.sample": content(2, 700), "art/frames/monk/monk.json": b"{}", "art/fx/monk/aura.png.import": b'path="res://.godot/imported/aura.png-ef.ctex"',
        ".godot/imported/aura.png-ef.ctex": content(3, 900), "art/stages/quay/far.png.import": b'path="res://.godot/imported/far.png-01.ctex"',
        ".godot/imported/far.png-01.ctex": content(4, 3000), "art/stages/quay/stage.json": b'{"layers":[{"file":"far.png","alive":{"mask":"moves.png","sky":"sky.png"}},{"file":"sea_0.png","loop":{"palette":"p.png"}}]}',
        **{"art/%s.png.import" % n: b'path="res://.godot/imported/%s.png-09.ctex"' % n.split("/")[-1].encode() for n in LIVE}, **{".godot/imported/%s.png-09.ctex" % n.split("/")[-1]: content(9 + k, 800) for k, n in enumerate(LIVE)}, "art/stages/causeway/rain.png.import": b'path="res://.godot/imported/rain.png-02.ctex"',
        ".godot/imported/rain.png-02.ctex": content(5, 100), "art/ui/empty.txt": b"", "art/ui/cards/quay.png.import": b'path="res://.godot/imported/quay.png-0a.ctex"', ".godot/imported/quay.png-0a.ctex": content(20, 300),
        "art/fx/move/rn_ash.png.import": b'path="res://.godot/imported/rn_ash.png-03.ctex"',
        ".godot/imported/rn_ash.png-03.ctex": content(6, 300000), "art/ui/title/legionary_huscarl.json": b"{}", "art/ui/title/ronin_knight.json": b"{}",
        "art/ui/title/ronin_knight.png.import": b'path="res://.godot/imported/ronin_knight.png-04.ctex"', ".godot/imported/ronin_knight.png-04.ctex": content(7, 400),
        "art/frames/ronin/ronin.json": b"{}", "art/sfx/own/air_quay_0.ogg.import": b'path="res://.godot/imported/air_quay_0.ogg-05.oggvorbisstr"',
        ".godot/imported/air_quay_0.ogg-05.oggvorbisstr": content(8, 600)}
    data = b""
    listing = struct.pack("<I", len(named))
    for path, body in named.items():
        raw = path.encode() + bytes(-len(path) % 4)
        listing += struct.pack("<I", len(raw)) + raw + struct.pack("<QQ", len(data), len(body)) + hashlib.md5(body).digest() + struct.pack("<I", 0)
        data += body + bytes(-len(body) % 32)
    whole = b"GDPC" + struct.pack("<5I", 3, 4, 7, 2, 2) + struct.pack("<QQ", 112, 112 + len(data)) + bytes(72) + data + listing
    packs = split(whole)
    where = {name_of(f[0]): group for group, made in packs.items() for f in entries(made)[2]}
    assert set(packs) == {"", "fighter/chief", "fighter/monk", "fighter/ronin", "title/ronin_knight", "air/maps", "map/quay"}, set(packs)
    assert {n for n, g in where.items() if g == "map/quay"} == {f % n for k in LIVE for f, n in (("art/%s.png.import", k), (".godot/imported/%s.png-09.ctex", k.split("/")[-1]))}
    assert where[".godot/imported/air_quay_0.ogg-05.oggvorbisstr"] == where["art/sfx/own/air_quay_0.ogg.import"] == "air/maps"
    fight = {name_of(f[0]) for f in entries(packs["title/ronin_knight"])[2]}
    sheet_ = {"art/fx/move/rn_ash.png.import", ".godot/imported/rn_ash.png-03.ctex"}
    assert fight == sheet_ | {n for n in named if "ronin_knight" in n} and where["art/ui/title/legionary_huscarl.json"] == ""
    assert sheet_ < {name_of(f[0]) for f in entries(packs["fighter/ronin"])[2]}, "the sheet is in both"
    shared = [{digest(packs[g][a:b]) for a, b in cuts(packs[g])} for g in ("title/ronin_knight", "fighter/ronin")]
    assert shared[0] & shared[1], "and its picture is one piece, fetched once"
    assert where[".godot/imported/sheet_0.png-ab.ctex"] == where["art/frames/chief/sheet_0.png.import"] == where[".godot/imported/chief_hit_0.wav-cd.sample"] == "fighter/chief"
    assert where[".godot/imported/aura.png-ef.ctex"] == where["art/stages/quay/stage.json"] == where[".godot/imported/rain.png-02.ctex"] == where["view/main.gdc"] == ""
    assert where[".godot/imported/quay.png-0a.ctex"] == "", "a player card is there from the start, named like a map or not"
    assert where[".godot/imported/far.png-01.ctex"] == "" and where["art/frames/monk/monk.json"] == "fighter/monk"
    for made in packs.values():
        for path, start, size, md5, _ in entries(made)[2]:
            assert made[start:start + size] == named[name_of(path)] and hashlib.md5(made[start:start + size]).digest() == md5
    assert sum(len(entries(made)[2]) for made in packs.values()) == len(named) + len(sheet_)
    print("cut_pck: self-test passed")


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["--self-test"]:
        self_test()
    elif args[:1] == ["--check"] and len(args) == 2:
        check(pathlib.Path(args[1]))
        print("cut_pck: %s is whole" % args[1])
    elif args[:1] == ["--against"] and len(args) == 3:
        against(pathlib.Path(args[1]), pathlib.Path(args[2]))
    elif len(args) in (2, 3) and not args[0].startswith("-") and args[1] == "first":
        cut_first(pathlib.Path(args[0]), pathlib.Path(args[2]) if len(args) == 3 else None)
    elif len(args) in (1, 2) and not args[0].startswith("-") and args[1:] in ([], ["old"]):
        cut(pathlib.Path(args[0]), args[1:] == ["old"])
    else:
        sys.exit(__doc__)
