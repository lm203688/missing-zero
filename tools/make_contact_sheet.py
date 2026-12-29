#!/usr/bin/env python3
"""Build docs/contact_sheet.png (12 captures at 360x640) for review and delivery."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "web", "fonts")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (7, 16, 19)
CREAM = (233, 227, 206)
AMBER = (240, 184, 74)
MUTED = (117, 145, 135)

SHOTS = [
    ("01_title.png", "01 · TITLE"),
    ("02_batch_01.png", "02 · BATCH 01"),
    ("03_hint_placed.png", "03 · HINT PLACES ONE ZERO"),
    ("04_batch_01_restored.png", "04 · RUN RESTORED"),
    ("05_chapter_III.png", "05 · CHAPTER III"),
    ("06_chapter_V.png", "06 · CHAPTER V"),
    ("07_midnight_7rows.png", "07 · MIDNIGHT · 7 ROWS"),
    ("08_feedback_spacing.png", "08 · SPACING FEEDBACK"),
    ("09_chapters.png", "09 · CHAPTER LIST"),
    ("10_daily.png", "10 · DAILY TELEX"),
    ("11_daily_restored.png", "11 · DAILY RESTORED"),
    ("12_settings.png", "12 · SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "COMPILE ERRORS: THE MISSING ZERO  ·  M2 CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 34), title, font=fb, fill=CREAM)
    sub = "12 captures at 360x640  ·  Godot 4.8  ·  90 batches + 366 daily telexes  ·  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=AMBER)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(32, 70, 64))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()