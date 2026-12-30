"""Where the skin (and Violet's hair) is in the picture of a figure: white there, black everywhere else.
blender -b --factory-startup -P tools/skin_light.py     writes assets/characters/<who>_skin.png

Cobalt's brim and Violet's hood keep the sun off their faces. Avatar._paint gives these places a little light of their own.
"""
import bpy, os, numpy as np
for who in ("cobalt", "violet"):
    im = bpy.data.images.load(os.path.abspath(f"assets/characters/{who}_{who}_colour.png"), check_existing=False)
    w, h = im.size; c = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(c); c = c.reshape(h, w, 4)[..., :3]
    mx, mn = c.max(2), c.min(2); d = np.maximum(mx - mn, 1e-5); sat = d / np.maximum(mx, 1e-5); r, g, b = c[..., 0], c[..., 1], c[..., 2]
    hue = np.where(mx == r, (g - b) / d / 6, 1.0)
    on = (hue > 0.0) & (hue < 0.105) & (sat > 0.24) & (sat < 0.60) & (mx > 0.62)
    if who == "violet": on |= (hue >= 0.10) & (hue < 0.16) & (sat > 0.17) & (sat < 0.36) & (mx > 0.75)
    m = on.astype(np.float32).reshape(h // 2, 2, w // 2, 2).mean((1, 3))
    out = bpy.data.images.new(who, w // 2, h // 2, alpha=False); out.colorspace_settings.name = 'Non-Color'
    out.pixels.foreach_set(np.dstack([m, m, m, np.ones_like(m)]).astype(np.float32).ravel())
    out.filepath_raw = os.path.abspath(f"assets/characters/{who}_skin.png"); out.file_format = 'PNG'; out.save()
    print("SKIN", who, round(float(m.mean()), 4))
