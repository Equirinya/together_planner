#!/usr/bin/env python3
"""Turn raw screenshots into App Store / Play Store marketing images.

For every captioned page (see CAPTIONS, anything else is left as a raw capture)
it builds a store-ready image in the look of the website (docs/index.html):
white with soft green and orange glows, dark text, and the screenshot below the
caption, slightly tilted, with a thin border and a soft shadow. The glows sit where two images
meet, so they carry on from one picture to the next when swiping through them.

Filenames are expected as "<device>_<page>.png" (e.g. iphone_recipe_detail.png).

Every image is rendered at the exact pixel size each store expects, so the
output can be uploaded without any further cropping:

    appstore_iphone_6_3   1206 x 2622   (iPhone 17/16 Pro, the required set)
    appstore_iphone_6_5   1284 x 2778   (iPhone 14 Plus / 13 Pro Max, optional)
    appstore_ipad_13      2064 x 2752   (iPad Pro M4, 13")
    playstore_phone       1080 x 1920   (9:16 Android phone)
    playstore_tablet_10   1800 x 2560   (10" Android tablet)

screenshots.sh next to this file draws the screenshots and runs this script.
To only redo the frames, run it on a folder of screenshots:

    python .github/scripts/frame_screenshots.py screenshots/en
    python .github/scripts/frame_screenshots.py screenshots/de

German captions are used for a folder named "de", English ones otherwise.

Output PNGs are written to <folder>/framed/<spec>/<page>.png (RGB, no alpha).
"""

import math
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# Where the app logo lives, relative to the repo root (two levels up from here).
REPO_ROOT = Path(__file__).resolve().parents[2]
LOGO_PATH = REPO_ROOT / "assets" / "icon" / "icon_transparent_big.png"

# How much of the raw screenshot height to trim (status bar / bottom padding),
# as (top, bottom) fractions per device. Tune each device independently.
#
# The bottom fraction is sized to remove exactly the empty gap the app leaves
# below the NavigationBar, without eating into the bar itself. The app trims
# that gap to (inset / 2 - 4pt) (see _withTrimmedBottomInset in lib/main.dart),
# so these fractions follow from the resulting gap per device:
#   iphone  1206x2622 @3x -> 34/2 - 4 = 13pt = 39px -> 39/2622  ~ 0.015
#   ipad    2064x2752 @2x -> 20/2 - 4 =  6pt = 12px -> 12/2752  ~ 0.0045
CROPS = {
    "iphone": (0.07, 0.015),
    "ipad": (0.02, 0.0045),
}
DEFAULT_CROP = (0.03, 0.03)

# The website's colours.
GREEN = (76, 216, 90)
ORANGE = (255, 161, 68)
INK = (31, 35, 48)
MUTED = (107, 114, 128)
LINE = (228, 229, 236)

# How far the screenshots lean, in degrees. Every other one leans the other way.
TILT = 2.5

# The pages, in the order the stores show them.
PAGE_ORDER = [
    "recipe", "swipe", "shopping_list", "money", "smart_meal_plan", "recipe_detail",
]

# headline + subtitle per page, with the headline's line break. This doubles as the list of pages worth framing:
# a screenshot with no caption here is kept as a raw capture and skipped (see
# main()). The test takes more screenshots than the stores should see (settings
# pages, the swipe setup form), and a store image without a headline is just a
# screenshot on a gradient.
CAPTIONS = {
    "money": (
        "Shared costs\nSettled fairly",
        "Track who paid for what and settle up with as few payments as possible.",
    ),
    "shopping_list": (
        "In sync\nin every aisle",
        "Shared shopping lists that update for everyone the moment "
        "something is added or ticked off.",
    ),
    "recipe": (
        "Plan meals\ntogether",
        "Create a shared cooking plan and decide what's for dinner, together.",
    ),
    "smart_meal_plan": (
        "Smart\nmeal planner",
        "A balanced weekly plan tailored to your tastes, at the tap of a button.",
    ),
    "swipe": (
        "Swipe\nto decide",
        "Everyone swipes through the same recipes, and the plan builds itself "
        "from what you all liked.",
    ),
    "recipe_detail": (
        "All your recipes\nin one place",
        "Add and collect all your recipes, beautifully laid out and always at hand.",
    ),
}

# The same captions in German, used when the folder is named "de" (the
# screenshot workflow captures into screenshots/en and screenshots/de).
CAPTIONS_DE = {
    "money": (
        "Gemeinsame Kosten\nFair geteilt",
        "Wer hat was bezahlt? Einfach eintragen und mit wenigen Zahlungen "
        "wieder quitt sein.",
    ),
    "shopping_list": (
        "Gemeinsam\neinkaufen",
        "Geteilte Einkaufslisten, die sich sofort aktualisieren.",
    ),
    "recipe": (
        "Gemeinsam\nEssen planen",
        "Plant gemeinsam und entscheidet zusammen, was es zu essen gibt.",
    ),
    "smart_meal_plan": (
        "Smarter\nEssensplaner",
        "Lasst euch einen ausgewogenen Essensplan nach eurem Geschmack "
        "vorschlagen.",
    ),
    "swipe": (
        "Swipe\nto decide",
        "Swipt durch Rezepte und erstellt so einen Kochplan, der euch allen "
        "gefällt.",
    ),
    "recipe_detail": (
        "Alle Rezepte\nan einem Ort",
        "Sammelt eure Rezepte, übersichtlich gestaltet und immer griffbereit.",
    ),
}

# Output targets: name -> (width, height, source device).
SPECS = [
    # App Store Connect requires "iPhone with Dynamic Island (medium display)",
    # the 6.3" class; the 6.5" set is optional and kept for older devices.
    ("appstore_iphone_6_3", 1206, 2622, "iphone"),
    ("appstore_iphone_6_5", 1284, 2778, "iphone"),
    ("appstore_ipad_13", 2064, 2752, "ipad"),
    ("playstore_phone", 1080, 1920, "iphone"),
    ("playstore_tablet_10", 1800, 2560, "ipad"),
]

# Poppins, downloaded by screenshots.sh into FONT_DIR. Ubuntu has no package for
# it (the old `fonts-google-fonts` install never found one).
_FONT_DIR = Path(os.environ.get("FONT_DIR", "/usr/share/fonts/truetype/google-fonts"))
_FONTS = {
    "bold": _FONT_DIR / "Poppins-Bold.ttf",
    "medium": _FONT_DIR / "Poppins-Medium.ttf",
    "regular": _FONT_DIR / "Poppins-Regular.ttf",
}


# Used when Poppins is missing. DejaVu ships on Ubuntu and has umlauts, which
# Pillow's built-in font draws as boxes ("m☐glich").
_FALLBACK_FONTS = {
    "bold": Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
    "medium": Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    "regular": Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
}


def _font(weight, size):
    for fonts in (_FONTS, _FALLBACK_FONTS):
        path = fonts.get(weight)
        if path and path.exists():
            return ImageFont.truetype(str(path), size)
    return ImageFont.load_default(size)


def _page_of(stem):
    return stem.split("_", 1)[1] if "_" in stem else stem


def _device_of(stem):
    return stem.split("_", 1)[0] if "_" in stem else stem


# --- background -------------------------------------------------------------

def _background(index, width, height):
    """White with soft glows on both sides: green and orange take turns at the
    top, where this image meets its neighbours, and fainter at the bottom."""
    xs = np.arange(width, dtype="float32")[None, :]
    ys = np.arange(height, dtype="float32")[:, None]
    canvas = np.full((height, width, 3), 255, "float32")
    for side in (0, 1):
        top, bottom = (GREEN, ORANGE) if (index + side) % 2 == 0 else (ORANGE, GREEN)
        for colour, cy, radius, strength in (
            (top, 0, 0.95 * width, 0.50),
            (bottom, height * 0.92, 0.85 * width, 0.28),
        ):
            distance = np.hypot(xs - side * width, ys - cy) / radius
            weight = strength * np.clip(1 - distance, 0, 1) ** 1.5
            canvas += (np.array(colour, "float32") - canvas) * weight[..., None]
    return Image.fromarray(canvas.astype("uint8"))


# --- drawing ----------------------------------------------------------------

def _rounded_mask(size, radius):
    # Drawn larger and scaled down, for smooth corners.
    mask = Image.new("L", (size[0] * 2, size[1] * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] * 2 - 1, size[1] * 2 - 1], radius * 2, fill=255)
    return mask.resize(size, Image.LANCZOS)


def _cropped(src, device):
    shot = Image.open(src).convert("RGB")
    w, h = shot.size
    crop_top, crop_bottom = CROPS.get(device, DEFAULT_CROP)
    return shot.crop((0, round(h * crop_top), w, round(h * (1 - crop_bottom))))


def _wrap(draw, text, font, max_w):
    lines, line = [], ""
    for word in text.split():
        trial = f"{line} {word}".strip()
        if draw.textlength(trial, font=font) <= max_w or not line:
            line = trial
        else:
            lines.append(line)
            line = word
    return lines + [line]


def _wrap_evenly(draw, text, font, max_w):
    """Wraps to as few lines as fit, then narrows them until they are about
    equally long, so no single word is left on the last line."""
    lines = _wrap(draw, text, font, max_w)
    while True:
        max_w *= 0.97
        narrower = _wrap(draw, text, font, max_w)
        if len(narrower) > len(lines) or max(draw.textlength(l, font=font) for l in narrower) > max_w:
            return lines
        lines = narrower


def _compose(pages, width, height, logo):
    """The finished images for [(page, cropped screenshot)]. All of them put
    the screenshot at the same height, whatever the length of their text."""
    unit = min(width, height * 0.5)  # tablets are wide: size text by height
    title_font = _font("bold", round(unit * 0.082))
    text_font = _font("medium", round(unit * 0.041))
    name_font = _font("bold", round(unit * 0.040))
    title_step, text_step = round(unit * 0.098), round(unit * 0.058)

    measure = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    texts = [_wrap_evenly(measure, CAPTIONS[page][1], text_font, min(width * 0.84, unit * 0.90)) for page, _ in pages]

    name_y = round(height * 0.032)
    title_y = name_y + round(unit * 0.085)
    text_y = title_y + 2 * title_step + round(unit * 0.028)
    shot_y = text_y + max(len(lines) for lines in texts) * text_step + round(unit * 0.035)
    shot_h_max = height - shot_y - round(height * 0.030)

    images = []
    for i, ((page, shot), text) in enumerate(zip(pages, texts)):
        img = _background(i, width, height)
        draw = ImageDraw.Draw(img)

        icon_size = round(unit * 0.058)
        gap = round(unit * 0.016)
        name_w = draw.textlength("Together Planner", font=name_font)
        x = round((width - icon_size - gap - name_w) / 2)
        icon = logo.resize((icon_size, icon_size), Image.LANCZOS)
        img.paste(icon, (x, name_y), icon)
        draw.text((x + icon_size + gap, name_y + icon_size / 2), "Together Planner", font=name_font, fill=INK, anchor="lm")

        for n, line in enumerate(CAPTIONS[page][0].split("\n")):
            draw.text((width / 2, title_y + n * title_step), line, font=title_font, fill=INK, anchor="ma")
        for n, line in enumerate(text):
            draw.text((width / 2, text_y + n * text_step), line, font=text_font, fill=MUTED, anchor="ma")

        # Sized so that the tilted screenshot still fits.
        sin, cos = math.sin(math.radians(TILT)), math.cos(math.radians(TILT))
        scale = min(
            shot_h_max / (shot.height * cos + shot.width * sin),
            width * 0.86 / (shot.width * cos + shot.height * sin),
        )
        size = (round(shot.width * scale), round(shot.height * scale))
        radius = round(size[0] * 0.06)
        border = max(2, round(unit * 0.0025))
        outer = (size[0] + 2 * border, size[1] + 2 * border)
        screen = Image.new("RGBA", outer, LINE + (255,))
        screen.paste(shot.resize(size, Image.LANCZOS), (border, border), _rounded_mask(size, radius))
        screen.putalpha(_rounded_mask(outer, radius + border))
        screen = screen.rotate(-TILT if i % 2 == 0 else TILT, expand=True, resample=Image.BICUBIC)
        x = (width - screen.width) // 2

        shadow = Image.new("L", (width, height), 0)
        shadow.paste(screen.getchannel("A").point(lambda v: v * 0.26), (x, shot_y + round(unit * 0.022)))
        shadow = shadow.filter(ImageFilter.GaussianBlur(round(unit * 0.034)))
        img.paste(INK, (0, 0), shadow)
        img.paste(screen, (x, shot_y), screen)
        images.append(img)
    return images


# --- driver -----------------------------------------------------------------

def main():
    global CAPTIONS
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("screenshots")
    if root.name == "de":
        CAPTIONS = CAPTIONS_DE
    out = root / "framed"
    sources = [
        p for p in sorted(root.glob("*.png"))
        if p.parent == root and _page_of(p.stem) in CAPTIONS
    ]
    if not sources:
        print("No screenshots found in", root)
        return

    logo = Image.open(LOGO_PATH).convert("RGBA")

    by_device = {}
    for p in sources:
        by_device.setdefault(_device_of(p.stem), []).append(p)
    for files in by_device.values():
        files.sort(key=lambda p: PAGE_ORDER.index(_page_of(p.stem))
                   if _page_of(p.stem) in PAGE_ORDER else len(PAGE_ORDER))

    for name, w, h, device in SPECS:
        files = by_device.get(device, [])
        if not files:
            continue
        pages = [(_page_of(p.stem), _cropped(p, device)) for p in files]
        for (page, _), img in zip(pages, _compose(pages, w, h, logo)):
            dst = out / name / f"{page}.png"
            dst.parent.mkdir(parents=True, exist_ok=True)
            img.save(dst, "PNG")
            print("framed", dst.relative_to(root), img.size)


if __name__ == "__main__":
    main()
