"""tails.py <raw folder>: two flights whose tails were drawn wrong, laid out again with room between the stages:
the quetzal's hangs down in stages 1, 6 and 7 (now as in stage 2), the magpie's run into the bird behind in stages 5 to 7.
Writes quetzal_fly_tail.png and magpie_fly_tail.png, which build_birds.py takes first."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW = sys.argv[1]
# stage: ([x0, x1) of its own drawing, the parts taken out of it, (the stage whose tail it gets, that tail's box) or None); boxes are x0, y0, x1, y1
QUETZAL = {'src': 'quetzal_fly', 'rows': (150, 500), 'beak': [167, 353, 538, 727, 912, 1100, 1286, 1474], 'stages': [
    ((0, 172), [(0, 346, 47, 500)], (1, (120, 340, 233, 415))), ((120, 356), [], None), ((312, 542), [], None), ((497, 746), [], None),
    ((688, 928), [], None), ((936, 1102), [(936, 335, 980, 500)], (1, (120, 340, 233, 415))),
    ((1122, 1290), [(1122, 342, 1166, 500)], (1, (120, 340, 233, 415))), ((1244, 1476), [], None)]}
MAGPIE = {'src': 'magpie_all', 'rows': (0, 185), 'beak': [305, 427, 551, 677, 804, 931, 1051, 1179], 'stages': [
    ((144, 308), [], None), ((268, 430), [], None), ((392, 554), [], None), ((518, 690), [], None),
    ((641, 812), [(797, 106, 812, 126)], None), ((845, 935), [(913, 110, 935, 185)], (4, (641, 98, 718, 142))),
    ((938, 1054), [(938, 94, 975, 185)], (3, (518, 95, 601, 142))), ((1019, 1182), [], None)]}


def lay(name, plan, pitch=300):
    a = np.asarray(Image.open(f'{RAW}/{plan["src"]}.png').convert('RGB')); top, end = plan['rows']
    out = np.empty((end - top, pitch * 8, 3), 'uint8'); out[:] = a[2, 2]
    drawn = lambda c: (np.abs(c.astype(int) - a[2, 2]).sum(2) > 40)[..., None]
    for k, ((l, r), gone, tail) in enumerate(plan['stages']):
        move = pitch * k + pitch - 30 - plan['beak'][k]
        cell = a[top:end, l:r].copy()
        for x0, y0, x1, y1 in gone: cell[max(y0 - top, 0):y1 - top, x0 - l:x1 - l] = a[2, 2]
        out[:, l + move:r + move] = cell
        if tail:
            of, (x0, y0, x1, y1) = tail; at = x0 + plan['beak'][k] - plan['beak'][of] + move
            part, under = a[y0:y1, x0:x1], out[y0 - top:y1 - top, at:at + x1 - x0]
            under[:] = np.where(drawn(part), part, under)
        room = out[:, pitch * k:pitch * (k + 1)]  # what else came along of the stages beside it goes: only the bird itself stays
        marks, _ = nd.label(drawn(room)[..., 0], np.ones((3, 3))); room[marks != np.bincount(marks.ravel())[1:].argmax() + 1] = a[2, 2]
    Image.fromarray(out).save(f'{RAW}/{name}_fly_tail.png')


lay('quetzal', QUETZAL); lay('magpie', MAGPIE)
