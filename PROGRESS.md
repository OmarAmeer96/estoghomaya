# Progress

Read this first when starting again. Then GAME.md (what to build) and DECISIONS.md (small choices).

## Done
1. **One perfect corner**: passed, later rebuilt as part of the whole shop.
2. **Movement**: `tests/test_reach.gd` walks a robot and objects of each size to every place; `tests/test_controls.gd` for thumbs, mouse and camera.
3. **Network**: `tests/net.sh` plays a round with eight copies, by list, by code, and with broadcasts off. `tests/leave.sh` for everything that ends early.
4. **The whole shop**: building, furniture, 24 kinds, robot, light, arrangement by seed.
5. **Rules**: `tests/test_rules.gd` covers every row of section 2.
6. **Screens, sound, vibration, languages**: all in.

## Now
- 7. Graphics settings and speed: written; every preset still to be tried on both sets, limits to be met.
- 8. Picture rounds: notes in `docs/picture_rounds.md`.
- 9. Release: workflows Build, Android test, Windows test. The pre-release "test" holds the newest test build.

## How the cloud machine is set up (nothing of this is needed on a normal PC)
- `pip install bpy numpy scipy pillow requests` in a virtual environment, `apt install mesa-vulkan-drivers` for software Vulkan.
- Godot 4.8-stable built from its source with `tools/godot/bake_from_script.patch`, because its download page could not be reached. Only baking needs the patch.
- `override.cfg` (not committed) with `textures/vram_compression/import_etc2_astc=false` makes importing faster.

## Order of the asset scripts
1. `tools/fetch_assets.py` (`raw/`, not committed)
2. `tools/objects/paint.py` draws the labels on the scanned materials, `tools/textures.py` writes both sets
3. `tools/blender/objects.py`, `shop.py`, `robot.py`, then `tools/godot/check_spots.gd` (moves or removes places where something would not fit)
4. `godot --headless --script tools/godot/build_meshes.gd`, then `godot --headless --import`
5. `godot --rendering-method forward_plus res://tests/run.tscn -- --do=tools/godot/bake.gd --window pc 0 0.6`, then `phone 0 0.7`, then `phone 0 0.7 sun`; import again
6. `tools/godot/icon.gd` and `tools/icon.py` for the icon, `tools/make_sounds.py` for the sounds
7. `tools/godot/views.gd` photographs the 12 views
