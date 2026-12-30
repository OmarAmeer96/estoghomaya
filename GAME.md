# استغماية (Estoghomaya): Game Description

Show the name as **استغماية** in Arabic and **Estoghomaya** in English. Android package: `com.omar.estoghomaya`. Keep the name in one place (`project.godot` and the strings file) so it can change easily.

## 1. The game in one minute

- 2 to 8 friends, on the same Wi-Fi or online from different networks (added in 1.1.0, see section 12), inside a small old Cairo grocery shop after closing time, or an old Cairo family flat on moving day (added in 1.2.0, see section 13).
- Most players are **hiders**: each one looks like an ordinary object in the shop, such as a tin, a radio or a crate.
- One or two are **hunters**: wind-up tin toy robots that shoot foam darts.
- Hiders get 30 seconds to choose an object and a place. Then the hunters are let out.
- Shooting a real object costs the robot energy, so hunters must look carefully instead of shooting everything.
- A found hider becomes a robot and joins the hunt.
- V1 is for **Android** (APK) and **Windows** (zip) only. Both play in the same room.
- Everything is free: no accounts, no ads. On the same Wi-Fi no internet is needed at all. Online rooms use Firebase's free plan only to introduce the devices to each other.

**Two things matter most: it looks real, and it runs smoothly.** The rules stay simple. If a feature is not in this file, do not add it.

## 2. Rules

### Roles
- 1 hunter for 2 to 5 players, 2 hunters for 6 to 8 players.
- The host picks at random, but nobody is a starting hunter twice until everyone has been one.

### A round
| Stage | Length | What happens |
|---|---|---|
| Hide | 30 s | Hiders move, change object and lock in place. Hunters are inside a closed cardboard box: they see its dark inside, hear muffled sound and see the countdown |
| Hunt | 3, 4 or 5 min, chosen by the host (default 4) | The box opens and the robots come out |
| Result | Until the host continues | Every hider's place is shown, then the scores |

### Hiders
- **Become:** look at an object within 6 units and press Become to turn into that kind of object. No limit during Hide, 2 times during Hunt.
- **Lock:** freezes the hider in place, at any angle they choose. A locked object does not move at all. Pressing again unlocks it.
- **Moving during Hunt** makes a soft scraping sound, heard within 12 units.
- **Forced whistle:** every 35 s each hider makes a short whistle from where they are, heard within 18 units. They get a 3 s warning. In the last 30 s it is every 10 s.
- **Whistle button:** a hider may whistle on purpose for +1 point, at most 3 times a round.
- **Hits needed to be found:** small object 1, medium 2, large 3. Small objects move a little faster, large ones a little slower.
- A hider cannot lock inside another object or a wall, or where no hunter could ever see them. The host checks this when they lock, from about 30 fixed viewpoints. If it fails, show "محدش هيشوفك هنا، اتحرك شوية" and do not lock.

### Hunters
- Foam dart launcher: 3 darts a second, range 60 units, no ammunition count.
- **Energy:** starts at 100.
  - Dart hits a real object, a wall or nothing: −8
  - Dart hits a hider: +10
  - A hider is found: +40, up to 100
- **At 0 the spring runs out:** the robot slumps for 6 s, cannot move or shoot, is wound up again and returns with 100.

### Found
- The object pops with a puff of dust. After 3 s that player returns as a robot from the cardboard box, with 100 energy.
- Host option in the lobby: "found players only watch". Default is off.

### Winning and score (kept until the room closes)
- **Hunters win** when every hider is found. **Hiders win** when the timer reaches zero and at least one is still hidden.
- Hider still hidden at the end: +3. Each find: +1 to whoever fired the last dart. All found: +2 to each starting hunter. Whistle on purpose: +1 each.

### People leaving
- A hider leaves: their object disappears. Check the win conditions again.
- The last hunter leaves: the round is cancelled and everyone returns to the lobby.
- The host leaves: everyone returns to the home screen with a clear message.
- Someone who connects during a round waits in the lobby for the next one.

## 3. A hidden player must look exactly like a real object

This is the heart of the game. **If a sharp-eyed hunter can tell the difference from the picture alone, the game is broken.**

1. **Same drawing path.** Every object a player can become, real or player, uses the same scene, mesh, material, LOD, shadows and light. None of these objects gets baked lightmaps. Only the building and the fixed furniture do. Real objects take their light from the light probes, exactly as player objects do.
2. **New arrangement every round.** The host picks a seed. About 130 real objects are placed on about 220 marked spots. Every kind has at least 3 copies in the shop, so no object is ever suspicious for being alone.
3. **Same reaction.** A dart that hits a real object makes it wobble and sound exactly as a hider does. Only the energy and the hit mark tell the shooter which it was.
4. **Same at every quality level.** Lower settings change sharpness, shadows and effects. They never remove, move or simplify an object in a way that reveals or hides somebody.
5. **Nothing on screen gives it away:** no name tags, outlines or crosshair change over a hider.

Write an automatic test: photograph 20 spots twice, with a real object and with a locked player, on every quality level. The two pictures must match, except for noise.

## 4. Controls

Hiders use a third-person camera. Hunters see through the robot's eyes, with the launcher in view.

### Phone, landscape
| Control | Place | Action |
|---|---|---|
| Joystick | Left, floating | Move |
| Swipe | Right half | Look around |
| Fire | Right, large (hunter) | Tap or hold to shoot |
| Jump | Right (both) | Jump |
| Become | Right (hider) | Turn into the object in the centre |
| Lock | Right, large (hider) | Lock or unlock. Drag it sideways to turn the object |
| Whistle | Right, small (hider) | Whistle for a point |

Moving, looking and pressing work together, each finger tracked separately. Swipes have no acceleration and no noticeable delay. Include a left-handed switch and a sensitivity slider.

### Windows
| Input | Hunter | Hider |
|---|---|---|
| WASD, mouse, Space | Move, look, jump | Move, look, jump |
| Left click | Shoot | Lock or unlock |
| E | – | Become |
| Mouse wheel | – | Turn the object |
| Q | – | Whistle |
| Esc | Menu, frees the mouse. The match keeps running | Same |

### Camera (hider)
- Never shakes, never passes through walls, never gets stuck behind a shelf. In tight places it moves in quickly and out slowly.
- Things between the camera and the player fade out on that player's screen only.
- A locked hider can turn the camera freely around their object.

### Starting values (all in one config file)
**Scale: 1 Godot unit = 10 cm of the real shop.** This keeps physics and shadows precise for small objects.

| Value | Start with |
|---|---|
| Robot height / hider sizes | 2.2 units / 0.6 to 5 units |
| Robot speed | 10 units/s |
| Hider speed small / medium / large | 9 / 8 / 7 units/s |
| Jump height robot / hider | 4 / 3.5 units |
| Gravity | 35 units/s² |
| Hunter view / hider view | 75° / 65° |

Moving must feel good before anything is built on top of it.

## 5. The shop: "بقالة عم شوقي"

The first map, small and very full. **Detail before size.**

- **Front room:** 45 × 35 units, 28 high. Wooden counter with a brass scale, tall shelves on three walls, a glass-door drinks fridge, sacks on the floor, a hanging bulb, a ceiling fan.
- **Back store:** 45 × 20 units through an open doorway. Crates, boxes, a metal shelf, a step ladder, a small high window.
- **Entrance:** a metal roller shutter, half closed. The street outside is only a blurred, bright picture. Nobody can leave.
- **Ways up:** crates, sacks, drawers and the ladder form steps. At least 3 routes reach the top shelves. Every place a hider can reach, a robot can reach or shoot at.
- **Light:** late afternoon. Low golden sun comes through the shutter slats and draws lines across the floor and shelves, with dust in the air. One warm bulb over the counter, cool light from the fridge, dimmer light in the back store. The darkest corner must still be readable on a phone.
- **Surfaces:** worn terrazzo or cement tiles, old painted plaster with stains, varnished wood with worn edges, chipped enamel, brushed and rusted metal, glass, cardboard, burlap, paper labels.
- **No people, no animals, no plants, no water.** They cost a lot and rarely look real.
- **No real brands or logos.** Invent about 15 product brands with Arabic and English labels designed like real Egyptian packaging of the 1980s and 90s.

### Objects a player can become: 24 kinds
| Size | Kinds |
|---|---|
| Small | Drinks can, glass soda bottle, tuna tin, tea box, matchbox, soap bar, tea glass, light bulb box |
| Medium | Tea tin, biscuit tin, sweets jar, alarm clock, transistor radio, kettle, brass coffee pot, oil lantern, enamel pot, detergent box |
| Large | Bottle crate, cardboard box, rice sack, paint bucket, oil tin, wooden stool |

A kind may be swapped for a similar one if a much better free model exists. Keep 24 kinds and the balance of sizes.

### The robot
An original wind-up tin toy robot in the style of the 1950s, not a copy of any known toy or character. Pressed tin with printed panels, small scratches, rust in the seams, a turning key on its back, glowing eyes that light what is in front of it. The key turns slower as energy drops. Each player's colour is on the chest panel. Hard parts only, so simple joint animation looks right: idle, walk, run, jump, shoot, wound down, wind up.

Player colours: `#D8432F` `#E9A820` `#2E8B62` `#2B78B8` `#7D4FA8` `#D9689A` `#2A9D98` `#E8E2D0`

## 6. Graphics

**The goal: a screenshot from Windows on Ultra should pass for a photograph of a real shop at first glance.** Android on High should look clearly realistic too, never like a cartoon.

### What makes it real
- **Photo-scanned materials are required.** Do not paint surface textures with a script, which is what kept the last game (Mesh Hamama) from looking photographic. Use free CC0 sources only: **Poly Haven** and **ambientCG**. Scripts may only add to them: labels, dirt, wear, masks.
- Poly Haven asks apps that use its API to send their own User-Agent and to credit it. Credit both sources on the About page.
- Every material is full PBR: base colour, roughness, metallic, normal and ambient occlusion. No plain flat colours anywhere.
- Every edge has a small bevel that catches light. No perfectly sharp edges.
- Real sizes, and the same texture sharpness across neighbouring things.
- Imperfection: fingerprints on glass, dust on top surfaces, worn corners, faded labels, nothing perfectly straight or evenly spaced.
- Contact: everything sits with a proper shadow. Nothing floats.
- Filmic tone mapping (AgX or ACES), careful exposure, slight colour grade. No heavy bloom and no lens dirt.

### Two platforms, two pictures
| | Android | Windows |
|---|---|---|
| Renderer | Mobile (Vulkan). Compatibility as the automatic fallback for phones without working Vulkan | Forward+. The engine's fallback for old graphics cards |
| Textures | Up to 2K for large surfaces, 1K for objects, ASTC | Up to 4K for large surfaces, 2K for objects, BPTC |
| Models | Medium detail, with LODs | High detail, with LODs |
| Fixed light | Baked lightmaps, 1 set | The same light, baked sharper |
| Extra light | Sun shadow, 1 bulb shadow, fake sunbeams, 2 to 3 reflection probes | Soft shadows on all main lights, real volumetric sunbeams, screen-space reflections, SSAO and SSIL, more reflection probes |
| Edges | MSAA | TAA or FSR 2, up to native 4K |

- Build both sets from the same source files with one script. Each export contains only its own set.
- In the Windows export turn on S3TC/BPTC textures. In the Android export turn on ETC2/ASTC.
- Check the current Godot documentation before relying on any effect in a renderer, and test it in an exported build.
- Shapes for collisions and hits are identical on both platforms and at every quality level.

### Graphics settings
**Presets:** Low, Medium, High, Ultra, plus Custom. Each player chooses for their own device, and it is saved there.

| Option | Android | Windows |
|---|---|---|
| Preset | ✔ | ✔ |
| Render resolution | 50 to 100% | 50 to 100%, plus FSR |
| Textures | Low, Medium, High | Low, Medium, High, Ultra |
| Shadows | Off, Low, High | Low, Medium, High, Ultra |
| Reflections | Low, High | Low, High, Ultra |
| Light effects (beams, dust, glow) | Off, On | Off, Low, High |
| Ambient shading | – | Off, On, High |
| Edge smoothing | Off, 2x, 4x | Off, MSAA, TAA |
| Frame limit | 30, 60, 90, 120 | 30 to 240, no limit, VSync |
| Window, screen size, monitor | – | ✔ |
| Show FPS | ✔ | ✔ |

- **First start:** a hidden 5-second measurement chooses the preset. The player can change it at any time and sees the result at once behind the settings page.
- **Automatic resolution** (on by default): when frames drop, the picture's resolution goes down in small steps before anything else changes, and returns when there is room. Buttons and text always stay sharp.
- "Shadows: Off" on Android still keeps a soft contact shadow under every object, the same for real objects and players.
- Changing a setting never needs a restart, except textures.

### Performance limits
| | Target |
|---|---|
| Mid-range Android phone, Medium | 60 fps |
| Strong Android phone, High | 60 fps, steady for a 15 minute session without overheating |
| Weak 64-bit Android phone, Low | 30 fps or better |
| Windows, GTX 1660 class card, High, 1080p | 60 fps |
| Windows, built-in graphics, Low, 1080p | 30 fps or better |
| Android view | Up to 300,000 triangles and 250 draw calls |
| Windows view | Up to 3 million triangles and 1,500 draw calls |
| APK / Windows zip | Up to 330 MB / 1.2 GB (300 MB until 1.1.0; Omar raised it for the second map) |
| Home to playing | Under 10 s on a mid-range phone |

- Use occlusion culling, LODs, MultiMesh where it does not break section 3, and texture compression.
- Load everything and prepare all shaders behind the loading screen. The first shot, first hit and first change of object must not stutter.
- Nothing is created or destroyed during a match: darts, puffs and sounds come from a pool.

## 7. Sound

- Real recorded CC0 sounds where possible, otherwise carefully made ones. Every surface sounds different when hit: tin, glass, wood, cardboard, sack.
- Quiet room sound: fridge hum, fan, distant street.
- Positioned stereo sound, because hunters find people by ear. Walls muffle it a little.
- Robot: ticking spring, small tin steps, a sad winding down.
- Vibration on Android: light for buttons, sharp for a shot, strong for a hit or being found. It can be turned off.

## 8. Screens

Arabic (Egyptian) by default with full right-to-left layout, plus an English switch. All text in one translation file.

1. **Home:** name, colour, Create room, Join room, Practice, Settings, How to play.
2. **Join:** rooms found nearby, one tap to join, and a box for the 6-digit code.
3. **Lobby:** players and colours, room code, the map, round length, "found players only watch", Start for the host (needs 2 players).
4. **Role card:** 3 seconds, private. "إنت مستخبي" or "إنت الصياد".
5. **Game:** controls, timer, hiders left. Hunter: energy. Hider: next whistle, changes left, hits left.
6. **Round end:** the camera flies to each hider's place, then who won, scores and Play again.
7. **Settings:** General, Controls, Graphics, Sound, About (version and credits).

**Practice:** alone, on either map. Try every object as a hider, or shoot at 10 hidden objects as a robot. No AI players.

**Look of the menus:** the shopkeeper's credit notebook (دفتر الشكك). Squared paper `#F3EFE3` with pale blue lines `#A9C3DA`, blue pen `#1F3A6E`, a red rubber stamp `#C0322B` and yellow price stickers `#E9B824` as buttons. Titles in Aref Ruqaa, everything else in Readex Pro (both free, Open Font License). Short, smooth animations: a page turns, a stamp lands, a sticker presses. It stands in front of the real shop. Do not reuse the koshk-sign look of Mesh Hamama. In-game screens stay almost empty so the picture is what people see.

## 9. Technical decisions

- **Engine:** Godot 4.8 stable, GDScript, Jolt physics, physics interpolation on. If Mesh Hamama is available, use the same setup and scripts.
- **Platforms:** Android arm64 APK, landscape. Windows 10 and 11, 64-bit, as a zip that runs without installing. No web version.
- **Network:** Godot's own `ENetMultiplayerPeer` over the local network, with the host in the centre. No WebRTC, no Firebase, no server, nothing sent to the internet. (Online rooms are different: section 12.)
- **Ports:** UDP 47770 for the game, UDP 47771 for finding rooms.
- **Finding rooms, two ways at the same time:**
  1. The host answers a broadcast question, so rooms appear by themselves in the list. Android needs `CHANGE_WIFI_MULTICAST_STATE` and a held Wi-Fi multicast lock for this on some phones.
  2. **The 6-digit code holds the host's address, so no server is needed.** Take the last two numbers of the host's IPv4 address as `N = third × 256 + fourth`. Mix it with `M = (N × 40503 + 12345) mod 65536`. The code is M as 5 digits plus one check digit (the sum of those digits mod 10). The joining device undoes this and tries the result with the first two numbers of each of its own private addresses. This works when broadcast is blocked.
- **Choosing the host's address:** private IPv4 only. Prefer Wi-Fi and Ethernet, and skip virtual adapters (VPN, VirtualBox, Hyper-V, WSL). A phone sharing its hotspot must also work as host.
- **If joining fails:** say what to try: the same Wi-Fi, a hotspot, Windows firewall set to allow private networks, a guest network that separates its devices.
- **Host:** an Android phone or a Windows PC, which also plays. On Windows the match goes on when the window is minimised, and the PC must not sleep. On Android the screen stays on.
- **Who decides what:**
  - Each device moves its own player and sends its place 30 times a second. Others are smoothed and shown at most 0.12 s late.
  - Hits count as the shooter saw them: the host checks where things were on the shooter's screen, 0.3 s back at most.
  - The host decides roles, the arrangement, hits, energy, whistles, timer, winner and score.
- **Versions:** only the same version can play together. The message shows both numbers. A device silent for 8 s has left.
- **Android permissions:** INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, CHANGE_WIFI_MULTICAST_STATE, VIBRATE. If a newer Android version needs another one for the local network, add it with a clear explanation on screen.
- **APK signing:** make one signing key for this game and keep it in the private repo, so new versions install over old ones. It is only for sharing directly with friends. A Play Store release would need a new key kept out of the repo.
- All network setup in `net.gd`, all platform differences in `platform.gd`, all rules in `rules.gd` (which knows nothing about network or screen), all graphics settings in `graphics.gd`, all numbers in `config.gd`.

### Folders
```
assets/shop  assets/objects  assets/robot  assets/sounds  assets/fonts
scenes/  scripts/  i18n/  tests/  tools/  docs/photos/
```

### Assets and the repo
- `tools/assets.json` lists every downloaded asset: source, name, size, licence. `tools/fetch_assets.py` downloads them, `tools/build_assets.py` makes both platforms' sets.
- Raw downloads are not committed. Finished ones are. No single file over 95 MB, the whole repo under 2 GB, no Git LFS.
- Stay inside GitHub's free Actions minutes. Windows minutes count double.

## 10. Build order

Each step must work before the next one starts.

1. **One perfect corner.** Before anything else: one shelf, 8 objects, a piece of wall and floor, the sun through the slats. Render it with both renderers and improve it until it passes the list in section 6. This sets the quality for everything after it.
   *Done when* the Windows picture looks like a photo at first glance and the Android one is close behind.
2. **Movement:** a robot and a hider in a plain room with shelves, touch and mouse controls, Become and Lock.
   *Done when* automatic tests reach every shelf and never get stuck.
3. **Network:** create, find by list, join by code, everyone sees everyone.
   *Done when* 8 copies play together, and it also works with broadcast switched off.
4. **The whole shop:** building, furniture, 24 kinds, robot, light, arrangement by seed.
   *Done when* 12 fixed cameras pass the picture check and the "looks exactly the same" test passes.
5. **Rules:** every row of section 2.
   *Done when* automatic tests cover each one.
6. **Screens, sound, vibration, both languages.**
   *Done when* a full match works from Home to Play again on both platforms.
7. **Graphics settings and speed:** presets, first-start measurement, automatic resolution, no stutter.
   *Done when* every preset works on both exports and all limits that can be measured are met.
8. **Picture passes:** at least 3 rounds of photographing the 12 cameras, writing down the 5 weakest things, and fixing them.
9. **Release 1.0.0:** signed APK and Windows zip.

## 11. Not in this version

iPhone and web versions, accounts, chat, AI players, more than the two maps, more weapons, skins, a shop, game controllers, Mac and Linux.

## 12. Online rooms (added in 1.1.0)

Omar asked for this on 30 December 2026. It replaces "no Firebase" and "nothing sent to the internet" for online rooms only.

- **Two choices:** "Same Wi-Fi" and "Online", for creating and for joining. Same Wi-Fi stays exactly as described above and works without internet.
- **The code:** 6 digits, kept in a Firebase Realtime Database on the free Spark plan. It is never a code that a Wi-Fi room could have, so a mix-up gets a helpful message.
- **The connection:** Firebase introduces the devices, then they connect directly by WebRTC. No server and no paid relay. When two networks do not allow it, both sides are told, with what to try.
- **The database holds as little as possible, as briefly as possible:** connection details are wiped once two devices are connected, the room when the host leaves. A room nobody refreshed for 15 minutes counts as gone.
- **A slower line:** others are shown at most 0.25 s late, a hit counts as the shooter saw it up to 0.6 s back, and a device may be silent for 12 s in a round and 90 s in the room, because people leave the game to send the code.

## 13. The second map: a family's flat on moving day (added in 1.2.0)

Omar asked for a bigger place on 30 December 2026. It is a second map beside the shop, and the shop stays exactly as it is. The host chooses the map in the room, everybody chooses it in Practice. Where this section says nothing, the sections above hold for both maps.

### The place
- An old Cairo flat, 110 × 82 units, 32 high: entrance, kitchen, laundry, bathroom, children's room, storeroom, family room, back hall, salon, dining room, bedroom and a balcony. Sixteen openings join them, so there are several ways round, and two high windows and seven climbing routes lead over the furniture.
- **The family is moving out.** Dust sheets over the salon chairs, rolled carpets, taped boxes, pale patches where pictures hung. That is why things may stand anywhere.
- **Light:** morning. The sun comes through the shutters of the balcony and the bedroom, the back windows look into a light well between the houses, and every room has a bulb or a chandelier.
- Whoever stands in one room is drawn that room and those it can see, with their lamps. It goes by rooms alone, never by who is where.

### Its own numbers
| | Shop | Flat |
|---|---|---|
| Made for | 2 to 5 players | 4 to 8 players |
| Hide | 30 s | 45 s |
| Hunt | 3, 4 or 5 min, default 4 | 4, 5 or 6 min, default 5 |
| Hunters | 2 from 6 players | 2 from 4 players, 3 from 7 |
| Whistle heard within | 18 units | 28 units |
| Real objects a round | About 130 | About 280 |

### Its objects: 24 kinds
Sixteen of the shop's, and eight new ones: candlestick, coffee cup and book (small), photo frame, table clock and flowered jug (medium), suitcase and pouf (large). The soda bottle, tuna tin, light bulb box, sweets jar, tea tin, detergent box, bottle crate and oil tin stay in the shop.

- **New arrangement every round**, as in the shop, and at least 3 of every kind.
- **Most things belong to their room, but nearly half do not.** In every room about 45% of the things come from another room, of different kinds and sizes, so something odd is never an easy catch. Omar asked for this.

### Loading
Only one map is in memory. When the host changes it, every device loads the other one behind a loading page while still in the room. Start waits until all have it; a device that needs longer than three minutes is not waited for.
