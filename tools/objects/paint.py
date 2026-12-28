#!/usr/bin/env python3
"""Turns the printed designs into full PBR textures (diff, nor, arm) with photo-scanned metal, paper, card, rust and scratches from Poly Haven and ambientCG.
paint.py [name...]   writes build/objects/<name>_{diff,nor,arm}.png at 2048 pixels"""
import os, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import art, spec
ROOT = os.path.join(HERE, "..", ".."); OUT = os.path.join(ROOT, "build", "objects"); T = spec.T
_c = {}
def scan(name, kind, size=1024):
    """A scanned texture as floats: kind diff, nor or arm."""
    k = (name, kind, size)
    if k not in _c:
        p = f"{ROOT}/tools/materials/{name}_{kind}.jpg"
        if not os.path.exists(p):
            q = f"{ROOT}/raw/textures/{name}/2k/{name}_"; p = next(x for x in [q + {"diff": "diff_2k.jpg", "nor": "nor_gl_2k.jpg", "arm": "arm_2k.jpg"}[kind], q + "col_2k.jpg"] if os.path.exists(x))
        _c[k] = np.asarray(Image.open(p).convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255
    return _c[k]
def tile(a, w=T, h=T, ox=0, oy=0):
    a = np.roll(a, (oy, ox), (0, 1)); return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1) + (1,) * (a.ndim - 2))[:h, :w]
def noise(seed, scale, oct=4, shape=(T, T)):
    r = np.random.default_rng(seed); out = 0; amp = 1; tot = 0
    for o in range(oct):
        n = max(2, int(scale * 2 ** o)); g = r.random((n * shape[0] // T + 3, n + 3), dtype=np.float32)
        out = out + amp * np.asarray(Image.fromarray(g).resize((shape[1], shape[0]), Image.BICUBIC)); tot += amp; amp *= .5
    return np.clip(out / tot, 0, 1)
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, m): return a + (b - a) * (m[..., None] if a.ndim == 3 and m.ndim == 2 else m)
def normal(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-gx, gy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)
def add_normal(n, m, k):
    m = m * 2 - 1; r = n.copy(); r[..., :2] += m[..., :2] * k; return r / np.linalg.norm(r, axis=-1, keepdims=True)
class Sheet:
    def __init__(s, name, base=(0.5, 0.5, 0.5)):
        s.name, s.L = name, spec.LAYOUT[name]; s.seed = zlib.crc32(name.encode()) % 9999
        s.col = np.ones((T, T, 3), np.float32) * np.float32(base); s.rough = np.full((T, T), .6, np.float32); s.metal = np.zeros((T, T), np.float32); s.ao = np.ones((T, T), np.float32); s.h = np.zeros((T, T), np.float32); s.n = None; s.extra = []
        s.printed = np.zeros((T, T), np.float32); s.edge = np.zeros((T, T), np.float32)
    def put(s, rect, im, over=4):
        """Prints a picture on a rectangle, a few pixels over its edge so no seam shows."""
        x, y, w, h = rect; a = np.asarray(im.resize((w, h), Image.LANCZOS), np.float32) / 255; a = np.pad(a, ((over, over), (over, over), (0, 0)), "edge")
        y0, x0 = max(0, y - over), max(0, x - over); y1, x1 = min(T, y + h + over), min(T, x + w + over); a = a[y0 - (y - over):, x0 - (x - over):][:y1 - y0, :x1 - x0]
        s.col[y0:y1, x0:x1] = a; s.printed[y0:y1, x0:x1] = 1
    def edges(s, rects, width):
        """1 at the edges of the rectangles, falling off inwards."""
        for x, y, w, h in rects:
            yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)); m = 1 - step(0, width, d)
            y1, x1 = min(T, y + h), min(T, x + w); s.edge[y:y1, x:x1] = np.maximum(s.edge[y:y1, x:x1], m[:y1 - y, :x1 - x])
    def grime(s, k=.35, colour=(.23, .17, .11)):
        d = tile(scan("SurfaceImperfections015", "diff")[..., 0], ox=s.seed % 900, oy=s.seed % 700); m = np.clip(step(.18, .6, d) * k * (.4 + .9 * noise(s.seed + 3, 3)), 0, 1)
        s.col = mix(s.col, s.col * .55 + np.float32(colour) * .3, m); s.rough = np.clip(s.rough + m * .28, 0, 1)
    def dust(s, k=.25, colour=(.62, .54, .43)):
        d = tile(scan("SurfaceImperfections014", "diff")[..., 0], ox=s.seed % 500, oy=s.seed % 300); m = step(.12, .75, d) * k; s.col = mix(s.col, np.ones_like(s.col) * np.float32(colour), m); s.rough = np.clip(s.rough + m * .5, 0, 1)
    def save(s):
        n = s.n if s.n is not None else normal(s.h, 1.0); os.makedirs(OUT, exist_ok=True); q = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
        q(s.col).save(f"{OUT}/{s.name}_diff.png"); q(n * .5 + .5).save(f"{OUT}/{s.name}_nor.png"); q(np.stack([s.ao, np.clip(s.rough, .06, 1), s.metal], -1)).save(f"{OUT}/{s.name}_arm.png"); print(s.name, flush=True)

def printed_tin(s, wear=.5, rust=.4, steel="Metal009", gloss=.3):
    """Lithographed tin: glossy ink on steel, scratched to the metal, rusty where it is oldest."""
    st, sa = tile(scan(steel, "diff")), tile(scan(steel, "arm")); steel_c = st * .9
    scratch = step(.35, .75, tile(scan("PaintedMetal004", "arm")[..., 2], ox=s.seed % 1000, oy=s.seed % 777)); big = noise(s.seed, 5)
    worn = np.clip(scratch * step(1 - wear * .75, 1.05 - wear * .3, big) + s.edge * step(.62 - wear * .3, .8 - wear * .3, noise(s.seed + 1, 40)), 0, 1)
    bare = np.maximum(worn, 1 - s.printed); s.col = s.col * (.9 + .16 * (noise(s.seed + 9, 6)[..., None] - .5)) 
    rc, ra = tile(scan("rusty_metal_04", "diff")), tile(scan("rusty_metal_04", "arm")); spots = noise(s.seed + 2, 9, 6); rm = np.clip(step(.74 - rust * .2, .82 - rust * .2, spots + s.edge * .16 * (rust > .05)) , 0, 1) * (rust > 0)
    h = -worn * .9 - rm * .6 * noise(s.seed + 5, 90, 3)
    s.col = mix(mix(s.col, steel_c, bare), rc * np.float32([.75, .55, .42]), rm); s.metal = bare * (1 - rm); smear = tile(scan("Fingerprints002", "diff")[..., 0])
    s.rough = mix(mix(gloss + .22 * smear + .1 * noise(s.seed + 4, 12), sa[..., 1] * .6 + .18, bare), .85 * np.ones_like(h), rm)
    s.h += nd.gaussian_filter(h, 1.0) * 1.5; s.n = add_normal(normal(s.h, 1.2), tile(scan(steel, "nor")), .25)
def card(s, wear=.5, stock=(.72, .63, .5), gloss=.62):
    """Printed paper on card: faded, rubbed white along the folds, a little creased."""
    p = tile(scan("Paper003", "diff"))[..., 0]; s.col = s.col * (.72 + .3 * p[..., None]); g = s.col.mean(-1, keepdims=True); s.col = s.col * .86 + g * .08 + np.float32([.06, .05, .035])
    rub = np.clip(s.edge * step(.52 - wear * .3, .72 - wear * .2, noise(s.seed, 60, 5)) + step(.35, .8, tile(scan("PaintedMetal004", "arm")[..., 2], ox=s.seed % 800)) * step(.6, .8, noise(s.seed + 1, 6)) * wear, 0, 1)
    s.col = mix(s.col, np.ones_like(s.col) * np.float32(stock), rub); s.rough = gloss + .2 * rub + .1 * noise(s.seed + 2, 15); s.h += -rub * .8
    s.n = add_normal(add_normal(normal(nd.gaussian_filter(s.h, .8), 1.3), tile(scan("Paper003", "nor")), .9), tile(scan("Paper005", "nor", 512)), .3)
def lathe_art(s, wrap=None, top=None, edge=26):
    L = s.L
    if wrap: s.put(L["wrap"], wrap(*L["wrap"][2:])); s.edges([[0, L["wrap"][1], T, L["wrap"][3]]], edge)
    if top: s.put(L["top"], top(L["top"][2]))
def rings(s, at, depth=1.5, width=5):
    """Pressed rings on the round ends: radius as a part of the end's."""
    for k in ("top", "bottom"):
        x, y, d, _ = s.L[k]; yy, xx = np.mgrid[0:d, 0:d].astype(np.float32); r = np.hypot(xx - d / 2, yy - d / 2) / (d / 2); y1, x1 = min(T, y + d), min(T, x + d)
        for a in at: s.h[y:y1, x:x1] += (depth * np.exp(-((r - a) * d / 2 / width) ** 2))[:y1 - y, :x1 - x]
def box_art(s, faces, edge=16):
    for k, im in faces.items(): s.put(s.L[k], im)
    s.edges([s.L[k] for k in faces], edge)

def variants(): return {"can": ["cola", "orange", "lime"], "soda_bottle": ["cola", "orange"]}
def make(name, look=0):
    s = Sheet(name); L = s.L
    if name == "can": lathe_art(s, [art.cola, art.orange, art.lime][look]); rings(s, (.93, .86, .3)); printed_tin(s, .35, 0, "Metal009", .24); s.dust(.12); s.grime(.25)
    elif name == "tuna_tin": lathe_art(s, art.tuna, lambda d: art_lid(d)); rings(s, (.93, .8, .68, .56), 2.5, 7); printed_tin(s, .45, .1, "Metal003", .3); s.dust(.12); s.grime(.35)
    elif name == "biscuit_tin": lathe_art(s, art.biscuit, art.biscuit_lid); rings(s, (.95, .76), 3, 8); printed_tin(s, .6, .5); s.dust(.12); s.grime(.45)
    elif name == "paint_bucket": lathe_art(s, art.paint); rings(s, (.94, .8), 3, 8); drips(s); printed_tin(s, .5, .45, "Metal003", .35); s.dust(.15); s.grime(.6)
    elif name == "soda_bottle": glass_bottle(s, look)
    elif name == "sweets_jar": lathe_art(s, None, art.jar_lid); printed_tin(s, .5, .3); s.dust(.1); s.grime(.3)
    elif name == "coffee_pot": brass(s)
    elif name == "tea_box": box_art(s, art.tea_box(L)); card(s, .55); s.dust(.1); s.grime(.3)
    elif name == "tea_tin": box_art(s, art.tea_tin(L), 14); printed_tin(s, .6, .42); s.dust(.12); s.grime(.45)
    elif name == "matchbox": box_art(s, art.matches(L)); card(s, .7, (.66, .55, .4), .72); s.dust(.1); s.grime(.3)
    elif name == "soap_bar": box_art(s, art.soap(L)); card(s, .3, (.85, .82, .74), .5); s.dust(.08); s.grime(.2)
    elif name == "bulb_box": box_art(s, art.bulb(L)); card(s, .6, (.68, .56, .4), .7); s.dust(.1); s.grime(.3)
    elif name == "detergent_box": box_art(s, art.detergent(L)); card(s, .5, (.7, .62, .5), .45); s.dust(.1); s.grime(.35)
    elif name == "oil_tin": box_art(s, art.ghee(L), 24); printed_tin(s, .7, .65, "Metal021", .38); s.dust(.15); s.grime(.6)
    elif name == "rice_sack": sack(s)
    elif name == "robot": robot(s)
    if look: s.name = f"{name}_{look}"
    s.save()
def robot(s):
    """Lithographed tin, played with for years. Some parts are bare steel, brass, rubber or foam."""
    L = s.L; pics = art.robot(L)
    for k, im in pics.items(): s.put(L[k], im)
    s.edges([L[k] for k in ("front", "back", "right", "face", "nape", "cheek", "top", "chest", "gun")], 16); keep = s.col.copy()
    printed_tin(s, .62, .42, "Metal009", .24); s.dust(.10); s.grime(.45)
    x, y, w, h = L["brass"]; q = (slice(y - 8, y + h + 8), slice(x - 8, min(T, x + w + 8))); b = tile(scan("Metal007", "diff"))[q] * np.float32([1.02, .90, .66]); s.col[q] = b; s.metal[q] = 1; s.rough[q] = .28 + .25 * tile(scan("Metal007", "arm"))[q][..., 1]
    for k, c, r in (("dark", (.035, .032, .030), .55), ("foam", (.20, .36, .62), .93), ("tip", (.86, .33, .05), .7)):
        x, y, w, h = L[k]; q = (slice(y - 4, min(T, y + h + 4)), slice(x - 4, min(T, x + w + 4))); g = tile(scan("Paper005", "arm", 512))[q][..., 1:2]; s.col[q] = np.float32(c) * (.8 + .4 * g); s.metal[q] = 0; s.rough[q] = r; s.n[q] = add_normal(np.dstack([np.zeros((*g.shape[:2], 2), np.float32), np.ones(g.shape[:2], np.float32)]), tile(scan("Paper005", "nor", 512))[q], .8)
def art_lid(d):
    a = art.Art(d, d, "#c9a64a"); a.oval(0, .5, .33, .33, "#17477f"); a.text(0, .44, "البحّار", "Rakkas", .18, "#f5edd7"); a.text(0, .6, "تونة", "Lalezar", .1, "#e8c04a"); return a.done()
def drips(s):
    x, y, w, h = s.L["wrap"]; m = Image.new("L", (T, T), 0); d = ImageDraw.Draw(m); r = np.random.default_rng(4)
    for i in range(9):
        c = x + r.random() * w; l = h * r.uniform(.05, .5) * (1 if i < 5 else .4); t = r.uniform(8, 26); d.rounded_rectangle([c - t / 2, y - 20, c + t / 2, y + l], t / 2, fill=255); d.ellipse([c - t * .7, y + l - t, c + t * .7, y + l + t * .6], fill=255)
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(2)), np.float32) / 255; s.col = mix(s.col, np.ones_like(s.col) * np.float32([.13, .42, .40]), m); s.h += nd.gaussian_filter(m, 5) * 14
def glass_bottle(s, look):
    x, y, w, h = s.L["wrap"]; s.col[:] = np.float32([[.055, .018, .008], [.62, .2, .015]][look]); s.rough[:] = .07; liquid = noise(3, 4)
    # fill level: above it the empty glass is lighter
    yy = np.mgrid[0:T, 0:T][0]; up = (yy < y + h * .2) & (yy < y + h); s.col[up] = np.float32([.11, .13, .1])
    a = art.Art(w, int(h * .3), "#000000"); white = "#ffffff"
    for q in (-a.w / 4, a.w / 4): a.oval(q, .47, .78, .43, white); a.oval(q, .47, .74, .4, "#000000"); a.text(q, .4, ["فرفشة", "برتقالو"][look], "Lalezar", .52, white, maxw=1.2); a.text(q, .7, ["Farfasha", "Bortoqalo"][look], "Lobster", .2, white)
    ink = np.asarray(a.done().convert("L"), np.float32) / 255; hh = ink.shape[0]; at = int(y + h * .56); m = np.zeros((T, T), np.float32); m[at:at + hh, x:x + w] = ink[:, :w]; m *= step(.3, .45, noise(8, 70, 4) + .12)
    s.col = mix(s.col, np.ones_like(s.col) * np.float32([[.86, .82, .72], [.93, .9, .8]][look]), m); s.rough = mix(s.rough, .45 * np.ones_like(m), m); s.h += nd.gaussian_filter(m, 1) * 1.5
    # rubbed rings where bottles knock against each other, and fingerprints
    for f in (.5, .92): d = np.exp(-((yy - (y + h * f)) / 14.) ** 2) * step(.35, .6, noise(int(f * 100), 90, 3)); s.col = mix(s.col, np.ones_like(s.col) * .42, d * .55); s.rough += d * .4
    fp = tile(scan("Fingerprints002", "diff")[..., 0]); s.rough = np.clip(s.rough + fp * .28, 0, 1)
    sx, sy, sw, sh = s.L["strip"]; capc = [[.62, .05, .05], [.85, .42, .05]][look]
    for r_ in (s.L["strip"], s.L["top"]): X, Y, W, H = r_; s.col[Y - 4:Y + H, X - 4:X + W] = np.float32(capc); s.rough[Y - 4:Y + H, X - 4:X + W] = .32; s.metal[Y - 4:Y + H, X - 4:X + W] = 0
    sc = step(.35, .75, tile(scan("PaintedMetal004", "arm")[..., 2])); sc[:sy - 4] = 0; s.col = mix(s.col, np.ones_like(s.col) * .6, sc); s.metal = np.maximum(s.metal, sc); s.dust(.06); s.grime(.12); s.n = normal(nd.gaussian_filter(s.h, .7), 1.2)
def brass(s):
    d, a = tile(scan("Metal007", "diff")), tile(scan("Metal007", "arm")); s.col = np.clip(d ** 1.0 * np.float32([1.02, .93, .72]), 0, 1); s.metal[:] = 1; t = noise(s.seed, 5, 6); tarnish = step(.48, .75, t)
    s.col = mix(s.col, s.col * np.float32([.42, .33, .27]), tarnish * .8); hammer = np.zeros((T, T), np.float32); r = np.random.default_rng(2); pts = r.integers(0, T, (5200, 2)); hammer[pts[:, 0], pts[:, 1]] = 1; f = nd.distance_transform_edt(hammer == 0); s.h = -np.exp(-(f / 11.) ** 2) * 2.2
    s.rough = np.clip(a[..., 1] * .45 + .16 + tarnish * .22 + .15 * tile(scan("Fingerprints002", "diff")[..., 0]), 0, 1); yy = np.mgrid[0:T, 0:T][0]; x, y, w, h = s.L["wrap"]
    soot = step(y + h * .72, y + h * 1.0, yy + 90 * noise(5, 8)) * (yy < y + h + 6); s.col = mix(s.col, np.ones_like(s.col) * np.float32([.05, .042, .036]), soot * .85); s.rough = mix(s.rough, .8 * np.ones_like(soot), soot * .8); s.metal *= 1 - soot * .8; s.n = add_normal(normal(nd.gaussian_filter(s.h, 1.5), .9), tile(scan("Metal007", "nor")), .5)
def sack(s):
    c, n, a = (tile(scan("hessian_380", k, 1024)) for k in ("diff", "nor", "arm")); s.col = np.clip(c * 1.12, 0, 1); s.rough = a[..., 1]; s.ao = a[..., 0]
    for k in ("front", "back"):
        x, y, w, h = s.L[k]; W = int(w * .82); H = int(h * .74); ink = np.asarray(art.rice(W, H), np.float32) / 255; X = x + (w - W) // 2; Y = y + int(h * .15); cover = 1 - ink.min(-1); worn = step(.3, .55, noise(6, 50, 5)[Y:Y + H, X:X + W] + .18) * (.55 + .45 * c[Y:Y + H, X:X + W, 0])
        s.col[Y:Y + H, X:X + W] = mix(s.col[Y:Y + H, X:X + W], ink * .75, np.clip(cover * 1.6, 0, 1) * worn * .86)
    s.n = n * 2 - 1; s.dust(.12); s.grime(.55)
if __name__ == "__main__":
    want = sys.argv[1:] or list(spec.SIZE) + ["robot"]
    for n in want:
        if n == "tea_glass": continue
        for i in range(len(variants().get(n, [0]))): make(n, i)
