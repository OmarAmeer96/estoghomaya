# Progress

Read this first when starting again. Then GAME.md (what to build) and DECISIONS.md (small choices).

## Done
1. **One perfect corner**: passed, later rebuilt as part of the whole shop.
2. **Movement**: `tests/test_reach.gd` walks a robot and objects of each size to every place; `tests/test_controls.gd` for thumbs, mouse and camera.
3. **Network**: `tests/net.sh` plays a round with eight copies, by list, by code, and with broadcasts off. `tests/leave.sh` for everything that ends early.
4. **The whole shop**: building, furniture, 24 kinds, robot, light, arrangement by seed.
5. **Rules**: `tests/test_rules.gd` covers every row of section 2.
6. **Screens, sound, vibration, languages**: all in.

7. **Graphics settings and speed**: the first start measures and picks a preset; triangles, draw calls and file sizes are inside the limits of section 6 (numbers in `docs/checks.md`).
8. **Picture rounds**: three, in `docs/picture_rounds.md`. The 12 views from both sets are in `docs/photos`.

9. **Release**: v1.0.0 is published. Its files are the tested pre-release "test", the APK with the real signature added.
   - Windows machine: opens, room by mouse, hosts and joins whole rounds (`tests/windows_test.py`).
   - Android 14 emulator: the untouched APK opens, room, join page, Back, practice, home button. Whole rounds with Windows and computer copies, hosting and joining, ran with the same APK whose engine file was swapped for Godot's x86 one, because ARM code is too slow there.

10. **Online rooms** (1.1.0, section 12 of GAME.md): `scripts/online.gd`, `stun.gd`, `https.gd`; the switch on Home and Join.
   - `tests/online.sh`: rounds between copies that each sit behind a router of their own (`tests/lab.sh`), also with 100 ms and 3% loss each way; eight copies too. `ONLINE=1 tests/leave.sh` for leaving, silence, a full room and another version.
   - Workflow **Online test**: the Windows program on one machine and the Android app in an emulator on another, through the real room list, each hosting in turn; and the backup ways to the room list.

11. **The flat** (1.2.0, section 13 of GAME.md): a second map, `scripts/place.gd` says which one is played, `scripts/flat.gd` builds it, `tools/blender/flat.py` made it. Every test takes `shop` or `flat` (`MAP=flat tests/net.sh`, `test_places.gd flat`, `test_reach.gd robot flat`).

## Next
- Nothing open. A new version: raise `config/version` in `project.godot` and `version/code` in `export_presets.cfg`, then Build, both tests, `tools/make_signature.sh`, Release.

## Known to be weaker than GAME.md asks
- Online: two networks can refuse a direct connection, most often when one is mobile data; the game then says so. Only a relay would always work. How often this happens with Egyptian providers is unknown.
- The automatic hunters of the tests sometimes stand still behind a real object, so a test round can last the whole hunt.
- Never run on a real phone or a real graphics card: frame rates, heat, touch feel, vibration and Wi-Fi reach are untested.
- The Windows machine used for tests has no Vulkan, so there the game ran on its Direct3D 12 fallback. Vulkan was only seen with a software driver on Linux.
- Loading takes 15 to 20 minutes in the emulator, because every material is drawn once by the processor. How long a real phone needs is unknown.
- Sounds were chosen by name and by looking at their waves, not by ear.
- The radio has a cassette player and the kettle is electric (see DECISIONS.md).

## How the cloud machine is set up (nothing of this is needed on a normal PC)
- `pip install bpy numpy scipy pillow requests` in a virtual environment, `apt install mesa-vulkan-drivers` for software Vulkan.
- Godot 4.8-stable built from its source with `tools/godot/bake_from_script.patch`, because its download page could not be reached. Only baking needs the patch.
- `override.cfg` (not committed) with `textures/vram_compression/import_etc2_astc=false` makes importing faster.

## Order of the asset scripts
1. `tools/fetch_assets.py` (`raw/`, not committed)
2. `tools/objects/paint.py` and `flat_paint.py` draw the labels on the scanned materials, `tools/textures.py` writes both sets
3. `tools/blender/objects.py`, `shop.py`, `flat.py`, `robot.py`, then `tools/godot/check_spots.gd` (moves or removes places where something would not fit)
4. `godot --headless --script tools/godot/build_meshes.gd`, then `godot --headless --import`
5. `godot --rendering-method forward_plus res://tests/run.tscn -- --do=tools/godot/bake.gd --window pc 0 0.6`, then `phone 0 0.7`, then `phone 0 0.7 sun`; the flat with `pc 0 0.55 - flat`, `phone 0 0.6 - flat` and `phone 0 0.6 sun flat`, then `tools/lift_light.py` on each of its light maps; import again
6. `tools/godot/icon.gd` and `tools/icon.py` for the icon, `tools/make_sounds.py` for the sounds
7. `tools/godot/views.gd` photographs the 12 views of the shop and the 16 of the flat
