# Small decisions

Things GAME.md leaves open, and what was chosen.

## Assets
- Textures and many models come from Poly Haven, more surfaces from ambientCG (both CC0). Things with a printed label are modelled and painted by the scripts in `tools/`, on top of scanned metal, paper, card and cloth.
- ambientCG's download server could not be reached from the cloud machine, so the workflow "Fetch assets" fetched those textures and committed them to `tools/materials`.
- The "transistor radio" is a small radio with a cassette player, and the kettle an old electric one, because those free models are much better than anything made by script.
- Computers use BC7 for colour and BC5 for the bumps, at 2K to 4K. Phones use ASTC and ETC2, at half that size or less.
- Sounds are recordings under CC0, by Kenney, Ben Burnes and rubberduck, taken from public GitHub copies because their own sites could not be reached. `tools/make_sounds.py` cuts and mixes them. The whistle is a slide whistle.
- One second light map for phones: with "Shadows: Off" all light is in it, because sun without shadows would shine through the walls.

## Rules
- Robots wait inside a closed cardboard box (a small room of its own) and come out of a big box near the street door.
- Every hider begins as some small or medium object on the floor of the front room.
- Hits stay when somebody changes: a rice sack hit twice that becomes a can has one hit left.
- A hider can lock only while standing on something.
- Robots do not bump into each other, and darts fly through robots.
- If the last hunter leaves while a found player is about to come back as a robot, the round goes on.
- If everybody hides and leaves during the 30 seconds, nobody wins.
- Found players who only watch see the round over the shoulder of the others and can switch between them.
- The whistle comes every 35 s; the last one before the final 30 s comes a little earlier, so that the 10 s rhythm starts on time.
- Where a hider can lock is checked twice: on their own device at once, and again by the host, who has the last word.

## Controls and screens
- The phone has no camera joystick: the right half is swiped, as in Mesh Hamama's favourite layout.
- Numbers are written 0 to 9 in both languages, because phone keypads and room codes use them. A code typed in Arabic digits works too.
- Hunters' darts bounce off objects and hiders in exactly the same way and stay for a moment on walls and furniture.

## Network
- No Godot RPCs: small messages over ENet, so two different versions can still say "different version" to each other.
- Besides the broadcast question, every address of the same network is asked one by one now and then, for Wi-Fi that swallows broadcasts.
- The APK targets Android 16 (API 36). The extra permission for the local network belongs to API 37, so nothing has to be asked for yet.

## Online rooms
- The switch between the two kinds is on Home and again on the Join page. It is remembered, so nobody chooses twice.
- `net.gd` keeps the Wi-Fi way as it was and hands an online room to `online.gd`. The room, the round and the messages do not know which of the two it is.
- WebRTC by the plugin webrtc-native (libdatachannel), with one channel for messages and one for places. Godot's own WebRTC multiplayer class is not used; it adds nothing here.
- Connection details travel in one text with all addresses inside, because the database's rules allow one text for each side.
- Before connecting, two public servers are asked from one port which address they see. Two different ports mean a network that direct connections rarely get through. This only decides which advice is shown; the connection is tried anyway.
- The room list is asked in the ways that Mesh Hamama needed on Omar's network: every address of the server, and after 2 seconds Android's own network code or Windows' `curl.exe`. Never call `disconnect()` on Java's connection: it closed that game.
- A port is not opened on the player's router (UPnP), although it would help some: a game should not change somebody's router unasked.
- No relay. If friends turn out not to reach each other, a relay is the only way that always works.
- "Copy" beside an online code, because it has to be sent to somebody who is not in the room.
- Two darts of one hunter may arrive together online; the number over time stays the same.
- `docs/database.rules.json` has no sign-in, so whoever knows a code can read that room while devices are being introduced.

## Graphics
- Real things and players take their light from the same light probes; only the building and fixed furniture have light maps.
- Reflections show the building and furniture only, never an object or a player.
- "Textures" leaves out the finest steps of large pictures when the game starts, for objects and hiders alike.
- The first start's five seconds also run on a computer. Android never chooses Ultra by itself.
- Test builds are published as the pre-release "test", because the finished files are too big for the free storage of GitHub Actions.

- Text resources are exported as they are. Converting them while exporting without a screen empties the light probes, and the shop turns black.
- After every bake `tools/lift_light.py` adds a little even light, so that the darkest corner stays readable.

## Signing
- The first signing key was in the repository while it became public for a while, so it counts as leaked and signs nothing. 1.0.0 is signed with a new key that is kept out of the repository, the logs and the releases. It can go into the repository once that is private again.
- GitHub builds sign with a throwaway key; the released APK is signed afterwards with `tools/make_signature.sh` and the workflow Release and then tested as released.

## Testing
- The Android emulator on GitHub has an Intel processor. Android 12 and newer images translate the ARM code of the released APK (Android 11 stops at an instruction every phone has), which is very slow. For whole rounds the engine file alone is swapped for the x86 build of the same Godot; the game, its assets and all scripts stay the released ones.
- Without a graphics card a picture takes seconds, so the screens are photographed while the game's clock nearly stands still.
- The goods that never move are picked separately for the two sets, so a phone can show flour where a computer shows sugar. Nobody can become or hide in them, and what blocks the way is the same on both.

## The flat (1.2.0)
Omar asked for a second map and left matters of taste to the build, to be looked at afterwards. What was chosen:
- **45% of the things in every room are out of place** (`odd` in `Config.MAPS`). He asked for as many as possible while a room still looks like itself.
- **66% of the marked places are filled in a round** (`full`), about 280 things on about 420 places.
- One class for each map: `Flat` is a `Shop` with other rooms and lights. `Place` knows which map is on. Everything that differs in numbers is in `Config.MAPS`.
- The shop's arrangement of 300 seeds was compared with version 1.1.0: identical.
- Only the map that is on is in memory. It is loaded in the room, not at Start, so nobody waits in a round.
- A room that cannot be seen from the camera's room is not drawn, with its lamp. Which rooms see which is worked out once, with straight lines between many places, and goes by rooms alone.
- Every room's walls and furniture are lit by its own lamp only (light layers); things and robots by every lamp near them, with shadows.
- No mirrors: they would have to show hidden players. In the story they are hung with cloth, as in a house that is being left.
- The cement tiles, the wall tiles and the carpet are drawn for this game over scanned cement and cloth, because no scan of an old Cairo floor exists in the free libraries. GAME.md asks for scans; this is the one exception.
- Dust sheets, curtains and washing are made by script; the sheets fall by a real cloth simulation.
- The painting in the hall is Poly Haven's own; the photographs, the calendar and the handwriting are drawn for this game.
- In the flat the paint is worn at the edges only. In the shop that mark never reached the finished meshes, so its wood is evenly worn; Omar liked it, and the shop was to stay as it is.
