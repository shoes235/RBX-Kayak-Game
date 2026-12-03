"""Normalize a Studio MCP base64 image to the 16:9 map-card frame."""
import base64
import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps


def normalize(source, output):
    data = base64.b64decode(source.read_bytes())
    with Image.open(io.BytesIO(data)) as capture:
        image = capture.convert("RGB")

    # Some Studio instances pad the rendered viewport with black on the right and bottom.
    active = np.asarray(image).max(axis=2) > 14
    columns = np.flatnonzero(active.sum(axis=0) > max(2, image.height * 0.008))
    rows = np.flatnonzero(active.sum(axis=1) > max(2, image.width * 0.008))
    if not len(columns) or not len(rows):
        raise ValueError("Empty Studio viewport")
    image = image.crop((0, 0, int(columns[-1]) + 1, int(rows[-1]) + 1))
    if min(image.size) < 300:
        raise ValueError("Insufficient viewport resolution")

    image = ImageOps.fit(image, (960, 540), centering=(0.5, 0.48))
    image.save(output, quality=92, optimize=True)


def verify_stable(previous, current):
    """Compare two frames captured at least two seconds apart after camera warm-up."""
    def sample(path):
        with Image.open(path) as frame:
            return np.asarray(frame.convert("RGB").resize((64, 36)), dtype=float)

    difference = np.abs(sample(previous) - sample(current)).mean()
    print(f"Mean RGB difference: {difference:.3f}")
    return difference < 2.5


if __name__ == "__main__":
    if sys.argv[1] == "--verify-stable":
        sys.exit(0 if verify_stable(Path(sys.argv[2]), Path(sys.argv[3])) else 1)
    normalize(Path(sys.argv[1]), Path(sys.argv[2]))
