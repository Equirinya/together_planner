#!/usr/bin/env python3
"""Draw the store banners in the look of the website.

Play Store: the feature graphic (1024 x 500). The logo, the app name and a short
tagline sit on the left, three tilted phones on the right: expenses, recipes in
front, and the shopping list.

App Store: the creative assets of App Store Connect (product page header, search
results, and the universal asset that can stand in for both). Apple only
promises to show a small "art safe area" in the middle, so the same logo and
phones go there, and more phones around it fill the rest of the canvas. Sizes
and safe areas are from
https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications

The phones show the raw screenshots that screenshots.sh draws, so run that first.

    python .github/scripts/feature_graphic.py screenshots/en
    python .github/scripts/feature_graphic.py screenshots/de

The images are written to <folder>/framed/playstore_feature/ and
<folder>/framed/appstore_creative/.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from frame_screenshots import GREEN, INK, LOGO_PATH, MUTED, ORANGE, _font

TAGLINES = {
    "en": ["Plan meals, shop and share", "costs together, in sync."],
    "de": ["Gemeinsam Essen planen,", "einkaufen und Kosten teilen."],
}

# The Play Store size. The logo, text and phones below are laid out in it.
WIDTH, HEIGHT = 1024, 500

# (page, centre x as a share of the width, top as a share of the height,
#  tilt in degrees, height in px). The last one is drawn on top.
PHONES = [
    ("money", 0.59, 0.16, 7, 330),
    ("shopping_list", 0.89, 0.16, -7, 330),
    ("recipe", 0.745, 0.10, 0, 370),
]

# The Play Store image is drawn at twice the size and scaled down, for smooth
# edges. The App Store images are big enough as they are.
SCALE = 2

# The part of the Play Store layout that holds the logo, the text and the
# phones (x, y, width, height). On the App Store it is fitted into the safe area.
CONTENT = (60, 40, 960, 420)

# How strongly the phones around the safe area show (1 = like the ones in it).
SIDE_OPACITY = 0.8

# (file name, canvas size, art safe area as x, y, width, height, and the phones
#  around it as page, centre x and top as a share of the canvas, tilt in
#  degrees, height as a share of the canvas height).
APPSTORE = [
    ("product_page_header", (3840, 1646), (1097, 493, 1646, 661), [
        ("smart_meal_plan", 0.09, 0.32, 7, 0.42),
        ("recipe_detail", 0.215, 0.25, -5, 0.42),
        ("swipe", 0.785, 0.25, 5, 0.42),
        ("settle_up", 0.91, 0.32, -7, 0.42),
    ]),
    ("search_results", (3840, 2560), (836, 765, 2168, 1030), [
        ("recipe_detail", 0.105, 0.30, 6, 0.40),
        ("swipe", 0.895, 0.30, -6, 0.40),
    ]),
    ("universal", (5244, 2950), (1921, 660, 1402, 962), [
        ("smart_meal_plan", 0.12, 0.26, 7, 0.30),
        ("recipe_detail", 0.28, 0.22, -5, 0.30),
        ("swipe", 0.72, 0.22, 5, 0.30),
        ("settle_up", 0.88, 0.26, -7, 0.30),
    ]),
]


def _rounded_mask(size, radius):
    mask = Image.new("L", (size[0] * 2, size[1] * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] * 2 - 1, size[1] * 2 - 1], radius * 2, fill=255)
    return mask.resize(size, Image.LANCZOS)


def _background(w, h):
    """White with soft green and orange glows in the corners. The glows are
    smooth, so a very wide canvas is computed at half the size and scaled up."""
    step = 2 if w > 4000 else 1
    cw, ch = w // step, h // step
    xs = np.arange(cw, dtype="float32")[None, :]
    ys = np.arange(ch, dtype="float32")[:, None]
    canvas = np.full((ch, cw, 3), 255, "float32")
    for colour, cx, cy, radius, strength in (
        (GREEN, 0.18 * cw, -0.15 * ch, 0.75 * cw, 0.42),
        (ORANGE, 1.02 * cw, 0.05 * ch, 0.60 * cw, 0.40),
        (GREEN, 0.95 * cw, 1.10 * ch, 0.55 * cw, 0.30),
        (ORANGE, 0.05 * cw, 1.15 * ch, 0.45 * cw, 0.22),
    ):
        weight = strength * np.clip(1 - np.hypot(xs - cx, ys - cy) / radius, 0, 1) ** 1.5
        canvas += (np.array(colour, "float32") - canvas) * weight[..., None]
    return Image.fromarray(canvas.astype("uint8")).convert("RGBA").resize((w, h), Image.BICUBIC)


def _phone(path, height, unit):
    """The whole screenshot in a thin dark phone frame."""
    shot = Image.open(path).convert("RGB")
    width = round(shot.width * height / shot.height)
    shot = shot.resize((width, height), Image.LANCZOS)
    border, radius = round(5 * unit), round(28 * unit)
    phone = Image.new("RGBA", (width + 2 * border, height + 2 * border), INK + (255,))
    phone.paste(shot, (border, border), _rounded_mask((width, height), radius))
    phone.putalpha(_rounded_mask(phone.size, radius + border))
    return phone


def _soft_shadow(img, item, x, y, colour, strength, blur):
    """A blurred copy of the item's outline in one colour, under (x, y)."""
    pad = 3 * blur
    shadow = Image.new("L", (item.width + 2 * pad, item.height + 2 * pad), 0)
    shadow.paste(item.getchannel("A").point(lambda v: v * strength), (pad, pad))
    img.paste(colour + (255,), (x - pad, y - pad), shadow.filter(ImageFilter.GaussianBlur(blur)))


def _draw_content(img, root, language, left, top, unit):
    """The logo, name, tagline and the three phones of the Play Store layout,
    with its top left corner at (left, top) and `unit` px per layout px."""
    logo_size = round(75 * unit)
    x, y = left + round(70 * unit), top + round(118 * unit)
    logo = Image.open(LOGO_PATH).convert("RGBA").resize((logo_size, logo_size), Image.LANCZOS)
    _soft_shadow(img, logo, x, y + round(10 * unit), GREEN, 0.35, round(14 * unit))
    img.paste(logo, (x, y), logo)

    draw = ImageDraw.Draw(img)
    draw.text((x, y + logo_size + round(18 * unit)), "Together Planner", font=_font("bold", round(46 * unit)), fill=INK)
    for n, line in enumerate(TAGLINES[language]):
        draw.text((x + round(2 * unit), y + logo_size + round((86 + n * 31) * unit)), line,
                  font=_font("medium", round(22 * unit)), fill=MUTED)

    for page, cx, phone_top, tilt, height in PHONES:
        phone = _phone(root / f"iphone_{page}.png", round(height * unit), unit)
        phone = phone.rotate(tilt, expand=True, resample=Image.BICUBIC)
        px = left + round(cx * WIDTH * unit - phone.width / 2)
        py = top + round(phone_top * HEIGHT * unit)
        _soft_shadow(img, phone, px, py + round(12 * unit), INK, 0.25, round(18 * unit))
        img.paste(phone, (px, py), phone)


def _save(img, dst, size):
    dst.parent.mkdir(parents=True, exist_ok=True)
    # Apple takes no alpha channel, so both stores get plain RGB.
    img.convert("RGB").resize(size, Image.LANCZOS).save(dst, "PNG", optimize=True)
    print("drew", dst, size)


def draw_playstore(root, language):
    img = _background(WIDTH * SCALE, HEIGHT * SCALE)
    _draw_content(img, root, language, 0, 0, SCALE)
    _save(img, root / "framed" / "playstore_feature" / "feature_graphic.png", (WIDTH, HEIGHT))


def draw_appstore(root, language, name, size, safe, side_phones):
    w, h = size
    img = _background(w, h)

    for page, cx, top, tilt, height in side_phones:
        phone_height = round(height * h)
        unit = phone_height / 350
        phone = _phone(root / f"iphone_{page}.png", phone_height, unit)
        phone = phone.rotate(tilt, expand=True, resample=Image.BICUBIC)
        phone.putalpha(phone.getchannel("A").point(lambda v: v * SIDE_OPACITY))
        px, py = round(cx * w - phone.width / 2), round(top * h)
        _soft_shadow(img, phone, px, py + round(12 * unit), INK, 0.15, round(18 * unit))
        img.paste(phone, (px, py), phone)

    sx, sy, sw, sh = safe
    cx, cy, cw, ch = CONTENT
    unit = min(sw / cw, sh / ch)
    left = round(sx + sw / 2 - (cx + cw / 2) * unit)
    top = round(sy + sh / 2 - (cy + ch / 2) * unit)
    _draw_content(img, root, language, left, top, unit)
    _save(img, root / "framed" / "appstore_creative" / f"{name}.png", size)


def main():
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("screenshots/en")
    language = "de" if root.name == "de" else "en"
    draw_playstore(root, language)
    for name, size, safe, side_phones in APPSTORE:
        draw_appstore(root, language, name, size, safe, side_phones)


if __name__ == "__main__":
    main()
