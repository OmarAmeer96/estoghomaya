#!/usr/bin/env python3
"""Writes tools/assets.json: every downloaded asset with its source, name, size and licence. Change the lists here, then run it."""
import json, os, requests
S = requests.Session(); S.headers["User-Agent"] = "estoghomaya-asset-fetcher/1.0"
# name: sizes (1k for phones, 2k for computers, 4k for large surfaces on computers)
PH_MODELS = "alarm_clock_01 boombox vintage_electric_kettle Lantern_01 pot_enamel_01 brass_pot_01 oil_tin cardboard_box_01 wooden_stool_01 plastic_crate_03 plastic_crate_02 cement_bag wooden_ladder worn_metal_rack CashRegister_01 wicker_basket_01 wicker_basket_02 wooden_broom wooden_crate_01 wooden_crate_02 metal_jug vintage_wooden_drawer_01 painted_wooden_cabinet lightbulb_01 russian_food_cans_01 cleaner_tin_01 wooden_bucket_02 hand_truck modular_electric_cables painted_wooden_stool brass_vase_03 dustpan Sofa_01 ArmChair_01 GothicBed_01 old_bed_frame vintage_cabinet_01 GothicCabinet_01 GothicCommode_01 ClassicNightstand_01 ClassicConsole_01 round_wooden_table_01 painted_wooden_chair_01 dining_chair_02 Television_01 electric_stove small_lpg_tank Chandelier_01 vintage_grandfather_clock_01 wooden_bookshelf_worn SchoolDesk_01 painted_wooden_nightstand vintage_suitcase Ottoman_01 book_encyclopedia_set_01 mantel_clock_01 standing_picture_frame_01 tea_set_01 jug_01 wooden_candlestick CoffeeTable_01 fancy_picture_frame_01 hanging_picture_frame_01 WoodenTable_01 side_table_01".split()
PH_TEXTURES = {"white_plaster_02": "1k 2k 4k", "blue_plaster_weathered": "1k 2k 4k", "plaster_grey_04": "1k 2k", "floor_tiles_06": "1k 2k 4k", "scuffed_cement": "1k 2k 4k",
  "wood_table_001": "1k 2k", "stained_pine": "1k 2k", "wood_cabinet_worn_long": "1k 2k 4k", "weathered_brown_planks": "1k 2k",
  "rusty_metal_02": "1k 2k", "rusty_metal_04": "1k 2k", "green_metal_rust": "1k 2k", "blue_metal_plate": "1k 2k", "metal_plate_02": "1k 2k", "hessian_380": "1k 2k", "rough_linen": "1k 2k", "distressed_painted_planks": "1k 2k",
  "herringbone_parquet": "1k 2k 4k", "floral_jacquard": "1k 2k", "quatrefoil_jacquard_fabric": "1k 2k", "velour_velvet": "1k 2k", "marble_mosaic_tiles": "1k 2k"}
ACG = "Tiles040 Tiles043 Tiles110 Terrazzo005 Cardboard003 Cardboard004 Paper003 Paper005 Metal003 Metal007 Metal008 Metal009 Metal021 Metal048B Foil001 PaintedMetal004 PaintedMetal006 PaintedMetal012 PaintedMetal013 Fingerprints002 Fingerprints004 SurfaceImperfections014 SurfaceImperfections015 SurfaceImperfections016".split()
out = []
for name in PH_MODELS:
    j = S.get("https://api.polyhaven.com/files/" + name, timeout=60).json()["gltf"]
    files = {}
    for size in ("1k", "2k"):
        g = j[size]["gltf"]; files[size] = [g["url"]] + [i["url"] for i in g["include"].values()]
    out.append({"source": "Poly Haven", "kind": "model", "name": name, "page": "https://polyhaven.com/a/" + name, "licence": "CC0", "sizes": files})
MAPS = {"Diffuse": "diff", "nor_gl": "nor", "arm": "arm", "Rough": "rough", "AO": "ao"}
for name, sizes in PH_TEXTURES.items():
    j = S.get("https://api.polyhaven.com/files/" + name, timeout=60).json(); files = {}
    keys = ["Diffuse", "nor_gl"] + (["arm"] if "arm" in j else ["Rough", "AO"])
    for size in sizes.split(): files[size] = [j[k][size]["jpg"]["url"] for k in keys]
    out.append({"source": "Poly Haven", "kind": "texture", "name": name, "page": "https://polyhaven.com/a/" + name, "licence": "CC0", "sizes": files})
out.append({"source": "Poly Haven", "kind": "hdri", "name": "urban_alley_01", "page": "https://polyhaven.com/a/urban_alley_01", "licence": "CC0", "sizes": {"8k": ["https://dl.polyhaven.org/file/ph-assets/HDRIs/extra/Tonemapped%20JPG/urban_alley_01.jpg"]}})
for name in ACG:
    out.append({"source": "ambientCG", "kind": "texture", "name": name, "page": "https://ambientcg.com/a/" + name, "licence": "CC0", "sizes": {("2k"): ["https://ambientcg.com/get?file=%s_%s-JPG.zip" % (name, "2K")]}})
_p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets.json"); out += [x for x in json.load(open(_p)) if x.get("kind") == "sound"]      # the sounds are listed by hand
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets.json"), "w"), indent=1); print(len(out), "assets")
