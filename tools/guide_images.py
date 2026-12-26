"""The pictures of docs/1-HOW-TO-PLAY.md, made from the photographs of the challenge book and from tools/screens.sh.
uv run --no-project --with pillow python tools/guide_images.py [folder of tools/screens.sh home lobby_ai_chosen book]
Take the photographs again first (tools/photos.sh) when the look of the game has changed."""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(HERE, "docs", "images")
PHOTO = {"creek": 1, "switchworks": 2, "lighthouse": 2, "floodworks": 1, "skyrail": 2, "grove": 2, "mine": 3, "observatory": 3, "cliff": 3, "falls": 1, "clockwork": 3, "tree": 3, "giant": 3}
BOSSES = [("creek", "Mossback"), ("switchworks", "Switchclaw"), ("lighthouse", "Lanterna"), ("floodworks", "Valvejaw"), ("skyrail", "Captain Puff"), ("grove", "Shroomshell"), ("mine", "Digmore"), ("observatory", "Ursa"), ("cliff", "Storm eagle"), ("falls", "Tundro"), ("clockwork", "Ticktock"), ("tree", "King Nutkin"), ("giant", "Grum")]


def photo(world, k):
	return Image.open(os.path.join(HERE, "assets", "ui", "photos", f"{world}_{k}.webp")).convert("RGB")


def save(im, name, size=(960, 540)):
	im.resize(size, Image.LANCZOS).save(os.path.join(OUT, name + ".jpg"), quality=86)


for world, k in PHOTO.items():
	save(photo(world, k), world)
save(photo("cliff", 4), "storm_eagle")
w, h, gap = 384, 216, 12
sheet = Image.new("RGB", (4 * (w + gap) + gap, 4 * (h + gap) + gap), (18, 47, 54))
font = ImageFont.truetype(os.path.join(HERE, "assets", "fonts", "body.ttf"), 22)
draw = ImageDraw.Draw(sheet)
n = 0
for row, many in enumerate([4, 4, 3, 2]):
	left = (sheet.width - many * (w + gap) + gap) // 2
	for i in range(many):
		at = (left + i * (w + gap), gap + row * (h + gap))
		sheet.paste(photo(BOSSES[n][0], 4).resize((w, h), Image.LANCZOS), at)
		draw.text((at[0] + 10, at[1] + h - 34), BOSSES[n][1], font=font, fill=(255, 250, 235), stroke_width=3, stroke_fill=(20, 40, 46))
		n += 1
sheet.save(os.path.join(OUT, "bosses.jpg"), quality=86)
if len(sys.argv) > 1:
	for key, name in (("home", "home"), ("lobby_ai_chosen", "room"), ("book", "book")):
		found = sorted(glob.glob(os.path.join(sys.argv[1], "*_" + key + ".png")))
		if found:
			save(Image.open(found[0]).convert("RGB"), name)
print("pictures in", OUT)
