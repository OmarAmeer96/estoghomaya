"""The old Cairo flat on moving day: twelve rooms and what is in them. Written like the drawing: x to the right, z down towards the street,
from 0 to 110 and 0 to 82; at the end everything moves so that the middle of the flat is the middle of the world.
flat.py [pc|phone] [grey]   writes build/glb/<set>/flat.glb and scenes/flat_plan.json (solid shapes, places for objects, rooms, lamps)."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shop as S
from shop import *
SHIFT = (-55., -41.); H = 32.; RM = ["kitchen"]; GREY = False; DRAPED = {}
ROOMS = {"kitchen": (0, 0, 30, 24), "laundry": (32, 0, 42, 24), "bathroom": (44, 0, 60, 24), "kids": (62, 0, 92, 24), "store": (94, 0, 110, 24), "entrance": (0, 26, 28, 42), "family": (30, 26, 74, 42), "lobby": (76, 26, 110, 42),
         "salon": (0, 44, 38, 70), "dining": (40, 44, 72, 70), "bedroom": (74, 44, 110, 70), "balcony": (4, 72, 66, 82)}
# openings between two rooms: from x, from z, to x, to z, bottom, top
DOORS = [("entrance", "kitchen", (8, 24, 16, 26), 0, 21), ("entrance", "salon", (14, 42, 26, 44), 0, 23), ("entrance", "family", (28, 27, 30, 34), 0, 21), ("kitchen", "laundry", (30, 12, 32, 19), 0, 21), ("laundry", "family", (33, 24, 39, 26), 0, 21),
         ("family", "bathroom", (48, 24, 55, 26), 0, 21), ("family", "kids", (64, 24, 71, 26), 0, 21), ("family", "lobby", (74, 34.5, 76, 41), 0, 21), ("family", "dining", (46, 42, 58, 44), 0, 23), ("kids", "lobby", (82, 24, 89, 26), 0, 21), ("store", "lobby", (98, 24, 105, 26), 0, 21),
         ("lobby", "bedroom", (92, 42, 99, 44), 0, 21), ("salon", "dining", (38, 49, 40, 58), 0, 23), ("dining", "bedroom", (72, 62.5, 74, 69), 0, 21), ("salon", "balcony", (14, 70, 24, 72), 0, 23), ("dining", "balcony", (50, 70, 60, 72), 0, 23),
         ("laundry", "bathroom", (42, 8, 44, 14), 14, 20), ("kids", "store", (92, 8, 94, 14), 14, 20)]
# windows and the closed front door: room, side, from, to, bottom, top
WINDOWS = [("kitchen", "back", 9, 19, 14, 24), ("laundry", "back", 34, 40, 14, 23), ("bathroom", "back", 53, 58, 15, 22), ("kids", "back", 73, 81, 11, 23), ("bedroom", "front", 75.5, 84, 7, 23), ("entrance", "left", 29.4, 35.4, 0, 21)]
FLOOR = {"kitchen": "terrazzo", "laundry": "mosaic", "bathroom": "mosaic", "kids": "parquet_dark", "store": "cement", "entrance": "cairo_tiles", "family": "cairo_tiles", "lobby": "cairo_tiles", "salon": "parquet", "dining": "parquet", "bedroom": "parquet", "balcony": "terrazzo"}
UNITS.update({"terrazzo": 18.5, "mosaic": 9, "parquet": 14, "parquet_dark": 14, "cairo_tiles": 8, "wall_tiles": 6, "sheet": 8, "damask": 9, "velvet_rose": 9, "quilt": 7, "quilt_blue": 7, "door_paint": 16, "louvre": 16, "enamel": 10, "iron": 10, "marble": 12, "carpet": 1, "dark_wood": 9, "linen": 6})
def part(o, group):
    if "Col" not in o.data.color_attributes: a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); a.data.foreach_set("color", [0, 0, .5, 1.] * len(o.data.loops))
    PIECES.setdefault(RM[0] + ("" if group in ("floor", "ceiling", "walls") else "_glass" if group == "glass" else "_lamp" if group == "lamp" else "_set"), []).append(o); return o
def spot(x, y, z, yaw, size, tall=5., room=None): PLAN["spots"].append({"at": [round(v, 2) for v in (x, y, z)], "yaw": round(yaw, 3), "size": size, "tall": round(tall, 2), "room": room or RM[0]})
S.part = part; S.spot = spot
bx = lambda x, y, z, w, h, d, m, yaw=0., bevel=.05, hit=False, inset=.12, kind="wood", crumple=0., grain=None: plank("furniture", x, y, z, w, h, d, m, bevel, yaw, hit, grain, 0., inset, kind, crumple)
GLASS = {"vintage_cabinet_01_glass", "vintage_grandfather_clock_01_glass", "electric_stove_glass", "standing_picture_frame_01_glass", "hanging_picture_frame_01_glass", "mantel_clock_01_glass"}
def put(name, x, z, yaw=0., s=1., phone=1500, y=0., pc=None, hit=None, kind="wood", squash=None, rename=None, **k):
    """A scanned piece of furniture. hit: height of its solid shape, False for none, or a list of (x, y, z, w, h, d) in its own directions."""
    if GREY: k = {}
    o = load(name, "2k", **k); move(o, s=s); ground(o)
    if squash: o.data.transform(Matrix.Diagonal((*squash, 1)))
    a = size(o)
    if GREY: bpy.data.objects.remove(o); w, d, h = (q[1] - q[0] for q in a); o = box("g", w, d, h, None, 0, 1, "plaster_plain"); 
    decimate(o, (pc or 40000) if Q == "pc" else phone)
    for m in o.data.materials: m.name = "glass_clear" if m.name in GLASS else (rename or {}).get(m.name, m.name)
    at(o, x, y, z, yaw); part(o, "furniture"); w, d, h = (q[1] - q[0] for q in a)
    if isinstance(hit, list):
        c, n = math.cos(yaw), math.sin(yaw)
        for (u, v, t, sw, sh, sd) in hit: solid(x + u * c + t * n, y + v + sh / 2, z - u * n + t * c, sw, sh, sd, yaw, kind)
    elif hit is not False: solid(x, y + (hit or h) / 2, z, w * .97, hit or h, d * .97, yaw, kind)
    return a
def pbox(x, z, w, d, h, yaw=0., y=0., label=None):
    """A packed box, taped shut: bigger than the one a player can become, so nobody takes it for a hider."""
    o = box("cb", w, d, h, None, .05, 2 if Q == "pc" else 1, "cardboard", 8 if Q == "pc" else 2, .012, .10, R.randrange(99), 10); part(at(o, x, y, z, yaw), "furniture"); solid(x, y + h / 2, z, w, h, d, yaw, "cardboard")
    if not GREY:
        part(at(box("tape", w * 1.004, .52, .03, None, 0, 1, "paper"), x, y + h + .015, z, yaw), "furniture")
        for s in (-1, 1): t = box("tape", .03, .52, h * .34, None, 0, 1, "paper"); move(t, s * (w / 2 + .012), 0, h * .665); part(at(t, x, y, z, yaw), "furniture")
        if label: paper(label, x, y + h * .5, z, 2.6, 1.3, yaw, d / 2 + .06)
PICT = {"nile": (0, 0, 1000, 660), "domes": (1024, 0, 1000, 660), "fields": (0, 680, 1000, 660), "star": (1024, 680, 660, 660), "calendar": (1700, 680, 340, 500), "l_glass": (0, 1360, 660, 330), "l_kitchen": (680, 1360, 660, 330), "l_books": (1360, 1360, 660, 330), "l_salon": (0, 1700, 660, 330), "l_kids": (680, 1700, 660, 330), "clockface": (1360, 1700, 340, 340)}
def paper(n, x, y, z, w, h, yaw=0., out=0.):
    """A flat print: its middle at x, y, z, moved out by "out" along the way it faces."""
    r = PICT[n]; V = [(-w / 2, -out, -h / 2), (w / 2, -out, -h / 2), (w / 2, -out, h / 2), (-w / 2, -out, h / 2)]; o = obj("paper", V, [[0, 1, 2, 3]], [uvrect(r, a, b) for a, b in ((0, 1), (1, 1), (1, 0), (0, 0))], ["flat_pictures"], None, 180)
    if GREY: bpy.data.objects.remove(o); return
    part(at(o, x, y, z, yaw), "papers")
WALLYAW = {"back": 0., "front": math.pi, "left": math.pi / 2, "right": -math.pi / 2}
def on_wall(side, u, off=0.):
    x0, z0, x1, z1 = ROOMS[RM[0]]; return {"back": (u, z0 + off), "front": (u, z1 - off), "left": (x0 + off, u), "right": (x1 - off, u)}[side]
def picture(n, side, u, y, w, h, frame="gold_wood", lean=0.):
    """A framed picture on a wall."""
    x, z = on_wall(side, u, .12); yaw = WALLYAW[side]; t = .5; g = [move(box("f", w + 2 * t, .28, t, None, .06, 2 if Q == "pc" else 1, frame, uv_scale=9, inset=.08), 0, 0, s * (h / 2 + t / 2) - t / 2) for s in (-1, 1)] + [move(box("f", t, .28, h, None, .06, 2 if Q == "pc" else 1, frame, uv_scale=9, inset=.08), s * (w / 2 + t / 2), 0, -h / 2) for s in (-1, 1)]
    part(at(join(g, "frame"), x, y, z, yaw), "furniture"); paper(n, x, y, z, w, h, yaw, .04)
def ghost(side, u, y, w, h, m="wall_ghost"):
    """Where a picture hung for forty years the paint kept its colour."""
    if GREY: return
    x, z = on_wall(side, u, .05); o = obj("ghost", [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)], [[0, 1, 2, 3]], [(0, 0), (w / 10, 0), (w / 10, h / 10), (0, h / 10)], [m], None, 180); part(at(o, x, y, z, WALLYAW[side]), "walls")

# ------------------------------------------------------------------------------- walls, floors, doors
def shell(name):
    RM[0] = name; x0, z0, x1, z1 = ROOMS[name]; holes = {k: [] for k in WALLYAW}
    for a, b, (u0, v0, u1, v1), lo, hi in DOORS:
        if name in (a, b):
            if u1 - u0 > 2.01: holes["front" if abs(v0 - z1) < .1 else "back"].append((u0 - x0, u1 - x0, lo, hi))
            else: holes["right" if abs(u0 - x1) < .1 else "left"].append((v0 - z0, v1 - z0, lo, hi))
    for r, side, a, b, lo, hi in WINDOWS:
        if r == name: o = x0 if side in ("back", "front") else z0; holes[side].append((a - o, b - o, lo, hi))
    w = "wall_" + name; step = 2.2 if Q == "pc" else 4.
    slab("floor", FLOOR[name], x0, x1, z0, z1, 0, step=2.5 if Q == "pc" else 4); slab("ceiling", "plaster_plain", x0, x1, z0, z1, H, -1, step=3 if Q == "pc" else 6, rough=.1)
    wall("walls", w, (x0, z0), (x1, z0), 0, H, (0, 0, 1), holes["back"], step); wall("walls", w, (x0, z0), (x0, z1), 0, H, (1, 0, 0), holes["left"], step); wall("walls", w, (x1, z0), (x1, z1), 0, H, (-1, 0, 0), holes["right"], step)
    if name != "balcony": wall("walls", w, (x0, z1), (x1, z1), 0, H, (0, 0, -1), holes["front"], step)
    # skirting between the doors, and a moulding under the ceiling of the good rooms
    for side, ln in (("back", x1 - x0), ("front", x1 - x0), ("left", z1 - z0), ("right", z1 - z0)):
        if name == "balcony" and side == "front": continue
        cuts = sorted((h[0], h[1]) for h in holes[side] if h[2] == 0); u = 0; runs = []
        for a, b in cuts: runs.append((u, a - .9)); u = b + .9
        runs.append((u, ln)); wide = side in ("back", "front"); o = x0 if wide else z0
        for a, b in runs:
            if b - a < .4: continue
            x, z = on_wall(side, o + (a + b) / 2, .1); m = "marble" if name in ("kitchen", "laundry", "bathroom", "balcony", "entrance", "family", "lobby") else "dark_wood"; bx(x, 0, z, b - a if wide else .22, 1.2, .22 if wide else b - a, m)
        if name in ("salon", "dining", "family", "bedroom", "entrance", "lobby"):
            for y, t in ((H - .8, 1.1), (H - 1.5, .6)): x, z = on_wall(side, o + ln / 2, t / 2); bx(x, y, z, ln if wide else t, .8, t if wide else ln, "plaster_plain", bevel=.2, inset=0)
def openings():
    for a, b, (u0, v0, u1, v1), lo, hi in DOORS:
        RM[0] = a; wide = u1 - u0 > 2.01; m = "wall_" + a if lo else "door_paint"
        if wide: lines = [((u0, v0), (u0, v1), (1, 0, 0)), ((u1, v0), (u1, v1), (-1, 0, 0))]
        else: lines = [((u0, v0), (u1, v0), (0, 0, 1)), ((u0, v1), (u1, v1), (0, 0, -1))]
        for p, q, n in lines: wall("walls", m, p, q, lo, hi, n, rough=0)
        slab("walls", m, u0, u1, v0, v1, hi, -1); slab("floor", "marble" if not lo else "plaster_plain", u0, u1, v0, v1, lo + .001)
        if lo: solid((u0 + u1) / 2, lo / 2, (v0 + v1) / 2, u1 - u0, lo, v1 - v0, kind="wall")
        solid((u0 + u1) / 2, (hi + H) / 2, (v0 + v1) / 2, u1 - u0, H - hi, v1 - v0, kind="wall")
        for side, r in ((0, a), (1, b)):          # the frame on both sides
            RM[0] = r; t = .3; f = .9
            if wide: z = (v0 - t / 2 if side_of(r, v0, 1) else v1 + t / 2); [bx(x, lo, z, f, hi - lo + (f if lo == 0 else 0), t, "door_paint", grain="y") for x in (u0 - f / 2 + .1, u1 + f / 2 - .1)]; bx((u0 + u1) / 2, hi - .1, z, u1 - u0 + 1.8, f, t + .06, "door_paint")
            else: x = (u0 - t / 2 if side_of(r, u0, 0) else u1 + t / 2); [bx(x, lo, z, t, hi - lo + (f if lo == 0 else 0), f, "door_paint", grain="y") for z in (v0 - f / 2 + .1, v1 + f / 2 - .1)]; bx(x, hi - .1, (v0 + v1) / 2, t + .06, f, v1 - v0 + 1.8, "door_paint")
            if lo: (bx((u0 + u1) / 2, lo - .6, z, u1 - u0 + 1.8, .6, .9, "door_paint") if wide else bx(x, lo - .6, (v0 + v1) / 2, .9, .6, v1 - v0 + 1.8, "door_paint"))
def side_of(room, v, axis):
    """Is this the room whose far wall is at v?"""
    r = ROOMS[room]; return abs(r[3 if axis else 2] - v) < .1
def leaf(x, z, yaw, w, h, m="door_paint", panels=((.8, 7.4), (8.8, 19.4)), handle=True, room=None):
    """An open door: hinged at x, z, reaching out along yaw (0 is to the right)."""
    if room: RM[0] = room
    t = .42; g = []; seg_ = 2 if Q == "pc" else 1; b = lambda w_, h_, t_, x_, y_: g.append(move(box("d", w_, t_, h_, None, .05, seg_, m, 0, 0, 0, R.randrange(99), UNITS.get(m, 10), 40, 0, .1), x_, 0, y_))
    st = .95; b(st, h, t, st / 2, 0); b(st, h, t, w - st / 2, 0); ys = [0] + [v for p in panels for v in p] + [h]
    for a, c in zip(ys[::2], ys[1::2]): b(w - 2 * st + .04, c - a, t, w / 2, a)
    for lo, hi in panels: b(w - 2 * st, hi - lo, t * .35, w / 2, lo); b(w - 2 * st - .9, hi - lo - .9, t * .7, w / 2, lo + .45)
    if handle and not GREY:
        for s in (-1, 1): g.append(tube("h", [(w - .5, s * t / 2, h * .46), (w - .5, s * (t / 2 + .3), h * .46), (w - 1.3, s * (t / 2 + .34), h * .46)], .07, 8 if Q == "pc" else 5, "brass"))
    part(at(join(g, "leaf"), x, .06, z, yaw), "trim"); c, n = math.cos(yaw), math.sin(yaw); solid(x + c * w / 2, h / 2, z - n * w / 2, w, h, t, yaw)
def louvre(x, z, yaw, w, h, y=0., m="louvre", hit=True):
    """A slatted shutter: hinged at x, z. Between the slats the sun comes through."""
    g = []; t = .34; b = lambda w_, h_, x_, y_: g.append(move(box("s", w_, t, h_, None, .04, 1, m, uv_scale=16, seed=R.randrange(99), inset=.08), x_, 0, y_)); f = .62
    b(f, h, f / 2, 0); b(f, h, w - f / 2, 0)
    for v in (0, h * .47, h - f): b(w - 2 * f + .04, f, w / 2, v)
    pitch = .74 if Q == "pc" else .9; v = f + .25
    while v < h - f - .2:
        if not (h * .47 - .35 < v < h * .47 + f + .1): s = box("sl", w - 2 * f, .09, .66 if Q == "pc" else .8, None, 0, 1, m, uv_scale=16, seed=R.randrange(99)); move(s, 0, 0, -.33 if Q == "pc" else -.4); move(s, w / 2, 0, v, rx=.72); g.append(s)
        v += pitch
    part(at(join(g, "louvre"), x, y, z, yaw), "trim"); c, n = math.cos(yaw), math.sin(yaw); hit and solid(x + c * w / 2, y + h / 2, z - n * w / 2, w, h, t, yaw)
def solids():
    """Everything that is not a room or an opening is wall."""
    keep = [r for r in ROOMS.values()] + [d[2] for d in DOORS]; xs = sorted({-3, 113} | {v for r in keep for v in (r[0], r[2])}); zs = sorted({-3, 72, 82} | {v for r in keep for v in (r[1], r[3])}); full = lambda x, z: not any(r[0] < x < r[2] and r[1] < z < r[3] for r in keep) and z < 72
    cells = {(i, j): full((xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2) for i in range(len(xs) - 1) for j in range(len(zs) - 1)}; used = set()
    for j in range(len(zs) - 1):
        for i in range(len(xs) - 1):
            if not cells[i, j] or (i, j) in used: continue
            a = i
            while a + 1 < len(xs) - 1 and cells[a + 1, j] and (a + 1, j) not in used: a += 1
            b = j; tall = j
            while tall + 1 < len(zs) - 1 and cells[i, tall + 1] and (i, tall + 1) not in used: tall += 1
            if zs[tall + 1] - zs[j] > xs[a + 1] - xs[i]: a = i; b = tall
            used |= {(p, q) for p in range(i, a + 1) for q in range(j, b + 1)}; solid((xs[i] + xs[a + 1]) / 2, H / 2, (zs[j] + zs[b + 1]) / 2, xs[a + 1] - xs[i], H, zs[b + 1] - zs[j], kind="wall")
    solid(55, -1, 40, 120, 2, 90, kind="floor"); solid(55, H + 1, 40, 120, 2, 90, kind="wall")
    solid(3, H / 2, 78, 2, H, 12, kind="wall"); solid(67, H / 2, 78, 2, H, 12, kind="wall"); solid(35, H / 2 + 4.5, 82.6, 66, H - 9, .8, kind="metal")          # nobody falls off the balcony
def window(room, side, a, b, lo, hi):
    """Frame, bars and glass; the wall is as thick as an old house's."""
    RM[0] = room; yaw = WALLYAW[side]; deep = 2.0; x, z = on_wall(side, (a + b) / 2, 0); w = b - a; n = {"back": (0, -1), "front": (0, 1), "left": (-1, 0), "right": (1, 0)}[side]; wide = side in ("back", "front"); m = "wall_" + room
    for u, s in ((a, 1), (b, -1)):
        p = on_wall(side, u, 0); q = on_wall(side, u, -deep); wall("walls", m, p, q, lo, hi, (s, 0, 0) if wide else (0, 0, s), rough=0)
    p, q = on_wall(side, a, 0), on_wall(side, b, -deep); xs, zs = sorted((p[0], q[0])), sorted((p[1], q[1])); slab("walls", m, *xs, *zs, hi, -1); slab("walls", "marble", *xs, *zs, lo + .001)
    f = .8; fb = lambda u, y, w_, h_, off, t=.3: (lambda c: bx(c[0], y, c[1], w_ if wide else t, h_, t if wide else w_, "door_paint", grain="y" if h_ > w_ else None))(on_wall(side, u, off))
    for u in (a - f / 2 + .1, b + f / 2 - .1): fb(u, lo, f, hi - lo + f, .15)
    fb((a + b) / 2, hi - .1, w + 1.6, f, .18, .36); fb((a + b) / 2, lo - .55, w + 2, .55, .35, .9)
    k = max(2, round(w / 4)); rows = 2 if hi - lo < 11 else 3
    for i in range(k + 1): fb(a + .2 + (w - .4) * i / k, lo, .5 if i in (0, k) else .4, hi - lo, -1.3)
    for j in range(rows + 1): fb((a + b) / 2, lo + (hi - lo - .45) * j / rows, w, .45, -1.3)
    g = box("pane", w, .04, hi - lo, None, 0, 1, "glass_clear", uv_scale=9); c = on_wall(side, (a + b) / 2, -1.3); part(at(g, c[0], lo, c[1], yaw), "glass")
def curtain(side, a, b, top, bottom, m="damask", off=.9, seed=1, gather=.55):
    """Hanging cloth in folds, with a rail over it when drawn aside."""
    if GREY: return
    n = 90 if Q == "pc" else 34; rows = 14 if Q == "pc" else 5; V, F_, U = [], [], []; w = b - a; f = max(3, round(w / .85)); k = UNITS[m]; r = random.Random(seed); ph = r.random() * 9
    for j in range(rows + 1):
        t = j / rows; y = top + (bottom - top) * t; squeeze = 1 - gather * .0 * t
        for i in range(n + 1): u = i / n; q = .30 + .16 * t; V.append((a + w * (u + .012 * math.sin(u * 17 + t * 3 + ph)), y, q * math.sin(u * f * math.tau + ph + .7 * math.sin(t * 2.2 + u * 5)) + .10 * math.sin(u * f * math.pi + t * 4)))
    P = []
    for (u, y, o) in V: x, z = on_wall(side, u, off + o); P.append((x, -z, y))
    for j in range(rows):
        for i in range(n): t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; F_.append([q * (n + 1) + p for p, q in t]); U += [(p / n * w * 1.9 / k, (top - (top - bottom) * q / rows) / k) for p, q in t]
    kk = len(P); P += P; F_ += [[c + kk for c in f_[::-1]] for f_ in F_]; U += [u for i in range(0, len(U), 4) for u in U[i:i + 4][::-1]]; o = obj("curtain", P, F_, U, [m], None, 180); part(o, "cloth"); x, z = on_wall(side, (a + b) / 2, off); solid(x, (top + bottom) / 2, z, *((w, top - bottom, .7) if side in ("back", "front") else (.7, top - bottom, w)), kind="sack")
def rail(side, a, b, y, off=.9):
    p, q = on_wall(side, a, off), on_wall(side, b, off); part(tube("rail", [(p[0], -p[1], y), (q[0], -q[1], y)], .13, 10 if Q == "pc" else 6, "brass"), "trim")
def stairs(steps):
    """Small wall shelves, each one jump over the last: (x, y, z, wall)."""
    for x, y, z, w in steps: bracket(x, y, z, 2.8, 2.8, w)
def drape(key, make, x, z, yaw, w, d, top, keep=6000, phone=1300, n=80, m="sheet", y=0.):
    """A dust sheet falls over a piece of furniture: real cloth, worked out once for both sets."""
    if GREY: return
    if key not in DRAPED:
        under = make(); ob = [under]; under.modifiers.new("c", "COLLISION"); under.collision.thickness_outer = .16; under.collision.cloth_friction = 14
        fl = box("fl", 70, 70, .2, None, 0, 1, "x"); move(fl, z=-.2); fl.modifiers.new("c", "COLLISION"); fl.collision.thickness_outer = .05; ny = max(8, round(n * d / w)); V, F_, U = [], [], []
        for j in range(ny + 1):
            for i in range(n + 1): V.append(((i / n - .5) * w, (j / ny - .5) * d, top + .25 + .06 * noise.noise(Vector((i * .2 + len(key), j * .2, 0)))))
        for j in range(ny):
            for i in range(n): F_.append([j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]); U += [(a * w / 8, b * d / 8) for a, b in ((i / n, j / ny), ((i + 1) / n, j / ny), ((i + 1) / n, (j + 1) / ny), (i / n, (j + 1) / ny))]
        o = obj("sheet", V, F_, U, ["sheet"], None, 180); c = o.modifiers.new("cl", "CLOTH"); s = c.settings; s.quality = 6; s.mass = .35; s.tension_stiffness = s.compression_stiffness = 18; s.shear_stiffness = 6; s.bending_stiffness = .4; s.air_damping = 2.; q = c.collision_settings; q.use_collision = True; q.distance_min = .05; q.collision_quality = 3
        sc = bpy.context.scene; sc.gravity = (0, 0, -30); frames = 45 if top < 15 else 60; c.point_cache.frame_end = frames
        for f in range(1, frames + 1): sc.frame_set(f)
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); DRAPED[key] = ([tuple(v.co) for v in me.vertices], F_, U); sc.frame_set(1); [bpy.data.objects.remove(t) for t in (o, fl, under)]
    V, F_, U = DRAPED[key]; o = obj("sheet", V, F_, U, [m], None, 180); decimate(o, keep if Q == "pc" else phone); kk = len(o.data.vertices); shade(o, 180); part(at(o, x, y, z, yaw), "cloth")
def rolled(x, z, ln, r, yaw=0., y=0., tilt=0., seed=0):
    """A rolled-up carpet, tied with string."""
    n = 26 if Q == "pc" else 12; k = 10 if Q == "pc" else 2; V, F_, U = [], [], []; R0 = random.Random(seed)
    for i in range(k + 1):
        for j in range(n + 1): a = j / n * math.tau; q = r * (1 + .05 * noise.noise(Vector((i * .9 + seed, math.cos(a), math.sin(a))))); V.append(((i / k - .5) * ln, q * math.cos(a), q * math.sin(a) * .94 + r * .94))
    for i in range(k):
        for j in range(n): t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; F_.append([p * (n + 1) + q for p, q in t]); U += [(.02 + .96 * p / k, .1 + .8 * q / n * .6) for p, q in t]
    o = obj("roll", V, F_, U, ["carpet"], None, 180); g = [o]
    if not GREY:
        for s in (-1, 1): sp = [(s * (ln / 2 + .01), (.12 + (r - .15) * t) * math.cos(t * 30), (.12 + (r - .15) * t) * math.sin(t * 30) * .94 + r * .94) for t in [i / (60 if Q == "pc" else 26) for i in range((60 if Q == "pc" else 26) + 1)]]; g.append(tube("end", sp, r * .085, 4, "hessian_380"))
        for u in (-.32, .3): g.append(tube("string", [(u * ln, (r + .05) * math.cos(a), (r + .05) * math.sin(a) * .94 + r * .94) for a in [i / 14 * math.tau for i in range(14)]], .05, 4, "rope", None, True))
    o = join(g, "roll")
    if tilt: o.data.transform(Matrix.Rotation(-tilt, 4, "Y")); lo = min(v.co.z for v in o.data.vertices); move(o, z=-lo)
    part(at(o, x, y, z, yaw), "furniture")
    if not tilt: solid(x, y + r * .94, z, ln, r * 1.88, r * 1.7, yaw, "sack")
def carpet(x, z, w, d, yaw=0., y=.03):
    n = 24 if Q == "pc" else 8; V, F_, U = [], [], []
    for j in range(n + 1):
        for i in range(n + 1): a, b = i / n - .5, j / n - .5; V.append((a * w, b * d, .10 + .06 * noise.noise(Vector((a * 5 + w, b * 5, 1))) + .05 * max(0, noise.noise(Vector((a * 9, b * 2, 4))))))
    for j in range(n):
        for i in range(n): t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; F_.append([q * (n + 1) + p for p, q in t]); U += [(p / n, q / n) for p, q in t]
    o = obj("carpet", V, F_, U, ["carpet"], None, 180); s = move(box("edge", w * 1.012, d * 1.03, .05, None, 0, 1, "hessian_380"), z=-.01); part(at(join([o, s], "carpet"), x, y - .03, z, yaw), "cloth")
def mattress(x, z, w, d, y, h=1.7, yaw=0., m="quilt", sag=.12):
    k = 8 if Q == "pc" else 3; o = box("mt", w, d, h, None, .45, 4 if Q == "pc" else 2, m, k, .10, .10, R.randrange(99), UNITS[m], 180); part(at(o, x, y, z, yaw), "cloth"); solid(x, y + h / 2, z, w, h, d, yaw, "sack")
def pillow(x, y, z, w, d, h, yaw=0., m="linen", tilt=0.):
    o = box("pl", w, d, h, None, h * .42, 4 if Q == "pc" else 2, m, 6 if Q == "pc" else 2, .22, .07, R.randrange(99), UNITS[m], 180); part(at(o, x, y, z, yaw, tilt), "cloth")
def lamp(x, z, y=23., shade_="green_enamel", name=None, energy=1., on=True):
    """A bulb on its cord under a tin shade. Marks where the game puts the light."""
    if on: PLAN["marks"].setdefault("lamps", []).append([RM[0], round(x, 2), round(y - .4, 2), round(z, 2), energy])
    if GREY: return
    part(tube("cord", [(x, -z, H), (x + .02, -z, (H + y) / 2), (x, -z, y + 1.7)], .045, 6 if Q == "pc" else 4, "rubber"), "lamp"); n = 28 if Q == "pc" else 14; st = {"strip": [0, 0, 2048, 300]}
    part(at(lathe("shade", [("strip", [(.16, 1.45), (.2, 1.42), (.25, 1.1), (1.25, .55), (1.3, .5), (1.24, .52), (.24, 1.02), (0, 1.05)])], st, n, shade_, smooth=50), x, y + .35, z), "lamp")
    b = load("lightbulb_01", "2k"); ground(b); move(b, s=1.5, rx=math.pi); ground(b); decimate(b, 4000 if Q == "pc" else 400); part(at(b, x, y - .3, z), "lamp")
    for m in b.data.materials: m.name = {"lightbulb_01_glass": "bulb_glow", "lightbulb_01_base": "lightbulb_01"}.get(m.name, m.name)
# ------------------------------------------------------------------------------- places for objects
def on(x0, z0, x1, z1, y, tall, sizes, yaw=0., turn=.5):
    """Places on a flat top, one behind the other along its longer side, a little out of line."""
    wide = x1 - x0 >= z1 - z0; ln = (x1 - x0) if wide else (z1 - z0); other = (z1 - z0) if wide else (x1 - x0); need = [NEED[s] for s in sizes]; free = ln - sum(need); gaps = [R.random() + .25 for _ in range(len(sizes) + 1)]; u = 0
    for i, s in enumerate(sizes):
        u += gaps[i] * max(0, free) / sum(gaps) + need[i] / 2; slack = max(0, other - need[i]) / 2; v = other / 2 + R.uniform(-slack, slack) * .8; x, z = (x0 + u, z0 + v) if wide else (x0 + v, z0 + u); spot(x, y, z, yaw + R.uniform(-turn, turn), s, tall); u += need[i] / 2
def floor_spots(room, large, medium, small, paths=()):
    """Places on the floor: along walls and furniture and some in the open, never in a doorway or on the way through."""
    RM[0] = room; x0, z0, x1, z1 = ROOMS[room]; rr = random.Random(sum(map(ord, room))); doors = [d[2] for d in DOORS if room in d[:2] and d[3] == 0]; mine = []
    def clear(x, z, r):
        for s in PLAN["solid"]:
            if s["at"][1] - s["size"][1] / 2 > 4.4 or s["kind"] == "floor": continue
            c, n = math.cos(s["yaw"]), math.sin(s["yaw"]); dx, dz = x - s["at"][0], z - s["at"][2]; u, v = dx * c - dz * n, dx * n + dz * c
            if math.hypot(max(0, abs(u) - s["size"][0] / 2), max(0, abs(v) - s["size"][2] / 2)) < r: return False
        return True
    for sz, count, r, apart in ((LARGE, large, 2.3, 5.0), (MEDIUM, round(medium * 1.4), 1.4, 3.2), (SMALL, round(small * 1.7), .8, 2.1)):
        got = tries = 0
        while got < count and tries < 30000:
            tries += 1; x, z = rr.uniform(x0 + r, x1 - r), rr.uniform(z0 + r, z1 - r)
            if any(d[0] - r < x < d[2] + r and d[1] - r - 1.4 < z < d[3] + r + 1.4 for d in doors) or not clear(x, z, r): continue
            if any(math.hypot(x - a, z - b) < (apart + q) / 2 for a, b, q in mine): continue
            if clear(x, z, r + 2.2) and rr.random() < .7: continue                    # most things stand against something
            if any(min(math.hypot(x - a[0], z - a[1]), 99) < 2.6 for a in paths): continue
            near = min((abs(x - x0), math.pi / 2), (abs(x1 - x), -math.pi / 2), (abs(z - z0), 0.), (abs(z1 - z), math.pi)); mine.append((x, z, apart)); spot(x, 0, z, near[1] + rr.uniform(-.5, .5), sz, 9); got += 1
        if got < count: print("   only", got, "of", count, "floor places of size", sz, "in", room)
SM, MD, LG = SMALL, MEDIUM, LARGE

# ------------------------------------------------------------------------------- the rooms
def books(x, z, y, ln, yaw=0., lie=False, n=None):
    """A row of old books that never move, thinner and closer than the one a player can become."""
    if GREY: return
    c, s = math.cos(yaw), math.sin(yaw); u = -ln / 2
    while u < ln / 2 - .3:
        w = R.uniform(.24, .5); h = R.uniform(1.55, 2.3); d = R.uniform(1.2, 1.5); m = R.choice(["leather_red", "leather_green", "leather_brown", "leather_brown"]); o = box("bk", w, d, h, None, .03, 1, m, uv_scale=6, seed=R.randrange(99)); part(at(o, x + (u + w / 2) * c, y, z - (u + w / 2) * s, yaw), "furniture"); u += w + .015
    solid(x, y + 1.1, z, ln, 2.2, 1.4, yaw)
def plates(x, z, y, n, r=1.2):
    if GREY: return
    st = {"strip": [0, 0, 2048, 400]}; g = [move(lathe("pl", [("strip", [(0, .1), (r * .6, .1), (r * .95, .22), (r, .24), (r * .96, .18), (r * .6, .02), (0, .02)])], st, 30 if Q == "pc" else 12, "enamel", smooth=60), z=i * .13) for i in range(n if Q == "pc" else max(2, n // 2))]; part(at(join(g, "plates"), x, y, z), "furniture"); solid(x, y + n * .07, z, r * 1.6, n * .14, r * 1.6, kind="glass")
def fridge_old(x, z, yaw):
    """A round-shouldered fridge from the sixties, its door ajar by nothing: shut and empty."""
    w, d, h = 6.2, 6.0, 15.; g = [move(box("b", w, d - .6, h - .8, None, .7, 5 if Q == "pc" else 2, "enamel", inset=.0), 0, .3, .8), move(box("dr", w - .1, .75, h - 1.4, None, .34, 4 if Q == "pc" else 2, "enamel"), 0, -d / 2 + .38, 1.2), move(box("ft", w - .8, d - 1.4, .9, None, .05, 1, "rubber"), 0, .2, 0), move(box("hl", .3, .36, 2.6, None, .12, 3 if Q == "pc" else 1, "steel"), w / 2 - .8, -d / 2 - .12, 8.3), move(box("bd", 2.2, .08, .5, None, .03, 1, "steel"), -.9, -d / 2 - .01, 12.6)]
    part(at(join(g, "fridge"), x, 0, z, yaw), "furniture"); solid(x, h / 2, z, d if abs(math.sin(yaw)) > .5 else w, h, w if abs(math.sin(yaw)) > .5 else d, kind="metal")
def bath(x, z):
    """A cast-iron bath on four feet, its long side against the wall."""
    n, L, W_, h = 56 if Q == "pc" else 26, 15.6, 6.6, 5.6; prof = [(.70, .55, .9), (.84, .74, 1.3), (.93, .90, 2.6), (.97, .97, 4.6), (1.0, 1.0, 5.3), (1.045, 1.09, 5.42), (1.05, 1.10, 5.55), (1.03, 1.06, 5.62), (.975, .95, 5.5), (.95, .91, 4.6), (.93, .88, 3.3), (.84, .72, 2.6), (.5, .4, 2.36), (0, 0, 2.32)]; V, F_, U = [], [], []
    for i, (a, b, y) in enumerate(prof):
        for j in range(n + 1): t = j / n * math.tau; c, s = math.cos(t), math.sin(t); p = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3); V.append((b * W_ / 2 * c * p, a * L / 2 * s * p, y + (.0 if y < 5 else .35 * max(0, s) ** 3)))
    for i in range(len(prof) - 1):
        for j in range(n): t = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; F_.append([p * (n + 1) + q for p, q in t]); U += [(q / n * 4.4, p * .25) for p, q in t]
    o = obj("bath", V, F_, U, ["enamel"], None, 180); weld(o, 1e-3); shade(o, 60); g = [o]
    for a in (-1, 1):
        for b in (-1, 1): g.append(tube("foot", [(b * 2.0, a * 5.0, 1.6), (b * 2.6, a * 5.4, .9), (b * 2.5, a * 5.4, .35), (b * 2.9, a * 5.6, .12)], [.42, .34, .24, .3], 8 if Q == "pc" else 5, "iron"))
    g.append(tube("tap", [(0, 7.9, 6.4), (0, 7.2, 6.6), (0, 6.6, 6.5), (0, 6.5, 6.1)], .17, 8 if Q == "pc" else 5, "brass")); part(at(join(g, "bath"), x, 0, z), "furniture")
    for a in (-1, 1): solid(x + a * 3.05, 3, z, .7, 5.4, L, kind="metal"); solid(x, 3, z + a * (L / 2 - .3), W_, 5.4, .7, kind="metal")
    solid(x, 2.1, z, W_, .5, L, kind="metal")
def basin(x, z):
    n = 32 if Q == "pc" else 16; st = {"strip": [0, 0, 2048, 600]}; b = lathe("bs", [("strip", [(.8, 0), (.7, .5), (.55, 2.), (.5, 4.5), (.75, 6.0), (1.9, 7.2), (2.45, 8.2), (2.5, 8.42), (2.4, 8.5), (2.2, 8.4), (1.7, 7.7), (.9, 7.25), (0, 7.2)])], st, n, "enamel", smooth=50)
    for v in b.data.vertices:
        if v.co.z > 5: v.co.x *= 1.15; v.co.y *= .92
    g = [b, move(box("bk", 5.4, .7, 2.2, None, .15, 3, "enamel"), 0, 2.1, 7.6)] + [tube("tp", [(s * 1.4, 1.9, 9.2), (s * 1.4, 1.2, 9.5), (s * 1.4, .8, 9.3), (s * 1.4, .75, 9.0)], .12, 8 if Q == "pc" else 5, "brass") for s in (-1, 1)]; part(at(join(g, "basin"), x, 0, z), "furniture"); solid(x, 3.4, z, 1.6, 6.8, 1.6, kind="glass"); solid(x, 7.8, z, 5.4, 1.5, 4.6, kind="glass"); solid(x, 8.9, z - 2.1, 5.4, 1.8, .7, kind="glass")
def toilet(x, z, yaw):
    n = 30 if Q == "pc" else 16; st = {"strip": [0, 0, 2048, 600]}; b = lathe("tl", [("strip", [(1.1, 0), (1.05, .3), (.8, 1.2), (.95, 2.2), (1.55, 3.4), (1.75, 3.9), (1.72, 4.05), (1.3, 4.05), (1.1, 3.6), (.5, 2.4), (0, 2.2)])], st, n, "enamel", smooth=50); [setattr(v.co, "y", v.co.y * 1.25) for v in b.data.vertices]
    g = [b, move(box("st", 3.7, 4.5, .28, None, .13, 2, "dark_wood", inset=.05), 0, -.1, 4.06), move(box("cs", 3.9, 1.7, 3.3, None, .25, 3 if Q == "pc" else 2, "enamel"), 0, 2.4, 9.0), tube("pp", [(0, 2.4, 9.1), (0, 2.4, 3.4), (0, 1.9, 3.0)], .22, 8 if Q == "pc" else 5, "enamel"), tube("ch", [(1.5, 2.1, 9.4), (1.55, 2.05, 6.6)], .04, 4, "brass")]; part(at(join(g, "toilet"), x, 0, z, yaw), "furniture"); solid(x, 2.2, z, 3.6, 4.4, 4.4, yaw, "glass"); solid(x + (0 if abs(math.sin(yaw)) < .5 else -math.copysign(2.4, math.sin(yaw))), 10.6, z - (2.4 if abs(yaw) < .1 else 0), 3.9, 3.3, 1.7, yaw, "glass")
def chair(name, x, z, yaw, y=0., phone=1100):
    painted = name.startswith("painted"); put(name, x, z, yaw, 1, phone if not painted else 700, y, hit=[(0, 0, 0, 4.1, 4.7 if not painted else 4.6, 4.6), (0, 4.6, -2.3, 4.1, 5.0, .6)])
def shelf_wall(x, z, w, d, ys, mat_="painted_planks"):
    for y in ys:
        bx(x, y - .35, z, w, .35, d, mat_, hit=True)
        for s in (-.4, .4):
            wide = w >= d; px, pz = (x + s * w, z) if wide else (x, z + s * d); bx(px, y - 1.3, pz, .25 if wide else d * .8, .95, d * .8 if wide else .25, mat_)
def hanging_cloth(x0, x1, z, y, ln, m, seed):
    """Washing on a line."""
    if GREY: return
    n = 20 if Q == "pc" else 8; k = 10 if Q == "pc" else 4; V, F_, U = [], [], []; w = x1 - x0
    for j in range(k + 1):
        for i in range(n + 1): u, t = i / n, j / k; V.append((x0 + w * u, -(z + (.22 + .35 * t) * math.sin(u * 11 + seed + t) * t + .06 * math.sin(u * 31)), y - .25 * math.sin(u * math.pi) - ln * t))
    for j in range(k):
        for i in range(n): t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; F_.append([q * (n + 1) + p for p, q in t]); U += [(p / n * w / 6, q / k * ln / 6) for p, q in t]
    kk = len(V); V += V; F_ += [[c + kk for c in f[::-1]] for f in F_]; U += [u for i in range(0, len(U), 4) for u in U[i:i + 4][::-1]]; part(obj("wash", V, F_, U, [m], None, 180), "cloth")
def kitchen():
    RM[0] = "kitchen"; x0, x1, h = 2.2, 22.2, 8.7
    for i in range(5): u = x0 + (x1 - x0) * (i + .5) / 5; w = (x1 - x0) / 5; bx(u, 1.0, 5.6, w - .12, h - 1.9, .35, "green_paint", grain="y"); bx(u, 1.7, 5.82, w - 1.3, h - 3.3, .14, "green_paint", grain="y"); bx(u + w * .32, 5.4, 6.0, .22, .9, .3, "brass", bevel=.08)
    bx((x0 + x1) / 2, 0, 3.0, x1 - x0, h - .7, 5.0, "green_paint"); bx((x0 + x1) / 2, h - .6, 3.15, x1 - x0 + .5, .6, 6.2, "marble", bevel=.1); solid((x0 + x1) / 2, h / 2, 3.15, x1 - x0 + .4, h, 6.1)
    bx(13.6, h - .02, 3.4, 5.4, .16, 4.2, "steel", bevel=.06); bx(13.6, h + .15, 3.4, 4.5, .02, 3.3, "rubber", bevel=0); GREY or part(tube("tap", [(13.6, -.4, 11.8), (13.6, -1.6, 12.0), (13.6, -2.2, 11.7), (13.6, -2.3, 11.1)], .17, 8 if Q == "pc" else 5, "brass"), "furniture")
    slab_tiles("back", .1, 29.9, h, 13.4); slab_tiles("right", .1, 11, 0, 13.4)
    put("electric_stove", 25.6, 3.6, 0, 1, 1700, kind="metal"); put("small_lpg_tank", 27.6, 21.4, .4, 1, 1100, kind="metal"); fridge_old(3.4, 11.4, math.pi / 2)
    put("WoodenTable_01", 17.5, 13.6, .03, 1, 900, squash=(.72, .95, 1.36), hit=[(0, 0, -2.4, 12, 7.45, .5), (0, 6.6, 0, 12.6, .85, 6.2)]); chair("painted_wooden_chair_01", 13.6, 17.8, 2.9); chair("painted_wooden_chair_01", 21.6, 17.6, -2.7)
    put("wooden_crate_02", 3.3, 20.6, .04, .62, 1100); put("wooden_crate_02", 3.4, 20.5, -.03, .62, 1100, y=2.83); put("wooden_crate_01", 7.0, 19.6, 1.5, .66, 1100); stairs([(1.5, 9.0, 17.9, "left"), (1.5, 12.2, 15.9, "left")])
    shelf_wall(4.6, 1.5, 7.4, 2.8, (13.2, 17.0)); shelf_wall(24.6, 1.5, 9.2, 2.8, (14.4, 18.2)); plates(23.0, 1.7, 14.4, 9); plates(8.0, 1.7, 13.2, 6, 1.0)
    pbox(24.4, 21.2, 6.2 * .8, 5, 5.6, .12, label="l_kitchen"); lamp(16, 13, 22.5, energy=.8)
    on(2.6, .8, 10.6, 5.6, h, 4.2, [MD, SM, SM]); on(16.8, .8, 22, 5.6, h, 9, [MD, SM]); on(12, 11, 23, 16, 7.45, 9, [SM, MD, SM, SM]); on(.6, 8.6, 6, 14.2, 15, 9, [MD, SM, SM], math.pi / 2); on(1.0, .4, 7.4, 2.8, 13.2, 3.3, [SM, SM, MD]); on(1.0, .4, 8.2, 2.8, 17.0, 9, [MD, SM, SM]); on(24.4, .4, 29, 2.8, 14.4, 3.3, [SM, SM]); on(20.2, .4, 29, 2.8, 18.2, 9, [SM, MD, MD, SM])
    spot(3.3, 5.64, 20.4, .3, MD, 3.2); spot(24.4, 5.6, 21.2, .2, MD, 9); spot(25.6, 8.5, 3.2, .1, MD, 5.5); floor_spots("kitchen", 9, 5, 5)
def slab_tiles(side, a, b, lo, hi):
    """White glazed tiles, a little in front of the plaster, with a rounded edge on top."""
    x, z = on_wall(side, (a + b) / 2, .06); w = b - a; k = UNITS["wall_tiles"]; o = obj("tiles", [(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, 0, hi - lo), (-w / 2, 0, hi - lo)], [[0, 1, 2, 3]], [(0, 0), (w / k, 0), (w / k, (hi - lo) / k), (0, (hi - lo) / k)], ["wall_tiles"], None, 180); part(at(o, x, lo, z, WALLYAW[side]), "walls"); x, z = on_wall(side, (a + b) / 2, .1); wide = side in ("back", "front"); bx(x, hi, z, w if wide else .24, .3, .24 if wide else w, "enamel", bevel=.1, inset=0)
def tiles_round(name, hi):
    """Tiles all round a room, leaving its doors and windows out."""
    x0, z0, x1, z1 = ROOMS[name]
    for side, o, e in (("back", x0, x1), ("front", x0, x1), ("left", z0, z1), ("right", z0, z1)):
        cut = []
        for a, b, (u0, v0, u1, v1), lo, h in DOORS:
            if name not in (a, b) or lo >= hi: continue
            wide = u1 - u0 > 2.01
            if wide and side == ("front" if abs(v0 - z1) < .1 else "back"): cut.append((u0 - 1, u1 + 1))
            if not wide and side == ("right" if abs(u0 - x1) < .1 else "left"): cut.append((v0 - 1, v1 + 1))
        u = o + .02
        for a, b in sorted(cut) + [(e - .02, e)]:
            if a - u > .3: slab_tiles(side, u, a, 1.2, hi)
            u = b
def laundry():
    RM[0] = "laundry"; m = "cement"
    for x in (32.3, 36.9, 41.5): bx(x, 0, 3.1, .7, 6, 5.2, m, bevel=.12, hit=True)
    for z in (.7, 5.6): bx(36.9, 0, z, 9.6, 6, .7, m, bevel=.12, hit=True)
    bx(36.9, 2.6, 3.1, 9.2, .4, 4.6, m, hit=True); GREY or part(tube("tap", [(36.9, 0, 9.3), (36.9, -1.0, 9.4), (36.9, -1.4, 9.1), (36.9, -1.5, 8.5)], .17, 8 if Q == "pc" else 5, "brass"), "furniture"); tiles_round("laundry", 11)
    shelf_wall(40.4, 19.2, 3.0, 8.4, (8.2, 12.2, 16.2)); stairs([(40.5, 9.2, 7.6, "right"), (40.5, 12.4, 10.4, "right")]); put("wooden_broom", 32.9, 21.0, math.pi / 2, 1, 900, hit=False); put("wooden_bucket_02", 39.6, 11.6, .4, .8, 1100, hit=False); solid(39.6, 1.6, 11.6, 3.2, 3.2, 3.2)
    GREY or part(tube("line", [(32, -17, 25), (37, -17.1, 24.2), (42, -17, 25)], .04, 4, "rope"), "furniture"); hanging_cloth(33, 37.2, 17, 24.6, 9, "sheet", 2); hanging_cloth(37.8, 40.9, 17, 24.6, 6.5, "linen", 5); lamp(37, 11.5, 23.5, "white_metal")
    on(39.2, 15.3, 41.8, 23, 8.2, 3.4, [SM, MD], -math.pi / 2); on(39.2, 15.3, 41.8, 23, 12.2, 3.4, [MD, SM], -math.pi / 2); on(39.2, 15.3, 41.8, 23, 16.2, 9, [SM, MD], -math.pi / 2); on(33, 1.4, 41, 5.0, 3.0, 9, [MD, SM], 0); floor_spots("laundry", 3, 3, 3)
def bathroom():
    RM[0] = "bathroom"; tiles_round("bathroom", 13.2); bath(48.0, 8.6); basin(55.5, 2.9); toilet(56.9, 20.0, -math.pi / 2); put("painted_wooden_cabinet", 56.7, 10.8, -math.pi / 2, .95, 1500); stairs([(45.4, 9.0, 18.0, "left"), (45.4, 12.1, 15.2, "left")])
    if not GREY: x, z = on_wall("back", 50.2, .12); picture_mirror("back", 47.8, 18.0, 4.2, 5.4)
    lamp(52, 12, 23.5, "white_metal"); on(54.2, 5.4, 59.2, 16.2, 11.2, 9, [SM, MD, SM, SM], -math.pi / 2); on(45.6, 4, 50.4, 13, 2.36, 9, [MD, LG], .2); shelf_wall(47.8, 1.4, 6.4, 2.6, (10.2,)); on(44.8, .4, 50.8, 2.6, 10.2, 5, [SM, SM, SM]); floor_spots("bathroom", 4, 5, 7)
    shelf_wall(45.5, 21.6, 2.6, 4.2, (4.2,)); on(44.4, 19.8, 46.6, 23.4, 4.2, 4, [SM, SM], math.pi / 2)
def picture_mirror(side, u, y, w, h):
    """An old mirror hung with a cloth: one covers mirrors in a house that is being left."""
    x, z = on_wall(side, u, .15); t = .55; g = [move(box("f", w + 2 * t, .35, t, None, .1, 2, "gold_wood", uv_scale=9), 0, 0, s * (h / 2 + t / 2) - t / 2) for s in (-1, 1)]; part(at(join(g, "frame"), x, y, z, WALLYAW[side]), "furniture"); n = 24 if Q == "pc" else 10; k = 12 if Q == "pc" else 5; V, F_, U = [], [], []; W_ = w + 1.8; Hh = h + 1.6
    for j in range(k + 1):
        for i in range(n + 1): u_, t_ = i / n, j / k; V.append(((u_ - .5) * W_ * (1 + .03 * t_), -.32 - .16 * (1 + math.sin(u_ * 22 + math.sin(u_ * 5) * 2)) * (.3 + t_) - (.12 if 0 < j else 0), h / 2 + t - Hh * t_ - .5 * math.sin(u_ * 9) * t_ * t_ + .1))
    for j in range(k):
        for i in range(n): c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; F_.append([q * (n + 1) + p for p, q in c][::-1]); U += [(p / n * W_ / 8, q / k * Hh / 8) for p, q in c][::-1]
    part(at(obj("cloth", V, F_, U, ["sheet"], None, 180), x, y, z, WALLYAW[side]), "cloth")
def kids():
    RM[0] = "kids"
    for x, m in ((67.0, "quilt"), (87.0, "quilt_blue")): put("old_bed_frame", x, 10.6, math.pi, 1, 3800, hit=False, kind="metal"); mattress(x, 10.4, 8.3, 18.4, 4.25, 1.75, 0, m); solid(x, 6, .9, 9, 12, .6, kind="metal"); solid(x, 4.2, 20.3, 9, 8.4, .6, kind="metal"); 
    pillow(67.0, 5.95, 3.4, 6.4, 3.8, 1.3); put("SchoolDesk_01", 77.2, 3.3, math.pi, 1, 1500); chair("painted_wooden_chair_01", 77.6, 8.6, 2.6)
    s = .78; put("wooden_bookshelf_worn", 76.6, 21.5, math.pi, s, 2200, hit=[(0, 0, -2.0, 10.7, 16.1, .4)] + [(0, v * s - .3, 0, 10.4, .3, 4.4) for v in (1.1, 3.9, 6.7, 9.6, 12.8, 16.6, 20.6)] + [(q * 5.2, 0, 0, .35, 16.1, 4.4) for q in (-1, 1)])
    books(74.2, 21.9, 6.7 * s, 4.2, math.pi); books(78.6, 21.9, 12.8 * s, 4.6, math.pi); books(77.6, 21.9, 3.9 * s, 3.4, math.pi)
    for v, t, ss, a, b in ((1.1, 1.9, [SM, SM, SM], 72, 81.2), (3.9, 1.9, [SM], 73, 75.6), (6.7, 1.9, [SM, SM], 77.2, 81.2), (9.6, 2.3, [SM, MD, SM], 72, 81.2), (12.8, 2.7, [MD], 72.4, 75.8), (16.6, 2.8, [SM, MD, SM], 72, 81.2), (20.6, 9, [MD, SM, MD], 72.2, 81.2)): on(a, 20.0, b, 23.0, v * s, t, ss, math.pi, .3)
    stairs([(90.5, 9.2, 5.6, "right"), (90.5, 12.3, 16.4, "right"), (90.5, 9.2, 18.8, "right")]); picture("star", "left", 9.5, 18.5, 5, 5); ghost("right", 21.5, 19, 4, 5.4, "wall_ghost_kids"); paper("calendar", *[(lambda c: (c[0], 16.5, c[1]))(on_wall("back", 69.6, .05))][0], 3.1, 4.5)
    lamp(77, 13, 23); on(74.3, 1.4, 80.2, 5.2, 8.85, 9, [SM, SM, MD], math.pi); on(63.4, 6, 70.6, 18, 6.0, 5, [MD, LG, SM], 0.); on(83.4, 2.4, 90.6, 18, 6.0, 5, [LG, MD, SM, SM], 0.); rolled(74.5, 15.0, 9, .75, .5, seed=5); floor_spots("kids", 11, 5, 5)
def store():
    RM[0] = "store"; rack = [4.3, 9.2, 14.1, 19.0]
    for z in (5.4, 16.4):
        put("worn_metal_rack", 97.1, z, math.pi / 2, 1, 1400, hit=False)
        for lv, y in enumerate(rack): solid(97.1, y - .15, z, 6, .3, 9.2, kind="metal"); on(94.7 if lv == 3 else 96.2, z - 4.3, 96.9 if lv == 3 else 99.8, z + 4.3, y, (rack + [H])[lv + 1] - y - .5, [[MD, SM, SM], [SM, MD, MD], [MD, SM, SM], [MD, LG]][lv], math.pi / 2)
        for a in (-4.4, 4.4):
            for x in (94.3, 99.9): solid(x, 9.5, z + a, .3, 19, .3, kind="metal")
        on(95, z - 3.8, 99.6, z + 3.8, 0, 3.8, [MD, SM], math.pi / 2)
    ladder(103.0, 7.6, math.pi - .1); pbox(107.0, 3.0, 5.6, 5.6, 6.0, .05, label="l_glass"); pbox(106.9, 3.1, 5.2, 5.0, 4.4, -.12, 6.0); pbox(107.2, 9.2, 5.0, 6.0, 5.4, -.08, label="l_books"); pbox(107.0, 14.6, 5.4, 4.4, 3.4, .1); put("wicker_basket_02", 107.2, 19.6, .4, 1.6, 1500); rolled(108.6, 18.2, 17, .85, math.pi / 2, tilt=1.35, seed=3); lamp(103, 12, 23.5, energy=1.7)
    spot(107.0, 10.4, 3.1, .1, MD, 9); spot(106.2, 5.4, 8.4, -1.4, MD, 9); spot(108.2, 5.4, 10.6, -1.2, SM, 9); spot(107.0, 3.4, 14.6, -1.5, LG, 9); floor_spots("store", 5, 5, 4)
def entrance():
    RM[0] = "entrance"; S.robots_box(3.7, 39.2); PLAN["marks"]["box"] = [3.7, 0, 39.2]
    # the front door of the flat, shut: two leaves with iron and glass
    for a, b in ((29.4, 32.4), (32.4, 35.4)):
        c = (a + b) / 2; bx(-.9, 0, c, .5, 21, b - a - .04, "dark_wood", grain="y"); bx(-.62, 1.4, c, .25, 7.4, b - a - 1.0, "dark_wood", grain="y"); bx(-.62, 10.2, c, .25, 9.2, b - a - 1.0, "frost", bevel=0, inset=0)
        for k in range(5): GREY or part(tube("bar", [(-.4, -(a + .62 + (b - a - 1.24) * k / 4), 10.3), (-.4, -(a + .62 + (b - a - 1.24) * k / 4), 19.3)], .07, 5, "iron"), "trim")
        for y in (10.2, 14.6, 19.2): bx(-.42, y, c, .16, .16, b - a - 1.0, "iron", bevel=.03, inset=0)
    bx(-.4, 9.0, 32.0, .3, .5, .5, "brass", bevel=.1)
    put("vintage_grandfather_clock_01", 4.4, 28.2, 0, 1, 1900); put("ClassicConsole_01", 21.6, 28.4, 0, 1, 1700, hit=[(0, 8.6, 0, 14.8, .9, 5.4), (0, 0, -1.8, 14, 8.6, .8)]); picture_mirror("back", 21.6, 17.0, 6, 7.4); lamp(14.5, 34, 23, energy=1.8)
    pbox(24.6, 39.0, 6.4, 4.8, 6.2, .08, label="l_salon"); pbox(24.4, 38.9, 5.4, 4.2, 3.4, -.1, 6.2); stairs([(12.4, 3.2, 40.6, "front"), (9.6, 6.4, 40.6, "front")]); on(15, 26.8, 28, 30, 9.5, 9, [SM, MD, SM, SM, MD]); spot(12.4, 3.2, 40.8, 3.1, SM, 6); spot(24.4, 9.6, 38.9, 3.0, MD, 9)
    x, z = on_wall("front", 11.0, .05); shelf_wall(26.4, 38.6, 2.8, 5.6, (12.8, 16.8)); on(25.2, 35.9, 27.8, 41.3, 12.8, 3.4, [SM, MD], -math.pi / 2); on(25.2, 35.9, 27.8, 41.3, 16.8, 9, [MD, SM], -math.pi / 2); floor_spots("entrance", 5, 4, 5)
def family():
    RM[0] = "family"; carpet(52, 34.6, 22, 12); put("round_wooden_table_01", 52.4, 34.6, .5, .72, 1500, squash=(1, 1, .42), hit=[(0, 2.4, 0, 9.4, .62, 6.8), (0, 2.4, 0, 6.8, .62, 9.4)]); on(48.6, 31, 56.2, 38.2, 3.02, 9, [SM, MD, SM, SM]); shelf_wall(66.0, 40.6, 6.4, 2.6, (12.6, 16.6)); on(62.9, 39.4, 69.1, 41.8, 12.6, 3.4, [SM, SM, MD], math.pi); on(62.9, 39.4, 69.1, 41.8, 16.6, 9, [MD, SM, SM], math.pi); put("Sofa_01", 38.6, 38.3, math.pi, 1, 2600, hit=[(0, 0, .2, 15.4, 4.0, 5.6), (0, 4.0, -2.2, 15.4, 3.9, 1.6)] + [(s * 7.2, 0, 0, 1.4, 5.4, 6.2) for s in (-1, 1)])
    put("vintage_wooden_drawer_01", 59.6, 28.7, 0, .44, 1700); put("Television_01", 59.4, 28.6, .08, 1, 1300, y=4.75, kind="glass"); put("ArmChair_01", 67.2, 38.4, math.pi + .5, .92, 3000, hit=[(0, 0, .2, 6.4, 4.0, 5.6), (0, 4.0, -2.3, 6.4, 5.6, 1.6)] + [(s * 3.1, 0, 0, 1.0, 6.2, 5.8) for s in (-1, 1)]); put("side_table_01", 44.6, 28.6, 0, 1, 1100, hit=[(0, 3.2, 0, 5.4, .3, 4.4), (0, 5.0, 0, 5.4, .5, 4.4)] + [(p * 2.5, 0, q * 2.0, .4, 5.2, .4) for p in (-1, 1) for q in (-1, 1)])
    picture("nile", "back", 43.8, 17.5, 8.4, 5.5); picture("domes", "front", 38.4, 18, 8.4, 5.5); ghost("back", 59.8, 17.5, 5.4, 7, "wall_ghost_family"); paper("clockface", *[(lambda c: (c[0], 25.0, c[1]))(on_wall("back", 59.6, .1))][0], 3.2, 3.2); pbox(61.4, 39.6, 3.4 * 1.5, 4.0, 5.2, .1, label="l_books")
    lamp(41, 33.4, 23); lamp(62, 33.4, 23); on(55.8, 26.6, 63.4, 30.6, 4.75, 9, []); on(42.2, 26.6, 47, 30.6, 5.5, 9, [SM, SM]); on(42.4, 27, 46.8, 30.2, 3.5, 1.4, [SM]); spot(61.6, 5.2, 39.6, 3.0, MD, 9)
    spot(36.0, 4.05, 37.9, 3.1, MD, 5); spot(41.2, 4.05, 37.9, 3.3, SM, 5); spot(56.4 + 6.0, 4.75, 28.6, .2, SM, 5); floor_spots("family", 17, 10, 10)
def lobby():
    RM[0] = "lobby"; pbox(107.3, 27.35, 4.6, 2.5, 5.0, .02); put("GothicCommode_01", 84.6, 38.9, math.pi, 1, 1900); picture_mirror("front", 84.6, 19.5, 6.4, 8.0); s = .68; put("GothicCabinet_01", 106.3, 34.6, -math.pi / 2, s, 3200, pick=None); put("ClassicNightstand_01", 79.4, 28.4, 0, 1, 1100); rolled(92.6, 28.0, 8.6, .85, 0.05, seed=11)
    stairs([(101.4, 4.0, 40.5, "front"), (104.2, 7.2, 40.5, "front"), (107.2, 10.4, 40.5, "front"), (104.4, 13.4, 40.5, "front")])
    ghost("back", 93.4, 19, 5, 6.6, "wall_ghost_lobby"); picture("fields", "back", 93.4, 19.0, 6.6, 4.3); lamp(92.5, 33.8, 23, energy=1.4); on(79.2, 36.6, 90, 41.4, 12.1, 9, [SM, MD, SM, MD], math.pi); on(77.2, 26.8, 81.6, 30, 7.0, 9, [SM, SM]); on(103, 29.4, 109, 39.4, 23.55 * s, 9, [MD, LG, SM], -math.pi / 2); shelf_wall(78.6, 28.2, 4.8, 3.6, (12.4, 16.4)); on(76.4, 26.6, 81, 29.8, 12.4, 3.4, [SM, SM]); on(76.4, 26.6, 81, 29.8, 16.4, 9, [MD, SM]); floor_spots("lobby", 8, 7, 8)
def chair_shape(): o = load("ArmChair_01"); decimate(o, 2500); return o
def sofa_shape(): return load("Sofa_01")
def salon():
    RM[0] = "salon"; carpet(17.5, 56.4, 25, 17, .02); put("Sofa_01", 3.75, 53.4, math.pi / 2, .94, 900, hit=[(0, 0, .2, 15.4, 4.2, 5.8), (0, 4.0, -2.2, 15.4, 3.8, 1.8)] + [(s * 7.2, 0, 0, 1.4, 5.4, 6.4) for s in (-1, 1)]); drape("sofa", sofa_shape, 3.75, 53.4, math.pi / 2, 24, 17, 8.2, 9000, 2000, 96)
    H1 = [(0, 0, .2, 7.0, 4.4, 6.4), (0, 4.0, -2.6, 7.0, 6.4, 1.8)] + [(s * 3.6, 0, 0, 1.2, 6.8, 6.4) for s in (-1, 1)]; put("ArmChair_01", 30.4, 48.4, -.35, 1, 3400, hit=H1); put("ArmChair_01", 5.4, 65.4, 2.3, .94, 700, hit=H1); drape("chair", chair_shape, 5.4, 65.4, 2.3, 21, 21, 10.7, 7000, 1500, 76); solid(2.2, 4, 65.6, 4.4, 8, 8.8, kind="sack")          # under the sheet there is no way in, so there need be none out
    put("CoffeeTable_01", 17.4, 56.4, .04, 1, 2600, hit=[(0, 4.6, 0, 15, .65, 9.2), (0, 0, 0, 12, 1.2, 7)]); put("GothicCommode_01", 31.6, 66.8, math.pi, 1, 1900); picture("domes", "front", 31.6, 20, 8.6, 5.7)
    o = load("Chandelier_01"); decimate(o, 24000 if Q == "pc" else 3600); move(o, s=1.25)
    for m in o.data.materials: m.name = {"basecolor_classic_chandelier_1": "Chandelier_01", "lamps_classic_chandelier_1": "bulb_soft"}.get(m.name, m.name)
    part(at(o, 17.4, 19.6, 56.4), "lamp"); part(tube("rod", [(17.4, -56.4, 29), (17.4, -56.4, H)], .12, 8 if Q == "pc" else 5, "brass"), "lamp"); PLAN["marks"].setdefault("lamps", []).append(["salon", 17.4, 22.0, 56.4, .8])
    GREY or part(at(lathe("rose", [("strip", [(4.4, .6), (4.3, .3), (3.7, .15), (3.2, .3), (2.2, .2), (1.0, .05), (0, 0)])], {"strip": [0, 0, 2048, 700]}, 48 if Q == "pc" else 20, "plaster_plain", smooth=50), 17.4, H - .6, 56.4), "ceiling")
    rail("front", 10.6, 27.4, 25.2); curtain("front", 10.8, 13.8, 25.0, .5, "damask", seed=2); curtain("front", 24.2, 27.2, 25.0, .5, "damask", seed=6); ghost("left", 53.4, 19.5, 9.6, 6.4, "wall_ghost_salon"); ghost("back", 8.0, 19, 4.4, 5.8, "wall_ghost_salon"); picture("nile", "right", 63.0, 20.5, 7.4, 4.9)
    pbox(35.0 - .4, 61.0, 4.4, 5.4, 5.6, .06, label="l_salon"); rolled(36.6, 46.0, 21, 1.0, math.pi / 2, tilt=1.44, seed=4)
    on(10.4, 52.2, 24.6, 60.6, 5.22, 9, [MD, SM, LG, SM, MD]); on(26.4, 64.4, 37, 69.2, 12.1, 9, [MD, SM, SM, MD], math.pi); spot(34.6, 5.6, 61, -1.4, MD, 9); spot(30.2, 4.5, 48.8, -.3, MD, 5); shelf_wall(36.4, 63.0, 2.8, 7.4, (9.6, 13.4)); on(35.2, 59.6, 37.8, 66.5, 9.6, 3.3, [SM, SM, SM], -math.pi / 2); on(35.2, 59.6, 37.8, 66.5, 13.4, 9, [MD, SM], -math.pi / 2); floor_spots("salon", 16, 11, 12, [(19, 66), (19, 47)])
def dining():
    RM[0] = "dining"; put("round_wooden_table_01", 53.4, 55.6, .2, 1, 2300, hit=[(0, 9.2, 0, 10, .8, 13.6), (0, 9.2, 0, 13.6, .8, 10), (0, 0, 0, 3, 9.2, 3)])
    for a, d in ((.3, 8.2), (1.9, 7.6), (3.5, 8.4), (4.9, 9.2)): chair("dining_chair_02", 53.4 + math.sin(a) * d, 55.6 + math.cos(a) * d, a + math.pi, phone=1500)
    s = .88; put("vintage_cabinet_01", 69.0, 53.6, -math.pi / 2, s, 5200, drop=["zzz"], hit=[(0, 0, 0, 17.4, 9.1 * s, 5.8), (0, 9.1 * s, -1.2, 17.0, 11.2 * s, 3.4)])
    pbox(61.6, 46.8, 5.0, 4.4, 3.2, .04); stairs([(65.0, 6.3, 45.4, "back"), (62.2, 9.5, 45.4, "back"), (64.9, 12.8, 45.4, "back"), (62.4, 16.0, 45.4, "back")]); lamp(53.4, 55.6, 21, "brass", energy=1.); picture("fields", "left", 64.5, 18.5, 7.4, 4.9); ghost("back", 43.0, 19, 3.6, 5, "wall_ghost_dining")
    rail("front", 46.8, 63.2, 25.2); curtain("front", 47.0, 49.8, 25.0, .5, "damask", seed=12); curtain("front", 60.2, 63, 25.0, .5, "damask", seed=16); pbox(43.2, 66.6, 5.2, 4.4, 6.0, .1, label="l_glass"); plates(52.2, 53.8, 10.0, 8); on(48.6, 51, 58.2, 60.2, 10.0, 9, [SM, MD, SM, MD]); on(48.6, 57.4, 58, 60.6, 10., 9, [SM, SM]); on(66.4, 45.6, 68.4, 61.6, 9.08 * s, 4., [SM, SM, SM, SM, SM], -math.pi / 2, .3); spot(70.2, 20.0 * s, 53.6 - 2.6, -1.4, MD, 9); spot(70.2, 20.0 * s, 53.6 + 2.2, -1.7, SM, 9); spot(43.2, 6.0, 66.6, 1.5, MD, 9); spot(61.6, 3.2, 46.9, .2, MD, 2.8); floor_spots("dining", 12, 8, 8, [(55, 66)])
def bedroom():
    RM[0] = "bedroom"; bed(91.4, 59.7)
    put("ClassicNightstand_01", 101.2, 67.6, math.pi, 1, 1200); put("vintage_wooden_drawer_01", 77.4, 50.3, math.pi / 2, .66, 2000); s = .85; put("GothicCabinet_01", 105.3, 55.0, -math.pi / 2, s, 3600)
    stairs([(101.0, 3.4, 45.4, "back"), (104.4, 6.6, 45.4, "back"), (107.8, 9.8, 45.4, "back"), (104.6, 13.1, 45.4, "back"), (107.9, 16.4, 45.4, "back")]); rail("front", 73.6 + .6, 85.6, 25.2); curtain("front", 74.3, 76.4, 25.0, .5, "velvet_rose", seed=21); curtain("front", 83.2, 85.4, 25., .5, "velvet_rose", seed=25); lamp(86.5, 55.5, 23, "white_metal"); picture("fields", "right", 66.2, 18.5, 5.6, 3.7) ; picture_mirror("left", 50.3, 14.5, 5.6, 7.0); ghost("back", 86.0, 19, 6, 7.4, "wall_ghost_bedroom")
    pbox(80.6 + 2.0, 46.6, 5.6, 4.4, 6.2, -.06, label="l_kids"); on(75.4, 45.3, 80.0, 55.3, 10.83 * .66, 9, [SM, MD, SM, MD], math.pi / 2); on(98.8, 66, 103.8, 69.4, 7.0, 9, [SM, SM], math.pi); on(101.6, 48, 109, 62, 23.55 * s, 9, [MD, LG, SM, MD], -math.pi / 2); spot(82.6, 6.2, 46.6, .2, MD, 9); on(86.4, 53, 96.2, 64, BED, 9, [MD, LG, SM, SM, MD], .3); floor_spots("bedroom", 13, 9, 11)
BED = 6.05
def bed(x, z):
    """The carved bed, its foot towards the room, with a bare mattress."""
    o = load("GothicBed_01"); move(o, s=.95); decimate(o, 40000 if Q == "pc" else 4600); top = max(((v.co.z, v.co.y) for v in o.data.vertices)); yaw = math.pi if top[1] > 0 else 0.; at(o, x, 0, z, yaw); part(o, "furniture"); solid(x, 2.4, z, 14, 4.8, 19.2); solid(x, 7.2, z + 9.3, 14, 14.4, .8); solid(x, 3.4, z - 9.3, 14, 6.8, .8); mattress(x, z - .2, 12.2, 17.4, 4.3, 1.75, 0, "quilt"); pillow(x - 2.9, 6.05, z + 6.6, 5, 3.4, 1.2, .1); 
def balcony():
    RM[0] = "balcony"; x0, z0, x1, z1 = ROOMS["balcony"]
    bx(35, 0, 81.7, 62, 2.2, .7, "plaster_plain", bevel=.08, hit=True); bx(35, 9.4, 81.7, 62, .5, .8, "dark_wood", bevel=.12); solid(35, 5, 81.7, 62, 10, .7, kind="metal")
    if not GREY:
        for i in range(44 if Q == "pc" else 32): N = 44 if Q == "pc" else 32; x = 4.6 + 60.8 * i / (N - 1); part(tube("bal", [(x, -81.7, 2.2), (x, -81.7, 4.4), (x, -81.35, 5.4), (x, -82.05, 6.4), (x, -81.7, 7.4), (x, -81.7, 9.4)] if i % 2 else [(x, -81.7, 2.2), (x, -81.7, 9.4)], .11, 6 if Q == "pc" else 4, "iron"), "trim")
        for y in (4.4, 7.4): part(tube("bar", [(4.2, -81.7, y), (65.8, -81.7, y)], .09, 5 if Q == "pc" else 4, "iron"), "trim")
        part(tube("line", [(27, -80.6, 21), (37, -80.7, 20.2), (47, -80.6, 21)], .045, 4, "rope"), "furniture"); hanging_cloth(29, 34.4, 80.6, 20.6, 8.5, "sheet", 1); hanging_cloth(35.6, 39.6, 80.7, 20.4, 6.5, "quilt_blue", 4); hanging_cloth(40.6, 45.2, 80.6, 20.6, 9.0, "linen", 7)
    for x in (27, 47): bx(x, 0, 80.9, .5, 21.6, .5, "door_paint", hit=True, grain="y")
    bx(36, 4.0, 74.0, 13, .5, 3.2, "planks", hit=True); [bx(x, 0, 74.0, .6, 4.0, 2.8, "planks", hit=True) for x in (30.6, 41.4)]
    put("painted_wooden_nightstand", 7.0, 78.6, math.pi / 2, 1.1, 460); put("wicker_basket_01", 12.0, 78.8, .3, 1.5, 1300); pbox(63.0, 79.0, 4.6, 4.8, 5.4, .1); pbox(62.9, 74.6, 4.4, 4.0, 3.4, -.1); on(30, 72.6, 42, 75.4, 4.5, 9, [MD, SM, MD, SM]); spot(7.0, 6.82, 78.6, .4, SM, 6); spot(63, 5.4, 79, -.3, MD, 9); spot(62.9, 3.4, 74.6, -.6, SM, 6); floor_spots("balcony", 7, 6, 7)
def doors_and_shutters():
    d = math.pi / 2
    leaf(16.0, 23.7, d + .12, 7.9, 20.6, room="kitchen"); leaf(71.1, 23.7, d - .05, 6.9, 20.6, room="kids"); leaf(98.1, 26.3, -d - .3, 6.9, 20.6, room="lobby"); leaf(91.9, 44.5, math.pi + .06, 6.9, 20.6, room="bedroom")
    # louvred shutters on the street: one leaf shut, the others half open
    for room, a, b in (("salon", 14, 24), ("dining", 50, 60)):
        w = (b - a) / 2; RM[0] = "balcony"; louvre(a + .1, 72.1, -.12, w - .1, 22.8); louvre(b - .1, 72.1, math.pi + 1.95, w - .1, 22.8)
        RM[0] = room; m = "door_paint"      # glazed inner leaves, folded back against the wall
        for hx, yaw in ((a, math.pi - .10), (b, .10)):
            if room == "salon" or True: glazed(hx, 69.62, yaw, w - .1, 22.4, m)
    RM[0] = "bedroom"; louvre(75.5, 72.1, -.10, 4.2, 15.8, 7.0, hit=False); louvre(84.0, 72.1, math.pi + 1.4, 4.2, 15.8, 7.0, hit=False)
def glazed(x, z, yaw, w, h, m):
    """A glass door folded back: it stands behind the curtain."""
    g = []; t = .32; b = lambda w_, h_, x_, y_: g.append(move(box("d", w_, t, h_, None, .05, 1, m, uv_scale=16, seed=R.randrange(99), inset=.1), x_, 0, y_)); f = .7; b(f, h, f / 2, 0); b(f, h, w - f / 2, 0)
    for v, k in ((0, 5.2), (h - f, f), (h * .5, .5), (h * .75, .5)): b(w - 2 * f + .04, k, w / 2, v)
    part(at(join(g, "glazed"), x, 0, z, yaw), "trim"); part(at(move(box("pn", w - 2 * f, .04, h - 5.9, None, 0, 1, "glass_clear", uv_scale=9), w / 2, 0, 5.2), x, 0, z, yaw), "glass"); c, n = math.cos(yaw), math.sin(yaw); solid(x + c * w / 2, h / 2, z - n * w / 2, w, h, .5, yaw)
# ------------------------------------------------------------------------------- out
def fill_gaps():
    """Slits between furniture and wall that something could fall into and never get out of: closed, where nobody sees it."""
    for s in list(PLAN["solid"]):
        if s["kind"] in ("wall", "floor") or s["size"][1] < 3: continue
        q = abs(s["yaw"]) % (math.pi / 2); q = min(q, math.pi / 2 - q)
        if q > .16: continue
        w, d = (s["size"][0], s["size"][2]) if abs(math.sin(s["yaw"])) < .5 else (s["size"][2], s["size"][0]); e = math.sin(q); w, d = w + e * d, d + e * w; x, y, z = s["at"]; h = s["size"][1]
        for name, (x0, z0, x1, z1) in ROOMS.items():
            if not (x0 < x < x1 and z0 < z < z1) or name == "balcony": continue
            for gap, at_, size_ in ((x - w / 2 - x0, lambda g: (x0 + g / 2, z), lambda g: (g + .1, d)), (x1 - x - w / 2, lambda g: (x1 - g / 2, z), lambda g: (g + .1, d)), (z - d / 2 - z0, lambda g: (x, z0 + g / 2), lambda g: (w, g + .1)), (z1 - z - d / 2, lambda g: (x, z1 - g / 2), lambda g: (w, g + .1))):
                if .02 < gap < 1.5: (a, b), (c, e2) = at_(gap), size_(gap); solid(a, y, b, c, h, e2, kind=s["kind"])
def light_well():
    """What the back windows look out on: a shaft between the houses, with pipes and other people's shutters."""
    RM[0] = "shaft"; m = "wall_shaft"; x0, x1, z0, z1, y0, y1 = 3, 86, -11, -.02, -24, 54
    wall("walls", m, (x0, z0), (x1, z0), y0, y1, (0, 0, 1), step=9); wall("walls", m, (x0, z0), (x0, z1), y0, y1, (1, 0, 0), step=9); wall("walls", m, (x1, z0), (x1, z1), y0, y1, (-1, 0, 0), step=9)
    wall("walls", m, (x0, z1), (x1, z1), y0, y1, (0, 0, -1), [(w[2] - x0, w[3] - x0, w[4], w[5]) for w in WINDOWS if w[1] == "back"], step=9); slab("floor", "cement", x0, x1, z0, z1, y0, step=9)
    if GREY: return
    for x, r in ((21.5, .55), (45, .6), (60.5, .4), (69, .55)): part(tube("pipe", [(x, -z0 - .7, y0), (x, -z0 - .7, y1)], r, 12 if Q == "pc" else 7, "iron"), "furniture"); [part(tube("clip", [(x, -z0 - .7, y - .2), (x, -z0 - .7, y + .2)], r + .14, 12 if Q == "pc" else 7, "iron"), "furniture") for y in (2, 16, 30)]
    for x, y in ((8, 10), (30, 13), (52, 9), (76, 12), (8, 36), (30, 38), (76, 36)): bx(x + 3.4, y - .7, z0 + .3, 9, .6, .8, "marble"); louvre(x, z0 + .32, 0, 3.4, 11, y, hit=False); louvre(x + 6.8, z0 + .32, math.pi, 3.4, 11, y, hit=False)
def sees():
    """Which rooms can be seen from which: straight lines between many pairs of places, walls in between or not."""
    import numpy as np
    w = [(s["at"][0] - s["size"][0] / 2, s["at"][1] - s["size"][1] / 2, s["at"][2] - s["size"][2] / 2, s["at"][0] + s["size"][0] / 2, s["at"][1] + s["size"][1] / 2, s["at"][2] + s["size"][2] / 2) for s in PLAN["solid"] if s["kind"] == "wall"]; r = np.random.default_rng(1); out = {k: [k] for k in ROOMS}; names = list(ROOMS); n = 60000
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            p, q = [np.stack([r.uniform(v[0] - .9, v[2] + .9, n), r.uniform(.2, 30, n), r.uniform(v[1] - .9, v[3] + .9, n)], 1) for v in (ROOMS[a], ROOMS[b])]; free = np.ones(n, bool); d = q - p; d[d == 0] = 1e-9
            for x in w: t0, t1 = (np.float64(x[:3]) - p) / d, (np.float64(x[3:]) - p) / d; free &= ~(np.maximum(np.minimum(t0, t1).max(1), 0) < np.minimum(np.maximum(t0, t1).min(1), 1))
            if free.any(): out[a].append(b); out[b].append(a)
    return out
def sight(job):
    """What can be seen from each part of a room (4 units wide, 3 heights): one bit for every room. The parts next to it count too, to be sure."""
    import numpy as np
    a, seen, solid_ = job; names = list(ROOMS); w = np.array(solid_); x0, z0, x1, z1 = ROOMS[a]; nx, nz = math.ceil((x1 - x0) / 4), math.ceil((z1 - z0) / 4); r = np.random.default_rng(names.index(a)); m = np.zeros((3, nz, nx), int) | 1 << names.index(a); n = 2500; ys = (0, 9, 18, 31.5)
    for lv in range(3):
        for j in range(nz):
            for i in range(nx):
                lo = [x0 + (x1 - x0) * i / nx - (1.2 if i == 0 else 0), ys[lv], z0 + (z1 - z0) * j / nz - (1.2 if j == 0 else 0)]; hi = [x0 + (x1 - x0) * (i + 1) / nx + (1.2 if i == nx - 1 else 0), ys[lv + 1], z0 + (z1 - z0) * (j + 1) / nz + (1.2 if j == nz - 1 else 0)]
                for b in seen:
                    if b == a: continue
                    v = ROOMS[b]; p = r.uniform(lo, hi, (n, 3)); d = r.uniform((v[0] - 1.1, .2, v[1] - 1.1), (v[2] + 1.1, 31, v[3] + 1.1), (n, 3)) - p; d[d == 0] = 1e-9; left = np.arange(n)
                    for x in w:
                        t0, t1 = (x[:3] - p[left]) / d[left], (x[3:] - p[left]) / d[left]; left = left[~(np.maximum(np.minimum(t0, t1).max(1), 0) < np.minimum(np.maximum(t0, t1).min(1), 1))]
                        if not len(left): break
                    if len(left): m[lv, j, i] |= 1 << names.index(b)
    out = m.copy()
    for lv in range(3):
        for j in range(nz):
            for i in range(nx): out[lv, j, i] = np.bitwise_or.reduce(m[lv, max(0, j - 1):j + 2, max(0, i - 1):i + 2].ravel())
    return a, [nx, nz, out.ravel().tolist()]
def sights():
    from multiprocessing import get_context
    w = [[s["at"][k] + e * s["size"][k] / 2 for e in (-1, 1) for k in range(3)] for s in PLAN["solid"] if s["kind"] == "wall"]
    with get_context("fork").Pool(4) as p: out = dict(p.imap_unordered(sight, [(a, SEEN[a], w) for a in ROOMS], 1))
    return {a: out[a] for a in ROOMS}
def eyes():
    """Where a robot's eyes can be (all over the floor and on the tops of things), and where hiders may begin."""
    views, starts = [], []; free = lambda x, z, y, r: not any(s["at"][1] + s["size"][1] / 2 > y + .1 and s["at"][1] - s["size"][1] / 2 < y + 2.6 and abs(x - s["at"][0]) < s["size"][0] / 2 + r and abs(z - s["at"][2]) < s["size"][2] / 2 + r for s in PLAN["solid"] if s["kind"] != "floor")
    for name, (x0, z0, x1, z1) in ROOMS.items():
        nx, nz = max(2, round((x1 - x0) / 5)), max(2, round((z1 - z0) / 5))
        for i in range(nx):
            for j in range(nz):
                for a, b in ((0, 0), (1.5, 0), (-1.5, 0), (0, 1.5), (0, -1.5), (2.5, 2.5), (-2.5, -2.5)):
                    x, z = x0 + (x1 - x0) * (i + .5) / nx + a, z0 + (z1 - z0) * (j + .5) / nz + b
                    if x0 + 1 < x < x1 - 1 and z0 + 1 < z < z1 - 1 and free(x, z, 0, .8): views.append([x, 0, z]); break
    for s in PLAN["solid"]:
        top = s["at"][1] + s["size"][1] / 2
        if 4 < top < 24 and s["size"][0] > 4 and s["size"][2] > 3 and s["kind"] != "wall" and free(s["at"][0], s["at"][2], top, .5): views.append([s["at"][0], round(top, 2), s["at"][2]])
    x0, z0, x1, z1 = ROOMS["family"]
    for i in range(16):
        for j in range(6): x, z = x0 + 2 + (x1 - x0 - 4) * i / 15, z0 + 1.8 + (z1 - z0 - 3.6) * j / 5; free(x, z, 0, 1.0) and starts.append([x, .05, z])
    return views, starts
def whole_flat():
    solids(); light_well()
    for r in ROOMS: shell(r)
    openings()
    for w in WINDOWS:
        if w[1] != "left": window(*w)
    doors_and_shutters()
    for f in (kitchen, laundry, bathroom, kids, store, entrance, family, lobby, salon, dining, bedroom, balcony): f()
    fill_gaps()
    for x, y, z, w, h, d in ((28.8, 3.2, 23.3, 2.6, 6.4, 1.5), (64.6, 2.6, 41.5, 1.8, 5.2, 1.1), (109.6, 2.7, 6.0, 1.0, 5.4, .9), (8.2, 3.0, 69.45, 3.2, 6.0, 1.3)): solid(x, y, z, w, h, d, kind="wood")          # three-cornered holes behind slanted furniture
def write_flat():
    global SEEN, EYES
    if Q == "pc": SEEN = sees(); EYES = eyes(); PLAN["sights"] = sights(); print({k: round(sum(bin(q).count("1") for q in v[2]) / len(v[2]), 1) for k, v in PLAN["sights"].items()}); print({k: len(v) for k, v in SEEN.items()}, len(EYES[0]), "views", len(EYES[1]), "starts")
    objs = []
    for g, ps in PIECES.items(): objs.append(tidy(join(ps, g)))
    for o in objs:
        o.data.transform(Matrix.Translation((SHIFT[0], -SHIFT[1], 0)))
        o.data.color_attributes.active_color_index = o.data.color_attributes.render_color_index = o.data.color_attributes.find("Col")          # joining forgets which one counts
    export(objs, f"{ROOT}/build/glb/{Q}/flat.glb"); n = [sum(q["size"] == i for q in PLAN["spots"]) for i in range(3)]; print("FLAT", Q, {o.name: tris(o) for o in objs}, sum(map(tris, objs)), "solids", len(PLAN["solid"]), "spots", len(PLAN["spots"]), n, {r: sum(q["room"] == r for q in PLAN["spots"]) for r in ROOMS})
    if Q == "pc":
        for k in ("solid", "spots"):
            for s in PLAN[k]: s["at"] = [round(s["at"][0] + SHIFT[0], 3), s["at"][1], round(s["at"][2] + SHIFT[1], 3)]
        m = PLAN["marks"]; PLAN["sees"] = SEEN; m["views"], m["starts"] = [[[round(v[0] + SHIFT[0], 2), v[1], round(v[2] + SHIFT[1], 2)] for v in p] for p in EYES]; m["box"] = [m["box"][0] + SHIFT[0], 0, m["box"][2] + SHIFT[1]]; m["lamps"] = [[l[0], round(l[1] + SHIFT[0], 2), l[2], round(l[3] + SHIFT[1], 2), l[4]] for l in m["lamps"]]; PLAN["rooms"] = {k: [v[0] + SHIFT[0], v[1] + SHIFT[1], v[2] + SHIFT[0], v[3] + SHIFT[1]] for k, v in ROOMS.items()}; PLAN["doors"] = [[a, b, [d[0] + SHIFT[0], d[1] + SHIFT[1], d[2] + SHIFT[0], d[3] + SHIFT[1]], lo, hi] for a, b, d, lo, hi in DOORS]
        json.dump(PLAN, open(ROOT + "/scenes/flat_plan.json", "w"), indent=0)
if __name__ == "__main__":
    GREY = "grey" in sys.argv
    for q in [a for a in sys.argv[1:] if a in ("pc", "phone")] or ["pc", "phone"]:
        Q = S.Q = q; fresh(); PIECES.clear(); ROW[0] = 0; R.seed(7); PLAN["solid"].clear(); PLAN["spots"].clear(); PLAN["marks"].clear(); whole_flat(); write_flat()
