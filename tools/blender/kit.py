"""Small helpers for building models in Blender by script. 1 Blender unit = 1 game unit = 10 cm. Z is up here; the exporter turns it."""
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, noise
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
T = 2048.0
def fresh(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)
def obj(name, verts, faces, uvs=None, mats=None, face_mats=None, smooth=40, colors=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if uvs:
        l = me.uv_layers.new(name="UVMap"); l.data.foreach_set("uv", [c for uv in uvs for c in uv])
    for m in (mats or []): me.materials.append(mat(m))
    if face_mats: me.polygons.foreach_set("material_index", face_mats)
    if colors:
        c = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", [x for q in colors for x in q])
    me.update(); shade(o, smooth); return o
def shade(o, angle=40):
    me = o.data; me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if angle < 180: me.set_sharp_from_angle(angle=math.radians(angle))
def uvrect(rect, u, v):
    """0..1 inside a rectangle of the texture; v runs down like the picture."""
    x, y, w, h = rect; return ((x + u * w) / T, 1 - (y + v * h) / T)
def lathe(name, parts, L, seg=48, material=None, z0=0., z1=1., cap=1., smooth=40, turn=0., wobble=0., repeat=1):
    """parts: [(region, [(r, z), ...]), ...] from the bottom to the top. Regions: wrap, strip, top, bottom."""
    V, F, U, M = [], [], [], []; mats = [material or name]
    for region, pts in parts:
        mi = 0
        if ":" in region: region, m = region.split(":"); m in mats or mats.append(m); mi = mats.index(m)
        total = sum(math.dist(a, b) for a, b in zip(pts, pts[1:])) or 1; run = 0; base = len(V); lens = [0]
        for a, b in zip(pts, pts[1:]): run += math.dist(a, b); lens.append(run)
        for (r, z) in pts:
            for i in range(seg + 1):
                t = (i / seg) * math.tau; k = 1 + wobble * noise.noise(Vector((math.cos(t) * 1.7, math.sin(t) * 1.7, z * 1.3)))
                V.append((r * k * math.cos(t + turn), r * k * math.sin(t + turn), z))
        def uv(j, i, f=0):
            r, z = pts[j]; t = i / seg
            if region == "wrap": return uvrect(L["wrap"], t * repeat - f if repeat > 1 else t, 1 - (z - z0) / (z1 - z0))
            if region in ("top", "bottom"): a = t * math.tau; return uvrect(L[region], .5 + .5 * r / cap * math.cos(a - math.pi / 2), .5 - .5 * r / cap * math.sin(a - math.pi / 2) * (1 if region == "top" else -1))
            return uvrect(L["strip"], t, lens[j] / run if run else .5)
        for j in range(len(pts) - 1):
            for i in range(seg):
                a, b, c, d = base + j * (seg + 1) + i, base + j * (seg + 1) + i + 1, base + (j + 1) * (seg + 1) + i + 1, base + (j + 1) * (seg + 1) + i
                q = [(a, (j, i)), (b, (j, i + 1)), (c, (j + 1, i + 1)), (d, (j + 1, i))]
                if pts[j][0] < 1e-6: q.pop(1)
                elif pts[j + 1][0] < 1e-6: q.pop(2)
                F.append([k for k, _ in q]); U += [uv(*s, int(i / seg * repeat + 1e-6)) for _, s in q]; M.append(mi)
    o = obj(name, V, F, U, mats, M, 180); weld(o); shade(o, smooth); return o
def weld(o, d=1e-5):
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=d); b.to_mesh(o.data); b.free()
def arc(cx, cz, r, a0, a1, n=5):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
def box(name, w, d, h, L=None, bevel=.03, seg=2, material=None, sub=0, bulge=0., crumple=0., seed=0, uv_scale=None, smooth=40, z=0., inset=0.):
    """A box standing on the floor with rounded edges. L: faces of a printed box; uv_scale: repeats a surface, units per texture."""
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.scale(b, vec=(w, d, h), verts=b.verts); bmesh.ops.translate(b, vec=(0, 0, h / 2), verts=b.verts)
    if sub: bmesh.ops.subdivide_edges(b, edges=b.edges, cuts=sub, use_grid_fill=True)
    sharp = [e for e in b.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1]
    if bevel: bmesh.ops.bevel(b, geom=sharp, offset=bevel, segments=seg, profile=.5, affect="EDGES", clamp_overlap=True)
    uvl = b.loops.layers.uv.new("UVMap"); b.faces.ensure_lookup_table(); b.normal_update()
    def side(n):
        a = [abs(n.x), abs(n.y), abs(n.z)]; k = a.index(max(a)); return ("right" if n.x > 0 else "left") if k == 0 else ("back" if n.y > 0 else "front") if k == 1 else ("top" if n.z > 0 else "bottom")
    off = random.Random(seed); ox, oy = off.random(), off.random()
    for f in b.faces:
        s = side(f.normal)
        for l in f.loops:
            x, y, zz = l.vert.co
            if L:
                u = {"front": x / w + .5, "back": .5 - x / w, "right": y / d + .5, "left": .5 - y / d, "top": x / w + .5, "bottom": x / w + .5}[s]; v = {"top": .5 - y / d, "bottom": .5 + y / d}.get(s, 1 - zz / h); l[uvl].uv = uvrect(L[s], u, v)
            else:
                k = uv_scale or 10; l[uvl].uv = {"front": (x / k, zz / k), "back": (-x / k, zz / k), "right": (y / k, zz / k), "left": (-y / k, zz / k)}.get(s, (x / k, y / k)); l[uvl].uv.x += ox; l[uvl].uv.y += oy
    if inset:       # a second line inside every edge: between the two the paint is rubbed off
        col = b.loops.layers.float_color.new("Col"); old = set(b.verts); flat = [f for f in b.faces if max(abs(c) for c in f.normal) > .999 and min(max(e.calc_length() for e in f.edges), min(e.calc_length() for e in f.edges)) > inset * 2.3]
        bmesh.ops.inset_individual(b, faces=flat, thickness=inset, use_even_offset=True); tone = off.random()
        for f in b.faces:
            for l in f.loops: l[col] = (1. if l.vert in old else 0., 0, tone, 1)
    for v in b.verts:
        x, y, zz = v.co; nx, ny, nz = x / w * 2, y / d * 2, zz / h * 2 - 1
        if bulge: v.co.x += w * bulge * nx * (1 - ny ** 2) * (1 - nz ** 2) * .5; v.co.y += d * bulge * ny * (1 - nx ** 2) * (1 - nz ** 2) * .9; v.co.z += h * bulge * .4 * max(nz, 0) * (1 - nx ** 2) * (1 - ny ** 2)
        if crumple: v.co += Vector(noise.noise_vector(Vector((x, y, zz)) * 1.6 + Vector((seed, 0, 0)))) * crumple * (0 if zz < .001 else 1)
        v.co.z += z
    me = bpy.data.meshes.new(name); b.to_mesh(me); b.free(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.materials.append(mat(material or name)); shade(o, smooth); return o
def tube(name, pts, r, seg=8, material="metal", rect=None, closed=False, uv_len=4.):
    """A round bar along points. Flat parts of the texture: rect (pixels)."""
    pts = [Vector(p) for p in pts]; V, F, U = [], [], []; n = len(pts); up = None; run = 0
    for i, p in enumerate(pts):
        d = ((pts[(i + 1) % n] if closed or i < n - 1 else p) - (pts[i - 1] if closed or i else p)).normalized()
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); s = d.cross(up); q = r[i] if isinstance(r, (list, tuple)) else r
        for k in range(seg): a = k / seg * math.tau; V.append(p + (up * math.cos(a) + s * math.sin(a)) * q)
    m = n if closed else n - 1; ln = [0]
    for i in range(m): ln.append(ln[-1] + (pts[(i + 1) % n] - pts[i]).length)
    for i in range(m):
        for k in range(seg):
            j = (i + 1) % n; F.append([i * seg + k, i * seg + (k + 1) % seg, j * seg + (k + 1) % seg, j * seg + k])
            for t, c in ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)): u, v = ln[t] / (ln[-1] if rect else uv_len), c / seg; U.append(uvrect(rect, u, v) if rect else (u, v * .2))
    if not closed:
        for i, rev in ((0, True), (n - 1, False)): c = [i * seg + k for k in range(seg)]; F.append(c[::-1] if rev else c); U += [uvrect(rect, .5, .5) if rect else (0, 0)] * seg
    return obj(name, V, F, U, [material], None, 50)
def join(objs, name):
    objs = [o for o in objs if o]; bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = o.data.name = name; return o
def apply(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
def move(o, x=0, y=0, z=0, rz=0, rx=0, ry=0, s=1):
    o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Scale(s, 4)); return o
def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
def decimate(o, target):
    n = tris(o)
    if n <= target: return o
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = target / n; m.use_collapse_triangulate = True; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d"); return o
def load(name, size="2k", pick=None, drop=None):
    """A Poly Haven model, joined and at game scale, standing in the middle of the floor."""
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{ROOT}/raw/models/{name}/{size}/{name}_{size}.gltf"); new = [o for o in bpy.data.objects if o not in before]; keep = []
    for o in new:
        if o.type == "MESH" and (not pick or any(p in o.name for p in pick)) and not (drop and any(p in o.name for p in drop)): keep.append(o)
    for o in keep: w = o.matrix_world.copy(); o.parent = None; o.matrix_world = w; apply(o)
    for o in new:
        if o not in keep: bpy.data.objects.remove(o)
    o = join(keep, name); o.data.transform(Matrix.Scale(10, 4))
    for m in o.data.materials: m.name = m.name.split(".")[0]
    ground(o); return o
def tidy(o):
    """One slot for each surface, by its plain name."""
    names = []; to = []
    for m in o.data.materials:
        n = m.name; n = n[:-4] if n[-4:-3] == "." and n[-3:].isdigit() else n
        if n not in names: names.append(n)
        to.append(names.index(n))
    idx = [0] * len(o.data.polygons); o.data.polygons.foreach_get("material_index", idx); idx = [to[i] for i in idx]
    for m in list(bpy.data.materials):
        if m.name in names: pass
    o.data.materials.clear()
    for n in names: o.data.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    o.data.polygons.foreach_set("material_index", idx); o.data.update(); return o
def size(o): c = [v.co for v in o.data.vertices]; return [(min(q[i] for q in c), max(q[i] for q in c)) for i in range(3)]
def ground(o, centre=True):
    (a, b), (c, d), (e, _) = size(o); o.data.transform(Matrix.Translation((-(a + b) / 2 if centre else 0, -(c + d) / 2 if centre else 0, -e))); return o
def export(o, path):
    os.makedirs(os.path.dirname(path), exist_ok=True); bpy.ops.object.select_all(action="DESELECT")
    for q in (o if isinstance(o, list) else [o]): q.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_materials="EXPORT", export_image_format="NONE", export_apply=False, export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
def copy(o):
    q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); return q
