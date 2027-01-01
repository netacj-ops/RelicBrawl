"""The sunset's light on the first loading picture (art/ui/loader): the two men get a bright edge and a lit side toward the red sky
between them and a soft shade on the far side, and the air between them glows. Baked once into men.webp and scene.webp, which the web page and the
game's own loading screen both show, so it costs nothing while it loads.
python tools/art/ui/loader_light.py <folder with the unlit men.webp and scene.webp>"""
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

OUT = pathlib.Path(__file__).parents[3] / "art/ui/loader"
KEY = np.array([255, 158, 98]) / 255.0  # the sky's own orange, a step brighter
SHADE = np.array([42, 22, 30]) / 255.0
SUN = (960, 330)  # in the picture of the men, px: the middle of the red sky


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


src = pathlib.Path(sys.argv[1])
im = np.asarray(Image.open(src / "men.webp").convert("RGBA")).astype(float) / 255.0
rgb, alpha = im[..., :3], im[..., 3]
solid = alpha > 0.5
# his form: round by how deep a place lies in him, and the drawing's own folds on top
deep = np.minimum(nd.distance_transform_edt(solid), 42.0)
high = nd.gaussian_filter(np.sqrt(np.maximum(1 - (1 - deep / 42.0) ** 2, 0)) * 42.0, 3.0)
grey = nd.gaussian_filter(rgb @ [0.3, 0.59, 0.11], 1.6)
gy, gx = np.gradient(high + grey * 26.0)
n = np.stack([-gx, -gy, np.full_like(gx, 0.9)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
h, w = alpha.shape
y, x = np.mgrid[0:h, 0:w].astype(float)
to = np.stack([SUN[0] - x, (SUN[1] - y) * 0.6 - 130.0, np.full_like(x, 170.0)], -1)
to /= np.linalg.norm(to, axis=-1, keepdims=True)
fall = (n * to).sum(-1)
lit = nd.gaussian_filter(smooth(fall, 0.3, 0.95), 1.2)[..., None]
dark = nd.gaussian_filter(smooth(-fall, -0.35, 0.45), 2.0)[..., None]
out = rgb * (1 - 0.5 * dark) + SHADE * 0.3 * dark
out = out * (1 + lit * (0.25 + 0.55 * KEY))
# the edge toward the light, 4 px wide (two of the picture's dots), only where nothing of him stands before it
side = np.where(x < SUN[0], 1, -1)
edge = np.zeros_like(alpha)
for k, strong in ((2, 1.0), (4, 0.75), (6, 0.35)):
    for dx, dy in ((k, 0), (k, -k // 2), (k // 2, -k)):
        right = nd.shift(alpha, (-dy, -dx), order=0)
        left = nd.shift(alpha, (-dy, dx), order=0)
        edge = np.maximum(edge, (1 - np.where(side > 0, right, left)) * strong)
far = np.zeros_like(alpha)  # the drawing's old red rim on the side away from it goes dark
for k in (2, 4, 6):
    far = np.maximum(far, 1 - np.where(side > 0, nd.shift(alpha, (0, k), order=0), nd.shift(alpha, (0, -k), order=0)))
far = (nd.gaussian_filter(far, 0.7) * (1 - edge))[..., None] * solid[..., None]
out = out * (1 - 0.68 * far) + SHADE * 0.25 * far
edge = nd.gaussian_filter(edge, 0.7)[..., None] * solid[..., None]
out = out * (1 - 0.72 * edge) + (KEY * 0.86 + rgb * 0.35) * 0.72 * edge
Image.fromarray((np.dstack([np.clip(out, 0, 1), alpha]) * 255).round().astype("uint8"), "RGBA").save(OUT / "men.webp", quality=90, method=6)

sc = np.asarray(Image.open(src / "scene.webp").convert("RGB")).astype(float) / 255.0
h, w = sc.shape[:2]
y, x = np.mgrid[0:h, 0:w].astype(float)
air = np.exp(-(((x - 480) / 330) ** 2 + ((y - 285) / 120) ** 2))[..., None]  # lit air over the horizon
floor = (np.exp(-((x - 480) / 300) ** 2) * (y > 428) * np.exp(-((y - 428) / 46) ** 2))[..., None]
sc = 1 - (1 - sc) * (1 - KEY * 0.30 * air)
sc = sc * (1 + 0.45 * floor * KEY)
edge = smooth(np.hypot((x - 480) / 620, (y - 290) / 400), 0.45, 1.1)[..., None]
sc = sc * (1 - 0.5 * edge)
# their shadows, thrown away from the sky toward the eye
for cx, lean in ((176, -1), (786, 1)):
    d = ((x - cx - lean * (y - 442) * 1.5) / 80) ** 2 + ((y - 452) / 17) ** 2
    sc = sc * (1 - 0.45 * np.exp(-d)[..., None] * (y > 430)[..., None])
Image.fromarray((np.clip(sc, 0, 1) * 255).round().astype("uint8")).save(OUT / "scene.webp", quality=96, method=6)
print({p.name: p.stat().st_size for p in OUT.glob("*.webp")})
