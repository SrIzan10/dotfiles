#!/usr/bin/env python3
"""Lock screen backdrop: the current wallpaper as a low-res, Bayer-dithered
picture in a few palette colours, with CRT scanlines. Old-school on purpose.

Run by noctalia after it renders templates/lock-backdrop.env (user template
"lock_backdrop" in lockscreen.toml), so it follows every wallpaper/palette
change. Needs python-numpy and ffmpeg.

    lock-backdrop.py [palette.env] [out.png]
"""
import os
import subprocess
import sys

import numpy as np

W, H = 1920, 1200  # laptop panel; the 4k screen gets an exact 2x
PIXEL = 4  # size of one "fat pixel"
CACHE = os.path.join(
    os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")),
    "noctalia", "lock-backdrop",
)


def read_env(path):
    env = {}
    with open(path) as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k] = v
    return env


def rgb(hexstr):
    return np.array([int(hexstr[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def bayer(n):
    m = np.array([[0, 2], [3, 1]], dtype=np.float32)
    while m.shape[0] < n:
        m = np.block([[4 * m, 4 * m + 2], [4 * m + 3, 4 * m + 1]])
    return (m + 0.5) / m.size


def load(image, w, h):
    vf = (f"scale={w}:{h}:force_original_aspect_ratio=increase:flags=area,"
          f"crop={w}:{h}")
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", image, "-vf", vf, "-frames:v", "1",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(np.float32) / 255


def save(img, path):
    tmp = path + ".tmp.png"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
         "-s", f"{img.shape[1]}x{img.shape[0]}", "-i", "-", "-frames:v", "1", tmp],
        input=img.astype(np.uint8).tobytes(), check=True)
    os.replace(tmp, path)  # atomic: the lock screen never sees half a file


def render(env, levels=("c0", "c1", "c2", "c3", "c4"), gain=0.85, scan=0.45,
           fade_floor=0.2, fade_width=0.36,
           accent="c5", accent_warmth=0.12):
    w, h = W // PIXEL, H // PIXEL
    src = load(env["image"], w, h)
    lum = src @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    # stretch contrast, then pull everything down so text stays readable
    lo, hi = np.percentile(lum, 2), np.percentile(lum, 98)
    lum = np.clip((lum - lo) / max(hi - lo, 1e-3), 0, 1) * gain
    # dark falloff toward the left edge, where the clock and login column sit;
    # the dither turns it into a stippled gradient
    x = np.linspace(0, 1, w, dtype=np.float32)
    lum *= np.clip(fade_floor + (1 - fade_floor) * x / fade_width, 0, 1)[None, :]

    ramp = np.stack([rgb(env[k]) for k in levels])
    n = len(ramp) - 1
    t = np.tile(bayer(8), (h // 8 + 1, w // 8 + 1))[:h, :w]
    idx = np.clip(np.floor(lum * n + t), 0, n).astype(int)
    small = ramp[idx]
    # second accent: bright, warm bits of the wallpaper light up in tertiary
    warm = (src[..., 0] - src[..., 2]) > accent_warmth
    small[(idx >= n - 1) & warm] = rgb(env[accent])

    img = small.repeat(PIXEL, 0).repeat(PIXEL, 1)
    # scanlines: last row of every fat pixel sinks toward the darkest colour
    rows = (np.arange(H) % PIXEL) == PIXEL - 1
    img[rows] = img[rows] * (1 - scan) + ramp[0] * scan
    return img


# ── fastfetch logo ──────────────────────────────────────────────────────────
# A small portrait of the wallpaper in the same dithered palette style,
# written as sixel for foot. fastfetch prints it as a "raw" logo
# (fastfetch/.config/fastfetch/config.jsonc), so it needs an exact cell grid.

LOGO_COLS, LOGO_ROWS = 22, 10  # in terminal cells
CELL_W, CELL_H = 8, 17         # foot, MartianMono NF Cond 10pt
LOGO_PIXEL = 3                 # fat pixel size inside the logo


def busiest_crop(image, aspect):
    """Box of the given aspect (w/h) around the most detailed part of the
    image, so the logo shows the subject rather than flat sky."""
    probe_w = 320
    probe_h = int(probe_w * 10 / 16)
    vf = f"scale={probe_w}:{probe_h}:flags=area"
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", image, "-vf", vf, "-frames:v", "1",
         "-f", "rawvideo", "-pix_fmt", "gray", "-"],
        check=True, capture_output=True).stdout
    g = np.frombuffer(raw, np.uint8).reshape(probe_h, probe_w).astype(np.float32)
    energy = (np.abs(np.diff(g, axis=0, prepend=g[:1]))
              + np.abs(np.diff(g, axis=1, prepend=g[:, :1])))
    ch = int(probe_h * 0.7)
    cw = min(int(ch * aspect), probe_w)
    ii = np.pad(energy.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    sums = ii[ch:, cw:] - ii[:-ch, cw:] - ii[ch:, :-cw] + ii[:-ch, :-cw]
    y, x = np.unravel_index(np.argmax(sums), sums.shape)
    # back to fractions of the source image
    return x / probe_w, y / probe_h, cw / probe_w, ch / probe_h


def render_logo(env, levels=("c0", "c1", "c2", "c3", "c4")):
    pw, ph = LOGO_COLS * CELL_W, LOGO_ROWS * CELL_H
    w, h = pw // LOGO_PIXEL, ph // LOGO_PIXEL
    fx, fy, fw, fh = busiest_crop(env["image"], pw / ph)
    vf = (f"crop=iw*{fw:.4f}:ih*{fh:.4f}:iw*{fx:.4f}:ih*{fy:.4f},"
          f"scale={w}:{h}:flags=area")
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", env["image"], "-vf", vf, "-frames:v", "1",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        check=True, capture_output=True).stdout
    src = np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(np.float32) / 255
    lum = src @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    lo, hi = np.percentile(lum, 2), np.percentile(lum, 98)
    lum = np.clip((lum - lo) / max(hi - lo, 1e-3), 0, 1)

    n = len(levels) - 1
    t = np.tile(bayer(4), (h // 4 + 1, w // 4 + 1))[:h, :w]
    idx = np.clip(np.floor(lum * n + t), 0, n).astype(int)
    warm = (src[..., 0] - src[..., 2]) > 0.12
    idx[(idx >= n - 1) & warm] = n + 1  # tertiary accent, like the backdrop
    idx = idx.repeat(LOGO_PIXEL, 0).repeat(LOGO_PIXEL, 1)
    idx = np.pad(idx, ((0, ph - idx.shape[0]), (0, pw - idx.shape[1])), mode="edge")
    return idx, [env[k] for k in levels] + [env["c5"]]


def sixel(idx, palette):
    h, w = idx.shape
    out = [f'\x1bP0;1;0q"1;1;{w};{h}']
    for i, hx in enumerate(palette):
        r, g, b = (int(hx[j:j + 2], 16) * 100 // 255 for j in (0, 2, 4))
        out.append(f"#{i};2;{r};{g};{b}")
    for band in range(0, h, 6):
        rows = idx[band:band + 6]
        weights = (1 << np.arange(rows.shape[0]))[:, None]
        for i in range(len(palette)):
            bits = ((rows == i) * weights).sum(0)
            if not bits.any():
                continue
            line, prev, run = [f"#{i}"], None, 0
            for v in list(bits) + [None]:
                if v == prev:
                    run += 1
                    continue
                if prev is not None:
                    ch = chr(63 + int(prev))
                    line.append(f"!{run}{ch}" if run > 3 else ch * run)
                prev, run = v, 1
            out.append("".join(line) + "$")
        out.append("-")
    out.append("\x1b\\")
    return "".join(out)


def main():
    env_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(CACHE, "palette.env")
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(CACHE, "backdrop.png")
    env = read_env(env_path)
    if not env.get("image") or not os.path.isfile(env["image"]):
        sys.exit(f"lock-backdrop: no source image in {env_path}")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    save(render(env), out)

    # fastfetch logo, same palette and dither as the backdrop
    logo = os.path.join(os.path.dirname(out), "logo.sixel")
    with open(logo + ".tmp", "w") as f:
        f.write(sixel(*render_logo(env)))
    os.replace(logo + ".tmp", logo)


if __name__ == "__main__":
    main()
