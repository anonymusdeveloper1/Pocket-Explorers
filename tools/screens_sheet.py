# Puts all pictures of a folder on one sheet: python tools/screens_sheet.py <folder> <out.jpg> [columns]
import glob
import os
import sys

from PIL import Image, ImageDraw

files = sorted(glob.glob(os.path.join(sys.argv[1], "*.png")))
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 4
if files:
	w = 640
	first = Image.open(files[0])
	h = round(w * first.height / first.width)
	rows = -(-len(files) // cols)
	sheet = Image.new("RGB", (cols * (w + 8) + 8, rows * (h + 26) + 8), (28, 30, 34))
	draw = ImageDraw.Draw(sheet)
	for i, f in enumerate(files):
		x, y = 8 + i % cols * (w + 8), 6 + i // cols * (h + 26)
		sheet.paste(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS), (x, y + 16))
		draw.text((x + 2, y + 2), os.path.basename(f)[:-4], fill=(230, 220, 190))
	sheet.save(sys.argv[2], quality=88)
	print(len(files), "pictures ->", sys.argv[2])
