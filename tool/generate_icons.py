#!/usr/bin/env python3
"""Generates the PayCalc app icon, adaptive icon layers and Play Store
graphics with Pillow.

Usage (from the project root):
    python tool/generate_icons.py
    dart run flutter_launcher_icons

Outputs:
    assets/branding/icon_1024.png             1024x1024 full icon
    assets/branding/adaptive_foreground.png   1024x1024 transparent foreground
    assets/branding/adaptive_background.png   1024x1024 background
    assets/branding/adaptive_monochrome.png   1024x1024 monochrome layer
    play_store/graphics/icon_512.png          512x512 Play Store icon
    play_store/graphics/feature_graphic_1024x500.png
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BRAND = ROOT / "assets" / "branding"
STORE = ROOT / "play_store" / "graphics"

NAVY = (15, 23, 42)
NAVY_DEEP = (6, 10, 24)
SLATE = (30, 41, 59)
EMERALD = (16, 185, 129)
EMERALD_DARK = (5, 150, 105)
MINT = (110, 231, 183)
AMBER = (245, 158, 11)
WHITE = (248, 250, 252)

SS = 4  # supersampling factor


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def gradient(size, c1, c2, angle_deg=60.0):
    w, h = size
    small = 128
    img = Image.new("RGB", (small, small))
    px = img.load()
    a = math.radians(angle_deg)
    dx, dy = math.cos(a), math.sin(a)
    for y in range(small):
        for x in range(small):
            t = ((x / (small - 1)) * dx + (y / (small - 1)) * dy) / (dx + dy)
            px[x, y] = lerp(c1, c2, max(0.0, min(1.0, t)))
    return img.resize((w, h), Image.BICUBIC)


def radial(size, inner, outer, cy_frac=0.35):
    w, h = size
    small = 128
    img = Image.new("RGB", (small, small))
    px = img.load()
    cx, cy = small * 0.5, small * cy_frac
    maxd = math.hypot(small, small) * 0.65
    for y in range(small):
        for x in range(small):
            t = min(1.0, math.hypot(x - cx, y - cy) / maxd)
            px[x, y] = lerp(inner, outer, t ** 1.1)
    return img.resize((w, h), Image.BICUBIC)


def mark(canvas: int, scale: float = 1.0, mono: bool = False) -> Image.Image:
    """The PayCalc mark: an emerald calculator tile with a display bar,
    a rising bar chart (pay) and keypad keys. Returns an RGBA image of
    canvas x canvas. `scale` is the tile size relative to the canvas."""
    S = canvas * SS
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    tile = S * 0.56 * scale
    x0 = (S - tile) / 2
    y0 = (S - tile) / 2
    x1, y1 = x0 + tile, y0 + tile
    r = tile * 0.22

    # Soft shadow under the tile.
    if not mono:
        shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle(
            (x0, y0 + tile * 0.05, x1, y1 + tile * 0.05), r, fill=(0, 0, 0, 120)
        )
        shadow = shadow.filter(ImageFilter.GaussianBlur(tile * 0.05))
        layer.alpha_composite(shadow)

    # Tile body.
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle((x0, y0, x1, y1), r, fill=255)
    if mono:
        body = Image.new("RGBA", (S, S), (255, 255, 255, 255))
    else:
        body = gradient((S, S), MINT, EMERALD_DARK, 70).convert("RGBA")
    layer.paste(body, (0, 0), mask)

    d = ImageDraw.Draw(layer)
    hole = (0, 0, 0, 0) if mono else NAVY + (255,)
    pad = tile * 0.14

    # Display bar.
    dx0, dy0 = x0 + pad, y0 + pad
    dx1, dy1 = x1 - pad, y0 + pad + tile * 0.30
    d.rounded_rectangle((dx0, dy0, dx1, dy1), tile * 0.07, fill=hole)

    # Rising bars inside the display (take-home growth).
    if not mono:
        bw = (dx1 - dx0) * 0.11
        gap = bw * 0.55
        base = dy1 - tile * 0.055
        heights = [0.35, 0.55, 0.78]
        bx = dx0 + tile * 0.07
        for i, hf in enumerate(heights):
            top = base - (dy1 - dy0 - tile * 0.11) * hf
            col = AMBER if i == 0 else EMERALD if i == 1 else MINT
            d.rounded_rectangle((bx, top, bx + bw, base), bw * 0.3, fill=col + (255,))
            bx += bw + gap
        # "=" sign on the right of the display.
        ex1 = dx1 - tile * 0.07
        ex0 = ex1 - tile * 0.15
        ch = (dy0 + dy1) / 2
        th = tile * 0.035
        for off in (-tile * 0.045, tile * 0.045):
            d.rounded_rectangle((ex0, ch + off - th / 2, ex1, ch + off + th / 2), th / 2, fill=WHITE + (255,))

    # Keypad: 3 x 2 keys.
    ky0 = dy1 + tile * 0.08
    ky1 = y1 - pad
    cols, rows = 3, 2
    kgap = tile * 0.055
    kw = ((x1 - pad) - (x0 + pad) - kgap * (cols - 1)) / cols
    kh = (ky1 - ky0 - kgap * (rows - 1)) / rows
    for row in range(rows):
        for col in range(cols):
            kx = x0 + pad + col * (kw + kgap)
            ky = ky0 + row * (kh + kgap)
            if mono:
                fill = (0, 0, 0, 0)
            elif row == rows - 1 and col == cols - 1:
                fill = NAVY + (255,)
            else:
                fill = WHITE + (255,)
            d.rounded_rectangle((kx, ky, kx + kw, ky + kh), kh * 0.32, fill=fill)
    if mono:
        # Punch transparent holes so the monochrome icon keeps its shape.
        alpha = layer.getchannel("A")
        holes = Image.new("L", (S, S), 0)
        hd = ImageDraw.Draw(holes)
        hd.rounded_rectangle((dx0, dy0, dx1, dy1), tile * 0.07, fill=255)
        for row in range(rows):
            for col in range(cols):
                kx = x0 + pad + col * (kw + kgap)
                ky = ky0 + row * (kh + kgap)
                hd.rounded_rectangle((kx, ky, kx + kw, ky + kh), kh * 0.32, fill=255)
        alpha = Image.composite(Image.new("L", (S, S), 0), alpha, holes)
        layer.putalpha(alpha)
    return layer.resize((canvas, canvas), Image.LANCZOS)


def font(size: int, bold: bool = True):
    candidates = [
        "C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for c in candidates:
        if Path(c).exists():
            return ImageFont.truetype(c, size)
    return ImageFont.load_default()


def main() -> None:
    BRAND.mkdir(parents=True, exist_ok=True)
    STORE.mkdir(parents=True, exist_ok=True)
    N = 1024

    background = radial((N, N), SLATE, NAVY_DEEP).convert("RGBA")
    background.save(BRAND / "adaptive_background.png")

    # Adaptive foreground: keep the mark inside the 66% safe zone.
    mark(N, scale=0.92).save(BRAND / "adaptive_foreground.png")
    mark(N, scale=0.92, mono=True).save(BRAND / "adaptive_monochrome.png")

    # Full legacy icon: rounded background + larger mark.
    full = background.copy()
    full.alpha_composite(mark(N, scale=1.32))
    full.convert("RGB").save(BRAND / "icon_1024.png")
    full.convert("RGB").resize((512, 512), Image.LANCZOS).save(STORE / "icon_512.png")

    # Feature graphic 1024 x 500.
    W, H = 1024, 500
    fg = radial((W, H), SLATE, NAVY_DEEP, cy_frac=0.2).convert("RGBA")
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((60, 40, 460, 460), fill=EMERALD + (70,))
    fg.alpha_composite(glow.filter(ImageFilter.GaussianBlur(70)))
    icon = mark(420, scale=1.45)
    fg.alpha_composite(icon, (50, 40))
    d = ImageDraw.Draw(fg)
    d.text((470, 120), "PayCalc", font=font(104), fill=WHITE)
    d.text((474, 250), "Smart & Salary Calculator", font=font(38), fill=MINT)
    d.text((474, 310), "Take-home pay • Discounts & tax", font=font(30, bold=False), fill=(203, 213, 225))
    d.text((474, 352), "100% offline • No ads • No tracking", font=font(30, bold=False), fill=(203, 213, 225))
    fg.convert("RGB").save(STORE / "feature_graphic_1024x500.png")
    print("Icons and store graphics written.")


if __name__ == "__main__":
    main()
