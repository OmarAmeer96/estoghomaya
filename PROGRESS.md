# Progress

Read this first when starting again. Then GAME.md (what to build) and DECISIONS.md (small choices).

## Done
- Scanned materials and models chosen and listed in `tools/assets.json`; `tools/fetch_assets.py` gets them into `raw/`.
- Invented brands and labels (`tools/objects/art.py`), PBR textures from them (`paint.py`), all 24 objects as models (`tools/blender/objects.py`).

## Now
- Step 1, one perfect corner: `tools/godot/corner.gd` renders it.

## How the cloud machine is set up (nothing of this is needed on a normal PC)
- `pip install bpy numpy scipy pillow requests` in a virtual environment, `apt install mesa-vulkan-drivers` for software Vulkan.
- Godot 4.8-stable built from its source with `tools/godot/bake_from_script.patch`, because its download page could not be reached. Only baking needs the patch.
- `override.cfg` (not committed) with `textures/vram_compression/import_etc2_astc=false` makes importing faster.

## Order of the asset scripts
1. `tools/fetch_assets.py`  2. `tools/objects/paint.py`  3. `tools/textures.py`  4. `tools/blender/objects.py`, `shop.py`, `robot.py`
5. `godot --headless --script tools/godot/build_meshes.gd`  6. `tools/godot/bake.gd -- pc` and `-- phone`
