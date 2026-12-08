"""Recover the native pixels of an upscaled AI pixel-art image (PLAN §2.4 route: image model -> clean parts).

  python tools/art/depixelate.py IN.png OUT.png [--native N] [--bg-tol 40]

Finds the native grid size N (cells per image width; the image must be square-ish and upscaled by a
non-integer factor such as 1024/100), samples the centre of each cell, and makes the flat background
transparent by flood fill from the border. Prints the chosen N and the fit error for nearby sizes.
"""
import argparse
import numpy as np
from PIL import Image


def sample(im, n_x, n_y):
    h, w, _ = im.shape
    px, py = w / n_x, h / n_y
    out = np.zeros((n_y, n_x, 3), np.uint8)
    for j in range(n_y):
        y0, y1 = int(round((j + 0.3) * py)), int(round((j + 0.7) * py))
        for i in range(n_x):
            x0, x1 = int(round((i + 0.3) * px)), int(round((i + 0.7) * px))
            out[j, i] = np.median(im[y0:max(y1, y0 + 1), x0:max(x1, x0 + 1)].reshape(-1, 3), axis=0)
    return out


def fit_error(im, n):
    h, w, _ = im.shape
    nat = sample(im, n, round(n * h / w))
    up = np.asarray(Image.fromarray(nat).resize((w, h), Image.NEAREST)).astype(float)
    return np.abs(up - im).mean()


def detect(im, lo=40, hi=200):
    errs = {n: fit_error(im, n) for n in range(lo, hi + 1, 2)}
    best = min(errs.values())
    # error keeps falling slowly past the true size; take the smallest size that is nearly as good
    n = min(k for k, e in errs.items() if e <= best * 1.15)
    for k in range(max(lo, n - 3), n + 4):
        errs[k] = fit_error(im, k)
    return min(range(max(lo, n - 3), n + 4), key=errs.get), errs


def clear_background(nat, tol):
    h, w, _ = nat.shape
    rgba = np.dstack([nat, np.full((h, w), 255, np.uint8)])
    seen = np.zeros((h, w), bool)
    stack = [(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)]
    while stack:
        y, x = stack.pop()
        if seen[y, x]:
            continue
        ref = nat[y, x].astype(int)
        seen[y, x] = True
        rgba[y, x, 3] = 0
        for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= yy < h and 0 <= xx < w and not seen[yy, xx] and np.abs(nat[yy, xx].astype(int) - ref).sum() < tol:
                stack.append((yy, xx))
    rgba[rgba[:, :, 3] == 0, :3] = 0
    return rgba


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src"); ap.add_argument("dst")
    ap.add_argument("--native", type=int)
    ap.add_argument("--bg-tol", type=int, default=40)
    a = ap.parse_args()
    im = np.asarray(Image.open(a.src).convert("RGB")).astype(float)
    if a.native:
        n = a.native
    else:
        n, errs = detect(im)
        print("fit error by size:", {k: round(v, 2) for k, v in sorted(errs.items()) if abs(k - n) <= 6 or k % 20 == 0})
    nat = sample(im, n, round(n * im.shape[0] / im.shape[1]))
    Image.fromarray(clear_background(nat, a.bg_tol), "RGBA").save(a.dst)
    print(f"native {n} x {round(n * im.shape[0] / im.shape[1])} -> {a.dst}")
