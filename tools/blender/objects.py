"""The 32 kinds of things a player can become, 24 on each map. objects.py [names]  writes build/glb/{pc,phone}/<kind>.glb"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from kit import *; sys.path.insert(0, ROOT + "/tools/objects"); import spec
L = spec.LAYOUT; S = spec.SIZE
def seg(q, hi, lo): return hi if q == "pc" else lo
def can(q):
    r, h = S["can"]; n = seg(q, 56, 20); w = r * .78; k = seg(q, 4, 2)
    o = lathe("can", [("bottom", [(0, .07), (r * .55, .05), (r * .7, .0)]), ("strip", arc(r * .74, .02, .02, -90, 0, 2) + [(r - .02, .07)]), ("wrap", [(r - .02, .07)] + arc(r - .03, .12, .03, -20, 0, 2) + [(r, .5), (r, h - .2)] + arc(r - .05, h - .2, .05, 10, 60, k) + [(w, h - .05)]), ("strip", [(w, h - .05), (w + .015, h - .035)] + arc(w + .005, h - .015, .015, 0, 180, k) + [(w - .02, h - .05)]), ("top", [(w - .02, h - .05), (w - .05, h - .055), (w - .07, h - .04), (0, h - .04)])], L["can"], n, z0=0, z1=h, cap=r, wobble=.006)
    tab = tube("tab", [(.0 + .055 * math.cos(a), .07 + .085 * math.sin(a), h - .028) for a in [i / 10 * math.tau for i in range(10)]], .012, seg(q, 6, 3), "can", L["can"]["strip"], True); return join([o, tab], "can")
def bottle_parts(k): 
    r, h = S["soda_bottle"]; c = .135
    return [("bottom", [(0, .06), (r * .6, .03), (r * .8, 0)]), ("wrap", [(r * .8, 0)] + arc(r - .06, .06, .06, -80, 0, k) + [(r, .55), (r * .955, .8), (r * .955, 1.15), (r, 1.4)] + [(r * .97, 1.52), (r * .84, 1.68), (r * .62, 1.86), (r * .47, 2.02), (r * .42, 2.2)] + [(c, h - .13)]), ("strip", [(c, h - .13), (c + .035, h - .125), (c + .036, h - .1), (c + .02, h - .03)] + arc(c - .01, h - .03, .03, 0, 90, 2)), ("top", [(c - .01, h), (c * .6, h + .002), (0, h + .002)])]
def few_parts():
    r, h = S["soda_bottle"]; c = .135; return [("wrap", [(r * .85, 0), (r, .4), (r, 1.4), (r * .62, 1.86), (c, h - .13)]), ("strip", [(c + .035, h - .125), (c + .02, h - .01)]), ("top", [(c + .02, h - .01), (0, h)])]
def soda_bottle(q, n=None, m="soda_bottle"):
    h = S["soda_bottle"][1]; o = lathe("soda_bottle", few_parts() if n and q != "pc" else bottle_parts(seg(q, 4, 2)), L["soda_bottle"], n or seg(q, 48, 16), m, 0, h, cap=.31, smooth=60)
    if not n and q == "pc":       # the crimped edge of the crown cap
        for v in o.data.vertices:
            x, y, z = v.co; r = math.hypot(x, y)
            if h - .127 < z < h - .09 and r > .15: a = math.atan2(y, x); k = 1 + .06 * math.cos(a * 21); v.co.x *= k; v.co.y *= k
    return o
def tuna_tin(q):
    r, h = S["tuna_tin"]; k = seg(q, 4, 2); e = .022
    o = lathe("tuna_tin", [("bottom", [(0, .03), (r * .86, .03), (r * .92, .01)]), ("strip", arc(r - e, e, e, -110, 60, k)), ("wrap", [(r - .02, .05), (r - .01, .07), (r - .01, h - .07), (r - .02, h - .05)]), ("strip", arc(r - e, h - e, e, -60, 110, k)), ("top", [(r * .92, h - .03), (r * .9, h - .05), (r * .3, h - .045), (0, h - .045)])], L["tuna_tin"], seg(q, 64, 24), z0=0, z1=h, cap=r, wobble=.006)
    ring = tube("ring", [(.1 * math.cos(a), .24 + .13 * math.sin(a), h - .025) for a in [i / 12 * math.tau for i in range(12)]], .016, seg(q, 6, 3), "tuna_tin", L["tuna_tin"]["strip"], True); return join([o, ring], "tuna_tin")
def tea_glass(q):
    r, h = S["tea_glass"]; n = seg(q, 48, 20); st = {"strip": [0, 0, 2048, 512], "wrap": [0, 0, 2048, 1024], "top": [0, 1024, 1000, 1000], "bottom": [1024, 1024, 1000, 1000]}
    out = [(r * .72, 0), (r * .78, .03), (r * .8, .2), (r * .84, .45), (r * .95, .8), (r, h)]; inn = [(x - .03, z) for x, z in out[2:]]
    g = lathe("glass", [("bottom", [(0, .0), (r * .72, 0)]), ("wrap", out + arc(r - .015, h, .015, 0, 180, 2) + inn[::-1] + [(r * .7, .12)]), ("bottom", [(r * .7, .12), (0, .1)])], st, n, "glass_clear", 0, h, r, 60)
    t = lathe("tea", [("bottom", [(0, .105), (r * .69, .125)]), ("wrap", [(r * .69, .125), (r * .8 - .034, .2), (r * .84 - .034, .45), (r * .91 - .034, .7)]), ("top", [(r * .91 - .034, .7), (r * .84, .69), (0, .69)])], st, n, "tea", 0, h, r, 60); return join([t, g], "tea_glass")
def biscuit_tin(q):
    r, h = S["biscuit_tin"]; k = seg(q, 4, 2); z = h * .62; R = r + .025; Q = L["biscuit_tin"]
    return lathe("biscuit_tin", [("bottom", [(0, .03), (r * .93, .03), (r * .95, 0)]), ("strip", arc(r - .03, .03, .03, -90, 0, k)), ("wrap", [(r, .03), (r, z)]), ("strip", [(r, z), (R, z - .01)] + arc(R, z + .012, .02, -80, 80, k)), ("wrap", [(R, z + .035), (R, h - .06)]), ("strip", arc(R - .06, h - .06, .06, 0, 90, k)), ("top", [(R - .06, h), (r * .92, h), (r * .89, h - .03), (r * .8, h - .03), (r * .77, h - .005), (0, h)])], Q, seg(q, 80, 28), z0=0, z1=h, cap=R, wobble=.004)
def sweets_jar(q):
    r, h = S["sweets_jar"]; n = seg(q, 56, 20); Q = L["sweets_jar"]; g0 = [(r * .9, 0)] + arc(r - .07, .07, .07, -80, 0, 3) + [(r, 1.35)] + arc(r - .28, 1.35, .28, 0, 60, 4) + [(r * .74, 1.68), (r * .74, 1.78)]
    glass = lathe("glass", [("bottom", [(0, .03), (r * .8, .02), (r * .9, 0)]), ("wrap", g0)], Q, n, "glass_clear", 0, h, r, 60)
    lid = lathe("lid", [("strip", [(r * .7, 1.7), (r * .82, 1.7), (r * .83, 1.72), (r * .83, 1.98)]), ("strip", arc(r * .79, 1.98, r * .04, 0, 90, 3)), ("top", [(r * .79, h - .04), (r * .7, h - .05), (r * .66, h - .035), (0, h - .02)])], Q, n, "sweets_jar", 0, h, r, 40)
    R = random.Random(4); cs = [(.8, .1, .12), (.95, .55, .08), (.93, .8, .15), (.2, .55, .25), (.9, .35, .55), (.93, .9, .85)]; b = bpy.data.meshes.new("c"); V, F, U, C = [], [], [], []; ball = bmesh.new(); bmesh.ops.create_icosphere(ball, subdivisions=2 if q == "pc" else 1, radius=1); bv = [v.co.copy() for v in ball.verts]; bf = [[v.index for v in f.verts] for f in ball.faces]; ball.free()
    z = .13; s = .125 if q == "pc" else .165; layers = 0
    while z < 1.42:
        rr = r - .035 - s if z < 1.3 else r - .035 - s - (z - 1.3) * .5; m = int(math.tau * rr / (s * 1.86)); ph = R.random()
        spots = [(rr, (i + ph) / m * math.tau) for i in range(m)]
        if z > 1.42 - s * 1.4: spots += [(rr * k, a + k) for k in (.66, .33) for a in [i / max(3, int(m * k)) * math.tau for i in range(max(3, int(m * k)))]] + [(0, 0)]
        for d, a in spots:
            c = R.choice(cs); base = len(V); e = Vector((R.random(), R.random(), R.random())) * .03; rot = Matrix.Rotation(R.random() * 3, 3, Vector((R.random(), R.random(), 1)))
            V += [rot @ Vector((v.x * s, v.y * s, v.z * s * .82)) + Vector((d * math.cos(a), d * math.sin(a), z)) + e - Vector((.015, .015, .015)) for v in bv]
            for f in bf: F.append([base + i for i in f]); U += [(bv[i].x * .1 + .3, bv[i].y * .1 + .3) for i in f]; C += [(*c, 1)] * 3
        z += s * 1.5
    candy = obj("candy", V, F, U, ["candy"], None, 180, C)
    for o in (glass, lid): a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); a.data.foreach_set("color", [1.] * 4 * len(o.data.loops))
    return join([candy, lid, glass], "sweets_jar")
def coffee_pot(q):
    r, h = S["coffee_pot"]; Q = L["coffee_pot"]; n = seg(q, 64, 24); out = [(r * .8, 0)] + arc(r * .9, .1, .06, -80, 0, 2) + [(r, .3), (r * .97, .55), (r * .82, .85), (r * .68, 1.05), (r * .66, 1.15), (r * .74, 1.28), (r * .8, h)]
    o = lathe("coffee_pot", [("bottom", [(0, .0), (r * .8, 0)]), ("wrap", out), ("strip", arc(r * .8 - .015, h, .015, 0, 180, 3)), ("wrap", [(r * .77, h), (r * .7, 1.27), (r * .63, 1.13), (r * .79, .85), (r * .9, .5)]), ("bottom", [(r * .9, .5), (0, .45)])], Q, n, z0=0, z1=h, cap=r, smooth=50)
    for v in o.data.vertices:      # the lip for pouring
        x, y, z = v.co
        if z > 1.05: a = math.atan2(y, x) - math.pi / 2; k = math.exp(-(a / .28) ** 2) * (z - 1.05) / .3; v.co.x *= 1 + .22 * k; v.co.y *= 1 + .22 * k; v.co.z += .05 * k
    hnd = tube("handle", [(r * .66, 0, 1.12), (r * .9, 0, 1.16), (r * 1.3, 0, 1.3), (r * 2.0, 0, 1.55), (r * 2.9, 0, 1.86), (r * 3.0, 0, 1.89)], [.05, .05, .042, .05, .062, .03], seg(q, 12, 6), "coffee_pot", Q["strip"]); plate = move(box("p", .05, .2, .24, None, .015, 1, "coffee_pot", uv_scale=8), r * .69, 0, 1.0)
    return ground(join([o, hnd, plate], "coffee_pot"), False)
def printed(name, q, bevel, sub, bulge, crumple, seed=1): w, d, h = S[name]; return box(name, w, d, h, L[name], bevel, seg(q, 3, 1), name, seg(q, sub, max(0, sub // 3)), bulge, crumple, seed)
def tea_box(q): return printed("tea_box", q, .02, 7, .035, .012, 3)
def matchbox(q):
    w, d, h = S["matchbox"]; o = printed("matchbox", q, .015, 5, .05, .006, 5); t = box("tray", w * .99, d * .9, h * .8, L["matchbox"], .01, 1, "matchbox"); move(t, .09, .0, h * .09); return join([o, t], "matchbox")
def soap_bar(q): return printed("soap_bar", q, .07, 7, .09, .012, 7)
def bulb_box(q): return printed("bulb_box", q, .015, 5, .02, .012, 9)
def detergent_box(q): return printed("detergent_box", q, .025, 9, .06, .018, 11)
def tea_tin(q):
    w, d, h = S["tea_tin"]; Q = L["tea_tin"]; o = box("tea_tin", w, d, h * .84, dict(Q, **{k: [Q[k][0], Q[k][1] + int(Q[k][3] * .16), Q[k][2], int(Q[k][3] * .84)] for k in ("front", "right", "back", "left")}), .09, seg(q, 4, 2), "tea_tin", seg(q, 4, 0), .012, .006, 2)
    k = 1.03; lid = box("lid", w * k, d * k, h * .17, dict(Q, **{f: [Q[f][0], Q[f][1], Q[f][2], int(Q[f][3] * .17)] for f in ("front", "right", "back", "left")}), .085, seg(q, 4, 2), "tea_tin", 0); move(lid, 0, 0, h * .83); return join([o, lid], "tea_tin")
def oil_tin(q):
    w, d, h = S["oil_tin"]; Q = L["oil_tin"]; o = box("oil_tin", w, d, h, Q, .16, seg(q, 5, 2), "oil_tin", seg(q, 12, 2), .012, .02, 4)
    bare = [Q["bottom"][0] + Q["bottom"][2] + 30, Q["top"][1] + 20, 500, 60]
    rim = [tube("rim", [(sx * (w / 2 - .1), sy * (d / 2 - .1), z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))], .035, 5, "oil_tin", bare, True) for z in (h + .0, .035)]
    hd = tube("hd", [(-.55, 0, h - .02), (-.52, 0, h + .16), (-.35, 0, h + .27), (.35, 0, h + .27), (.52, 0, h + .16), (.55, 0, h - .02)], .045, seg(q, 10, 5), "oil_tin", bare); capo = lathe("cap", [("strip", [(.24, 0), (.24, .12)] + arc(.21, .12, .03, 0, 90, 2) + [(0, .15)])], {"strip": bare}, seg(q, 28, 12), "oil_tin", smooth=35); move(capo, .72, -.72, h - .005); return join([o, hd, capo] + rim, "oil_tin")
def paint_bucket(q):
    r, h = S["paint_bucket"]; Q = L["paint_bucket"]; b = r * .88; k = seg(q, 4, 2); f = lambda z: b + (r - b) * z / h
    o = lathe("paint_bucket", [("bottom", [(0, .06), (b * .93, .06), (b * .95, 0)]), ("strip", arc(b - .02, .03, .03, -90, 20, k)), ("wrap", [(f(.06), .06), (f(h * .5), h * .5), (f(h * .84), h * .84)] + [(f(h * .86) + .035, h * .86), (f(h * .88) + .035, h * .88), (f(h * .9), h * .9), (f(h * .96), h * .96)]), ("strip", [(f(h * .96), h * .96)] + arc(r, h - .05, .055, -60, 110, k)), ("top", [(r * .97, h), (r * .93, h - .1), (r * .85, h - .1), (r * .82, h - .06), (0, h - .05)])], Q, seg(q, 72, 26), z0=0, z1=h, cap=r, wobble=.008)
    wire = tube("wire", [(math.cos(a) * (r + .06), -math.sin(a) * 1.05 - .1, h * .87 - math.sin(a) * .55) for a in [i / 16 * math.pi for i in range(17)]], .03, seg(q, 8, 4), "paint_bucket", Q["strip"]); ears = [move(lathe("ear", [("strip", [(.13, 0), (.12, .05), (0, .06)])], Q, seg(q, 16, 8), "paint_bucket"), s * (r + .0), 0, h * .87, ry=s * math.pi / 2) for s in (-1, 1)]; return ground(join([o, wire] + ears, "paint_bucket"), False)
def rice_sack(q):
    w, d, h = S["rice_sack"]; Q = L["rice_sack"]; N, M = seg(q, 96, 28), seg(q, 64, 18); V, F, U = [], [], []; neck = .84
    def ring(t):
        z = t * h; e = .32 if t < .75 else .32 + (t - .75) * 1.6                 # squareness, then round at the neck
        base = min(1, .80 + t * 3) if t < .07 else 1; full = 1 + .05 * math.sin(t * math.pi); k = base * full
        if t > .66: u = min(1, (t - .66) / (neck - .66)); k *= 1 - .80 * (u * u * (3 - 2 * u))
        if t > neck: k = .23 + (t - neck) / (1 - neck) * .30
        return z, k, e
    def point(i, t):
        a = i / N * math.tau; z, k, e = ring(t); c, s = math.cos(a), math.sin(a); p = 1 / ((abs(c) ** (2 / e) + abs(s) ** (2 / e)) ** (e / 2)) if e < 1 else 1
        x, y = c * p * w / 2 * k, s * p * d / 2 * k; g = max(0, (t - .5) / .5); fold = math.sin(a * 13 + 2 * math.sin(a * 3)) * .10 * g * (1.6 if t > neck else 1) + math.sin(a * 29 + 1) * .035 * g
        if k < .9: x += c * fold; y += s * fold + s * .10 * (1 - min(1, k * 1.2))
        v = Vector((x, y, z)); n = noise.noise_vector(v * .85) * .11 + noise.noise_vector(v * 2.3) * .035; v += Vector((n.x, n.y, n.z * .5)) * min(1, t * 8)
        v.x += .16 * max(0, t - .7) / .3; return v
    ts = [(j / M) ** .95 for j in range(M + 1)]
    for t in ts:
        for i in range(N + 1): V.append(point(i % N, t))
    # the print sits on the front and the back; round the sides the plain weave goes on
    X0 = Q["front"][0]; span = sum(Q[k][2] for k in ("front", "right", "back", "left")) + 30
    def uv(i, t): x = (i / N + .25 + Q["front"][2] / span / 2) % 1.0001; return ((X0 + x * span) / T, 1 - (Q["front"][1] + (1 - t) * Q["front"][3]) / T)
    for j in range(M):
        for i in range(N):
            F.append([j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i]); a, b = uv(i, 0)[0], uv(i + 1, 0)[0]
            if b < a - .3: b += span / T
            U += [(a, uv(i, ts[j])[1]), (b, uv(i, ts[j])[1]), (b, uv(i, ts[j + 1])[1]), (a, uv(i, ts[j + 1])[1])]
    c = len(V); V.append(Vector((0, 0, .02))); V.append(Vector((.16, 0, h * .93)))
    for i in range(N): F.append([c, i + 1, i]); U += [(.5, .2), (.51, .2), (.5, .21)]; k = M * (N + 1); F.append([k + i, k + i + 1, c + 1]); U += [(.5, .2), (.51, .2), (.5, .21)]
    o = obj("rice_sack", V, F, U, ["rice_sack"], None, 180); weld(o); shade(o, 70); zc = neck * h; rope = [tube("rope", [((.34 * w * .5) * math.cos(a) * .82 + .08, .43 * d * .5 * math.sin(a) + .0, zc + .07 * k + .03 * math.sin(a)) for a in [i / 18 * math.tau for i in range(18)]], .045, seg(q, 6, 4), "rope", None, True) for k in (0, 1)]
    return join([o] + rope, "rice_sack")
def simple_crate():
    """The scanned crate once more for phones, out of 60 bars: a thinned-out scan falls to pieces. Same size, same lattice, same plastic."""
    W, D, H = 2.40, 1.32, 2.66; r = random.Random(3); out = []
    def bar(w, d, h, x, y, z, ry=0., rz=0.):
        a = [int(r.uniform(10, 300)), 1690, 320, 60]; o = box("bar", w, d, h, {k: a for k in ("front", "back", "left", "right", "top", "bottom")}, 0, 1, "plastic_crate_03"); o.data.transform(Matrix.Translation((0, 0, -h / 2))); o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y")); out.append(o)
    for sx in (-1, 1):
        for sy in (-1, 1): bar(.30, .16, H - .1, sx * (W - .15), sy * (D - .09), H / 2)
    for s in (-1, 1):
        bar(2 * W, .16, .30, 0, s * (D - .08), H - .15); bar(2 * W, .14, .42, 0, s * (D - .08), .21); bar(2 * D, .16, .30, s * (W - .08), 0, H - .15, 0, math.pi / 2); bar(2 * D, .14, .42, s * (W - .08), 0, .21, 0, math.pi / 2)
        for k in (-1, 1):
            for i in range(6): bar(2.55, .07, .11, -1.6 + i * .64, s * (D - .08), 1.42, k * .92)
            for i in range(3): bar(2.45, .07, .11, s * (W - .08), -.62 + i * .62, 1.42, k * 1.0, math.pi / 2)
    bar(2 * W - .1, 2 * D - .1, .08, 0, 0, .06); return join(out, "crate")
def bottle_crate(q):
    c = load("plastic_crate_03") if q == "pc" else simple_crate(); bs = []
    for i in range(6):
        for j in range(3):
            b = soda_bottle(q, seg(q, 14, 7)); (random.Random(i * 7 + j).random() < .12) and [0]; move(b, -1.78 + i * .71, -.7 + j * .7, .12, rz=random.Random(i + j * 9).random() * 6); bs.append(b)
    return join([c] + bs, "bottle_crate")
def ph(name, src, target, scale=1., rz=0., weld=False, **k):
    def go(q):
        o = load(src, **k); move(o, s=scale, rz=rz); ground(o); weld and tidy(o); decimate(o, target[0 if q == "pc" else 1]); o.name = o.data.name = name
        for m in o.data.materials:
            if "lass" in m.name: m.name = "glass_clear_" + name if False else "glass_clear"
        return o
    return go
def book(q): return ground(printed("book", q, .02, 0, 0, 0, 2))
def coffee_cup(q):
    """A cup of the good set on its saucer."""
    t = (7000, 1500)[q != "pc"]; o = join([(lambda a: (ground(a), move(a, z=.16))[1])(load("tea_set_01", pick=["cup_small_01"])), load("tea_set_01", pick=["saucer_circular_03"])], "coffee_cup"); tidy(o); decimate(o, t); return ground(o, False)
def photo_frame(q):
    o = ph("photo_frame", "standing_picture_frame_01", (1700, 1100), rz=-math.pi / 2)(q)
    for m in o.data.materials: m.name = "photo_print" if "artwork" in m.name else m.name
    return o
KINDS = {f.__name__: f for f in (can, soda_bottle, tuna_tin, tea_glass, biscuit_tin, sweets_jar, coffee_pot, tea_box, matchbox, soap_bar, bulb_box, detergent_box, tea_tin, oil_tin, paint_bucket, rice_sack, bottle_crate, book, coffee_cup, photo_frame)}
KINDS |= {"alarm_clock": ph("alarm_clock", "alarm_clock_01", (8900, 1900)), "radio": ph("radio", "boombox", (10200, 2300), .47), "kettle": ph("kettle", "vintage_electric_kettle", (12000, 2300), .84), "oil_lantern": ph("oil_lantern", "Lantern_01", (15000, 2600), 1.0), "enamel_pot": ph("enamel_pot", "pot_enamel_01", (9000, 1900)), "cardboard_box": ph("cardboard_box", "cardboard_box_01", (12000, 1900), .9), "wooden_stool": ph("wooden_stool", "wooden_stool_01", (10900, 2300)),
  "candlestick": ph("candlestick", "wooden_candlestick", (7000, 1700), weld=True), "table_clock": ph("table_clock", "mantel_clock_01", (11000, 2200), 1.12), "flower_jug": ph("flower_jug", "jug_01", (5800, 1500)), "suitcase": ph("suitcase", "vintage_suitcase", (7000, 2200), .74, pick=["suitcase_01"]), "pouf": ph("pouf", "Ottoman_01", (4300, 1800), .54)}
if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if a in KINDS] or list(KINDS); info = {}
    for n in want:
        for q in ("pc", "phone"):
            fresh(); o = KINDS[n](q); export(o, f"{ROOT}/build/glb/{q}/{n}.glb"); s = size(o); print("KIND", n, q, tris(o), "size", *["%.2f" % (b - a) for a, b in s], [m.name for m in o.data.materials], flush=True)
