# Puts pictures on one sheet, for looking at them.
# uv run --no-project --with pillow python tools/sheet.py <out.jpg> <columns> <width of one> <picture> ...
import sys
from PIL import Image, ImageDraw
out, cols, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
pics = [(p, Image.open(p).convert("RGB")) for p in sys.argv[4:]]
h = max(round(i.height * w / i.width) for _, i in pics)
sheet = Image.new("RGB", (cols * (w + 8) + 8, -(-len(pics) // cols) * (h + 26) + 8), (20, 30, 36))
d = ImageDraw.Draw(sheet)
for k, (p, i) in enumerate(pics):
    x, y = 8 + k % cols * (w + 8), 8 + k // cols * (h + 26)
    sheet.paste(i.resize((w, round(i.height * w / i.width)), Image.LANCZOS), (x, y))
    d.text((x + 4, y + h + 4), p.replace("\\", "/").split("/")[-1].rsplit(".", 1)[0], fill=(255, 240, 210))
sheet.save(out, quality=88)
print(out, sheet.size)
