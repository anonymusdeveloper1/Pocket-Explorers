"""All strips of one world on a sheet, with the words from scripts/ui/how.gd. Called by tools/how.sh.
python how.py <world> <sheet.png>"""
import os, re, sys
from PIL import Image, ImageDraw, ImageFont

world, to = sys.argv[1:3]
text = open("scripts/ui/how.gd", encoding="utf-8").read()
block = text[text.index(f'"{world}": ['):]
block = block[:block.index("\n\t],")]
rows = [re.findall(r'"((?:[^"\\]|\\.)*)"', l) for l in block.split("\n")[1:] if l.strip().startswith("[")]
f = ImageFont.truetype("assets/fonts/body.ttf", 19)
W, H, G = 480, 320, 12
im = Image.new("RGB", (4 * (W + G) + G, len(rows) * (H + 62) + G), (18, 59, 69))
d = ImageDraw.Draw(im)
for s, words in enumerate(rows):
    for n in range(max(4, len(words))):
        x, y = G + n * (W + G), G + s * (H + 62)
        p = f"assets/ui/how/{world}_{s + 1}_{n + 1}.webp"
        if os.path.exists(p):
            im.paste(Image.open(p).convert("RGB"), (x, y))
        elif n < len(words):
            d.rectangle([x, y, x + W, y + H], outline=(240, 120, 90), width=3)
            d.text((x + 20, y + 20), "missing " + os.path.basename(p), font=f, fill=(240, 120, 90))
        if n < len(words):
            d.text((x + 4, y + H + 6), f"{s + 1}_{n + 1}  {words[n]}", font=f, fill=(255, 240, 201))
im.save(to)
print("SHEET", to)
