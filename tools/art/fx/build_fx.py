"""build_fx.py: art/fx/<effect>.png + fx.json from the pixelized effect frames, and a preview GIF in a fight frame.

The frames come from the agent-sprite-forge skill (generate2dsprite.py process, hibit_fx.py pixelize) run on eight
2x2 sheets made on Higgsfield (docs/ai_assets.md); they sit in art/previews/fx/px/<effect>/ (git-ignored).
Sizes are game art px (the view shows the world at 2 art px a sim px). Run: python -B tools/art/fx/build_fx.py
"""
import json
import pathlib
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[3]
PX, OUT, PREV = ROOT / "art/previews/fx/px", ROOT / "art/fx", ROOT / "art/previews/fx"
GLAD = ROOT / "art/frames/gladiator"
TICKS = 3       # game frames each of an effect's 4 drawings is shown: 12 frames, as long as the code-drawn spark's 10
# effect: (what plays it today in view/effects.gd, where its anchor goes)
FX = {
    "hit_weak": "hit with kb under 60, or 0 damage: at the hit point",
    "hit_medium": "hit with kb 60 to 119: at the hit point",
    "hit_strong": "hit with kb 120 or more: at the hit point",
    "shield_ring": "shield_hit: at the hit point",
    "clank": "clank (no event yet in effects.gd): between the two hitboxes",
    "ko_burst": "ko: at the blast line, turned to point into the screen (drawn pointing right)",
    "land_dust": "landing and bounce: at the feet",
    "dash_dust": "dash start and skid: at the back foot, flipped with facing (drawn for facing right)",
    "ledge_catch": "a ledge grab, from LEDGE_HANG's state_frame 1: at the ledge corner (greyscale: tint it or not)",
}


TINTED = ("shield_ring", "ko_burst", "ledge_catch")       # greyscale: view/effects.gd can multiply these by the player's colour


def neutral(sheet):
    """Greyscale with the alpha kept, the brightest pixel white: a multiply tint then shows the player's colour
    itself (the drawn light blue and orange mixed with it into grey)."""
    l = sheet.convert("L")
    top = max(v for v, a in zip(l.getdata(), sheet.getchannel("A").getdata()) if a)
    l = l.point(lambda v: min(255, round(v * 255 / top)))
    return Image.merge("RGBA", (l, l, l, sheet.getchannel("A")))


def build():
    OUT.mkdir(exist_ok=True)
    man = {"_note": "Hit and impact effects. Each sheet is `frames` cells of `cell` in a row; `anchor` is the cell px "
                    "that goes on the event's point; each cell shows for `ticks` game frames. Made by "
                    "tools/art/fx/build_fx.py.", "fx": {}}
    for n, use in FX.items():
        meta = json.loads((PX / n / "fx.json").read_text(encoding="utf-8"))
        fs = sorted((PX / n / "frames").glob("*.png"))
        ims = [Image.open(f).convert("RGBA") for f in fs]
        w, h = ims[0].size
        sheet = Image.new("RGBA", (w * len(ims), h))
        for i, im in enumerate(ims):
            assert im.size == (w, h)
            sheet.paste(im, (w * i, 0))
        if n in TINTED:
            sheet = neutral(sheet)
        sheet.save(OUT / f"{n}.png")
        ax, ay = meta["effect"]["anchor"]
        if n == "ko_burst":
            ax = 0          # its source is the left edge's middle
        if n == "dash_dust":
            ax = w - 1      # the foot is at the bottom right
        man["fx"][n] = {"file": f"{n}.png", "cell": [w, h], "frames": len(ims), "ticks": TICKS,
                        "anchor": [round(ax), round(ay)], "use": use}
    (OUT / "fx.json").write_text(json.dumps(man, indent=1), encoding="utf-8")
    return man


def cell(strip, i, flip=False):
    im = Image.open(GLAD / f"{strip}.png").convert("RGBA").crop((192 * i, 0, 192 * i + 192, 160))
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else im


def preview(man, s=3):
    """Each effect in turn in a fight frame: the attacker's forward smash hit drawing, the other fighter's hit one."""
    gm = json.loads((GLAD / "gladiator.json").read_text(encoding="utf-8"))["anims"]
    at = lambda a, f: max(i for i, t in enumerate(gm[a]["at"]) if t <= f)
    W, H, gy = 260, 150, 130
    base = Image.new("RGBA", (W, H), (58, 52, 66, 255))
    ImageDraw.Draw(base).rectangle((0, gy, W, H), fill=(92, 78, 70, 255))
    base.alpha_composite(cell("fsmash", at("fsmash", 15)), (70 - 96, gy - 144))
    base.alpha_composite(cell("hit", at("hit", 3), flip=True), (176 - 96, gy - 144))
    where = {"hit_weak": (138, gy - 36), "hit_medium": (138, gy - 36), "hit_strong": (138, gy - 36),
             "shield_ring": (150, gy - 40), "clank": (124, gy - 40), "ko_burst": (0, gy - 60),
             "land_dust": (176, gy), "dash_dust": (56, gy)}
    frames = []
    for n, m in man["fx"].items():
        if n not in where:              # not a fight effect (the ledge catch has its own sample)
            continue
        sheet = Image.open(OUT / m["file"])
        w, h = m["cell"]
        for t in range(m["frames"] * m["ticks"] + 8):
            img = base.copy()
            i = t // m["ticks"]
            if i < m["frames"]:
                x, y = where[n]
                img.alpha_composite(sheet.crop((w * i, 0, w * i + w, h)), (x - m["anchor"][0], y - m["anchor"][1]))
            img = img.resize((W * s, H * s), Image.NEAREST)
            ImageDraw.Draw(img).text((8, 6), n, fill=(255, 255, 255, 255))
            frames.append(img.convert("RGB"))
    gif = [frames[k * 6 // 5] for k in range(len(frames) * 5 // 6)]       # 50 a second: true speed
    gif[0].save(PREV / "fx_in_fight.gif", save_all=True, append_images=gif[1:], duration=20, loop=0)
    still = Image.new("RGBA", (max(m["cell"][0] * 4 for m in man["fx"].values()) * 3 + 8,
                               sum(m["cell"][1] * 3 + 6 for m in man["fx"].values())), (58, 52, 66, 255))
    y = 0
    for m in man["fx"].values():
        sh = Image.open(OUT / m["file"]).convert("RGBA")
        still.alpha_composite(sh.resize((sh.width * 3, sh.height * 3), Image.NEAREST), (4, y + 3))
        y += m["cell"][1] * 3 + 6
    still.convert("RGB").save(PREV / "fx_sheets_x3.png")
    print(f"fx_in_fight.gif: {len(gif)} frames; fx_sheets_x3.png {still.size}")


if __name__ == "__main__":
    m = build()
    assert all(v["frames"] == 4 for v in m["fx"].values())
    preview(m)
    print("FX OK", {k: v["cell"] for k, v in m["fx"].items()})
