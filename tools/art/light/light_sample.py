"""light_sample.py: the owner's sample of stage lighting on the fighters, unlit vs lit on each map.

The same maths as art/shaders/fighter_light.gdshader, in numpy. Each map's "light" values are read off its painting
(ui-tempest's per-map weather stages, 3d25b05): the ambient is the mist's colour round the fighters, the rim the sky's brightest part
lifted toward white, its direction toward the glow. Writes art/previews/light/light_sample.png (stills) and
light_sample.gif (both fighters attacking, unlit | lit, each map in turn). Review only.
Run: python -B tools/art/light/light_sample.py [stages folder]
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[3]
STAGES = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("C:/Users/netac/RelicBrawl-ui/art/stages")
OUT = ROOT / "art/previews/light"
MAPS = ["causeway", "colosseum", "fjord", "temple", "castle", "pyramid"]
LUM = np.array([0.299, 0.587, 0.114])
# the same on every map: subtle by design (the owner's earlier notes: "the colors on gladiator are weird with the lighting")
BASE = {"ambient_strength": 0.42, "exposure": 0.9, "rim_strength": 0.75, "feet_dark": 0.14, "shade": 0.2, "contact": 0.45}   # the owner: "2" (twice as strong)


def scene(name):
    man = json.loads((STAGES / name / "stage.json").read_text(encoding="utf-8"))
    img = Image.new("RGBA", tuple(man["size"]), (0, 0, 0, 255))
    for layer in man["layers"]:
        if layer["file"] in ("far.png", "main.png", "near.png"):
            img.alpha_composite(Image.open(STAGES / name / layer["file"]).convert("RGBA"), tuple(layer["at"]))
    return img


def light_of(name):
    """The map's light values, read off its far layer."""
    far = np.array(Image.open(STAGES / name / "far.png").convert("RGB")).astype(float) / 255
    mist = far[300:400, 300:660].reshape(-1, 3).mean(axis=0)
    sky = far[0:330]
    lum = sky @ LUM
    top = lum >= np.quantile(lum, 0.99)                   # the sky's brightest part: the sun, the moon or the glare
    glow = sky[top].mean(axis=0)
    gx = np.nonzero(top)[1].mean()
    rim = glow + (1 - glow) * 0.25                        # the sky's own light colour, a little lifted
    dx = 0.8 if gx >= 480 else -0.8                       # from the side the light is on, and from above
    hexc = lambda c: "#" + "".join(f"{int(round(v * 255)):02x}" for v in np.clip(c, 0, 1))
    expo = round(float(np.clip(0.84 + 0.2 * (mist @ LUM), 0.88, 1.0)), 2)   # dim maps dim him a little, bright ones not
    return {"ambient": hexc(mist), "ambient_strength": BASE["ambient_strength"], "exposure": expo, "rim": hexc(rim),
            "rim_strength": BASE["rim_strength"], "rim_dir": [dx, -0.6], "feet_dark": BASE["feet_dark"],
            "shade": BASE["shade"], "contact": BASE["contact"]}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def lit(cell, L, facing, anchor=(96, 144), grounded=True):
    """fighter_light.gdshader on one cell (RGBA uint8, the cell facing right; facing -1 when drawn mirrored)."""
    a = cell.astype(float) / 255
    c, al = a[..., :3], a[..., 3]
    on = al > 0
    amb = rgb(L["ambient"])
    tint = np.clip(amb / max(amb @ LUM, 1e-3), 0, 2)
    col = (c + (c * tint - c) * L["ambient_strength"]) * L["exposure"]
    v = (np.arange(cell.shape[0]) + 0.5) / cell.shape[0]
    t = np.clip((v - 0.62) / (0.9 - 0.62), 0, 1)
    col *= (1 - L["feet_dark"] * t * t * (3 - 2 * t))[:, None, None]
    d = np.array([L["rim_dir"][0] * facing, L["rim_dir"][1]])
    d /= np.hypot(*d)
    sx = 1 if d[0] > 0.38 else (-1 if d[0] < -0.38 else 0)
    sy = 1 if d[1] > 0.38 else (-1 if d[1] < -0.38 else 0)
    def shifted(k):                                   # alpha k px toward the light (0 past the cell)
        nb = np.zeros_like(al)
        h, w = al.shape
        ys, xs = slice(max(0, -sy * k), h - max(0, sy * k)), slice(max(0, -sx * k), w - max(0, sx * k))
        yd, xd = slice(max(0, sy * k), h - max(0, -sy * k)), slice(max(0, sx * k), w - max(0, -sx * k))
        nb[ys, xs] = al[yd, xd]
        return nb
    edge = np.where(shifted(1) < 0.5, 1.0, np.where(shifted(2) < 0.5, 0.5, 0.0))   # a 2 px rim, its inner px half
    rimc = rgb(L["rim"])[None, None, :] * np.minimum((c @ LUM) * 0.4 + 0.8, 1.1)[..., None]   # near the sky's colour even on the outline
    xs = np.arange(cell.shape[1]) + 0.5
    side = np.clip((xs - anchor[0]) / 22.0 * np.sign(d[0]), -1, 1)       # the side away from the light in shade
    col_shaded = col * (1 - L.get("shade", 0) * np.clip(0.5 - 0.5 * side, 0, 1))[None, :, None]
    col = col_shaded + (rimc - col_shaded) * (L["rim_strength"] * edge)[..., None]
    out = a.copy()
    out[..., :3] = np.where(on[..., None], col, c)
    if grounded and L.get("contact", 0) > 0:                             # the contact shadow, two steps
        yy = (np.arange(cell.shape[0]) + 0.5)[:, None]
        r = ((xs[None, :] - anchor[0]) / 20.0) ** 2 + ((yy - (anchor[1] + 0.5)) / 3.5) ** 2
        sh = (~on) & (r < 1)
        out[sh, :3] = rgb(L["ambient"]) * 0.18
        out[sh, 3] = L["contact"] * np.where(r[sh] < 0.45, 1.0, 0.55)
    return (np.clip(out, 0, 1) * 255).round().astype(np.uint8)


def shift(L):
    """Degrees of hue the lighting turns the Gladiator's red shield (his idle drawing's strongly red pixels)."""
    import colorsys
    g = GLAD.cell_at("idle", 0)
    red = (g[..., 0] > 120) & (g[..., 0] > 1.6 * g[..., 1]) & (g[..., 3] > 0)
    h0 = colorsys.rgb_to_hsv(*(g[red][:, :3].mean(axis=0) / 255))[0]
    h1 = colorsys.rgb_to_hsv(*(lit(g, L, 1)[red][:, :3].mean(axis=0) / 255))[0]
    return abs((h1 - h0 + 0.5) % 1 - 0.5) * 360


class Fighter:
    def __init__(self, who):
        d = ROOT / "art/frames" / who
        self.m = json.loads((d / f"{who}.json").read_text(encoding="utf-8"))
        self.cell = self.m.get("cell", [192, 160])
        self.anc = self.m.get("anchor", [96, 144])
        self.d, self.strips = d, {}

    def cell_at(self, anim, f):
        e = self.m["anims"][anim]
        f = f % e["len"]
        i = max(k for k, t in enumerate(e["at"]) if t <= f)
        st = self.strips.setdefault(anim, np.array(Image.open(self.d / e["png"]).convert("RGBA")))
        w = self.cell[0]
        return st[:, w * i:w * i + w]

    def draw(self, img, anim, f, x, y, facing, L=None, grounded=True):
        c = self.cell_at(anim, f)
        if L:
            c = lit(c, L, facing, self.anc, grounded)
        im = Image.fromarray(c)
        ax = self.anc[0]
        if facing < 0:
            im, ax = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT), self.cell[0] - 1 - ax
        img.alpha_composite(im, (x - ax, y - self.anc[1]))


GLAD, RONIN = Fighter("gladiator"), Fighter("ronin")
FLOOR = 400
GX, RX = 430, 560
CROP = (300, 250, 690, 420)


def frame(bg, L, t):
    img = bg.copy()
    GLAD.draw(img, "fsmash" if t >= 10 else "idle", max(t - 10, 0) if t >= 10 else t, GX, FLOOR, 1, L)
    RONIN.draw(img, "ftilt" if t >= 14 else "idle", max(t - 14, 0) if t >= 14 else t, RX, FLOOR, -1, L)
    return img.crop(CROP)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    lights = {m: light_of(m) for m in MAPS}
    for L in lights.values():   # the strongest tint (up to BASE's) that keeps the shield's red within 5.5 degrees of hue
        while shift(L) >= 5.5 and L["ambient_strength"] > 0.2:
            L["ambient_strength"] = round(L["ambient_strength"] - 0.02, 2)
    (OUT / "lights.json").write_text(json.dumps(lights, indent=1) + "\n", encoding="utf-8")
    bgs = {m: scene(m) for m in MAPS}
    cw, ch = CROP[2] - CROP[0], CROP[3] - CROP[1]
    # stills: each map unlit | lit at 2x, idle
    sheet = Image.new("RGB", (cw * 4 + 8, ch * 2 * 3 + 16), (20, 20, 24))
    for k, m in enumerate(MAPS):
        x0, y0 = (k % 2) * (cw * 2 + 8), (k // 2) * (ch * 2 + 8)
        for j, L in enumerate((None, lights[m])):
            im = frame(bgs[m], L, 0).convert("RGB")
            ImageDraw.Draw(im).text((4, 3), f"{m}: " + ("unlit" if L is None else "lit"), fill=(255, 255, 255))
            sheet.paste(im.resize((cw, ch * 2) if False else (cw, ch)).resize((cw, ch)), (x0 + j * cw, y0))
    sheet = Image.new("RGB", (cw * 2 * 2 + 8, ch * 3 + 16), (20, 20, 24))
    for k, m in enumerate(MAPS):
        x0, y0 = (k % 2) * (cw * 2 + 8), (k // 2) * (ch + 8)
        for j, L in enumerate((None, lights[m])):
            im = frame(bgs[m], L, 0).convert("RGB")
            ImageDraw.Draw(im).text((4, 3), f"{m}: " + ("unlit" if L is None else "lit"), fill=(255, 255, 255))
            sheet.paste(im, (x0 + j * cw, y0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(OUT / "light_sample.png")
    # GIF: each map, unlit | lit, both attacking
    frames = []
    for m in MAPS:
        for t in range(0, 48, 2):
            row = Image.new("RGB", (cw * 2 + 4, ch), (20, 20, 24))
            for j, L in enumerate((None, lights[m])):
                im = frame(bgs[m], L, t).convert("RGB")
                ImageDraw.Draw(im).text((4, 3), f"{m}: " + ("unlit" if L is None else "lit"), fill=(255, 255, 255))
                row.paste(im, (j * (cw + 4), 0))
            frames.append(row.resize((row.width * 2, row.height * 2), Image.NEAREST))
    pal = frames[30].quantize(255, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    q[0].save(OUT / "light_sample.gif", save_all=True, append_images=q[1:], duration=40, loop=0)
    # self-check: lit pixels stay close to the drawing (no strong cast): mean change under 20 % of full scale
    g = GLAD.cell_at("idle", 0)
    for m, L in lights.items():
        d = np.abs(lit(g, L, 1).astype(int) - g.astype(int))[g[..., 3] > 0, :3].mean()
        assert d < 0.2 * 255, (m, d)
    # player-colour check: the shield's red (strongly red pixels of his idle drawing) keeps its hue within 15 degrees
    import colorsys
    red = (g[..., 0] > 120) & (g[..., 0] > 1.6 * g[..., 1]) & (g[..., 3] > 0)
    for m, L in lights.items():
        before = g[red][:, :3].mean(axis=0) / 255
        after = lit(g, L, 1)[red][:, :3].mean(axis=0) / 255
        h0, h1 = colorsys.rgb_to_hsv(*before)[0], colorsys.rgb_to_hsv(*after)[0]
        dh = abs((h1 - h0 + 0.5) % 1 - 0.5) * 360
        print(f"{m}: red hue shift {dh:.1f} deg, exposure {L['exposure']}")
        assert dh < 6, (m, dh)
    print("LIGHT SAMPLE OK", json.dumps(lights))


if __name__ == "__main__":
    main()
