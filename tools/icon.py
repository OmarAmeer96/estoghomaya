#!/usr/bin/env python3
"""The app's icon from the picture tools/godot/icon.gd took. icon.py picture.png"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); S = 1024
b, w = (np.asarray(Image.open(sys.argv[1] + e).convert("RGB"), np.float32) for e in (".black.png", ".white.png")); al = 1 - np.clip((w - b) / np.maximum(w[4, 4] - b[4, 4], 1), 0, 1).mean(-1, keepdims=True)
im = Image.fromarray(np.dstack([np.clip(b / np.maximum(al, .02), 0, 255), al * 255]).astype(np.uint8), "RGBA")
y, x = np.mgrid[0:S, 0:S]; d = np.hypot(x - S * .48, y - S * .40) / S; a = np.arctan2(y - S * .40, x - S * .48)
rays = (np.sin(a * 14) > 0) * .07; t = np.clip(d * 1.25, 0, 1)[..., None]
c = np.array([250, 205, 92]) * (1 - t) + np.array([196, 112, 30]) * t; back = Image.fromarray(np.clip(c * (1 + rays[..., None]), 0, 255).astype(np.uint8)).convert("RGBA")
def shadow(p, k=1.0): s = Image.new("RGBA", p.size, (60, 25, 5, 0)); s.putalpha(p.getchannel("A").filter(ImageFilter.GaussianBlur(22 * k)).point(lambda v: int(v * .55))); return s
full = back.copy(); full.alpha_composite(shadow(im), (0, 0)); full.alpha_composite(im)
m = Image.new("L", (S * 2, S * 2), 0)
from PIL import ImageDraw
ImageDraw.Draw(m).rounded_rectangle((0, 0, S * 2 - 1, S * 2 - 1), 400, fill=255); m = m.resize((S, S), Image.LANCZOS); rounded = full.copy(); rounded.putalpha(m)
rounded.resize((512, 512), Image.LANCZOS).save(ROOT + "/assets/icon.png"); rounded.resize((192, 192), Image.LANCZOS).save(ROOT + "/assets/icon_192.png")
# Android cuts its own shape out of the middle two thirds
fg = Image.new("RGBA", (432, 432)); s = im.resize((300, 300), Image.LANCZOS); base = Image.new("RGBA", (432, 432)); base.paste(s, (56, 78)); fg.alpha_composite(shadow(base, .4)); fg.alpha_composite(base); fg.save(ROOT + "/assets/icon_adaptive.png"); back.resize((432, 432), Image.LANCZOS).convert("RGB").save(ROOT + "/assets/icon_adaptive_bg.png")
