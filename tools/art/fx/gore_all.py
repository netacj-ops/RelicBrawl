"""All the blood's sheets (art/fx/gore_*.png) in one picture, art/fx/gore_all.png, so that a floor full of marks is one draw call;
where each lies in it goes into fx.json ("part"). Run it after any of them has changed (tests/view/test_gore.gd looks).

    python tools/art/fx/gore_all.py
"""
import json
import os
import re

from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "fx")

if __name__ == "__main__":
    path = os.path.join(HERE, "fx.json")
    raw = open(path, encoding="utf8", newline="").read()
    names = sorted(n for n in json.loads(raw)["fx"] if n.startswith("gore_"))
    images = {n: Image.open(os.path.join(HERE, json.loads(raw)["fx"][n]["file"])).convert("RGBA") for n in names}
    whole, y = Image.new("RGBA", (max(i.width for i in images.values()), sum(i.height + 1 for i in images.values()))), 0
    for n, image in images.items():
        whole.paste(image, (0, y))
        raw = re.sub(r'("%s": \{)(\s*)("part": \[[^\]]*\],\s*)?' % n, lambda m: '%s%s"part": [0, %d, %d, %d],%s' % (m[1], m[2], y, *image.size, m[2]), raw, count=1)
        y += image.height + 1
    json.loads(raw)
    whole.save(os.path.join(HERE, "gore_all.png"), optimize=True)
    open(path, "w", encoding="utf8", newline="").write(raw)
