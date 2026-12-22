#!/usr/bin/env bash
# Draws the store screenshots in English and German and puts them into the
# store frames. Needs Flutter and Python, but no simulator and no login.
#
#   .github/scripts/screenshots.sh
#
# The raw captures land in screenshots/<language>/, the images to upload in
# screenshots/<language>/framed/<store size>/, together with the Play Store
# feature graphic and the App Store creative assets (product page header,
# search results, universal). The workflow runs this script too.
set -euo pipefail
cd "$(dirname "$0")/../.."

python3 -c "import PIL, numpy" 2>/dev/null || {
  echo "Python packages missing. Install them with: pip install Pillow numpy"
  exit 1
}

# Poppins for the captions, from the Google Fonts repository. Downloaded once.
if [ -z "${FONT_DIR:-}" ]; then
  export FONT_DIR="$PWD/build/screenshot_fonts"
  mkdir -p "$FONT_DIR"
  for w in Bold Medium Regular; do
    if [ ! -f "$FONT_DIR/Poppins-$w.ttf" ]; then
      curl -fsSL -o "$FONT_DIR/Poppins-$w.ttf" \
        "https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/Poppins-$w.ttf"
    fi
  done
fi

# Without the old files, a page that is no longer drawn doesn't stay behind.
rm -rf screenshots/en screenshots/de
flutter test test/screenshots --tags screenshots --run-skipped --update-goldens

python3 .github/scripts/frame_screenshots.py screenshots/en
python3 .github/scripts/frame_screenshots.py screenshots/de
python3 .github/scripts/feature_graphic.py screenshots/en
python3 .github/scripts/feature_graphic.py screenshots/de
