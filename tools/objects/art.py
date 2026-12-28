"""The printed designs: invented brands in the manner of Egyptian packaging of the 1980s and 90s. Everything is drawn here, nothing is copied."""
import math, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts")
SS = 2                                          # drawn twice as large, then shrunk: smooth edges
WGHT = {"Oswald": 600, "ReemKufi": 700, "ReadexPro": 600, "Lemonada": 700}
def font(name, px):
    f = ImageFont.truetype(f"{F}/{name}.ttf", max(4, int(px)))
    if name in WGHT:
        ax = f.get_variation_axes(); f.set_variation_by_axes([WGHT[name] if b"eight" in (a["name"] if isinstance(a["name"], bytes) else a["name"].encode()) else a["default"] for a in ax])
    return f
class Art:
    """A sheet measured in parts of its own height; x runs from -w/2 to w/2, y from 0 at the top to 1."""
    def __init__(s, w, h, back):
        s.pw, s.ph = w * SS, h * SS; s.im = Image.new("RGB", (s.pw, s.ph), back); s.d = ImageDraw.Draw(s.im); s.k = s.ph; s.w = w / h
    def x(s, v): return s.pw / 2 + v * s.k
    def y(s, v): return v * s.k
    def rect(s, x, y, w, h, c, r=0, line=None, t=0):
        b = [s.x(x), s.y(y), s.x(x + w), s.y(y + h)]
        s.d.rounded_rectangle(b, r * s.k, fill=c, outline=line, width=int(t * s.k)) if r else s.d.rectangle(b, fill=c, outline=line, width=int(t * s.k))
    def band(s, y, h, c): s.d.rectangle([0, s.y(y), s.pw, s.y(y + h)], fill=c)
    def oval(s, x, y, rx, ry, c, line=None, t=0): s.d.ellipse([s.x(x - rx), s.y(y - ry), s.x(x + rx), s.y(y + ry)], fill=c, outline=line, width=int(t * s.k))
    def poly(s, pts, c): s.d.polygon([(s.x(a), s.y(b)) for a, b in pts], fill=c)
    def line(s, pts, c, t): s.d.line([(s.x(a), s.y(b)) for a, b in pts], fill=c, width=max(1, int(t * s.k)), joint="curve")
    def rays(s, x, y, r, n, c, r0=0, turn=0):
        for i in range(n):
            a = (i + turn) / n * math.tau; b = a + math.pi / n
            s.poly([(x + r0 * math.cos(a), y + r0 * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a)), (x + r * math.cos(b), y + r * math.sin(b)), (x + r0 * math.cos(b), y + r0 * math.sin(b))], c)
    def star(s, x, y, r, c, n=8, inner=.5, turn=0):
        s.poly([(x + (r if i % 2 == 0 else r * inner) * math.cos((i / (2 * n) + turn) * math.tau - math.pi / 2), y + (r if i % 2 == 0 else r * inner) * math.sin((i / (2 * n) + turn) * math.tau - math.pi / 2)) for i in range(2 * n)], c)
    def text(s, x, y, t, f, size, c, line=None, lw=0, maxw=None, turn=0, shadow=None):
        fo = font(f, size * s.k)
        if maxw:
            L = fo.getlength(t) / s.k
            if L > maxw: fo = font(f, size * s.k * maxw / L)
        def put(d, px, py, col, l, w): d.text((px, py), t, font=fo, fill=col, anchor="mm", stroke_width=int(w * s.k), stroke_fill=l)
        if turn:
            q = Image.new("RGBA", s.im.size, (0, 0, 0, 0)); put(ImageDraw.Draw(q), s.x(x), s.y(y), c, line, lw); q = q.rotate(turn, center=(s.x(x), s.y(y)), resample=Image.BICUBIC); s.im.paste(q, (0, 0), q); s.d = ImageDraw.Draw(s.im); return
        if shadow: put(s.d, s.x(x + size * .05), s.y(y + size * .06), shadow, shadow, lw)
        put(s.d, s.x(x), s.y(y), c, line, lw)
    def border(s, y, h, a, b, n=None):
        """A row of small eight-pointed stars, as on old trays and tins."""
        s.band(y, h, a); n = n or max(4, round(s.w / (h * 1.25)))
        for i in range(n):
            x = -s.w / 2 + (i + .5) * s.w / n; s.star(x, y + h / 2, h * .42, b, 8, .55); s.oval(x, y + h / 2, h * .1, h * .1, a)
    def barcode(s, x, y, w, h):
        s.rect(x, y, w, h, "#f4f1e6"); r = random.Random(3); p = x + w * .06
        while p < x + w * .92: t = r.choice([1, 1, 2, 3]) * w * .009; s.rect(p, y + h * .08, t, h * .7, "#1a1a1a"); p += t + r.choice([1, 2, 2]) * w * .009
        s.text(x + w / 2, y + h * .89, "6 221000 48%03d 7" % r.randrange(999), "Oswald", h * .16, "#222")
    def small(s, x, y, w, lines, size, c, f="ReadexPro"):
        for i, t in enumerate(lines): s.text(x, y + i * size * 1.45, t, f, size, c, maxw=w)
    def done(s): return s.im.resize((s.pw // SS, s.ph // SS), Image.LANCZOS)
def tea_leaf(a, x, y, r, turn, c, vein):
    p = [(math.cos(t) * r, math.sin(t) * r * .42 * (1 - .35 * math.cos(t))) for t in [i / 30 * math.tau for i in range(30)]]; k, q = math.cos(turn), math.sin(turn)
    a.poly([(x + u * k - v * q, y + u * q + v * k) for u, v in p], c); a.line([(x - r * k, y - r * q), (x + r * k, y + r * q)], vein, r * .05)
def swirl(a, y, amp, h, c, n, phase=0):
    up = [(-a.w / 2 + i / 90 * a.w, y + amp * math.sin(i / 90 * math.tau * n + phase)) for i in range(91)]; a.poly(up + [(x, v + h * (1 + .5 * math.sin(x * 9 + phase))) for x, v in reversed(up)], c)

# ---- wrapped labels: w, h in pixels -> picture ----
def cola(w, h, col=("#b3161b", "#f6efe0", "#2a1210", "فرفشة", "Farfasha", "COLA")):
    red, cream, dark, ar, en, kind = col; a = Art(w, h, red)
    for side in (-a.w / 4, a.w / 4):
        a.rays(side, .5, .62, 22, _mix(red, dark, .22), .1)
    a.band(0, .05, cream); a.band(.93, .07, dark); a.band(.915, .012, cream)
    for side in (-a.w / 4, a.w / 4):
        a.oval(side, .43, .36, .255, cream); a.oval(side, .43, .34, .235, red); a.oval(side, .43, .325, .22, dark)
        a.text(side, .39, ar, "Lalezar", .29, cream, maxw=.54, shadow="#000"); a.text(side, .565, en, "Lobster", .11, "#f2b632", maxw=.42)
        a.text(side, .77, kind, "Oswald", .07, cream); a.text(side, .855, "٣٣٠ مل  ·  330 ml", "ReadexPro", .04, cream)
        for i in range(9): a.oval(side - .36 + i * .09, .125 + .02 * math.cos(i * 1.6), .012 + .008 * (i % 3), .012 + .008 * (i % 3), cream)
    a.barcode(-.1, .62, .2, .16); return a.done()
def orange(w, h): return cola(w, h, ("#e8730e", "#fff3d6", "#1f5b34", "برتقالو", "Bortoqalo", "ORANGE"))
def lime(w, h): return cola(w, h, ("#2f8a3b", "#f7f3dc", "#123d25", "ليمونجو", "Limongo", "LIME"))
def tuna(w, h):
    a = Art(w, h, "#17477f"); a.band(0, .07, "#d9b24a"); a.band(.93, .07, "#d9b24a")
    for x in (-a.w / 4, a.w / 4):
        for i in range(5): swirl_part(a, x, .72 + i * .06, "#2c6fb0" if i % 2 else "#103763")
        fish(a, x + .62, .46, .5, "#cfd9de", "#5c7f96"); a.text(x - .55, .36, "البحّار", "Rakkas", .5, "#f5edd7", maxw=1.15, line="#0c2a4d", lw=.02); a.text(x - .55, .68, "EL-BAHHAR", "Oswald", .15, "#e8c04a")
        a.text(x + .62, .86, "تونة قطع · زيت نباتي · ١٨٥ جم", "ReadexPro", .09, "#f5edd7")
    a.barcode(-.32, .25, .6, .46); return a.done()
def swirl_part(a, x, y, c): a.poly([(x - 1.3 + i * .1, y + .02 * math.sin(i * 1.3)) for i in range(27)] + [(x + 1.3, 1), (x - 1.3, 1)], c)
def fish(a, x, y, r, c, dark):
    a.poly([(x - r * 1.05, y - r * .3), (x - r * .55, y), (x - r * 1.05, y + r * .32)], dark); a.oval(x, y, r * .75, r * .3, dark); a.oval(x + .01, y + r * .05, r * .72, r * .22, c); a.poly([(x - r * .1, y - r * .27), (x + r * .15, y - r * .5), (x + r * .3, y - r * .24)], dark); a.oval(x + r * .5, y - r * .04, r * .05, r * .05, "#111")
def biscuit(w, h):
    a = Art(w, h, "#7c1424"); a.border(.02, .13, "#d8a940", "#7c1424"); a.border(.85, .13, "#d8a940", "#7c1424")
    n = 6
    for i in range(n):
        x = -a.w / 2 + (i + .5) * a.w / n
        a.oval(x, .5, .37, .3, "#d8a940"); a.oval(x, .5, .345, .275, "#f3e3bd")
        if i % 2: a.text(x, .44, "بسكويت", "Katibeh", .2, "#7c1424", maxw=.55); a.text(x, .6, "السلطانة", "Rakkas", .21, "#1d4a3a", maxw=.6)
        else: crown(a, x, .43, .2, "#b98520", "#7c1424"); a.text(x, .66, "EL-SOLTANA", "AbrilFatface", .085, "#7c1424", maxw=.55)
    return a.done()
def crown(a, x, y, r, c, gem):
    a.poly([(x - r, y + r * .6), (x - r * 1.1, y - r * .4), (x - r * .5, y + r * .05), (x, y - r * .8), (x + r * .5, y + r * .05), (x + r * 1.1, y - r * .4), (x + r, y + r * .6)], c)
    for q in (-1.1, 0, 1.1): a.oval(x + q * r, y - (r * .8 if q == 0 else r * .4), r * .12, r * .12, gem)
    a.rect(x - r, y + r * .45, 2 * r, r * .2, gem)
def biscuit_lid(d):
    a = Art(d, d, "#7c1424"); a.oval(0, .5, .485, .485, "#d8a940"); a.oval(0, .5, .45, .45, "#7c1424")
    for i in range(24): a.star(.41 * math.cos(i / 24 * math.tau), .5 + .41 * math.sin(i / 24 * math.tau), .03, "#d8a940", 8, .5)
    a.oval(0, .5, .365, .365, "#d8a940"); a.oval(0, .5, .35, .35, "#f3e3bd"); a.rays(0, .5, .34, 36, "#ecd6a4", .08)
    crown(a, 0, .27, .085, "#b98520", "#7c1424"); a.text(0, .43, "بسكويت", "Katibeh", .13, "#7c1424", maxw=.5); a.text(0, .56, "السلطانة", "Rakkas", .17, "#1d4a3a", maxw=.6); a.text(0, .7, "EL-SOLTANA BISCUITS", "AbrilFatface", .042, "#7c1424"); a.text(0, .77, "بالزبدة الفلاحي · ١ كجم", "ReadexPro", .034, "#7c1424"); return a.done()
def paint(w, h):
    a = Art(w, h, "#e9e4d6"); a.band(0, .1, "#1c4e80"); a.band(.88, .12, "#1c4e80")
    for x in (-a.w / 4, a.w / 4):
        for i, c in enumerate(("#c62f2b", "#ea7f1c", "#f0c22e", "#3c9a4a", "#2c78b8", "#6d4a9c")): a.d.arc([a.x(x - .52 + i * .035), a.y(.2 + i * .035), a.x(x + .52 - i * .035), a.y(1.24 - i * .035)], 180, 360, fill=c, width=int(.036 * a.k))
        a.rect(x - .55, .62, 1.1, .27, "#e9e4d6"); a.text(x, .53, "قوس قزح", "Lalezar", .2, "#1c4e80", maxw=.62); a.text(x, .69, "QOS QOZAH PAINTS", "Oswald", .07, "#c62f2b"); a.text(x, .79, "دهان زيت لامع · ٤ لتر", "ReadexPro", .055, "#333"); a.text(x, .05, "للخشب والحديد والحوائط", "ReadexPro", .045, "#f4f1e6"); a.text(x, .94, "GLOSS ENAMEL", "BebasNeue", .08, "#f4f1e6")
    a.barcode(-.16, .4, .32, .2); return a.done()
def jar_lid(d):
    a = Art(d, d, "#b3262b"); a.oval(0, .5, .46, .46, "#c62f2b"); a.oval(0, .5, .33, .33, "#b3262b"); a.star(0, .5, .25, "#f0dba0", 8, .6); a.text(0, .5, "كركر", "Lalezar", .16, "#b3262b"); return a.done()
def jar_label(w, h):
    a = Art(w, h, "#f6e7ea"); a.band(0, .08, "#d2477a"); a.band(.92, .08, "#d2477a")
    for i in range(int(a.w * 9)): a.rect(-a.w / 2 + i / 9 * 1.0, .08, .045, .84, "#f3cfdb")
    for x in (-a.w / 4, a.w / 4):
        a.oval(x, .5, .55, .36, "#d2477a"); a.oval(x, .5, .52, .335, "#fff8ec"); a.text(x, .42, "ملبّس كركر", "Lalezar", .27, "#b3262b", maxw=.85); a.text(x, .65, "KARKAR SWEETS", "Lobster", .13, "#2c7a78", maxw=.7)
    return a.done()

# ---- boxes: a dictionary of faces ----
def box_faces(L, back, front, side, top=None, bottom=None):
    def one(n, f):
        x, y, w, h = L[n]; a = Art(w, h, back); f and f(a); return a.done()
    return {n: one(n, f) for n, f in (("front", front), ("back", front), ("right", side), ("left", side), ("top", top), ("bottom", bottom))}
def tea_box(L, red="#a3161c"):
    gold, cream = "#dcae42", "#f5ead0"
    def front(a):
        a.rect(-a.w / 2 + .03, .025, a.w - .06, .95, red, .02, gold, .012); a.rays(0, .44, .34, 40, "#c0392b", .1); a.oval(0, .44, .27, .25, gold); a.oval(0, .44, .255, .235, cream)
        a.poly([(-.1, .3), (.1, .3), (.13, .43), (-.13, .43)], "#8c1218"); a.line([(.0, .3), (.09, .29), (.12, .39)], "#1c1c1c", .008); a.oval(.12, .4, .014, .024, "#1c1c1c")   # a fez
        a.oval(0, .53, .105, .1, "#d9a679"); a.poly([(-.09, .55), (0, .525), (.09, .55), (.05, .575), (0, .56), (-.05, .575)], "#2a1a12"); a.oval(-.04, .505, .011, .011, "#1c1c1c"); a.oval(.04, .505, .011, .011, "#1c1c1c")
        a.text(0, .125, "شاي", "ArefRuqaa-Bold", .13, cream); a.text(0, .745, "أبو طربوش", "Rakkas", .17, cream, maxw=a.w * .84, line="#5e0b10", lw=.008); a.text(0, .86, "ABU TARBOUSH TEA", "Oswald", .05, gold, maxw=a.w * .8); a.text(0, .925, "ناعم فاخر · ٢٥٠ جم", "ReadexPro", .034, cream)
    def side(a):
        a.rect(-a.w / 2 + .03, .025, a.w - .06, .95, red, .02, gold, .012); a.star(0, .2, .1, gold, 8, .6); a.text(0, .2, "٢٥٠", "ReadexPro", .05, red)
        a.small(0, .4, a.w * .8, ["طريقة التحضير", "ملعقة صغيرة لكل كوب", "يصب عليها الماء المغلي", "وتترك ٣ دقائق"], .035, cream); a.barcode(-.16, .68, .32, .2)
    def top(a): a.rect(-a.w / 2 + .05, .06, a.w - .1, .88, red, .02, gold, .02); a.text(0, .5, "أبو طربوش", "Rakkas", .4, cream, maxw=a.w * .8)
    return box_faces(L, red, front, side, top, None)
def tea_tin(L):
    green, gold, cream = "#0f4a3c", "#d9ae4b", "#f3e6c4"
    def front(a):
        a.border(.01, .08, gold, green); a.border(.91, .08, gold, green); a.rect(-a.w / 2 + .04, .12, a.w - .08, .76, green, .03, gold, .01)
        a.oval(0, .47, .27, .265, gold); a.oval(0, .47, .255, .25, "#7fb3b0"); a.poly([(-.25, .5), (-.12, .42), (0, .47), (.14, .4), (.25, .5), (.2, .62), (0, .705), (-.2, .62)], "#c9964e")
        a.poly([(-.2, .53), (-.06, .3), (.08, .53)], "#d9ab63"); a.poly([(-.06, .3), (.08, .53), (.0, .53)], "#a87a3b"); a.poly([(.02, .53), (.12, .38), (.22, .53)], "#cf9f57"); a.oval(.15, .31, .04, .04, "#f3d27a")
        for i in range(6): tea_leaf(a, -.25 + i * .1, .74 - .02 * math.cos(i - 2.5), .055, -.8 + i * .3, "#3f7d3a", gold)
        a.text(0, .16, "شاي العمدة", "Katibeh", .1, cream, maxw=a.w * .75); a.text(0, .825, "EL-OMDA TEA", "AbrilFatface", .058, gold, maxw=a.w * .7)
    def side(a):
        a.border(.01, .08, gold, green); a.border(.91, .08, gold, green)
        for i in range(5):
            for j in range(4): a.star(-a.w * .36 + j * a.w * .24, .18 + i * .16, .055, "#1c6150", 8, .55); a.oval(-a.w * .36 + j * a.w * .24, .18 + i * .16, .012, .012, gold)
        a.rect(-.2, .36, .4, .26, cream, .03, gold, .01); a.text(0, .44, "العمدة", "Rakkas", .12, green); a.text(0, .56, "صافي ٥٠٠ جم", "ReadexPro", .04, green)
    def top(a): a.rect(-.46, .04, .92, .92, green, .06, gold, .02); a.star(0, .5, .36, gold, 8, .7); a.star(0, .5, .3, green, 8, .7); a.text(0, .5, "العمدة", "Rakkas", .2, cream)
    return box_faces(L, green, front, side, top, None)
def matches(L):
    y, r = "#e8b52a", "#a81f1c"
    def top(a):
        a.rect(-a.w / 2 + .04, .05, a.w - .08, .9, y, .02, r, .025); a.rays(-.42, .55, .42, 30, "#f1cb5c", .05)
        a.rect(-.72, .5, .6, .3, r); [a.rect(-.74 + i * .13, .42, .08, .1, r) for i in range(5)]; a.rect(-.5, .3, .16, .3, r); a.poly([(-.54, .3), (-.42, .14), (-.3, .3)], r); a.rect(-.46, .62, .1, .18, y)   # a citadel
        a.text(.36, .33, "كبريت", "Lalezar", .26, r); a.text(.36, .57, "القلعة", "Rakkas", .34, "#1b1b1b", maxw=.75); a.text(.36, .82, "EL-QAL'A SAFETY MATCHES", "Oswald", .075, r, maxw=.78)
    def strike(a):
        a.rect(-a.w / 2, .06, a.w, .88, "#4a2a25"); rr = random.Random(5)
        for i in range(700): u, v = rr.uniform(-a.w / 2, a.w / 2), rr.uniform(.08, .92); a.oval(u, v, .012, .012, rr.choice(["#3a201c", "#5c3a33", "#2c1815"]))
    def tray(a): a.rect(-a.w * .4, .16, a.w * .8, .68, "#d8c39a"); a.text(0, .5, "٤٥ عود", "ReadexPro", .22, r)
    return box_faces(L, y, strike, tray, top, top)
def soap(L):
    g, p = "#cfe3d2", "#c44b78"
    def big(a):
        a.rect(-a.w / 2, 0, a.w, 1, "#e6efe0"); a.oval(0, .5, a.w * .46, .44, g); a.oval(0, .5, a.w * .44, .41, "#f7f4e8")
        for q in (-1, 1):
            for i in range(5): t = i / 5 * math.tau; a.oval(q * a.w * .36 + .07 * math.cos(t), .5 + .07 * math.sin(t), .05, .05, "#fff"); a.oval(q * a.w * .36, .5, .03, .03, "#e9b93a")
        a.text(0, .36, "نسمة هانم", "Lemonada", .24, p, maxw=a.w * .56); a.text(0, .6, "Nesma Hanem", "Lobster", .16, "#2f7a58"); a.text(0, .78, "صابون تواليت بالياسمين", "ReadexPro", .07, "#555")
    def edge(a): a.rect(-a.w / 2, .0, a.w, 1, g); a.text(0, .5, "نسمة هانم  ·  ١٢٥ جم", "ReadexPro", .3, p, maxw=a.w * .85)
    return box_faces(L, g, edge, edge, big, big)
def bulb(L):
    b, y = "#1f3f86", "#f4c62f"
    def front(a):
        a.rect(-a.w / 2, 0, a.w, 1, b); a.rays(0, .42, .5, 28, "#2f56a8", .12); a.rect(-a.w / 2, .72, a.w, .28, y)
        a.oval(0, .37, .17, .17, "#fdf3c4"); a.poly([(-.09, .5), (.09, .5), (.06, .58), (-.06, .58)], "#fdf3c4"); a.rect(-.06, .58, .12, .08, "#9aa0a6"); a.line([(-.05, .46), (-.03, .36), (0, .41), (.03, .36), (.05, .46)], "#e07b1a", .01)
        a.text(0, .1, "شعاع", "Lalezar", .16, y); a.text(0, .8, "SHOAA", "BebasNeue", .13, b); a.text(0, .925, "٦٠ وات · ٢٢٠ فولت", "ReadexPro", .055, b, maxw=a.w * .85)
    def side(a): a.rect(-a.w / 2, 0, a.w, 1, y); a.rect(-a.w / 2, .72, a.w, .28, b); a.text(0, .36, "60W", "BebasNeue", .3, b); a.text(0, .85, "شعاع", "Lalezar", .16, y); a.small(0, .56, a.w * .8, ["ضوء دافي", "عمر ١٠٠٠ ساعة"], .055, b)
    def top(a): a.rect(-a.w / 2, 0, a.w, 1, y); a.text(0, .5, "60", "BebasNeue", .5, b)
    return box_faces(L, b, front, side, top, top)
def detergent(L):
    c1, c2 = "#0e6fae", "#f3d322"
    def front(a):
        a.rect(-a.w / 2, 0, a.w, 1, c1); a.rays(0, .4, .75, 26, "#2a8fcf", .1); a.star(0, .4, .36, c2, 14, .82); a.star(0, .4, .33, "#d62f26", 14, .84)
        a.text(0, .35, "زهزهة", "Lalezar", .25, "#fff", maxw=.6, line="#7c120e", lw=.01, turn=6); a.text(0, .5, "Zahzaha", "Lobster", .1, c2, turn=6)
        for i, (x, y, r) in enumerate([(-.27, .1, .035), (-.2, .16, .022), (.27, .13, .04), (.2, .07, .02), (-.28, .67, .03), (.29, .66, .035)]): a.oval(x, y, r, r, "#bfe3f5"); a.oval(x - r * .3, y - r * .3, r * .3, r * .3, "#fff")
        a.rect(-a.w / 2, .76, a.w, .24, "#fff"); a.text(0, .815, "مسحوق غسيل يدوي", "ReadexPro", .06, c1, maxw=a.w * .9); a.text(0, .88, "نضافة تزغلل العين", "ReemKufi", .055, "#d62f26", maxw=a.w * .9); a.text(0, .95, "500 g · ٥٠٠ جم", "ReadexPro", .045, "#333")
    def side(a): a.rect(-a.w / 2, 0, a.w, 1, c1); a.rect(-a.w / 2, .76, a.w, .24, "#fff"); a.text(0, .16, "زهزهة", "Lalezar", .13, c2, maxw=a.w * .85); a.small(0, .3, a.w * .85, ["كوب لكل غسلة", "للأبيض والألوان", "ينقع ربع ساعة", "يحفظ بعيدا", "عن الأطفال"], .032, "#fff"); a.barcode(-.12, .8, .24, .15)
    def top(a): a.rect(-a.w / 2, 0, a.w, 1, c1); a.text(0, .5, "زهزهة", "Lalezar", .7, c2, maxw=a.w * .6)
    return box_faces(L, c1, front, side, top, top)
def ghee(L):
    y, g = "#e6b93a", "#1e5a33"
    def front(a):
        a.rect(-a.w / 2, 0, a.w, 1, y); a.rect(-a.w / 2 + .03, .05, a.w - .06, .9, y, .02, g, .012); a.oval(0, .36, .24, .22, g); a.oval(0, .36, .225, .205, "#f6e9c6"); a.rays(0, .36, .2, 24, "#f0d58e", .02)
        a.poly([(-.12, .42), (.12, .42), (.09, .52), (-.09, .52)], "#9c5a22"); a.oval(0, .42, .12, .03, "#f3cf55"); a.oval(0, .335, .055, .06, "#c98d5e"); a.poly([(-.08, .37), (-.075, .27), (0, .245), (.075, .27), (.08, .37), (.05, .33), (0, .3), (-.05, .33)], "#a02334")
        a.text(0, .1, "سمن بلدي", "Lalezar", .075, g); a.text(0, .67, "ست الدار", "Rakkas", .17, "#a02334", maxw=a.w * .8, line="#f6e9c6", lw=.008); a.text(0, .79, "SET EL-DAR", "AbrilFatface", .07, g); a.text(0, .87, "NATURAL GHEE · ١٥ كجم", "ReadexPro", .04, g)
    def side(a):
        a.rect(-a.w / 2, 0, a.w, 1, y); a.border(.05, .07, g, y); a.border(.88, .07, g, y); a.text(0, .3, "ست الدار", "Rakkas", .13, g, maxw=a.w * .8); a.small(0, .45, a.w * .75, ["سمن مصفى", "ريحته تجيب الجيران", "يحفظ في مكان جاف"], .036, "#5a3a12"); a.barcode(-.15, .66, .3, .15)
    return box_faces(L, y, front, side, None, None)
def rice(w, h):
    """printed straight on the sack, transparent elsewhere: white paper = no ink"""
    a = Art(w, h, "#ffffff"); g, r = "#1f6b3a", "#b8322a"
    a.oval(0, .42, .4, .27, g); a.oval(0, .42, .375, .25, "#ffffff"); a.text(0, .33, "أرز", "Lalezar", .15, r); a.text(0, .47, "الغيط", "Rakkas", .24, g, maxw=.6)
    for q in (-1, 1):
        for i in range(6): t = i / 7; x = q * (.3 + .1 * t); tea_leaf(a, x, .82 - .16 * t, .035, q * (-.9 + t), g, "#ffffff")
    a.text(0, .74, "EL-GHEIT RICE", "Oswald", .065, r); a.text(0, .86, "٢٥ كجم · 25 KG", "ReadexPro", .06, g); a.band(.02, .02, r); a.band(.96, .02, r); return a.done()
def _mix(a, b, t):
    q = lambda c: [int(c[i:i + 2], 16) for i in (1, 3, 5)]; return "#%02x%02x%02x" % tuple(int(u + (v - u) * t) for u, v in zip(q(a), q(b)))

# ---- the tin robot ----
RB = {"body": "#7f9aa0", "deep": "#33505c", "cream": "#e9dfc6", "gold": "#d9a33a", "red": "#b23a2a", "ink": "#1d2b33"}
def rivets(a, x0, y0, x1, y1, n, r=.012):
    for i in range(n):
        x, y = x0 + (x1 - x0) * i / (n - 1), y0 + (y1 - y0) * i / (n - 1); a.oval(x + r * .3, y + r * .35, r * 1.15, r * 1.15, RB["deep"]); a.oval(x, y, r, r, RB["cream"]); a.oval(x - r * .25, y - r * .3, r * .45, r * .45, "#ffffff")
def frame(a, m=.035):
    a.rect(-a.w / 2 + m, m, a.w - 2 * m, 1 - 2 * m, None, .04, RB["deep"], .012); a.rect(-a.w / 2 + m + .018, m + .018, a.w - 2 * m - .036, 1 - 2 * m - .036, None, .03, RB["cream"], .005)
def dial(a, x, y, r, needle, labels="0 25 50 75 100"):
    a.oval(x, y, r * 1.14, r * 1.14, RB["ink"]); a.oval(x, y, r * 1.06, r * 1.06, RB["gold"]); a.oval(x, y, r * .95, r * .95, RB["cream"])
    for i in range(21):
        t = math.radians(150 + i * 12); k = .74 if i % 5 == 0 else .82; a.line([(x + r * k * math.cos(t), y + r * k * math.sin(t)), (x + r * .9 * math.cos(t), y + r * .9 * math.sin(t))], RB["red"] if i > 15 else RB["ink"], .028 * r if i % 5 else .05 * r)
    for i, q in enumerate(labels.split()): t = math.radians(150 + i * 60); a.text(x + r * .56 * math.cos(t), y + r * .56 * math.sin(t), q, "Oswald", r * .2, RB["ink"])
    t = math.radians(needle); a.line([(x - r * .16 * math.cos(t), y - r * .16 * math.sin(t)), (x + r * .72 * math.cos(t), y + r * .72 * math.sin(t))], RB["red"], r * .055); a.oval(x, y, r * .1, r * .1, RB["ink"])
def robot(L):
    W = lambda k: L[k][2:]; out = {}
    a = Art(*W("front"), RB["body"]); frame(a); a.band(.80, .10, RB["gold"]); a.band(.795, .006, RB["ink"]); a.band(.90, .006, RB["ink"])
    for i in range(26): x = -a.w / 2 + (i + .1) * a.w / 25; a.poly([(x, .806), (x + .022, .806), (x - .010, .896), (x - .032, .896)], RB["ink"])
    rivets(a, -a.w / 2 + .07, .085, a.w / 2 - .07, .085, 9); rivets(a, -a.w / 2 + .07, .745, a.w / 2 - .07, .745, 9); out["front"] = a.done()
    a = Art(*W("back"), RB["body"]); frame(a); rivets(a, -a.w / 2 + .07, .085, a.w / 2 - .07, .085, 9); a.oval(0, .42, .25, .25, RB["deep"]); a.oval(0, .42, .235, .235, RB["cream"])
    for i in range(3):      # which way to wind it
        t0 = math.radians(i * 120 - 80); pts = [(.18 * math.cos(t0 + j * .11), .42 + .18 * math.sin(t0 + j * .11)) for j in range(13)]; a.line(pts, RB["red"], .026); e = t0 + 13.4 * .11; a.poly([(.18 * math.cos(e + .16), .42 + .18 * math.sin(e + .16)), (.135 * math.cos(e - .12), .42 + .135 * math.sin(e - .12)), (.225 * math.cos(e - .12), .42 + .225 * math.sin(e - .12))], RB["red"])
    a.text(0, .75, "دوّر المفتاح", "Lalezar", .11, RB["cream"], RB["ink"], .008); a.text(0, .865, "صُنع في مصر", "Lalezar", .055, RB["ink"]); a.text(0, .925, "MADE IN EGYPT", "Oswald", .04, RB["ink"]); out["back"] = a.done()
    a = Art(*W("right"), RB["body"]); frame(a)
    for i in range(6): a.rect(-.24, .18 + i * .062, .48, .030, RB["ink"], .014); a.rect(-.24, .186 + i * .062, .48, .010, RB["deep"], .005)
    a.oval(0, .72, .09, .09, RB["ink"]); a.oval(0, .72, .078, .078, RB["gold"]); a.text(0, .72, "٧", "Lalezar", .12, RB["ink"]); rivets(a, -.29, .085, .29, .085, 6); rivets(a, -.29, .90, .29, .90, 6); out["right"] = a.done()
    a = Art(*W("face"), RB["body"]); frame(a, .05); a.rect(-.50, .16, 1.0, .40, RB["deep"], .16, RB["ink"], .014)
    a.rect(-.34, .70, .68, .15, RB["ink"], .03)
    for i in range(9): a.rect(-.315 + i * .0715, .72, .052, .11, RB["cream"], .008); a.rect(-.315 + i * .0715, .77, .052, .008, RB["ink"])
    rivets(a, -a.w / 2 + .09, .10, a.w / 2 - .09, .10, 7, .016); out["face"] = a.done()
    a = Art(*W("nape"), RB["body"]); frame(a, .05); a.text(0, .45, "أبو زمبلك", "Lalezar", .24, RB["cream"], RB["ink"], .012); a.text(0, .70, "ABU ZOMBOLOK", "Oswald", .10, RB["ink"]); rivets(a, -a.w / 2 + .09, .10, a.w / 2 - .09, .10, 7, .016); out["nape"] = a.done()
    a = Art(*W("cheek"), RB["body"]); frame(a, .05); a.oval(0, .5, .26, .26, RB["ink"]); a.oval(0, .5, .24, .24, RB["gold"]); a.rays(0, .5, .22, 12, RB["red"], .07); out["cheek"] = a.done()
    a = Art(*W("top"), RB["body"]); frame(a, .05); rivets(a, -a.w / 2 + .1, .1, a.w / 2 - .1, .1, 9, .014); rivets(a, -a.w / 2 + .1, .9, a.w / 2 - .1, .9, 9, .014); out["top"] = a.done()
    a = Art(*W("limb"), RB["body"])
    for y, h, c in ((0, .08, "deep"), (.08, .02, "cream"), (.34, .05, "gold"), (.39, .012, "ink"), (.62, .05, "gold"), (.67, .012, "ink"), (.9, .02, "cream"), (.92, .08, "deep")): a.band(y, h, RB[c])
    rivets(a, -a.w / 2 + .06, .21, a.w / 2 - .06, .21, 11, .022); rivets(a, -a.w / 2 + .06, .8, a.w / 2 - .06, .8, 11, .022); out["limb"] = a.done()
    a = Art(*W("gun"), "#8c2a20"); a.band(0, .05, RB["gold"]); a.band(.95, .05, RB["gold"]); a.text(0, .3, "نبلة", "Lalezar", .16, RB["cream"], RB["ink"], .008); a.star(0, .55, .13, RB["gold"], 8, .55); a.text(0, .76, "No. 7", "Lobster", .1, RB["cream"]); out["gun"] = a.done()
    a = Art(*W("plain"), "#f4f1ea"); out["plain"] = a.done()
    a = Art(*W("chest"), "#f4f1ea"); a.rect(-a.w / 2 + .03, .03, a.w - .06, .94, None, .05, "#8d8a86", .016); dial(a, -.30, .40, .235, 262); dial(a, .32, .33, .16, 205, "0 1 2 3 4")
    for i in range(4): a.oval(.14 + i * .125, .64, .042, .042, "#403d3a"); a.oval(.14 + i * .125, .64, .031, .031, ["#c8b06a", "#a33a2c", "#5d7f55", "#c8b06a"][i])
    a.rect(-.58, .76, 1.16, .13, "#403d3a", .03)
    for i in range(23): a.line([(-.545 + i * .0495, .78), (-.545 + i * .0495, .87)], "#d8d3c8", .007)
    out["chest"] = a.done(); return out
