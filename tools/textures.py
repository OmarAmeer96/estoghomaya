#!/usr/bin/env python3
"""Writes the finished textures of both sets from raw/, tools/materials/ and build/objects/ into assets/{objects,shop,flat,robot}/{pc,phone}/.
Each material is three pictures: diff (colour), nor (normal), arm (occlusion, roughness, metal). textures.py [names]"""
import os, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT + "/tools/objects"); import spec
# name: (folder, where it comes from, size on computers, size on phones, size of its arm on phones)
M = {}
for n in spec.SIZE:
    if n != "tea_glass": M[n] = ("objects", "build", 2048, 1024 if n not in ("matchbox", "soap_bar", "bulb_box", "tuna_tin") else 512, 512)
for n in ("goods", "papers"): M[n] = ("shop", "build", 2048, 1024, 512)
M["robot"] = ("robot", "build", 2048, 1024, 1024)
for n in ("can_1", "can_2", "soda_bottle_1"): M[n] = ("objects", "build", 2048, 1024, 512)
for n, s in {"alarm_clock_01": "", "boombox": "boombox", "boombox_speakers": "boombox", "vintage_electric_kettle": "", "Lantern_01_brass": "Lantern_01", "pot_enamel_01": "", "cardboard_box_01": "", "wooden_stool_01": "", "plastic_crate_03": ""}.items(): M[n] = ("objects", "model:" + (s or n), 2048, 1024, 512)
for n in "worn_metal_rack CashRegister_01 wicker_basket_01 wicker_basket_02 wooden_broom wooden_broom_bristles wooden_crate_01 wooden_crate_02 wooden_ladder vintage_wooden_drawer_01 painted_wooden_cabinet lightbulb_01 metal_jug hand_truck plastic_crate_02 wooden_bucket_02 ".split(): M[n] = ("shop", "model:" + {"wooden_broom_bristles": "wooden_broom"}.get(n, n), 2048, 1024 if n in ("worn_metal_rack", "wooden_ladder", "painted_wooden_cabinet", "vintage_wooden_drawer_01") else 512, 512)
for n in "white_plaster_02 blue_plaster_weathered scuffed_cement wood_cabinet_worn_long ".split(): M[n] = ("shop", "texture", 4096, 2048, 1024)
for n in "green_metal_rust rusty_metal_02 hessian_380 distressed_painted_planks stained_pine".split(): M[n] = ("shop", "texture", 2048, 1024, 512)
for n in ("Tiles110",): M[n] = ("shop", "acg", 2048, 2048, 1024)
for n in "PaintedMetal006 PaintedMetal012 Metal007 Metal009 Cardboard004 Paper005".split(): M[n] = ("shop", "acg", 2048, 1024, 512)
# the flat
for n in ("cairo_tiles", "carpet"): M[n] = ("flat", "build", 2048, 1024, 512)
for n in ("wall_tiles", "flat_pictures"): M[n] = ("flat", "build", 2048, 1024 if n == "flat_pictures" else 512, 512)
for n in ("herringbone_parquet",): M[n] = ("flat", "texture", 2048, 1024, 512)
for n in ("marble_mosaic_tiles", "floral_jacquard", "rough_linen"): M[n] = ("flat", "texture", 2048, 512, 512)
for n, s in {"Sofa_01": "", "Armchair_01": "ArmChair_01", "GothicBed_01": "", "GothicCabinet_01": "", "vintage_cabinet_01_a": "vintage_cabinet_01", "vintage_cabinet_01_b": "vintage_cabinet_01", "GothicCommode_01": "", "CoffeeTable_01": "", "Chandelier_01": "", "vintage_grandfather_clock_01": "", "electric_stove": "", "Television_01": "",
             "ClassicConsole_01": "", "ClassicNightstand_01": "", "round_wooden_table_01": "", "painted_wooden_chair_01": "", "dining_chair_02": "", "small_lpg_tank": "", "wooden_bookshelf_worn": "", "SchoolDesk_01": "", "painted_wooden_nightstand": "", "old_bed_frame": "", "WoodenTable_01": "", "side_table_01": ""}.items():
    M[n] = ("flat", "model:" + (s or n), 2048, 1024 if n in ("Armchair_01", "GothicBed_01", "GothicCabinet_01", "vintage_cabinet_01_a", "CoffeeTable_01") else 512, 512)
for n, s in {"vintage_suitcase_01": "vintage_suitcase", "Ottoman_01": "", "jug_01": "", "mantel_clock_01": "", "standing_picture_frame_01": "", "wooden_candlestick": "", "tea_set_01": ""}.items(): M[n] = ("objects", "model:" + (s or n), 2048, 1024, 512)
M["photo_print"] = ("objects", "build", 1024, 512, 256)
FONT = ROOT + "/tools/fonts/Lalezar.ttf"
KEYS = {"diff": ("_diff_", "_col_"), "nor": ("_nor_gl_",), "arm": ("_arm_",)}
def source(n, k, want):
    w = M[n][1]
    if w == "build": return f"{ROOT}/build/objects/{n}_{k}.png"
    if w == "acg": return f"{ROOT}/tools/materials/{n}_{k}.jpg"
    base = w.split(":")[1] if ":" in w else n
    for size in (["4k"] if want > 2048 else []) + ["2k", "1k"]:
        d = f"{ROOT}/raw/" + (f"models/{base}/{size}/textures" if ":" in w else f"textures/{n}/{size}")
        if not os.path.isdir(d): continue
        c = sorted(f for f in os.listdir(d) if any(x in f for x in KEYS[k]) and f.lower().startswith(n.lower() + "_"))
        c = [f for f in c if f[len(n):].startswith(KEYS[k])] or c
        if c: return f"{d}/{c[0]}"
def our_register(im):
    """The scanned cash register carries somebody's jokes: other names, city badges and a foreign banknote. Here it is Uncle Shawky's."""
    from PIL import ImageDraw, ImageFont
    k = im.width / 1100; d = ImageDraw.Draw(im); box = lambda *b: tuple(int(v * k) for v in b)
    d.rectangle(box(826, 462, 866, 580), fill=(49, 49, 50)); f = ImageFont.truetype(FONT, int(30 * k)); t = Image.new("L", box(130, 44)); ImageDraw.Draw(t).text((t.width / 2, t.height / 2), "عم شوقي", 235, f, "mm", direction="rtl", language="ar"); t = t.rotate(90, expand=True)
    im.paste((232, 222, 196), box(827, 456), t)
    for x, y in ((231, 385), (262, 548), (300, 548)): d.ellipse(box(x - 18, y - 18, x + 18, y + 18), fill=(150, 44, 36)); d.ellipse(box(x - 11, y - 11, x + 11, y + 11), fill=(222, 208, 176))
    d.rectangle(box(977, 347, 1009, 411), fill=(222, 218, 206)); d.rectangle(box(925, 611, 979, 642), fill=(206, 191, 189)); note = im.crop(box(396, 95, 484, 195)); im.paste(note.resize((3, 3), Image.BOX).resize(note.size, Image.BICUBIC), box(396, 95)); return im
def one(n):
    folder, w, pc, phone, arm = M[n]; done = []
    for k in KEYS:
        src = source(n, k, pc)
        if not src and k == "arm":      # only a roughness picture, or nothing at all
            d = f"{ROOT}/raw/models/{w.split(':')[-1]}/2k/textures/"; r = next((d + f for f in os.listdir(d) if f.startswith(n) and "_rough_" in f), None)
            g = Image.open(r).convert("L") if r else Image.new("L", (256, 256), 190); im = Image.merge("RGB", (Image.new("L", g.size, 255), g, Image.new("L", g.size, 0)))
        elif not src: im = Image.new("RGB", (64, 64), (128, 128, 255))
        else: im = Image.open(src).convert("RGB")
        if n == "CashRegister_01" and k == "diff": im = our_register(im).point(lambda v: int(v * .8))      # its white side burnt out in the evening sun
        for q, s in (("pc", pc), ("phone", arm if k == "arm" else phone)):
            out = f"{ROOT}/assets/{folder}/{q}/{n}_{k}.jpg"; os.makedirs(os.path.dirname(out), exist_ok=True); s = min(s, im.width)
            (im if im.width == s else im.resize((s, s), Image.LANCZOS)).save(out, quality=(88 if s > 2048 else 93), subsampling=0 if k != "diff" else 2)
            imp = out + ".import"
            if not os.path.exists(imp): open(imp, "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=%d\nmipmaps/generate=true\nroughness/mode=0\ndetect_3d/compress_to=0\n' % (os.path.relpath(out, ROOT), "true" if k == "diff" else "false", 1 if k == "nor" else 2))
    return n
def shared():
    """The street outside (a CC0 panorama, out of focus) and the dust, stains and fingerprints every surface uses."""
    import numpy as np; from scipy.signal import fftconvolve
    os.makedirs(ROOT + "/assets/shop/both", exist_ok=True); im = Image.open(ROOT + "/raw/hdris/urban_alley_01/8k/urban_alley_01.jpg").convert("RGB"); w, h = im.size
    a = (np.asarray(im.crop((int(w * .5), int(h * .14), int(w * .97), int(h * .80))).resize((1536, 1024), Image.LANCZOS), np.float32) / 255) ** 2.2
    k = 11; yy, xx = np.mgrid[-k:k + 1, -k:k + 1]; d = (xx ** 2 + yy ** 2 <= k * k).astype(np.float32); d /= d.sum(); p = np.pad(a, ((k, k), (k, k), (0, 0)), "edge")
    b = np.clip(np.stack([fftconvolve(p[..., i], d, "valid") for i in range(3)], -1) * [1.12, 1.0, .82], 0, 1)
    Image.fromarray((b ** (1 / 2.2) * 255).astype(np.uint8)).resize((1024, 683), Image.LANCZOS).save(ROOT + "/assets/shop/both/street.jpg", quality=90)
    g = [Image.open(f"{ROOT}/tools/materials/{n}_diff.jpg").convert("L") for n in ("SurfaceImperfections014", "SurfaceImperfections015", "Fingerprints002")]; Image.merge("RGB", g).resize((1024, 1024), Image.LANCZOS).save(ROOT + "/assets/shop/both/grunge.jpg", quality=92)
if __name__ == "__main__":
    if not sys.argv[1:] or "shared" in sys.argv: shared()
    want = [a for a in sys.argv[1:] if a in M] or list(M)
    with ProcessPoolExecutor(4) as p:
        for n in p.map(one, want): pass
    print(len(want), "materials")
