"""Sizes (in game units, 1 = 10 cm) and texture layouts of the things made for this game. Used by the painter and by Blender."""
import math
T = 2048                       # texture size on computers; phones get half
PAD = 10
def lathe(r, h, strip=90, cap=None):
    """A label wrapped around, a strip of bare material, and the two round ends. Rectangles are x, y, w, h in pixels."""
    cap = cap or r
    s = min((T - 2 * PAD) / (2 * math.pi * r), (T - strip - 4 * PAD) / (h + 2 * cap), (T - 3 * PAD) / (4 * cap))
    W, H, D = int(s * 2 * math.pi * r), int(s * h), int(s * 2 * cap)
    return {"scale": s, "wrap": [PAD, PAD, W, H], "strip": [PAD, PAD * 2 + H, T - 2 * PAD, strip], "top": [PAD, PAD * 3 + H + strip, D, D], "bottom": [PAD * 2 + D, PAD * 3 + H + strip, D, D]}
def box(w, d, h):
    """front, right, back, left in a row, then top and bottom."""
    s = min((T - 5 * PAD) / (2 * (w + d)), (T - 3 * PAD) / (h + d), (T - 3 * PAD) / (2 * w))
    p = lambda v: int(v * s); y = PAD; x = PAD; out = {"scale": s}
    for n, a in (("front", w), ("right", d), ("back", w), ("left", d)): out[n] = [x, y, p(a), p(h)]; x += p(a) + PAD
    out["top"] = [PAD, y + p(h) + PAD, p(w), p(d)]; out["bottom"] = [PAD * 2 + p(w), y + p(h) + PAD, p(w), p(d)]
    return out
SIZE = {
  "can": (.33, 1.15), "soda_bottle": (.31, 2.4), "tuna_tin": (.5, .42), "tea_glass": (.36, .95), "biscuit_tin": (1.15, .85), "sweets_jar": (.78, 2.05), "coffee_pot": (.58, 1.35), "paint_bucket": (1.4, 2.9),
  "tea_box": (1.05, .68, 1.4), "matchbox": (1.25, .75, .42), "soap_bar": (1.0, .64, .4), "bulb_box": (.68, .68, 1.12), "tea_tin": (1.15, 1.15, 1.75), "detergent_box": (1.75, .7, 2.45), "oil_tin": (2.3, 2.3, 3.5), "rice_sack": (3.3, 2.1, 4.6),
  "book": (1.55, 2.25, .42) }
LAYOUT = {k: (lathe(*v) if len(v) == 2 else box(*v)) for k, v in SIZE.items()}
# the tin robot: one sheet for all its parts
LAYOUT["robot"] = {"scale": 650, "front": [10, 10, 620, 560], "back": [640, 10, 620, 560], "right": [1270, 10, 430, 560], "left": [1270, 10, 430, 560], "gun": [1710, 10, 328, 560],
  "face": [10, 580, 500, 370], "nape": [520, 580, 500, 370], "cheek": [1030, 580, 430, 370], "dark": [1470, 580, 568, 370],
  "top": [10, 960, 620, 430], "bottom": [10, 960, 620, 430], "limb": [640, 960, 620, 430], "steel": [1270, 960, 380, 430], "brass": [1660, 960, 378, 430],
  "plain": [10, 1400, 1000, 638], "chest": [1020, 1400, 700, 525], "foam": [1730, 1400, 308, 300], "tip": [1730, 1710, 308, 328]}
