"""Generate per-format Windows .ico files from src/resources/icons/doc/*.png.

Each icon group becomes a multi-size .ico (16, 24, 32, 48, 64) in
src/resources/icons/doc-ico/ so lumina.rc can embed them as Win32 icon
resources referenced by Windows Explorer file associations.

Usage: python scripts/make-doc-icons.py
"""

import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "src", "resources", "icons", "doc")
OUT_DIR = os.path.join(ROOT, "src", "resources", "icons", "doc-ico")

ICON_NAMES = [
    "doc_mp4",
    "doc_mkv",
    "doc_webm",
    "doc_avi",
    "doc_qt",
    "doc_ts",
    "doc_flv",
    "doc_wmv",
    "doc_asf",
    "doc_rm",
    "doc_3gp",
    "doc_other_v",
    "doc_mp3",
    "doc_m4a",
    "doc_aac",
    "doc_flac",
    "doc_wav",
    "doc_ogg",
    "doc_other_a",
    "doc_list",
]

ICO_SIZES = [16, 24, 32, 48, 64]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in ICON_NAMES:
        hi = os.path.join(SRC_DIR, f"{name}-32x32@2x.png")
        mid = os.path.join(SRC_DIR, f"{name}-32x32.png")
        src = hi if os.path.exists(hi) else mid
        if not os.path.exists(src):
            sys.exit(f"Missing source PNG for {name}: {src}")
        base = Image.open(src).convert("RGBA")
        out_path = os.path.join(OUT_DIR, f"{name}.ico")
        base.save(out_path, format="ICO", sizes=[(s, s) for s in ICO_SIZES])
    print(f"Generated {len(ICON_NAMES)} .ico files in {OUT_DIR}")


if __name__ == "__main__":
    main()
