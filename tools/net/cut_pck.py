"""Cuts a web export's index.pck into the pieces the loading page fetches (tools/net/web_shell.html), for
Cloudflare's 25 MiB a file. Each piece is named by its own content and cut where a file inside the pack ends, so a
piece whose files did not change keeps its name from one update to the next and a returning player's browser
already has it. tools/net/export_web.sh runs it; it opens no picture and no sound, only byte ranges.

    python tools/net/cut_pck.py <export folder>            cut, check, write the list into index.html, remove index.pck
    python tools/net/cut_pck.py <export folder> old        the former way: 4 MiB pieces named <pack's hash>.000 and on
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
LIST = re.compile(r"JSON\.parse\('(\[.*?\])'\)")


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


def write_list(folder: pathlib.Path, name: str, total: int, pieces: list) -> None:
    page = folder / "index.html"
    text = page.read_text(encoding="utf-8")
    for mark, value in [("@PCK_NAME@", name), ("@PCK_TOTAL@", str(total)), ("@PCK_LIST@", json.dumps(pieces, separators=(",", ":")))]:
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
    extra = {p.name for p in (folder / "pck").iterdir()} - {p[0] for p in pieces}
    if extra:
        sys.exit("cut_pck: files in pck/ the page does not list: %s" % ", ".join(sorted(extra)[:5]))
    if size != total or joined.hexdigest()[:16] != name or (pack is not None and joined.hexdigest() != digest(pack)):
        sys.exit("cut_pck: the pieces do not join to the pack %s" % name)
    if len(pieces) > FILES_MOST:
        sys.exit("cut_pck: %d pieces, over %d" % (len(pieces), FILES_MOST))


def against(older: pathlib.Path, folder: pathlib.Path) -> None:
    had = {p[2] for p in read_list(older)[2]}
    _, total, pieces = read_list(folder)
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
    elif len(args) in (1, 2) and not args[0].startswith("-") and args[1:] in ([], ["old"]):
        cut(pathlib.Path(args[0]), args[1:] == ["old"])
    else:
        sys.exit(__doc__)
