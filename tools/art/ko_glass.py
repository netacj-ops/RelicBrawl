"""One drawing of a fighter flat against the glass, for the KO into the screen (view/ko_show.gd, GLASS).
python tools/art/ko_glass.py <raw.png or .jpg> <fighter>   raw: the whole body on one flat colour.
Swapping a picture is the same command again. Cuts away the flat colour, a jpg's noise with it, and brings the picture
down to the pixels it is drawn in; the game gives every fighter the same size on the glass, whatever this one's."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

SIDE = 225  # for a picture drawn without a pixel grid: the root of its width x height, as the others come out
NEAR = 24  # how far a jpg's flat colour strays


def pixel(a):
    """Raw px a drawn pixel is wide; 0: no grid."""
    d = np.abs(np.diff(a, axis=1)).sum((0, 2))
    at = np.arange(2.5, 9, 0.005)
    s = [abs(np.sum(d * np.exp(2j * np.pi * np.arange(len(d)) / p))) / d.sum() for p in at]
    return at[int(np.argmax(s))] if max(s) > 0.2 else 0.0


def pack(im):
    a = np.asarray(im.convert("RGB")).astype(float)
    rim = np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3), a[:, :4].reshape(-1, 3), a[:, -4:].reshape(-1, 3)])
    back = np.median(rim, axis=0)
    assert np.abs(rim - back).max() < NEAR * 2, "the background is not one flat colour, or he is cut off at the edge"
    pink = min(back[0], back[2]) - back[1] > 40  # a colour nobody wears: pockets closed in by the body go too (a grey one may be armour)
    near, _ = ndimage.label(np.abs(a - back).max(axis=2) < NEAR)
    big = np.bincount(near.ravel()) >= (12 if pink else 60)
    solid = ~((near > 0) & big[near]) if pink else near != near[0, 0]
    ys, xs = np.where(solid)
    p = pixel(a) or np.sqrt(np.ptp(ys) * np.ptp(xs)) / SIDE
    h, w = round(a.shape[0] / p), round(a.shape[1] / p)
    cell = lambda v: np.asarray(Image.fromarray(v.astype("float32")).resize((w, h), Image.BOX))
    cover = cell(solid)
    rgb = np.stack([cell(a[..., c] * solid) for c in range(3)], 2) / np.maximum(cover, 0.01)[..., None]
    on = cover >= 0.5
    bits, _ = ndimage.label(on, np.ones((3, 3)))
    on &= np.bincount(bits.ravel())[bits] > 8  # specks
    if pink:  # the flat colour mixed into his outline: the outline's own dark instead
        edge = on & ~ndimage.binary_erosion(on, np.ones((3, 3)), iterations=2)
        spill = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
        rgb[edge & (spill > 12)] = np.array([26, 20, 24])
    out = np.dstack([rgb * on[..., None], on * 255]).clip(0, 255).round().astype("uint8")
    ys, xs = np.where(on)
    return Image.fromarray(out[ys.min():ys.max() + 1, xs.min():xs.max() + 1])


if __name__ == "__main__":
    raw = np.full((1000, 800, 3), (200, 105, 180), "uint8")  # self-check
    raw[100:900, 200:600] = np.random.default_rng(1).integers(20, 90, (800, 400, 3))  # no grid in it
    raw[300:400, 300:400] = (200, 105, 180)
    out = np.asarray(pack(Image.fromarray(raw)))
    assert abs(np.sqrt(out.shape[0] * out.shape[1]) - SIDE) < 3 and out[0, 0, 3] == 255 and out[out.shape[0] * 5 // 16, out.shape[1] * 3 // 8, 3] == 0
    im = pack(Image.open(sys.argv[1]))
    im.save("art/fx/ko_glass/%s.png" % sys.argv[2])
    print(sys.argv[2], im.size)
