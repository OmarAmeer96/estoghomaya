#!/usr/bin/env python3
"""Draws what the flat needs and no scan library has: Cairo's cement tiles, glazed wall tiles, an old carpet, framed prints, handwriting on boxes, an old book.
flat_paint.py [names]   writes build/objects/<name>_{diff,nor,arm}.png"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from paint import OUT, ROOT, T, noise, normal, scan, step, mix, tile
import spec
FONT = lambda n, s: ImageFont.truetype(f"{ROOT}/tools/fonts/{n}.ttf", s)
def save(name, col, rough, nor, ao=None, metal=None):
    os.makedirs(OUT, exist_ok=True); q = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)); one = np.ones(rough.shape, np.float32)
    q(col).save(f"{OUT}/{name}_diff.png"); q(nor * .5 + .5).save(f"{OUT}/{name}_nor.png"); q(np.stack([one if ao is None else ao, np.clip(rough, .05, 1), one * 0 if metal is None else metal], -1)).save(f"{OUT}/{name}_arm.png"); print(name, flush=True)
def arr(im): return np.asarray(im.convert("RGB"), np.float32) / 255
def star(d, cx, cy, r, k, n, turn, fill):
    d.polygon([(cx + (r if i % 2 == 0 else r * k) * math.cos(turn + i * math.pi / n), cy + (r if i % 2 == 0 else r * k) * math.sin(turn + i * math.pi / n)) for i in range(2 * n)], fill=fill)
def cairo_tiles():
    """The tile of every old Cairo hallway: an eight-pointed star, and rosettes where four tiles meet."""
    S = 1536; cream, red, dark, ochre, grey = (205, 190, 158), (122, 52, 42), (52, 48, 48), (178, 128, 66), (128, 132, 120); im = Image.new("RGB", (S, S), cream); d = ImageDraw.Draw(im); c = S / 2
    for x in (0, S):
        for y in (0, S):
            for r, f in ((.40, dark), (.375, cream), (.345, red), (.255, cream), (.235, ochre), (.13, dark), (.105, cream)): d.ellipse((x - r * S, y - r * S, x + r * S, y + r * S), fill=f)
            for i in range(12): a = i * math.tau / 12 + .13; d.ellipse((x + .30 * S * math.cos(a) - 26, y + .30 * S * math.sin(a) - 26, x + .30 * S * math.cos(a) + 26, y + .30 * S * math.sin(a) + 26), fill=cream)
            star(d, x, y, .225 * S, .62, 8, 0, dark); star(d, x, y, .17 * S, .55, 8, math.pi / 8, cream); d.ellipse((x - .05 * S, y - .05 * S, x + .05 * S, y + .05 * S), fill=red)
    for a in range(4): t = a * math.pi / 2; px, py = c + .5 * S * math.cos(t), c + .5 * S * math.sin(t); d.polygon([(px + .085 * S * math.cos(t + math.pi / 2), py + .085 * S * math.sin(t + math.pi / 2)), (c + .30 * S * math.cos(t), c + .30 * S * math.sin(t)), (px - .085 * S * math.cos(t + math.pi / 2), py - .085 * S * math.sin(t + math.pi / 2))], fill=grey)
    star(d, c, c, .335 * S, .72, 8, 0, dark); star(d, c, c, .305 * S, .72, 8, 0, cream); star(d, c, c, .275 * S, .62, 8, 0, red); star(d, c, c, .19 * S, .60, 8, math.pi / 8, cream); star(d, c, c, .165 * S, .55, 8, math.pi / 8, ochre); star(d, c, c, .09 * S, .5, 8, 0, dark); d.ellipse((c - 34, c - 34, c + 34, c + 34), fill=cream)
    n = 4; s = T // n; t = arr(im.filter(ImageFilter.GaussianBlur(2)).resize((s, s), Image.LANCZOS)); col = np.tile(t, (n, n, 1)); r = np.random.default_rng(5); y, x = np.mgrid[0:T, 0:T]; e = np.minimum(np.minimum(x % s, s - 1 - x % s), np.minimum(y % s, s - 1 - y % s)).astype(np.float32); grout = 1 - step(1.5, 4.5, e)
    for i in range(n):
        for j in range(n): col[i * s:(i + 1) * s, j * s:(j + 1) * s] *= r.uniform(.86, 1.06) * np.float32([1, r.uniform(.97, 1.01), r.uniform(.94, 1.02)])
    stone = tile(scan("scuffed_cement", "diff").mean(-1)); wear = step(.42, .75, noise(3, 5, 5)) * .5 + step(.5, .8, noise(9, 40, 3)) * .25; col = col * (.62 + .75 * stone[..., None]) * 1.0; col = mix(col, np.float32([.50, .46, .40]) * np.ones_like(col), wear * .55); col = mix(col, np.ones_like(col) * np.float32([.19, .165, .14]), grout * .9)
    spots = step(.70, .80, noise(21, 60, 2)); col *= 1 - .35 * spots[..., None]; rough = .36 + .30 * wear + .30 * grout + .16 * (noise(2, 24, 4) - .5) + .2 * spots
    save("cairo_tiles", col, rough, normal(step(0, 7, e) * 1.6 + .5 * noise(8, 30, 4) + .25 * stone, 1.0), 1 - .5 * grout)
def wall_tiles():
    n = 4; s = T // n; y, x = np.mgrid[0:T, 0:T]; e = np.minimum(np.minimum(x % s, s - 1 - x % s), np.minimum(y % s, s - 1 - y % s)).astype(np.float32); grout = 1 - step(2.5, 6, e); r = np.random.default_rng(11); tone = np.repeat(np.repeat(r.uniform(.90, 1.03, (n, n)), s, 0), s, 1).astype(np.float32); warm = np.repeat(np.repeat(r.uniform(-1, 1, (n, n)), s, 0), s, 1).astype(np.float32)
    col = np.ones((T, T, 3), np.float32) * np.float32([.80, .78, .71]) * tone[..., None]; col[..., 2] -= .02 * warm; f = noise(4, 3, 5); col *= (.90 + .16 * f)[..., None]
    crack = np.abs(noise(31, 26, 3) - .5); craze = (1 - step(.0, .008, crack)) * step(.45, .62, noise(33, 3, 2)); col *= 1 - .28 * craze[..., None]; run = step(.45, .8, noise(40, 9, 4)) * step(20, 0, e); col = mix(col, np.float32([.46, .38, .27]) * np.ones_like(col), run * .5); col = mix(col, np.ones_like(col) * np.float32([.50, .45, .37]), grout * .9)
    tilt = np.zeros((T, T), np.float32)
    for i in range(n):
        for j in range(n): a, b = r.uniform(-.010, .010, 2); tilt[i * s:(i + 1) * s, j * s:(j + 1) * s] = a * (x[:s, :s]) + b * (y[:s, :s])
    save("wall_tiles", col, .13 + .55 * grout + .12 * f + .2 * craze, normal(step(0, 16, e) * 3.2 + 1.3 * noise(6, 7, 2) * 3 + tilt, 1.0), 1 - .45 * grout)
def carpet():
    """A red carpet with a medallion, borders inside borders, forty years under feet."""
    S = 2048; red, blue, cream, gold, dark, green = (118, 28, 30), (32, 42, 72), (203, 184, 146), (172, 122, 58), (40, 20, 22), (62, 78, 58); q = Image.new("RGB", (S // 2, S // 2), red); d = ImageDraw.Draw(q); r = np.random.default_rng(3)
    def flower(x, y, k, a, b, c): star(d, x, y, k, .6, 6, 0, a); star(d, x, y, k * .68, .55, 6, .5, b); d.ellipse((x - k * .22, y - k * .22, x + k * .22, y + k * .22), fill=c)
    for i in range(10):
        for j in range(10):
            x, y = 210 + i * 92 + (46 if j % 2 else 0), 210 + j * 92; flower(x, y, 27, blue if (i + j) % 3 else gold, cream, dark)
            if (i * 7 + j) % 2 == 0: d.line((x + 27, y, x + 65, y - 14), fill=green, width=5); d.line((x, y + 27, x - 16, y + 62), fill=green, width=5)
    d.polygon([(190, 190), (470, 190), (400, 260), (330, 270), (270, 330), (262, 400), (190, 470)], fill=blue); d.line([(470, 190), (400, 260), (330, 270), (270, 330), (262, 400), (190, 470)], fill=cream, width=8); flower(258, 258, 48, gold, cream, red)
    c = S // 2
    for k, f in ((430, cream), (418, blue), (330, gold), (320, dark), (300, cream), (290, red), (200, blue), (190, cream), (160, gold)): star(d, c, c, k, .80, 8, 0, f)
    for a in np.linspace(math.pi, math.pi * 1.5, 7): flower(c + 372 * math.cos(a), c + 372 * math.sin(a), 24, cream, red, gold); flower(c + 245 * math.cos(a), c + 245 * math.sin(a), 22, cream, blue, gold)
    star(d, c, c, 130, .6, 12, 0, dark); star(d, c, c, 100, .6, 12, .2, cream); star(d, c, c, 60, .5, 8, 0, red)
    for w, f in ((184, cream), (176, dark), (168, gold), (150, blue), (52, cream), (46, red), (18, dark), (8, cream)): d.rectangle((0, 0, w, S // 2), fill=f); d.rectangle((0, 0, S // 2, w), fill=f)
    for i in range(12):
        u = 100 + i * 84; [flower(*p, 32, red if i % 2 else gold, cream, dark) for p in ((u, 100), (100, u))]; [d.line(l, fill=green, width=6) for l in ((u + 32, 100, u + 52, 84), (100, u + 32, 84, u + 52))]
    for i in range(52): u = 10 + i * 20; d.polygon([(u, 22), (u + 9, 32), (u, 42), (u - 9, 32)], fill=gold); d.polygon([(22, u), (32, u + 9), (42, u), (32, u - 9)], fill=gold)
    im = Image.new("RGB", (S, S)); im.paste(q, (0, 0)); im.paste(q.transpose(Image.FLIP_LEFT_RIGHT), (S // 2, 0)); im.paste(im.crop((0, 0, S, S // 2)).transpose(Image.FLIP_TOP_BOTTOM), (0, S // 2)); im = im.resize((512, 512), Image.BOX).resize((S, S), Image.NEAREST); col = arr(im.filter(ImageFilter.GaussianBlur(1.4)))
    y, x = np.mgrid[0:S, 0:S]; knot = np.sin(x * math.tau / 8) * .5 + np.sin(y * math.tau / 8) * .5; band = np.repeat(noise(7, 1, 1, (S, S)).mean(1, keepdims=True), S, 1) + (np.repeat(np.random.default_rng(8).normal(0, .05, (S // 8, 1)), 8, 0)).astype(np.float32); w = step(.45, .78, noise(17, 4, 5)); g = col.mean(-1, keepdims=True); col = mix(col, g * np.float32([1.05, .95, .82]) * 1.15 + .04, w * .62) * (.80 + .28 * noise(12, 90, 2) + .05 * knot + .3 * (band - .5))[..., None]
    save("carpet", col * .95, .93 - .08 * w, normal(knot * .9 + noise(13, 200, 2) * 2.4, 1.0), 1 - .12 * (knot < -.5))
SEPIA = lambda a: np.clip(a[..., None] * np.float32([1.02, .86, .64]) + np.float32([.05, .035, .01]), 0, 1)
def pictures():
    """Prints for the walls, drawn for this game: the Nile, roofs of the old city, fields, a star, a calendar; and what is written on the boxes."""
    im = Image.new("RGB", (T, T), (200, 190, 168)); L = lambda w, h, v=0: Image.new("L", (w * 2, h * 2), v)
    def old(g, w, h, seed): a = np.asarray(g.filter(ImageFilter.GaussianBlur(2.2)).resize((w, h), Image.LANCZOS), np.float32) / 255; n = noise(seed, 60, 3)[:h, :w]; v = np.minimum(np.linspace(-1, 1, w)[None] ** 2 + np.linspace(-1, 1, h)[:, None] ** 2, 2) / 2; a = a * (1 - .35 * v) * (.9 + .2 * n) + .05; return Image.fromarray((SEPIA(a) * 255).astype(np.uint8))
    def sky(w, h, top, low): return Image.fromarray(np.repeat(np.linspace(top, low, h * 2)[:, None], w * 2, 1).astype(np.uint8))
    w, h = 1000, 660; rr = np.random.default_rng(4)
    g = sky(w, h, 150, 225); d = ImageDraw.Draw(g); hz = int(h * 1.12)                                                  # the Nile and two feluccas
    for k, (b, s) in enumerate(((165, .6), (120, 1.))):
        p = [(0, hz)] + [(x, hz - s * (14 + 26 * abs(math.sin(x * .013 + k * 2)) + rr.integers(0, 12))) for x in range(0, w * 2 + 20, 20)] + [(w * 2, hz)]; d.polygon(p, fill=b)
        for x in range(60 + k * 90, w * 2, 210 + 60 * k): x += int(rr.integers(-40, 40)); t = s * rr.integers(80, 130); d.line((x, hz - 20, x + t * .1, hz - t), fill=b - 20, width=int(6 * s)); [d.line((x + t * .1, hz - t, x + t * .1 + 46 * s * math.cos(a), hz - t + 30 * s * math.sin(a) - 8), fill=b - 25, width=int(5 * s)) for a in (-.6, -.2, .3, .8, 2.4, 2.9, 3.4, 3.9)]
    for yy in range(hz, h * 2): t = (yy - hz) / (h * 2 - hz); d.line((0, yy, w * 2, yy), fill=int(205 - 90 * t + 10 * math.sin(yy * .7)))
    for _ in range(240): yy = int(rr.integers(hz + 6, h * 2)); x = int(rr.integers(0, w * 2)); ln = int(20 + (yy - hz) * .35); d.line((x, yy, x + ln, yy), fill=int(rr.integers(110, 230)), width=2 + (yy - hz) // 200)
    for x, y, s in ((620, hz + 150, 1.5), (1420, hz + 60, .8)): d.polygon([(x - 150 * s, y - 26 * s), (x + 170 * s, y - 34 * s), (x + 120 * s, y + 14 * s), (x - 110 * s, y + 14 * s)], fill=48); d.line((x - 20 * s, y - 20 * s, x - 10 * s, y - 210 * s), fill=40, width=int(7 * s)); d.polygon([(x - 120 * s, y - 50 * s), (x + 150 * s, y - 470 * s), (x + 90 * s, y - 44 * s)], fill=238); d.line((x - 125 * s, y - 44 * s, x + 156 * s, y - 480 * s), fill=50, width=int(6 * s)); d.polygon([(x - 100 * s, y + 20 * s), (x + 110 * s, y + 20 * s), (x + 60 * s, y + 150 * s)], fill=140)
    im.paste(old(g, w, h, 1), (0, 0)); g = sky(w, h, 170, 232); d = ImageDraw.Draw(g)                                    # domes and minarets over the roofs
    def minaret(x, y, k, c):
        for a, b, t0, t1 in ((-26, 26, 0, 210), (-34, 34, 205, 222), (-20, 20, 222, 330), (-28, 28, 326, 340), (-13, 13, 340, 410)): d.rectangle((x + a * k, y - t1 * k, x + b * k, y - t0 * k), fill=c)
        d.ellipse((x - 17 * k, y - 452 * k, x + 17 * k, y - 400 * k), fill=c); d.line((x, y - 450 * k, x, y - 500 * k), fill=c, width=int(4 * k))
    for lay, (c, y0) in enumerate(((175, 860), (128, 1010), (74, 1190))):
        for x in range(-40, w * 2, 130 - lay * 14): v = y0 - rr.integers(0, 90 + 30 * lay); d.rectangle((x, v, x + 150, h * 2), fill=int(c + rr.integers(-10, 10))); [d.rectangle((x + a, v + b, x + a + 16, v + b + 34), fill=c - 34) for a in (22, 62, 100) for b in (34, 104)]
        for x, k in (((420, .8), (1650, .9)), ((980, 1.25), (1380, .9)), ((300, 1.5),))[lay]: minaret(x, y0 - 20, k, c - 12); r = 105 * k; d.pieslice((x + 60 * k, y0 - 60 - 2.5 * r, x + 60 * k + 2 * r, y0 - 60 - .1 * r), 180, 360, fill=c - 6); d.rectangle((x + 60 * k, y0 - 62 - 1.3 * r, x + 60 * k + 2 * r, y0 + 60), fill=c - 6)
    im.paste(old(g, w, h, 2), (1024, 0)); p = Image.open(f"{ROOT}/raw/models/fancy_picture_frame_01/2k/textures/" + next(f for f in os.listdir(f"{ROOT}/raw/models/fancy_picture_frame_01/2k/textures") if "canvas" in f and "diff" in f)).convert("RGB"); W = p.width; im.paste(p.crop((int(.03 * W), int(.13 * W), int(.97 * W), int(.83 * W))).resize((1000, 660), Image.LANCZOS), (0, 680))
    s = Image.new("RGB", (1320, 1320), (208, 193, 158)); d = ImageDraw.Draw(s); d.rectangle((40, 40, 1280, 1280), outline=(96, 60, 34), width=14); d.rectangle((74, 74, 1246, 1246), fill=(38, 62, 66))          # a star of wood and shell
    for k, f in ((560, (180, 140, 74)), (530, (92, 40, 32)), (420, (214, 200, 164)), (400, (38, 62, 66)), (300, (180, 140, 74)), (280, (214, 200, 164)), (170, (92, 40, 32)), (90, (214, 200, 164))): star(d, 660, 660, k, .72, 8, 0, f); star(d, 660, 660, k, .72, 8, math.pi / 8, f)
    im.paste(s.resize((660, 660), Image.LANCZOS), (1024, 680)); c = Image.new("RGB", (680, 1000), (226, 214, 186)); d = ImageDraw.Draw(c); d.rectangle((0, 0, 680, 300), fill=(126, 42, 36)); d.text((340, 110), "ديسمبر", (240, 226, 196), FONT("Lalezar", 130), "mm", direction="rtl", language="ar"); d.text((340, 230), "الأجندة المنزلية", (232, 206, 150), FONT("ArefRuqaa-Bold", 60), "mm", direction="rtl", language="ar"); f = FONT("Lalezar", 52)
    for i in range(31): x, y = 610 - (i + 2) % 7 * 90, 370 + (i + 2) // 7 * 105; d.text((x, y), "".join(chr(0x660 + int(k)) for k in str(i + 1)), (150, 40, 34) if (i + 2) % 7 == 6 else (50, 44, 40), f, "mm")
    d.ellipse((610 - 5 * 90 + 40 - 90, 640, 610 - 5 * 90 + 40, 720), outline=(170, 40, 40), width=6); im.paste(c.resize((340, 500), Image.LANCZOS), (1700, 680))
    for (x, y), t in {(0, 1360): "قابل للكسر", (680, 1360): "مطبخ", (1360, 1360): "كتب", (0, 1700): "صالون", (680, 1700): "أوضة العيال"}.items():         # a marker on a strip of paper
        a = Image.new("RGB", (1320, 660), (212, 198, 164)); d = ImageDraw.Draw(a); d.text((660, 300), t, (44, 38, 48), FONT("ArefRuqaa-Bold", 330 if len(t) < 7 else 220), "mm", direction="rtl", language="ar"); d.line((260, 560, 1050, 540 + len(t) * 3), fill=(150, 40, 40), width=16); im.paste(a.resize((660, 330), Image.LANCZOS), (x, y))
    k = Image.new("RGB", (680, 680), (70, 48, 34)); d = ImageDraw.Draw(k); d.ellipse((10, 10, 670, 670), fill=(120, 84, 46)); d.ellipse((50, 50, 630, 630), fill=(226, 216, 190)); f = FONT("Lalezar", 74)
    for i in range(12): a = (i + 1) * math.tau / 12 - math.pi / 2; d.text((340 + 230 * math.cos(a), 340 + 230 * math.sin(a)), "".join(chr(0x660 + int(q)) for q in str(i + 1)), (40, 34, 30), f, "mm")
    for a, l, ww in ((-2.2, 130, 16), (.25, 195, 10)): d.line((340, 340, 340 + l * math.cos(a), 340 + l * math.sin(a)), fill=(30, 26, 24), width=ww)
    im.paste(k.resize((340, 340), Image.LANCZOS), (1360, 1700)); fibre = tile(scan("Paper005", "diff").mean(-1)); col = arr(im) * (.55 + .5 * fibre)[..., None] * (.88 + .2 * noise(5, 7, 4))[..., None]; save("flat_pictures", col, .72 + .1 * noise(6, 20, 3), normal(fibre * 1.2 + noise(9, 14, 3), 1.0))
    p = im.crop((330, 0, 330 + 530, 660)).resize((T, T), Image.LANCZOS); save("photo_print", arr(p) * .95, np.full((T, T), .42, np.float32), normal(noise(2, 5, 2) * 2, 1.0))
def book():
    """Lies on its back: cloth covers, a spine, and the edges of its pages."""
    L = spec.LAYOUT["book"]; cloth = tile(scan("hessian_380", "diff").mean(-1)); im = Image.new("RGB", (T, T), (96, 34, 32)); d = ImageDraw.Draw(im); gold = (196, 152, 76); x, y, w, h = L["top"]
    d.rectangle((x + 60, y + 60, x + w - 60, y + h - 60), outline=gold, width=9); d.rectangle((x + 84, y + 84, x + w - 84, y + h - 84), outline=gold, width=3); star(d, x + w / 2, y + h * .60, w * .2, .66, 8, 0, gold); star(d, x + w / 2, y + h * .60, w * .15, .66, 8, 0, (96, 34, 32)); star(d, x + w / 2, y + h * .60, w * .07, .6, 8, .2, gold); d.text((x + w / 2, y + h * .24), "حكايات", gold, FONT("ArefRuqaa-Bold", int(w * .26)), "mm", direction="rtl", language="ar")
    x, y, w, h = L["left"]; [d.rectangle((x + int(w * k), y, x + int(w * k) + 14, y + h), fill=gold) for k in (.10, .16, .84, .90)]; t = Image.new("RGB", (w, h), (96, 34, 32)); ImageDraw.Draw(t).text((w / 2, h / 2), "حكايات", gold, FONT("ArefRuqaa-Bold", int(h * .52)), "mm", direction="rtl", language="ar"); im.paste(t.crop((int(w * .2), int(h * .08), int(w * .8), int(h * .92))), (x + int(w * .2), y + int(h * .08)))
    col = arr(im) * (.60 + .62 * cloth)[..., None]; rough = .68 + .12 * noise(4, 30, 3); hgt = cloth * 1.6; edge = np.zeros((T, T), np.float32)
    for k in ("front", "back", "right", "left", "top", "bottom"):
        x, y, w, h = L[k]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); e = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)); edge[y:y + h, x:x + w] = 1 - step(0, 26, e)
        if k in ("front", "back", "right"):
            m = (yy > h * .13) & (yy < h * .87); lines = np.random.default_rng(6).random((h, 1), dtype=np.float32) * .28 + .72; page = np.float32([.80, .71, .54]) * (lines * (.92 + .1 * noise(8, 6, 3)[:h, :w]))[..., None]; a = col[y:y + h, x:x + w]; a[m] = page[m]; hgt[y:y + h, x:x + w][m] = (lines * np.ones((1, w), np.float32))[m] * 2; edge[y:y + h, x:x + w][m] = 0
    worn = edge * step(.35, .7, noise(15, 40, 4)); col = mix(col, np.ones_like(col) * np.float32([.55, .45, .36]), worn * .75); col *= (.86 + .2 * noise(3, 4, 4))[..., None]; save("book", col, rough + .15 * worn, normal(hgt, 1.0))
ALL = {f.__name__: f for f in (cairo_tiles, wall_tiles, carpet, pictures, book)}
if __name__ == "__main__":
    for n in sys.argv[1:] or ALL: ALL[n]()
