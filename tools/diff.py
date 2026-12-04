#!/usr/bin/env python3
"""Compare a render with a reference capture and write a heatmap.

Usage: python tools/diff.py <reference.png> <render.png> [output.png]

The images are resized to the reference size. Differing pixels are counted
after a small colour tolerance that absorbs OS font antialiasing. A JSON
summary is printed to stdout.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image, ImageDraw
except ImportError as exc:  # pragma: no cover - environment dependent
    raise SystemExit("tools/diff.py needs Pillow and numpy: pip install pillow numpy") from exc


def compare(reference_path: Path, render_path: Path, output_path: Path) -> dict:
    with Image.open(reference_path) as reference_file:
        reference = reference_file.convert("RGB")
    with Image.open(render_path) as render_file:
        render = render_file.convert("RGB").resize(reference.size, Image.Resampling.LANCZOS)

    expected = np.asarray(reference, dtype=np.int16)
    actual = np.asarray(render, dtype=np.int16)
    delta = np.abs(expected - actual)
    # Ignore antialiasing-level differences; count structural mismatches.
    differing = np.any(delta > 12, axis=2)
    changed = int(differing.sum())
    total = int(differing.size)
    ratio = changed / total if total else 1.0

    heat = np.zeros((reference.height, reference.width, 3), dtype=np.uint8)
    heat[:, :, 0] = np.clip(delta[:, :, 0] * 3, 0, 255)
    heat[:, :, 1] = np.clip(delta[:, :, 1] * 3, 0, 255)
    heat[:, :, 2] = np.clip(delta[:, :, 2] * 3, 0, 255)
    heatmap = Image.fromarray(heat, "RGB")
    overlay = Image.blend(reference, heatmap, 0.45)
    draw = ImageDraw.Draw(overlay)
    label = f"{ratio * 100:.2f}% differing"
    draw.rectangle((6, 6, 12 + len(label) * 7, 26), fill=(0, 0, 0))
    draw.text((10, 10), label, fill=(255, 255, 255))
    output_path.parent.mkdir(parents=True, exist_ok=True)
    overlay.save(output_path)

    return {
        "reference": str(reference_path),
        "render": str(render_path),
        "heatmap": str(output_path),
        "width": reference.width,
        "height": reference.height,
        "differing_pixels": changed,
        "total_pixels": total,
        "differing_percent": round(ratio * 100, 3),
        "within_3_percent_budget": ratio < 0.03,
    }


def main() -> int:
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__.strip())
    reference = Path(sys.argv[1])
    render = Path(sys.argv[2])
    output = Path(sys.argv[3]) if len(sys.argv) == 4 else Path("diff") / (reference.stem + "-diff.png")
    print(json.dumps(compare(reference, render, output), indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
