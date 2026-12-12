"""Packs the rendered pose pictures into the app's assets (assets/poses).

A held pose becomes one WebP picture; a movement (its frames _0 to _N)
becomes one strip of frames side by side, which PoseImage plays.

Run from the repository root:
    python3 tools/poses/pack_poses.py <render dir>
"""

import glob
import os
import re
import sys

from PIL import Image

SIZE = 360
OUT = os.path.join("assets", "poses")


def main():
    src = sys.argv[1]
    groups = {}
    for f in glob.glob(os.path.join(src, "*_*.png")):
        m = re.match(r"(.+)_(\d+)\.png$", os.path.basename(f))
        if m:
            groups.setdefault(m.group(1), []).append((int(m.group(2)), f))
    os.makedirs(OUT, exist_ok=True)
    for name, frames in sorted(groups.items()):
        frames.sort()
        ims = [Image.open(f).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
               for _, f in frames]
        sheet = Image.new("RGBA", (SIZE * len(ims), SIZE))
        for i, im in enumerate(ims):
            sheet.paste(im, (SIZE * i, 0))
        path = os.path.join(OUT, f"{name}.webp")
        sheet.save(path, "WEBP", quality=86, method=6)
        print(path, len(ims), "frames", os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    main()
