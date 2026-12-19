"""art/ui/arena/buttons.png: the approved hint bar's pad and mouse buttons (overhaul/samples/EN5/hintbar.py), in
Tempest.BUTTONS' order, 20 px apart. python tools/art/ui/button_icons.py <folder of hintbar.py>"""
import sys
from PIL import Image
sys.path.insert(0, sys.argv[1])
from hintbar import mouse, shoulder, start_btn, stick, where  # noqa: E402
ICONS = [mouse("L"), mouse("R"), where("top"), where("left"), where("right"), where("bottom"), stick(),
         shoulder("L", True), shoulder("R", True), shoulder("L"), shoulder("R"), start_btn()]
sheet = Image.new("RGBA", (20 * len(ICONS), 13))
for k, icon in enumerate(ICONS):
    sheet.alpha_composite(icon.convert("RGBA"), (20 * k, 0))
sheet.save("art/ui/arena/buttons.png")
print([i.width for i in ICONS])
