#!/usr/bin/env python3
"""Compose App Store frames for Compile Errors: The Missing Zero.

Usage:
    make_store_shots.py            # uses shots_tall/ and shots_wide/ next to the project
Outputs into store/:
    iphone-01..08.png   1320x2868  (iPhone 6.9")
    ipad-01..06.png     2064x2752  (iPad 13")

Raw captures: shots_tall/ (360x780) and shots_wide/ (480x640).
Palette: machine-room teal, CRT phosphor green, tractor-feed paper cream, amber.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "web", "fonts")
F_BLACK = os.path.join(FONT_DIR, "Lato-Black.ttf")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_SEMI = os.path.join(FONT_DIR, "Lato-Semibold.ttf")
F_SEMIBOLD = F_SEMI

BG_TOP = (5, 12, 15)
BG_MID = (10, 28, 31)
BG_BOT = (5, 11, 13)
CREAM = (233, 227, 206)
AMBER = (240, 184, 74)
CRT = (111, 242, 179)
TEAL = (61, 152, 124)
MUTED = (117, 145, 135)

# (raw shot, kicker, headline, accent)
SHOTS_IPHONE = [
    ("01_title.png", "COMPILE ERRORS · VOLUME II", "THE MISSING\nZERO.", AMBER),
    ("02_batch_01.png", "A MILLENNIUM LEDGER", "EVERY ZERO\nWENT MISSING.", AMBER),
    ("03_hint_placed.png", "HINT PLACES ONE ZERO", "ONE TAP,\nONE DIGIT.", AMBER),
    ("04_batch_01_restored.png", "TAP · RESTORE · SEAL", "THE LEDGER\nBALANCES.", CRT),
    ("09_chapters.png", "SIX LEDGERS", "NINETY\nBATCHES.", AMBER),
    ("10_daily.png", "A FRESH DAILY TELEX", "ONE MORE,\nEVERY DAY.", AMBER),
    ("12_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS. NO IAP.", CRT),
    ("11_daily_restored.png", "NO TIMER · NO FAIL", "RESTORE\nTHE ZEROS.", CRT),
]
SHOTS_IPAD = [
    ("01_title.png", "COMPILE ERRORS · VOLUME II", "THE MISSING\nZERO.", AMBER),
    ("09_chapters.png", "SIX LEDGERS", "NINETY\nBATCHES.", AMBER),
    ("04_batch_01_restored.png", "TAP · RESTORE · SEAL", "THE LEDGER\nBALANCES.", CRT),
    ("10_daily.png", "A FRESH DAILY TELEX", "ONE MORE,\nEVERY DAY.", AMBER),
    ("02_batch_01.png", "A MILLENNIUM LEDGER", "EVERY ZERO\nWENT MISSING.", AMBER),
    ("12_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS. NO IAP.", CRT),
]
FOOTER = "PREMIUM  ·  OFFLINE  ·  NO ADS  ·  NO IAP"


def font(path, size):
    return ImageFont.truetype(path, size)


def vertical_gradient(w, h, top, mid, bottom):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def add_glow(img, cx, cy, rx, ry, color, strength):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (int(255 * strength),))
    ov = ov.filter(ImageFilter.GaussianBlur(max(rx, ry) * 0.45))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def draw_spaced(draw, text, cx, y, fnt, fill, spacing):
    """Centre a line of text with extra letter spacing (kicker style)."""
    widths = [draw.textlength(ch, font=fnt) for ch in text]
    total = sum(widths) + spacing * max(0, len(text) - 1)
    x = cx - total / 2.0
    for ch, wch in zip(text, widths):
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += wch + spacing


def draw_centered_block(draw, text, cx, y, fnt, fill, line_gap):
    """Draw a multi-line headline centred on cx; returns the y below the block."""
    for line in text.split("\n"):
        w = draw.textlength(line, font=fnt)
        draw.text((cx - w / 2.0, y), line, font=fnt, fill=fill)
        y += fnt.size + line_gap
    return y


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


def add_scanlines(img, step=6, alpha=18):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for y in range(0, h, step):
        d.line([(0, y), (w, y)], fill=(0, 0, 0, alpha), width=2)
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def compose(raw_path, kicker, head, accent, out_size, layout):
    W, H = out_size
    base = vertical_gradient(W, H, BG_TOP, BG_MID, BG_BOT)
    base = add_glow(base, W * 0.18, H * 0.08, W * 0.34, W * 0.30, TEAL, 0.18)
    base = add_glow(base, W * 0.86, H * 0.72, W * 0.38, W * 0.34, TEAL, 0.13)
    base = add_scanlines(base, 8, 14)
    draw = ImageDraw.Draw(base)

    fk = font(F_BOLD, layout["kicker"])
    fh = font(F_BLACK, layout["head"])
    ff = font(F_SEMIBOLD, layout["footer"])

    draw_spaced(draw, kicker, W / 2.0, layout["kicker_y"], fk, accent + (235,), layout["kicker_sp"])
    ry = layout["kicker_y"] + layout["kicker"] + layout["rule_gap"]
    draw.line([(W / 2.0 - layout["rule"], ry), (W / 2.0 + layout["rule"], ry)], fill=(233, 227, 206, 60), width=3)

    end_y = draw_centered_block(draw, head, W / 2.0, layout["head_y"], fh, CREAM, layout["line_gap"])

    shot = Image.open(raw_path).convert("RGB")
    sw = layout["shot_w"]
    sh = int(round(sw * shot.size[1] / shot.size[0]))
    shot = shot.resize((sw, sh), Image.LANCZOS)
    sx = (W - sw) // 2
    sy = max(end_y + layout["shot_gap"], layout["shot_min_y"])

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([sx + 10, sy + 26, sx + sw + 10, sy + sh + 26], radius=layout["radius"], fill=(0, 0, 0, 200))
    shadow = shadow.filter(ImageFilter.GaussianBlur(34))
    base = Image.alpha_composite(base.convert("RGBA"), shadow).convert("RGB")

    mask = rounded_mask((sw, sh), layout["radius"])
    base.paste(shot, (sx, sy), mask)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([sx, sy, sx + sw - 1, sy + sh - 1], radius=layout["radius"], outline=(233, 227, 206, 70), width=layout["border"])
    draw.rounded_rectangle([sx - 3, sy - 3, sx + sw + 2, sy + sh + 2], radius=layout["radius"] + 3, outline=accent + (130,), width=layout["border"])

    fy = H - layout["footer_y"]
    draw.line([(W / 2.0 - layout["rule"], fy - 34), (W / 2.0 + layout["rule"], fy - 34)], fill=(233, 227, 206, 40), width=2)
    draw_spaced(draw, FOOTER, W / 2.0, fy, ff, MUTED + (255,), layout["footer_sp"])
    return base


LAYOUT_IPHONE = dict(
    kicker=34, kicker_y=86, kicker_sp=10, rule_gap=22, rule=110,
    head=138, head_y=150, line_gap=10,
    shot_w=940, shot_gap=64, shot_min_y=605, radius=72, border=6,
    footer=30, footer_y=96, footer_sp=6,
)
LAYOUT_IPAD = dict(
    kicker=40, kicker_y=90, kicker_sp=12, rule_gap=26, rule=150,
    head=156, head_y=178, line_gap=10,
    shot_w=1340, shot_gap=74, shot_min_y=720, radius=84, border=7,
    footer=34, footer_y=96, footer_sp=8,
)


def main():
    tall = os.path.join(ROOT, "shots_tall")
    wide = os.path.join(ROOT, "shots_wide")
    out = os.path.join(ROOT, "store")
    os.makedirs(out, exist_ok=True)
    made = 0
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPHONE, 1):
        img = compose(os.path.join(tall, name), kicker, head, accent, (1320, 2868), LAYOUT_IPHONE)
        p = os.path.join(out, "iphone-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPAD, 1):
        img = compose(os.path.join(wide, name), kicker, head, accent, (2064, 2752), LAYOUT_IPAD)
        p = os.path.join(out, "ipad-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    print("frames:", made)


if __name__ == "__main__":
    sys.exit(main())