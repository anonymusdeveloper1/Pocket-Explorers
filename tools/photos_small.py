# Small copies of the stage photographs for the row of cards and the round pictures: assets/ui/photos/small.
# The big ones take 3 MB of memory each on the phone, so a menu must not load them all at once.
#   uv run --no-project --with pillow python tools/photos_small.py [world ...]      tools/photos.sh does it by itself
import glob
import os
import sys

from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "photos")
os.makedirs(os.path.join(HERE, "small"), exist_ok=True)
n = 0
for path in sorted(glob.glob(os.path.join(HERE, "*_[123].webp"))):
	name = os.path.basename(path)
	if len(sys.argv) > 1 and name[:-7] not in sys.argv[1:]:
		continue
	out = os.path.join(HERE, "small", name)
	Image.open(path).convert("RGB").resize((384, 216), Image.LANCZOS).save(out, quality=86, method=6)
	if not os.path.exists(out + ".import"):
		with open(out + ".import", "w", encoding="utf-8", newline="\n") as h:
			h.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/ui/photos/small/%s"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.85\nmipmaps/generate=true\n' % name)
	n += 1
print(n, "small photographs")
