#!/usr/bin/env python3
"""Generate the 1024x1024 App Store icon for The Missing Zero."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
FONT_DISPLAY = ROOT / "assets" / "fonts" / "VT323-Regular.ttf"
FONT_MONO = ROOT / "assets" / "fonts" / "ShareTechMono-Regular.ttf"
OUT = ROOT / "assets" / "icon.png"
WEB_OUT = ROOT / "web" / "icon.png"

S = 1024


def rounded_rect(draw, box, radius, fill=None, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def main():
    img = Image.new("RGB", (S, S), "#071013")
    glow = Image.new("RGB", (S, S), "#071013")
    gd = ImageDraw.Draw(glow)
    gd.ellipse((120, 120, 904, 904), fill="#0f3d32")
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    img = Image.blend(img, glow, 0.65)
    d = ImageDraw.Draw(img)

    # terminal bezel
    rounded_rect(d, (56, 56, 968, 968), 168, fill="#0c1b1e", outline="#1f5c4b", width=18)
    rounded_rect(d, (108, 108, 916, 916), 124, fill="#08110f", outline="#2f8c6c", width=10)

    # scanlines (subtle overlay)
    ov = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    for y in range(122, 906, 14):
        od.line((122, y, 902, y), fill=(111, 242, 179, 28), width=2)
    img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")
    d = ImageDraw.Draw(img)

    # faint terminal header
    fm_small = ImageFont.truetype(str(FONT_MONO), 64)
    d.text((160, 170), "DEC 31  1999", font=fm_small, fill="#3d987c")

    # giant clock 23:59:5 fits left of the missing-zero slot
    big_size = 300
    while big_size > 120:
        f_test = ImageFont.truetype(str(FONT_DISPLAY), big_size)
        if d.textlength("23:59:5", font=f_test) <= 560:
            break
        big_size -= 4
    f_big = ImageFont.truetype(str(FONT_DISPLAY), big_size)
    clock_w = d.textlength("23:59:5", font=f_big)
    clock_x = 136
    clock_y = 370

    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.text((clock_x, clock_y), "23:59:5", font=f_big, fill=(111, 242, 179, 255))
    blurred = layer.filter(ImageFilter.GaussianBlur(24))
    img.paste(Image.alpha_composite(img.convert("RGBA"), blurred).convert("RGB"), (0, 0))
    d = ImageDraw.Draw(img)
    d.text((clock_x, clock_y), "23:59:5", font=f_big, fill="#8fffc6")

    # missing zero: amber rounded slot sitting right where the last digit belongs
    zbox_x = int(clock_x + clock_w + 34)
    zbox_w = 176
    zbox_y = 336
    zbox_h = 300
    box = (zbox_x, zbox_y, zbox_x + zbox_w, zbox_y + zbox_h)
    rounded_rect(d, box, 34, fill="#2a1f09", outline="#f0b84a", width=12)
    f_zero = ImageFont.truetype(str(FONT_DISPLAY), big_size)
    zw = d.textlength("0", font=f_zero)
    d.text((zbox_x + (zbox_w - zw) / 2, clock_y), "0", font=f_zero, fill="#ffd166")

    # bottom rule and caption
    d.line((160, 710, 864, 710), fill="#2f8c6c", width=10)
    title_size = 88
    while title_size > 50:
        fm_big = ImageFont.truetype(str(FONT_MONO), title_size)
        if d.textlength("THE MISSING ZERO", font=fm_big) <= 720:
            break
        title_size -= 2
    text = "THE MISSING ZERO"
    tw = d.textlength(text, font=fm_big)
    d.text(((S - tw) / 2, 760), text, font=fm_big, fill="#e9e3ce")
    fm_tiny = ImageFont.truetype(str(FONT_MONO), 48)
    cap = "RESTORE THE DROPPED ZERO"
    cw = d.textlength(cap, font=fm_tiny)
    d.text(((S - cw) / 2, 862), cap, font=fm_tiny, fill="#f0b84a")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    WEB_OUT.parent.mkdir(parents=True, exist_ok=True)
    img.resize((512, 512), Image.LANCZOS).save(WEB_OUT, "PNG", optimize=True)
    print("icon", OUT, OUT.stat().st_size, "web", WEB_OUT, WEB_OUT.stat().st_size)


if __name__ == "__main__":
    main()