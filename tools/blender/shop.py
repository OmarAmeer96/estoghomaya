"""The shop of Uncle Shawky: building and fixed furniture. Written in the game's own directions: x to the right, y up, z towards the street.
shop.py [pc|phone]   writes build/glb/<set>/shop.glb and scenes/shop_plan.json (solid shapes, places for objects, lights)."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from kit import *
Q = "pc"; R = random.Random(7); PLAN = {"solid": [], "spots": [], "marks": {}}; PIECES = {}
UNITS = {"plaster": 10, "wood": 5.5, "planks": 10, "fine_wood": 6, "shutter": 20, "green_metal": 10, "rust_metal": 10, "plywood": 5, "painted_planks": 16, "pine": 9, "cement": 16.2, "tiles": 18.5, "steel": 8, "white_metal": 10, "green_paint": 10, "cardboard": 10, "brass": 8, "paper": 8}
UNITS["wood"] = 12
W, H = 22.5, 28.; F, B = 17.5, -17.5; B2 = -19.5; E2 = -39.5; DOOR = (8., 17., 21.)     # half width, height, front, back wall, its other side, end of the store, the doorway's sides and height
def part(o, group):
    if group == "furniture" and o.data.vertices[0].co.y > 19: group = "store"      # the back room by itself, so it is not drawn when nobody looks at it
    PIECES.setdefault(group, []).append(o); return o
def solid(x, y, z, w, h, d, yaw=0., kind="wood", climb=True): PLAN["solid"].append({"at": [round(v, 3) for v in (x, y, z)], "size": [round(v, 3) for v in (w, h, d)], "yaw": round(yaw, 4), "kind": kind})
def at(o, x, y, z, yaw=0., tilt=0.): return move(o, x, -z, y, rz=yaw, rx=tilt)
def plank(group, x, y, z, w, h, d, m="wood", bevel=.05, yaw=0., hit=True, grain=None, tilt=0., inset=.16, kind="wood", crumple=0.):
    """A board or block; x, y, z is the middle of its underside."""
    s = min(w, h, d); g = grain or ("x" if w >= max(h, d) else "z" if d >= h else "y"); b = min(bevel, s * .24)
    dims = {"x": (w, d, h), "z": (d, w, h), "y": (h, d, w)}[g]
    o = box("p", *dims, None, b, 2 if Q == "pc" else 1, m, 0, 0, 0, R.randrange(9999), UNITS.get(m, 10), 40, 0, min(inset, s * .3) if min(w, h, d) > .2 else 0)
    if g == "z": o.data.transform(Matrix.Rotation(math.pi / 2, 4, "Z"))
    if g == "y": o.data.transform(Matrix.Translation((-0, 0, h / 2)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -w / 2)))
    at(o, x, y, z, yaw, tilt); hit and solid(x, y + h / 2, z, w, h, d, yaw, kind); return part(o, group)
def wall(group, m, a, b, y0, y1, nrm, holes=(), step=2.2, rough=.05):
    """An uneven plaster wall from a to b (x, z) with openings (from, to, bottom, top along the wall)."""
    ax, az = a; bx, bz = b; ln = math.hypot(bx - ax, bz - az); dx, dz = (bx - ax) / ln, (bz - az) / ln; us = {0., ln}; vs = {y0, y1}
    for h in holes: us |= {h[0], h[1]}; vs |= {h[2], h[3]}
    def fill(s): s = sorted(s); out = []; [out.extend([p + (q - p) * i / max(1, round((q - p) / step)) for i in range(max(1, round((q - p) / step)))]) for p, q in zip(s, s[1:])]; return out + [s[-1]]
    us, vs = fill(us), fill(vs); V, Fa, U = [], [], []; k = UNITS.get(m, 10); idx = {}
    for i, u in enumerate(us):
        for j, v in enumerate(vs):
            p = Vector((ax + dx * u, v, az + dz * u)); edge = min(u, ln - u, v - y0, y1 - v, *[max(h[0] - u, u - h[1], h[2] - v, v - h[3]) if True else 9 for h in holes] or [9]); n = noise.noise(p * .23) * rough * 1.8 + noise.noise(p * .8) * rough * .5
            p += Vector(nrm) * n * min(1, max(0, edge) / 1.5); idx[i, j] = len(V); V.append((p.x, -p.z, p.y))
    face = Vector((nrm[0], -nrm[2], nrm[1]))
    for i in range(len(us) - 1):
        for j in range(len(vs) - 1):
            cu, cv = (us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2
            if any(h[0] < cu < h[1] and h[2] < cv < h[3] for h in holes): continue
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; p = [Vector(V[idx[c]]) for c in q]
            if (p[1] - p[0]).cross(p[2] - p[0]).dot(face) < 0: q.reverse()
            Fa.append([idx[c] for c in q]); U += [(us[c[0]] / k, vs[c[1]] / k) for c in q]
    o = obj("wall", V, Fa, U, [m], None, 180); return part(o, group)
def slab(group, m, x0, x1, z0, z1, y, up=1, step=2.5, rough=.0):
    nx, nz = max(1, round((x1 - x0) / step)), max(1, round((z1 - z0) / step)); V, Fa, U, C = [], [], [], []; k = UNITS.get(m, 10)
    for i in range(nx + 1):
        for j in range(nz + 1): x, z = x0 + (x1 - x0) * i / nx, z0 + (z1 - z0) * j / nz; V.append((x, -z, y + rough * noise.noise(Vector((x * .3, z * .3, y)))))
    near = lambda x, z: max(0, 1 - min(x - x0, x1 - x, z - z0, z1 - z) / 3.)
    for i in range(nx):
        for j in range(nz):
            q = [i * (nz + 1) + j, i * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j]
            if up < 0: q.reverse()
            Fa.append(q); U += [(V[c][0] / k, V[c][1] / k) for c in q]; C += [(0, near(V[c][0], -V[c][1]) * .55, .5, 1) for c in q]
    return part(obj("slab", V, Fa, U, [m], None, 180, C), group)

# ------------------------------------------------------------------------------- the building
OPEN = (-17., 11., 23.)                              # the street door: from x, to x, height
SHUT = 10.5                                          # how far down the shutter hangs
def building():
    slab("floor", "tiles", -W, W, B, F, 0); slab("floor", "cement", -W, W, E2, B2, 0, rough=.0); slab("floor", "cement", DOOR[0], DOOR[1], B2, B, 0); slab("floor", "cement", -40, 40, F, F + 40, -.6)
    slab("ceiling", "plaster_plain", -W, W, B, F, H, -1, rough=.12); slab("ceiling", "plaster_plain", -W, W, E2, B2, H, -1, rough=.12)
    wall("walls", "wall", (-W, B), (-W, F), 0, H, (1, 0, 0)); wall("walls", "wall", (W, B), (W, F), 0, H, (-1, 0, 0))
    wall("walls", "wall", (-W, B), (W, B), 0, H, (0, 0, 1), [(DOOR[0] + W, DOOR[1] + W, 0, DOOR[2])]); wall("walls", "wall", (-W, F), (W, F), 0, H, (0, 0, -1), [(OPEN[0] + W, OPEN[1] + W, 0, OPEN[2])])
    wall("walls", "wall_store", (-W, B2), (W, B2), 0, H, (0, 0, -1), [(DOOR[0] + W, DOOR[1] + W, 0, DOOR[2])]); wall("walls", "wall_store", (-W, E2), (W, E2), 0, H, (0, 0, 1))
    wall("walls", "wall_store", (-W, E2), (-W, B2), 0, H, (1, 0, 0), [(6, 13, 18, 24)]); wall("walls", "wall_store", (W, E2), (W, B2), 0, H, (-1, 0, 0))
    for x, s in ((DOOR[0], 1), (DOOR[1], -1)): wall("walls", "wall_store", (x, B2), (x, B), 0, DOOR[2], (s, 0, 0))
    wall_top = slab("walls", "plaster_plain", DOOR[0], DOOR[1], B2, B, DOOR[2], -1)
    for x, s in ((OPEN[0], 1), (OPEN[1], -1)): wall("walls", "wall", (x, F), (x, F + 3), 0, OPEN[2], (s, 0, 0))
    slab("walls", "plaster_plain", OPEN[0], OPEN[1], F, F + 3, OPEN[2], -1)
    # solid shapes of the building
    solid(0, -1, -11, 60, 2, 70, kind="floor"); solid(0, H + 1, -11, 60, 2, 70, kind="wall")
    for x in (-W - 1, W + 1): solid(x, H / 2, -11, 2, H, 64, kind="wall")
    solid((-W + DOOR[0]) / 2, H / 2, -18.5, DOOR[0] + W, H, 2, kind="wall"); solid((W + DOOR[1]) / 2, H / 2, -18.5, W - DOOR[1], H, 2, kind="wall"); solid((DOOR[0] + DOOR[1]) / 2, (H + DOOR[2]) / 2, -18.5, DOOR[1] - DOOR[0], H - DOOR[2], 2, kind="wall")
    solid(0, H / 2, E2 - 1, 60, H, 2, kind="wall"); solid(0, H / 2, F + 1, 60, H, 2, kind="metal")
    # skirting, a wooden frame round the doorway
    for x, s in ((-W, 1), (W, -1)): plank("trim", x + s * .1, 0, 0, .2, 1.1, F - B, "wood", .05, hit=False)
    for x in (DOOR[0], DOOR[1]): plank("trim", x, 0, B + .05, .9, DOOR[2] + .4, .35, "green_paint", .08, hit=False); 
    plank("trim", (DOOR[0] + DOOR[1]) / 2, DOOR[2] - .1, B + .05, DOOR[1] - DOOR[0] + 1.6, .9, .4, "green_paint", .08, hit=False)
    for i in range(4): plank("trim", 0, H - 1.0, -13 + i * 9, 2 * W, 1.0, .9, "wood", .08, hit=False)              # ceiling beams
def shutter():
    x0, x1, top = OPEN; w = x1 - x0; n = 0; y = SHUT; pitch = .92; z = F + 1.0; cols = 9
    prof = [(0, 0), (.10, .14), (.16, .34), (.10, .56), (0, .70)] if Q == "pc" else [(0, 0), (.15, .30), (0, .70)]
    while y < top + 1:
        V, Fa, U = [], [], []; k = UNITS["shutter"]
        # one curved slat; between it and the next one there is a row of long slots
        for xx in (x0 - .3, x1 + .3):
            for dz, dy in prof: V.append((xx, -(z + dz), y + dy))
        m = len(prof)
        for i in range(m - 1): q = [i, m + i, m + i + 1, i + 1]; Fa.append(q); U += [(V[c][0] / k, V[c][2] / k * 1.0) for c in q]
        k2 = len(V); V += [(a, b - .012 if False else b + .012, c) for a, b, c in V]; Fa += [[c + k2 for c in q[::-1]] for q in Fa]; U += [u for i in range(0, len(U), 4) for u in U[i:i + 4][::-1]]           # metal has two sides
        part(obj("slat", V, Fa, U, ["shutter"], None, 180, [(0, .1, R.random(), 1)] * (8 * (m - 1))), "shutter")
        step = w / cols
        for c in range(cols + 1): part(at(box("link", .32, .05, pitch - .66, None, .01, 1, "shutter", uv_scale=UNITS["shutter"], seed=n * 20 + c), x0 + c * step, y + .68, z + .01), "shutter")
        y += pitch; n += 1
    plank("shutter", (x0 + x1) / 2, SHUT - .62, z, w, .62, .34, "green_metal", .06, hit=False)
    for x in (x0 - .12, x1 + .12): plank("shutter", x, 0, z, .5, top, .55, "rust_metal", .05, hit=False)
    plank("shutter", (x0 + x1) / 2, top - .1, F + 1.2, w + 1, 2.2, 2.0, "green_metal", .1, hit=False)

# ------------------------------------------------------------------------------- shelves
LEVELS = [1.0, 6.5, 12.0, 17.5]; TOP = 23.
SMALL, MEDIUM, LARGE = 0, 1, 2; NEED = {SMALL: 1.55, MEDIUM: 2.75, LARGE: 5.0}
def spot(x, y, z, yaw, size, tall=5.): PLAN["spots"].append({"at": [round(v, 2) for v in (x, y, z)], "yaw": round(yaw, 3), "size": size, "tall": round(tall, 2)})
def fill_shelf(put, ln, y, tall, level, goods=True):
    """Marks places for objects along a shelf and sets goods that never move behind them. put(along, depth) -> x, z, yaw"""
    u = -ln / 2 + .25; pattern = R.choice([[LARGE], [MEDIUM, MEDIUM], [MEDIUM, SMALL, SMALL]] if level == 0 else [[SMALL] * 4, [MEDIUM, SMALL, SMALL], [SMALL, MEDIUM, SMALL], [MEDIUM, MEDIUM]]); free = ln - .5 - sum(NEED[p] for p in pattern); gaps = [R.random() for _ in range(len(pattern) + 1)]; k = max(0, free) / sum(gaps)
    for i, p in enumerate(pattern):
        u += gaps[i] * k + NEED[p] / 2; x, z, yaw = put(u, 2.75 if p != LARGE else 2.2); spot(x, y, z, yaw + R.uniform(-.25, .25), p, tall); u += NEED[p] / 2
    if goods: row_of_goods(put, ln, y, tall, .85 if pattern != [LARGE] else .62)
def shelving(place, ln, bays, depth=4., name="shelves", levels=LEVELS, top=TOP, ends=(True, True), skip=()):
    """Tall timber shelves along a wall: open at the sides, so one can walk from bay to bay. place(along, out) -> x, z, yaw"""
    _, _, yaw = place(0, 0); post = .46; sideways = abs(math.sin(yaw)) > .5
    def board(u, o, y, w, h, d, m="wood", **k):       # w along the wall, d out from it
        x, z, _ = place(u, o); plank(name, x, y, z, *((d, h, w) if sideways else (w, h, d)), m, **k)
    for i in range(bays + 1):
        u = -ln / 2 + ln * i / bays; u += .25 if i == 0 else -.25 if i == bays else 0
        for o in (.3, depth - .26): board(u, o, 0, post, top, post)
        for y in levels: board(u, depth / 2, y - .85, .2, .42, depth - .6, hit=False)
    for i in range(bays):
        u = -ln / 2 + ln * (i + .5) / bays; w = ln / bays
        for lv, y in enumerate(levels):
            if (i, lv) in skip: continue
            for j in range(3): d = depth / 3; board(u, d * (j + .5), y - .38 + R.uniform(-.02, .02), w - .03, .38, d - .05, bevel=.045, hit=False)      # three boards side by side
            x, z, _ = place(u, depth / 2); solid(x, y - .19, z, *((depth, .38, w) if sideways else (w, .38, depth)), 0, "wood"); board(u, depth + .06, y - .66, w - .02, .72, .14, hit=False)
            nxt = (levels + [top])[lv + 1]; fill_shelf(lambda a, o, u=u: place(u + a, o), w - .5, y, nxt - y - .5, lv)
    for j in range(3): d = (depth + .5) / 3; board(0, d * (j + .5), top, ln + .5, .42, d - .05, bevel=.05, hit=False)
    x, z, _ = place(0, depth / 2 + .2); solid(x, top + .21, z, *((depth + .4, .42, ln + .5) if sideways else (ln + .5, .42, depth + .4)))
    x, z, _ = place(0, .08); plank(name, x, .3, z, *((.12, top - .3, ln - .1) if sideways else (ln - .1, top - .3, .12)), "painted_planks", .02, hit=False, grain="y")
    n = int(ln / 3.4)
    for i in range(n): x, z, y2 = place(-ln / 2 + ln * (i + .5) / n, 2.2); spot(x, top + .42, z, y2 + R.uniform(-.4, .4), R.choice([SMALL, MEDIUM, MEDIUM, LARGE] if i % 2 else [SMALL, MEDIUM]), H - top - .8)
def bracket(x, y, z, w, d, wall):
    """A small shelf on iron arms: one of the steps on the way up."""
    plank("shelves", x, y - .3, z, w, .3, d, "wood", .05); dx, dz = {"left": (-1, 0), "right": (1, 0), "back": (0, -1), "front": (0, 1)}[wall]
    for s in (-.32, .32):
        px, pz = (0, s * d) if dx else (s * w, 0); ex, ez = x + dx * w / 2, z + dz * d / 2
        o = tube("arm", [(ex + px - dx * (w - .3) * (1 if dx else 0), -(ez + pz - dz * (d - .3) * (1 if dz else 0)), y - .34), (ex + px - dx * .08, -(ez + pz - dz * .08), y - .34), (ex + px - dx * .08, -(ez + pz - dz * .08), y - 1.7)], .07, 6 if Q == "pc" else 4, "rust_metal"); part(o, "shelves")
        part(tube("arm", [(ex + px - dx * (w - .5) * (1 if dx else 0), -(ez + pz - dz * (d - .5) * (1 if dz else 0)), y - .36), (ex + px - dx * .1, -(ez + pz - dz * .1), y - 1.55)], .055, 6 if Q == "pc" else 4, "rust_metal"), "shelves")

# ------------------------------------------------------------------------------- goods that never move
CELL = {"pasta": 0, "flour": 1, "sugar": 2, "coffee": 3, "oil": 4, "jam": 5, "tissue": 6}
def cell_rect(n): i = CELL[n]; return (i % 4 * 512 + 4, i // 4 * 1024 + 4, 504, 1016)
def bag(n, w, h, d):
    nx, ny = (8, 10) if Q == "pc" else (3, 4); V, Fa, U = [], [], []; r = cell_rect(n); sd = R.random() * 99
    for side in (1, -1):
        base = len(V)
        for j in range(ny + 1):
            for i in range(nx + 1):
                a, b = i / nx * 2 - 1, j / ny * 2 - 1; f = ((1 - abs(a) ** 3) * (1 - abs(b) ** 5)) ** .5; q = noise.noise(Vector((a * 2 + sd, b * 2.5, side))) * .10 * d * f + noise.noise(Vector((a * 5 + sd, b * 6, side))) * .05 * d * f
                V.append((a * w / 2 * (1 - .05 * f), -side * (d / 2 * f + q), (b + 1) / 2 * h * (1 - .03 * f)))
        for j in range(ny):
            for i in range(nx):
                q = [base + j * (nx + 1) + i, base + j * (nx + 1) + i + 1, base + (j + 1) * (nx + 1) + i + 1, base + (j + 1) * (nx + 1) + i]; t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if side < 0: q.reverse(); t.reverse()
                Fa.append(q); U += [uvrect(r, a / nx if side > 0 else 1 - a / nx, 1 - b / ny) for a, b in t]
    o = obj("bag", V, Fa, U, ["goods"], None, 180); weld(o, 1e-4); return shade(o, 80) or o
def bottle(n, r0, h, neck, m="goods"):
    r = cell_rect(n); L = {"wrap": r, "strip": [1545, 1030, 490, 60] if n == "jam" else [r[0], r[1] + 6, r[2], 90], "top": [r[0] + 40, r[1] + 20, 90, 90], "bottom": [r[0] + 40, r[1] + 900, 90, 90]}
    wrap = [(r0 * .9, 0), (r0, .06), (r0, h * (.62 if neck else .8)), (r0 * (.6 if neck else .92), h * (.8 if neck else .86))] + ([(r0 * .32, h * .9)] if neck else [])
    k = wrap[-1][0]; return lathe("bt", [("wrap", wrap), ("strip", [(k * 1.05, wrap[-1][1]), (k * 1.05, h - .03), (k * .95, h)]), ("top", [(k * .95, h), (0, h)])], L, 20 if Q == "pc" else 10, "goods", 0, h * 1.0, r0, 50, repeat=2)
GOODS = {"pasta": lambda: bag("pasta", 1.0, 2.5, .5), "flour": lambda: box("fl", 1.05, .7, 1.65, dict({k: cell_rect("flour") for k in ("front", "back")}, **{k: [512 + 20, 40, 60, 900] for k in ("left", "right")}, top=[540, 60, 60, 20], bottom=[540, 60, 60, 20]), .08, 2 if Q == "pc" else 1, "goods", 3 if Q == "pc" else 0, .05, .03, R.randrange(99)),
  "sugar": lambda: bag("sugar", 1.15, 1.7, .75), "coffee": lambda: box("cf", .85, .55, 1.5, dict({k: cell_rect("coffee") for k in ("front", "back")}, **{k: [1540, 160, 60, 640] for k in ("left", "right")}, top=[1540, 160, 60, 60], bottom=[1540, 160, 60, 60]), .05, 2 if Q == "pc" else 1, "goods", 2 if Q == "pc" else 0, .04, .02, R.randrange(99)),
  "oil": lambda: bottle("oil", .45, 2.75, True), "jam": lambda: bottle("jam", .42, 1.25, False), "tissue": lambda: box("ts", 1.25, .6, 1.35, dict({k: cell_rect("tissue") for k in ("front", "back")}, **{k: [1030, 1040, 80, 400] for k in ("left", "right")}, top=[1030, 1040, 80, 80], bottom=[1030, 1040, 80, 80]), .1, 2 if Q == "pc" else 1, "goods", 2 if Q == "pc" else 0, .08, .03, R.randrange(99))}
WIDE = {"pasta": 1.08, "flour": 1.12, "sugar": 1.25, "coffee": .92, "oil": .98, "jam": .92, "tissue": 1.32}; HIGH = {"pasta": 2.5, "flour": 1.65, "sugar": 1.7, "coffee": 1.5, "oil": 2.75, "jam": 1.25, "tissue": 1.35}
ROW = [0]
def row_of_goods(put, ln, y, tall, out=.85):
    u = -ln / 2 + R.uniform(.1, .5); hi = 0
    while u < ln / 2 - 1.2:
        n = R.choice(list(GOODS)); c = R.randint(3, 6); w = WIDE[n]; stack = 1 if n in ("oil", "pasta") else max(1, min(2 if n == "sugar" else 3, int((tall - .35) / HIGH[n])) - (R.random() < .35))
        for i in range(c):
            if u + w > ln / 2: break
            for s in range(stack if R.random() < .85 else max(1, stack - 1)): x, z, yaw = put(u + w / 2, out + R.uniform(-.07, .07)); part(at(GOODS[n](), x, y + s * HIGH[n] * .985, z, yaw + R.uniform(-.09, .09)), "goods_%02d" % (ROW[0] // (1 if Q == "pc" else 2))); hi = max(hi, (s + 1) * HIGH[n])
            u += w * R.uniform(1., 1.07)
        u += R.uniform(.05, .28)
    ROW[0] += 1
    if hi: x, z, yaw = put(0, .8); sideways = abs(math.sin(yaw)) > .5; solid(x, y + hi / 2, z, *((1.2, hi, ln) if sideways else (ln, hi, 1.2)), kind="cardboard")

# ------------------------------------------------------------------------------- furniture
def scan(name, x, y, z, yaw=0., s=1., tris_pc=None, tris_phone=2500, group="furniture", hit=None, kind="wood", **k):
    o = load(name, "2k", **k); move(o, s=s); ground(o); decimate(o, (tris_pc or 10 ** 9) if Q == "pc" else tris_phone)
    for m in o.data.materials:
        if "lass" in m.name: m.name = "glass_clear"
    a = size(o); at(o, x, y, z, yaw); part(o, group)
    if hit != False: w, d, h = (q[1] - q[0] for q in a); solid(x, y + (hit or h) / 2, z, w * .97, hit or h, d * .97, yaw, kind)
    return a
def ladder(x, z, yaw):
    scan("wooden_ladder", x, 0, z, yaw, 1, None, 1800, hit=False); c, s = math.cos(yaw), math.sin(yaw); f = lambda u, v: (x + u * c + v * s, z - u * s + v * c)
    for i, h in enumerate((2.5, 5.2, 7.9, 10.6, 13.3)): px, pz = f(-3.6 + i * .86 if i < 4 else -.35, 0); solid(px, h - .15, pz, 1.35 if i < 4 else 1.7, .3, 3.9, yaw)
    for v in (-2.1, 2.1): px, pz = f(1.9, v); solid(px, 6, pz, .4, 12, .4, yaw)
def counter():
    x0, x1, z0, z1, h = 10.2, 14.0, -9.5, 6.0, 10.; cx, cz, ln = (x0 + x1) / 2, (z0 + z1) / 2, z1 - z0
    for i in range(3): d = (x1 - x0 + .6) / 3; plank("furniture", x0 - .3 + d * (i + .5), h - .5, cz, d - .03, .5, ln + .8, "wood", .07, hit=False)
    solid(cx, h - .25, cz, x1 - x0 + .6, .5, ln + .8); solid(cx, (h - .5) / 2, cz, x1 - x0, h - .5, ln)
    plank("furniture", x0 + .1, .9, cz, .2, h - 1.4, ln - .5, "planks", .03, hit=False, grain="y"); plank("furniture", x1 - .1, .9, cz, .2, h - 1.4, ln - .5, "planks", .03, hit=False, grain="y"); plank("furniture", x0 + .02, 0, cz, .5, .95, ln, "wood", .06, hit=False); plank("furniture", x0 + .02, h - 1.35, cz, .4, .9, ln, "wood", .06, hit=False)
    for z in (z0 + .1, z1 - .1): plank("furniture", cx, .0, z, x1 - x0, h - .5, .24, "planks", .04, hit=False, grain="y")
    for i in range(6): plank("furniture", x0 - .02, .9, z0 + .25 + (ln - .5) * i / 5, .36, h - 2.2, .5, "wood", .06, hit=False, grain="y")
    scan("CashRegister_01", 12.3, h, 2.9, -math.pi / 2 + .12, .62, None, 3200, kind="metal"); scales(12.1, h, -2.2)
    sheet_of_paper("ledger", 11.3, h + .16, .4, 1.7, 1.15, flat=True, yaw=-1.3, thick=.16)
    for u in range(5): spot(R.uniform(11.2, 13), h, [-8.6, -6.9, -5.2, .0, 5.2][u] + .001, -math.pi / 2 + R.uniform(-.6, .6), [SMALL, MEDIUM, SMALL, SMALL, SMALL][u], 6)
def scales(x, y, z):
    """A brass shop balance: a beam on a column, two pans on chains, and weights."""
    n = 28 if Q == "pc" else 12; st = {"strip": [0, 0, 2048, 400], "top": [0, 0, 700, 700], "bottom": [0, 0, 700, 700], "wrap": [0, 0, 2048, 800]}; g = []
    g.append(box("base", 3.0, 1.5, .32, None, .08, 3, "wood", uv_scale=12, inset=.1)); L = lambda pts: lathe("b", [("strip", pts)], st, n, "brass", smooth=50)
    g.append(move(L([(.42, 0), (.45, .08), (.3, .16), (.14, .3), (.10, .6), (.13, .8), (.09, 1.0), (.08, 1.8), (.14, 2.0), (.10, 2.2), (.12, 2.45), (.05, 2.6), (.08, 2.72), (0, 2.8)]), 0, 0, .32)); tilt = .07
    beam = [(u * 1.45, 0, 2.62 + .16 * (1 - u * u) - u * 1.45 * tilt) for u in [i / 8 - 1 for i in range(17)]]; g.append(tube("beam", beam, [.045 + .05 * (1 - abs(i - 8) / 8) for i in range(17)], 8 if Q == "pc" else 5, "brass"))
    for s in (-1, 1):
        px, pz = s * 1.45, 2.62 - s * 1.45 * tilt; g.append(move(L([(.02, .05), (.5, .06), (.66, .16), (.72, .26), (.74, .26), (.68, .13), (.5, .02), (0, 0)]), px, 0, pz - 1.95))
        for k in range(3): a = k / 3 * math.tau + .4; g.append(tube("ch", [(px, 0, pz), (px + .7 * math.cos(a), .7 * math.sin(a), pz - 1.7)], .016, 4, "brass"))
    for i, (r, h) in enumerate(((.24, .5), (.19, .4), (.15, .32), (.12, .25))): g.append(move(L([(r, 0), (r, h * .7), (r * .5, h * .76), (r * .35, h * .85), (r * .5, h * .95), (r * .3, h), (0, h)]), -1.05 + i * .52, .52, .32))
    part(at(join(g, "scales"), x, y, z, -math.pi / 2 + .1), "furniture"); solid(x, y + .16, z, 1.5, .32, 3.0, .1, "wood"); solid(x, y + 1.6, z, .3, 2.6, .3, 0, "metal")
sys.path.insert(0, ROOT + "/tools/objects")
PAPERS = {"calendar": (0, 0, 620, 900), "credit": (640, 0, 900, 520), "cola": (0, 920, 760, 1120), "tea": (780, 540, 760, 1000), "prices": (1560, 0, 480, 760), "open": (1560, 780, 480, 300), "ledger": (780, 1560, 700, 480), "clock": (1500, 1100, 540, 540), "note": (1500, 1660, 540, 380)}
def sheet_of_paper(n, x, y, z, w, h, face="z", flat=False, yaw=0., thick=0.):
    """A paper on the wall (its middle at x, y, z) with a little curl, or lying flat."""
    r = PAPERS[n]; k = 6 if Q == "pc" else 3; V, Fa, U = [], [], []; sd = R.random() * 50
    for j in range(k + 1):
        for i in range(k + 1):
            a, b = i / k - .5, j / k - .5; e = max(abs(a), abs(b)) * 2; V.append((a * w, -.03 - (.10 * e ** 6 * (.4 + noise.noise(Vector((a * 3 + sd, b * 3, 0))))) if not flat else -.0, b * h))
    for j in range(k):
        for i in range(k): t = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; Fa.append([b * (k + 1) + a for a, b in t]); U += [uvrect(r, a / k, 1 - b / k) for a, b in t]
    o = obj("paper", V, Fa, U, ["papers"], None, 180)
    if flat: move(o, rx=-math.pi / 2); at(o, x, y, z, yaw); part(o, "papers"); thick and plank("papers", x, y - thick, z, w * .99, thick, h * .99, "paper", .01, yaw, hit=False); return
    at(o, x, y, z, {"z": 0., "-z": math.pi, "x": math.pi / 2, "-x": -math.pi / 2}[face] + yaw); part(o, "papers")
def fridge():
    """The drinks fridge: white enamel, a glass door, light inside."""
    x0, x1, z0, z1, h = 17.4, 22.3, 5.8, 12.6, 18.6; cx, cz = (x0 + x1) / 2, (z0 + z1) / 2; m = "white_metal"; w, d = x1 - x0, z1 - z0
    plank("fridge", cx, 0, cz, w, 1.5, d, m, .1, hit=False); plank("fridge", cx, h - 2.4, cz, w, 2.4, d, m, .14, hit=False); plank("fridge", x1 - .15, 1.5, cz, .3, h - 3.9, d, m, .04, hit=False)
    for z in (z0 + .2, z1 - .2): plank("fridge", cx, 1.5, z, w, h - 3.9, .4, m, .06, hit=False)
    for z in (z0 + .55, z1 - .55): plank("fridge", x0 - .12, 1.55, z, .34, h - 4.0, .5, "steel", .05, hit=False, grain="y")
    for y in (1.55, h - 2.95): plank("fridge", x0 - .12, y, cz, .34, .5, d - .6, "steel", .05, hit=False)
    plank("fridge", x0 - .42, 7.4, z0 + .55, .22, 3.0, .24, "steel", .06, hit=False, grain="y")
    part(at(box("pane", d - 1.4, .05, h - 5, None, 0, 1, "glass_clear", uv_scale=9), x0 - .1, 2.0, cz, -math.pi / 2), "fridge_glass"); sheet_sign = sheet_of_paper("cola", x0 - .02, h - 1.2, cz, 0, 0) if False else None
    for lv, y in enumerate((1.6, 5.2, 8.8, 12.4)):
        plank("fridge", cx + .2, y - .1, cz, w - .7, .1, d - .9, "steel", .02, hit=False)
        for i in range(8):
            for j in range(2 if Q == "pc" else 1):
                if R.random() < .1: continue
                b = OB.soda_bottle(Q, 20 if Q == "pc" else 8, R.choice(["soda_bottle", "soda_bottle", "soda_bottle_1"]) if lv % 2 else ["soda_bottle", "soda_bottle_1"][lv // 2]); part(at(b, x0 + .85 + j * .8, y, z0 + .85 + i * .73, R.random() * 6), "fridge")
    solid(cx - .1, h / 2, cz, w + .5, h, d, kind="metal"); plank("furniture", 20.2, h, 10.6, 3.6, 2.3, 3.2, "pine", .08, .1); spot(18.7, h, 7.3, -1.5, SMALL, 5); spot(20.8, h, 7.4, -1.4, MEDIUM, 5); PLAN["marks"]["fridge"] = [x0 + .5, 9.2, cz]
def open_sack(x, z, r, h, colour, bean):
    """An open burlap sack, its rim rolled down, full of beans, lentils or rice."""
    n, k = (40, 14) if Q == "pc" else (32, 6); V, Fa, U = [], [], []; sd = R.random() * 90; prof = [(r * .86, 0), (r * 1.02, h * .12), (r * 1.06, h * .4), (r * 1.0, h * .75), (r * .99, h * .93), (r * 1.02, h), (r * 1.10, h * .97), (r * 1.13, h * .88), (r * 1.09, h * .80)]
    for j, (q, y) in enumerate(prof):
        for i in range(n + 1): a = i % n / n * math.tau; w = 1 + .05 * noise.noise(Vector((math.cos(a) * 2 + sd, math.sin(a) * 2, y * .9))) + .025 * math.sin(a * 9 + sd) * (y / h); V.append((q * w * math.cos(a), q * w * math.sin(a), y + .06 * noise.noise(Vector((a * 2, sd, y))) * (y > 0)))
    for j in range(len(prof) - 1):
        for i in range(n): t = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]; Fa.append([a * (n + 1) + b for a, b in t]); U += [(b / n * r * math.tau / 2.74, a * h / 8 / 2.74) for a, b in t]
    o = obj("sack", V, Fa, U, ["hessian_380"], None, 180); weld(o); shade(o, 80); part(at(o, x, 0, z), "furniture"); V, Fa, C, U = [], [], [], []; N = 2600 if Q == "pc" else 1500; big = bean if Q == "pc" else bean * 1.45; rr = random.Random(int(sd * 9))
    top = lambda q: h * .90 + .24 * r * (1 - (q / r) ** 2) + .02
    m = 24; V += [(0, 0, top(0) - big * .4)] + [(r * .94 * math.cos(i / m * math.tau), r * .94 * math.sin(i / m * math.tau), h * .90 - big * .4) for i in range(m)]
    for i in range(m): Fa.append([0, 1 + i, 1 + (i + 1) % m]); C += [(*[c * .5 for c in colour], 1)] * 3; U += [(0, 0)] * 3
    ico = [Vector(v) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]; fc = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    for i in range(N):
        q = r * (.91 if Q == "pc" else .87) * math.sqrt((i + .5) / N); a = i * 2.39996
        # On the phone a bean is only its upper half, so it may lean a little but never show its open side.
        rot = Matrix.Rotation(rr.random() * 6, 3, Vector((rr.random() - .5, rr.random() - .5, rr.random()))) if Q == "pc" else Matrix.Rotation(rr.uniform(-.3, .3), 3, "X") @ Matrix.Rotation(rr.random() * 6.3, 3, "Z")
        b = len(V); s = big * rr.uniform(.8, 1.2); w = [rr.uniform(.72, 1.22) for _ in range(3)]; c = [min(1, v * w[0] * (1 + .15 * (t - 1))) for v, t in zip(colour, w)]
        V += [rot @ Vector((v.x * s, v.y * s * .72, v.z * s * .55)) + Vector((q * math.cos(a), q * math.sin(a), top(q) + rr.uniform(-.02, .03))) for v in ico]
        for f in fc[:4] + (fc[4:] if Q == "pc" else []): Fa.append([b + g for g in f]); C += [(*c, 1)] * 3; U += [(0, 0)] * 3
    bo = obj("beans", V, Fa, U, ["beans"], None, 180, C); weld(bo, 1e-4); shade(bo, 180); part(at(bo, x, 0, z), "beans_%d" % int(abs(x))); solid(x, h / 2, z, r * 1.8, h, r * 1.8, kind="sack")
def lamp_and_fan():
    cord = [(12.5, 3, 28), (12.52, 3.02, 25), (12.5, 3, 21.2)]; part(tube("cord", cord, .045, 6 if Q == "pc" else 4, "rubber"), "lamp"); n = 28 if Q == "pc" else 12; st = {"strip": [0, 0, 2048, 300]}
    part(at(lathe("shade", [("strip", [(.16, 1.45), (.2, 1.42), (.25, 1.1), (1.25, .55), (1.3, .5), (1.24, .52), (.24, 1.02), (0, 1.05)])], st, n, "green_enamel", smooth=50), 12.5, 19.75, -3), "lamp"); b = load("lightbulb_01", "2k"); ground(b); move(b, s=1.5, rx=math.pi); ground(b); part(at(b, 12.5, 19.1, -3), "lamp")
    for m in b.data.materials: m.name = {"lightbulb_01_glass": "bulb_glow", "lightbulb_01_base": "lightbulb_01"}.get(m.name, m.name)
    f = [tube("rod", [(0, 0, 0), (0, 0, 3.2)], .1, 8, "white_metal"), lathe("motor", [("strip", [(0, -.5), (.5, -.48), (.95, -.3), (1.05, 0), (.95, .3), (.4, .5), (0, .52)])], st, n, "white_metal", smooth=50)]
    for i in range(3):
        a = i / 3 * math.tau; bl = box("blade", 5.2, 1.25, .06, None, .02, 1, "white_metal", 3, uv_scale=10, inset=.12); move(bl, 3.9, 0, 0, rx=.16); arm = box("arm", 1.2, .25, .06, None, .02, 1, "white_metal", uv_scale=10); move(arm, 1.2, 0, .02); f += [move(bl, rz=a), move(arm, rz=a)]
    part(join(f, "fan"), "fan"); PLAN["marks"]["fan"] = [-4.0, 24.6, 1.0]
def robots_box(x=3.4, z=14.8, w=6.6, d=5.0, h=5.4):
    """The big cardboard box the robots come out of. Its front, towards the shop, stands open."""
    t = .13; f = z - d / 2; c = "cardboard"; sub = 8 if Q == "pc" else 2
    def wall(cx, y, cz, ww, hh, dd, yaw=0., seed=1): part(at(box("cb", ww, dd, hh, None, .03, 1, c, sub, 0, .12, seed, UNITS.get(c, 10)), cx, y, cz, yaw), "furniture")
    wall(x, .0, z, w, .1, d, 0, 1); wall(x, 0, z + d / 2, w, h, t, 0, 2); wall(x - w / 2, 0, z, d, h, t, math.pi / 2, 3); wall(x + w / 2, 0, z, d, h, t, math.pi / 2, 4); wall(x, h - .02, z, w + .1, t, d + .1, 0, 5)
    for s, a in ((-1, .62), (1, .85)): l = 3.0; wall(x + s * (w / 2 + math.sin(a) * l / 2), 0.02, f - math.cos(a) * l / 2, l, h - .1, t, s * (math.pi / 2 - a) + (0 if s < 0 else 0), 6 + s)
    for y in (1.9,): plank("furniture", x, h + .06, z, w * .98, .035, .62, "paper", .01, hit=False)
    solid(x, h / 2, z + d / 2, w, h, .3, kind=c); solid(x, h, z, w + .1, .3, d + .1, kind=c)
    for s in (-1, 1): solid(x + s * w / 2, h / 2, z, .3, h, d, kind=c)
    for s, a in ((-1, .62), (1, .85)): solid(x + s * (w / 2 + math.sin(a) * 1.5), h / 2, f - math.cos(a) * 1.5, 3.0, h, .3, s * (math.pi / 2 - a), kind=c)
    PLAN["marks"]["box"] = [x, 0, z]; spot(x - 1.6, h + .16, z, .3, MEDIUM, 8); spot(x + 1.7, h + .16, z - .4, 1.0, SMALL, 8)
def window_bars():
    z0, z1, y0, y1 = E2 + 6, E2 + 13, 18, 24; x = -W - .5
    for i in range(6): z = z0 + (z1 - z0) * (i + .5) / 6; part(tube("bar", [(x, -z, y0), (x, -z, y1)], .11, 8 if Q == "pc" else 5, "rust_metal"), "trim")
    for y in (y0, y1): plank("trim", -W - .1, y - .3, (z0 + z1) / 2, 1.2, .6, z1 - z0 + 1, "green_paint", .08, hit=False)
    for z in (z0, z1): plank("trim", -W - .1, y0, z, 1.2, y1 - y0, .5, "green_paint", .08, hit=False)
import objects as OB
def furnish():
    left = lambda u, o: (-W + o, -2.6 + u, math.pi / 2); back = lambda u, o: (-6.5 + u, B + o, 0.); right = lambda u, o: (W - o, -6.8 - u, -math.pi / 2)
    shelving(left, 28, 4); shelving(back, 23, 4, 3.8); shelving(right, 19.4, 3)
    # the three ways up in the front room
    for y in (9.2, 14.8, 20.3): bracket(-W + 1.35, y, 13.2, 2.7, 2.9, "left"); bracket(6.5, y, B + 1.4, 2.7, 2.8, "back")
    for y in (3.3, 9.6, 14.8, 20.3): bracket(W - 1.35, y, 4.1, 2.7, 2.3, "right")
    scan("wooden_crate_02", -19.9, 0, 14.4, .06, .62, None, 1500); scan("wooden_crate_01", -20.1, 2.82, 14.7, 1.62, .72, None, 1500, hit=2.35); solid(-21.95, 1.45, 14.4, 1.1, 2.9, 7.2); ladder(1.2, -9.7, math.pi / 2 - .12)
    counter(); fridge(); lamp_and_fan(); window_bars(); robots_box()
    open_sack(-14.6, -10.9, 1.75, 3.1, (.84, .47, .25), .085); open_sack(-10.9, -11.4, 1.6, 2.8, (.50, .29, .19), .15); open_sack(-7.4, -10.6, 1.65, 2.9, (.86, .80, .66), .08)
    scan("wicker_basket_01", 8.0, 0, 9.5, .3, 1.1, 9000, 1600); scan("wooden_bucket_02", -8.2, 0, 13.6, .3, .72, None, 1500); scan("wooden_broom", 7.2, 0, B + .75, 0, 1, None, 1200, hit=False)
    scan("metal_jug", 15.6, 0, 8.6, .5, 1.6, None, 1000, kind="metal"); scan("plastic_crate_02", -13.4, 0, 14.6, .2, .95, None, 1700)
    # the store
    rack = [4.3, 9.2, 14.1, 19.0]
    for x in (-15.2, -5.3):
        scan("worn_metal_rack", x, 0, -36.3, 0, 1, None, 1500, hit=False)
        for lv, y in enumerate(rack):
            solid(x, y - .15, -36.3, 9.2, .3, 6.0, kind="metal"); put = lambda a, o, x=x: (x + a, E2 + .4 + o, 0.)
            tall = (rack + [H])[lv + 1] - y - .4
            for i in range(3 if lv < 3 else 2): spot(x - 3 + i * 3, y, -34.7 + R.uniform(-.2, .2), R.uniform(-.3, .3), R.choice([SMALL, MEDIUM, MEDIUM, MEDIUM]), tall)
            if lv < 3: row_of_goods(put, 8.6, y, tall, 1.6)
        for a in (-4.4, 4.4):
            for z in (-39.0, -33.6): solid(x + a, 9.5, z, .3, 19, .3, kind="metal")
        for i in range(2): spot(x - 2.2 + i * 4.4, 0, -35.8, R.uniform(-.3, .3), [MEDIUM, SMALL][i], 3.8)
    ladder(3.6, -33.2, -.1); bracket(1.6, 16.7, E2 + 1.45, 3.0, 2.9, "back")
    scan("painted_wooden_cabinet", 13.0, 0, -36.2, .02, 1, None, 1700)
    for x, z, y, yaw in ((20.6, -23.6, 0, .03), (20.5, -30.0, 0, -.05), (20.7, -29.6, 2.82, .06), (20.4, -36.0, 0, .02), (20.6, -35.9, 2.82, -.04), (20.5, -35.6, 5.64, .05)): scan("wooden_crate_02", x, y, z, yaw, .62, None, 1100)
    scan("vintage_wooden_drawer_01", -19.4, 0, -25.0, math.pi / 2, .66, None, 2200); scan("hand_truck", 6.4, 0, -21.4, .5, 1, None, 1800, hit=False); scan("wicker_basket_02", -10.5, 0, -22.0, .4, 1.5, None, 1700); scan("power_box_01", W - .5, 13, -24, 0, 1, 9000, 1200, hit=False) if False else None
    scan("plastic_crate_02", -20.0, 0, -33.4, 1.2, .95, None, 1500); scan("metal_jug", 9.6, 0, -37.6, .5, 1.6, None, 900, kind="metal")
    # places on the floor, on furniture and on the way
    for x, z, yaw, s in ((-15.6, 2.0, 1.4, LARGE), (-15.4, 7.6, 1.7, LARGE), (-15.8, -4.0, 1.5, LARGE), (-6.0, -4.6, .4, LARGE), (-3.6, 6.4, 2.2, LARGE), (12.4, 13.2, 3.0, LARGE), (6.8, 2.6, -1.4, LARGE), (6.9, -5.6, -1.7, LARGE), (-3.2, 14.4, 2.8, LARGE), (16.6, 14.6, 3.6, LARGE), (-3.2, -11.0, .1, LARGE), (16.2, -14.4, .4, LARGE), (1.6, -26.6, .6, LARGE), (-6.6, -27.0, 1.0, LARGE), (-14.6, -29.6, 2.0, LARGE), (-12.0, -23.0, .2, LARGE), (12.0, -30.6, 1.2, LARGE), (15.4, -22.6, .7, LARGE), (1.0, -21.6, 3.0, LARGE), (-19.6, -37.4, 1.4, LARGE), (7.4, -29.4, 2.4, LARGE), (17.0, -31.2, .3, LARGE), (9.2, 14.8, 3.1, LARGE), (4.4, -14.6, .2, LARGE), (-10.6, 2.6, .8, LARGE), (1.6, 1.6, .5, LARGE),
      (-12.0, 9.6, 1.0, MEDIUM), (8.6, -12.2, .4, MEDIUM), (-7.8, 9.4, 2.0, MEDIUM), (16.2, 4.6, -1.0, MEDIUM), (-1.6, -23.6, .3, MEDIUM), (14.0, -27.2, .6, MEDIUM), (-17.6, -20.9, 2.8, MEDIUM), (8.2, 6.4, -1.2, MEDIUM), (-10.4, -7.8, .3, MEDIUM), (16.4, -1.0, 1.4, SMALL), (-9.8, -30.8, 1.4, SMALL), (9.0, -23.4, 2.4, SMALL), (3.4, 6.6, 1.3, SMALL), (-14.2, 11.8, 2.2, SMALL), (7.8, -1.6, -1.5, SMALL), (16.0, -7.6, 1.6, SMALL)): spot(x, 0, z, yaw, s, 9)
    for x, y, z, yaw, s, t in ((-19.9, 5.2, 13.4, 1.6, SMALL, 3), (-20.1, 5.2, 16.0, 2.2, SMALL, 3), (10.6, 11.8, -36.0, .2, MEDIUM, 9), (13.4, 11.8, -35.6, -.2, SMALL, 9), (16.2, 11.8, -36.2, .1, MEDIUM, 9), (20.5, 2.85, -23.4, -1.5, LARGE, 9), (20.4, 5.66, -30.6, -1.6, MEDIUM, 9), (20.4, 5.66, -28.0, -1.3, SMALL, 9), (20.4, 8.46, -36.4, -1.4, SMALL, 9), (-19.4, 7.2, -27.6, 1.5, MEDIUM, 9), (-19.2, 7.2, -24.4, 1.6, SMALL, 9), (-19.6, 7.2, -22.0, 1.4, MEDIUM, 9), (.5, 13.3, -9.7, 0, SMALL, 6)): spot(x, y, z, yaw, s, t)
    # paper on the walls
    sheet_of_paper("credit", 12.4, 23.8, B + .02, 6.6, 3.8, "z", yaw=.0); sheet_of_paper("calendar", 19.3, 16.5, F - .02, 3.1, 4.5, "-z"); sheet_of_paper("cola", -20.0, 21.6, F - .02, 3.9, 5.7, "-z") if False else None; sheet_of_paper("cola", 14.7, 13.5, F - .02, 4.6, 6.8, "-z"); sheet_of_paper("prices", 19.8, 8.6, B + .02, 2.6, 4.1, "z") if False else None
    sheet_of_paper("prices", x := 6.6, 8.0, B + .02, .01, .01, "z") if False else None; sheet_of_paper("tea", -19.8, 21.5, F - .02, 4.0, 5.3, "-z"); sheet_of_paper("prices", W - .02, 13.2, 14.8, 2.7, 4.3, "-x"); sheet_of_paper("clock", 12.4, 24.6, B2 - .02, 3.4, 3.4, "-z"); sheet_of_paper("note", 14.02, 7.6, 1.0, 1.7, 1.2, "x"); sheet_of_paper("tea", -W + .02, 14, -22.4, 4.4, 5.8, "x")
def whole(): building(); shutter(); furnish()
# ------------------------------------------------------------------------------- out
def write():
    objs = []
    for g, ps in PIECES.items(): o = tidy(join(ps, g)); objs.append(o)
    for o in objs:      # everything needs the same layers
        if "Col" not in o.data.color_attributes: a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); a.data.foreach_set("color", [0, 0, .5, 1.] * len(o.data.loops))
    export(objs, f"{ROOT}/build/glb/{Q}/shop.glb"); print("SHOP", Q, {o.name: tris(o) for o in objs}, sum(map(tris, objs)), "solids", len(PLAN["solid"]), "spots", len(PLAN["spots"]), [sum(q["size"] == i for q in PLAN["spots"]) for i in range(3)])
    if Q == "pc": json.dump(PLAN, open(ROOT + "/scenes/shop_plan.json", "w"), indent=0)
if __name__ == "__main__":
    for Q in [a for a in sys.argv[1:] if a in ("pc", "phone")] or ["pc", "phone"]:
        fresh(); PIECES.clear(); ROW[0] = 0; R.seed(7); PLAN["solid"].clear(); PLAN["spots"].clear(); PLAN["marks"].clear(); whole(); write()
