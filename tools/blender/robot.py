"""The wind-up tin robot, in separate hard parts that the game moves. robot.py  writes build/glb/{pc,phone}/robot.glb and dart.glb
Every part is modelled round its own joint. Front is -Y here (+Z in the game)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from kit import *; sys.path.insert(0, ROOT + "/tools/objects"); import spec
L = spec.LAYOUT["robot"]
def on(k, **more): d = {f: L[k] for f in ("front", "back", "right", "left", "top", "bottom")}; d.update({a: L[b] for a, b in more.items()}); return d
def rod(r, z0, z1, k, n, m="robot", e=None):
    """A round part standing up, with rounded ends."""
    e = min(r * .3, (z1 - z0) * .3) if e is None else e; t = {"wrap": L[k], "strip": L[k], "top": L[k], "bottom": L[k]}
    return lathe("rod", [("top", [(0, z0), (r - e, z0)]), ("strip", arc(r - e, z0 + e, e, -90, 0, 3) + arc(r - e, z1 - e, e, 0, 90, 3)), ("top", [(r - e, z1), (0, z1)])], t, n, m, z0, z1, r, 45)
def ball(r, k, n, m="robot"): t = {"wrap": L[k], "strip": L[k], "top": L[k]}; return lathe("ball", [("strip", arc(0, 0, r, -90, 90, max(4, n // 3)))], t, n, m, -r, r, r, 80)
def screw(x, y, z, axis, r=.035): o = rod(r, 0, .02, "steel", 10); return move(o, x, y, z, **({"rx": math.pi / 2} if axis == "y" else {"ry": math.pi / 2 * (1 if x > 0 else -1)}))
def build(q):
    hi = q == "pc"; n = 32 if hi else 14; b = 4 if hi else 1; P = {}
    body = box("t", .98, .66, .86, dict(L), .07, b, "robot", 0)
    for v in body.data.vertices: k = 1 - .07 * (v.co.z / .86 - .5); v.co.x *= k; v.co.y *= k      # a little narrower at the shoulders
    parts = [body, move(rod(.40, -.05, .02, "dark", n), 0, 0, 0), move(box("plate", .62, .05, .465, on("plain", front="chest"), .018, b, "robot_color"), 0, -.335, .30), rod(.20, .85, .95, "steel", n), rod(.235, .855, .885, "brass", n)]
    for x in (-.27, .27): parts.append(move(screw(x, 0, 0, "y", .026), 0, -.355, .335)); parts.append(move(screw(x, 0, 0, "y", .026), 0, -.355, .73))
    for x in (-1, 1): parts.append(move(rod(.15, 0, .09, "plain", n, "robot_color"), x * .455, 0, .68, ry=x * math.pi / 2))
    parts.append(move(rod(.09, 0, .07, "brass", n), 0, .31, .50, rx=-math.pi / 2)); P["body"] = join(parts, "body")
    head = box("h", .74, .60, .52, on("cheek", front="face", back="nape", top="top", bottom="top"), .085, b, "robot"); parts = [head]
    for x in (-1, 1):
        parts += [move(rod(.125, 0, .05, "brass", n), x * .17, -.29, .335, rx=math.pi / 2), move(rod(.135, 0, .07, "plain", n, "robot_color"), x * .36, 0, .27, ry=x * math.pi / 2), move(rod(.05, 0, .17, "steel", n // 2 + 4), x * .36, 0, .27, ry=x * math.pi / 2)]
    parts += [rod(.17, .505, .56, "brass", n), move(ball(.13, "plain", n, "robot_color"), 0, 0, .56), rod(.022, .66, .84, "steel", 8), move(ball(.045, "brass", 12), 0, 0, .85)]
    P["head"] = join(parts, "head")
    P["eyes"] = join([move(lathe("e", [("top", [(.092, 0)] + [(.092 * math.cos(math.radians(a)), .045 * math.sin(math.radians(a))) for a in (20, 45, 70)] + [(0, .045)])], {"top": L["plain"], "strip": L["plain"], "wrap": L["plain"]}, n, "robot_eye", 0, .1, .1, 80), x * .17, -.335, .335, rx=math.pi / 2) for x in (-1, 1)], "eyes")
    # an arm hangs down from its shoulder; a clamp for a hand
    def arm(clamp):
        parts = [ball(.125, "steel", n), rod(.092, -.33, -.05, "limb", n), move(ball(.10, "brass", n), 0, 0, -.35)]
        low = [rod(.085, -.60, -.36, "limb", n), rod(.105, -.66, -.59, "plain", n, "robot_color")]
        if clamp:
            pts = lambda s: [(s * (.03 + .10 * math.sin(t * math.pi)), 0, -.66 - .22 * t) for t in [i / (8 if hi else 4) for i in range((8 if hi else 4) + 1)]]
            low += [tube("c", pts(s), .032, 10 if hi else 5, "robot", L["steel"]) for s in (-1, 1)]
        return join(parts, "x"), join(low, "y")
    P["arm"], P["forearm"] = arm(True); P["arm"].name = P["arm"].data.name = "arm"; P["forearm"].name = P["forearm"].data.name = "forearm"
    move(P["forearm"], 0, 0, .35)
    P["leg"] = join([ball(.11, "steel", n), rod(.10, -.40, -.05, "limb", n), rod(.13, -.44, -.36, "brass", n), move(box("f", .34, .54, .17, on("plain", bottom="dark"), .055, b, "robot_color"), 0, -.06, -.60), move(box("s", .36, .56, .045, on("dark"), .015, 1, "robot"), 0, -.06, -.62)], "leg")
    # the key, turning round its own shaft (which points back)
    def wing(s): return [(s * (.05 + .17 * (1 - math.cos(t)) * .5 * 2 * .5 + .075 * (1 - math.cos(t))), 0, .115 * math.sin(t)) for t in [i / (18 if hi else 9) * math.tau for i in range(18 if hi else 9)]]
    key = [rod(.035, 0, .26, "brass", 12)] + [move(tube("w", wing(s), .030, 10 if hi else 5, "robot", L["brass"], True), 0, 0, .30) for s in (-1, 1)] + [move(box("m", .13, .05, .16, on("brass"), .02, b, "robot"), 0, 0, .22)]
    P["key"] = move(join(key, "key"), rx=-math.pi / 2)
    # the launcher, held at its grip, pointing forward
    m = 28 if hi else 12; f = lambda o, z, y=0.: move(o, 0, y, z, rx=math.pi / 2)
    gun = [move(box("g", .13, .17, .30, on("dark"), .04, b, "robot"), 0, .02, -.24, rx=-.25), move(box("r", .17, .56, .20, on("steel", right="gun", left="gun"), .04, b, "robot"), 0, -.12, -.01), f(rod(.085, 0, .50, "steel", m), .09, -.36), f(rod(.108, .0, .07, "brass", m), .09, -.40), f(rod(.108, .43, .50, "brass", m), .09, -.36), f(rod(.075, 0, .16, "brass", m), .09, .15 + .16), f(rod(.03, 0, .12, "steel", 10), .09, .42), move(ball(.05, "plain", 12, "robot_color"), 0, .43, .09), move(box("s", .02, .04, .06, on("dark"), .006, 1, "robot"), 0, -.80, .18)]
    gun += [f(tube("sp", [(.095 * math.cos(t), .095 * math.sin(t), .02 + t * .0085) for t in [i / 10 * math.tau for i in range(int(10 * 7))]], .009, 6 if hi else 3, "robot", L["steel"]), .09, -.40)]
    gun.append(f(rod(.055, -.02, .10, "tip", m), .09, -.86)); P["launcher"] = join(gun, "launcher")
    tr = [tube("tg", [(0, -.12, -.02), (0, -.16, -.10), (0, -.08, -.15), (0, -.02, -.13)], .014, 8 if hi else 4, "robot", L["steel"])]; P["launcher"] = join([P["launcher"]] + tr, "launcher")
    return list(P.values())
def dart(q): n = 20 if q == "pc" else 8; return move(join([rod(.055, 0, .42, "foam", n), rod(.062, .42, .56, "tip", n)], "dart"), rx=math.pi / 2)
if __name__ == "__main__":
    for q in ("pc", "phone"):
        fresh(); ps = [tidy(p) for p in build(q)]
        for p in ps: shade(p, 45); print("ROBOT", q, p.name, tris(p), ["%.2f..%.2f" % s for s in size(p)], [m.name for m in p.data.materials], flush=True)
        export(ps, f"{ROOT}/build/glb/{q}/robot.glb"); fresh(); export(tidy(dart(q)), f"{ROOT}/build/glb/{q}/robot_dart.glb")
