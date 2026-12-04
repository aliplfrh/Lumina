"""Build the Lumina app icon (PNG + multi-size ICO) from the master artwork.

`src/resources/icons/lumina-logo.png` is the brand master (a dark rounded tile
with the light play mark). This script trims its transparent gutter, adds a
small consistent margin and exports the sizes Windows asks for, so the taskbar,
Explorer, Start menu and the installer all show the same mark.

Usage: python scripts/make-icon.py

Requires Pillow (pip install pillow).
"""

import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICON_DIR = os.path.join(ROOT, "src", "resources", "icons")
MASTER = os.path.join(ICON_DIR, "lumina-logo.png")

# Windows reads these from the .ico; the shell picks the closest.
ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
LAUNCHER_SIZE = 1024
# Transparent breathing room around the tile, as a fraction of the canvas.
MARGIN = 0.045


def load_master():
    if not os.path.exists(MASTER):
        sys.exit(f"Master artwork missing: {MASTER}")
    art = Image.open(MASTER).convert("RGBA")
    bbox = art.getbbox()
    if not bbox:
        sys.exit("Master artwork is fully transparent.")
    art = art.crop(bbox)
    # The master tile is not a perfect square; pad it so it never distorts.
    side = max(art.width, art.height)
    if art.width != art.height:
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        square.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
        art = square
    return art


def render(master, size):
    inner = max(1, int(round(size * (1.0 - 2 * MARGIN))))
    tile = master.resize((inner, inner), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - inner) // 2
    canvas.paste(tile, (offset, offset), tile)
    return canvas


def main():
    if not os.path.isdir(ICON_DIR):
        sys.exit(f"Icon directory missing: {ICON_DIR}")
    master = load_master()

    launcher = render(master, LAUNCHER_SIZE)
    launcher_path = os.path.join(ICON_DIR, "lumina.png")
    launcher.save(launcher_path, optimize=True)

    frames = [render(master, s) for s in ICO_SIZES]
    ico_path = os.path.join(ICON_DIR, "lumina.ico")
    frames[-1].save(ico_path, format="ICO", sizes=[(s, s) for s in ICO_SIZES])

    with Image.open(ico_path) as check:
        sizes = sorted(check.info.get("sizes", []))
    print(f"wrote {launcher_path} ({launcher.width}px)")
    print(f"wrote {ico_path} ({len(sizes)} sizes: "
          f"{', '.join(f'{w}x{h}' for w, h in sizes)})")


if __name__ == "__main__":
    main()