# استغماية · Estoghomaya

Hide and seek for 2 to 8 friends, on the same Wi-Fi or online from different places, in a small old Cairo grocery or a big old Cairo flat on moving day. Hiders look like ordinary things on the shelves; hunters are wind-up tin robots with foam darts. For Android and Windows, playing together. No accounts, no ads, and no internet needed on the same Wi-Fi.

![The shop](docs/photos/windows_whole_front.jpg)
![The flat](docs/photos/flat_windows_salon_corner.jpg)

## Install
Take the newest files from **Releases**.

- **Android** (64-bit, Android 7 or newer): open `estoghomaya.apk` on the phone and allow installing from that app. New versions install over old ones.
- **Windows 10 or 11** (64-bit): unpack `estoghomaya-windows.zip` anywhere and start `Estoghomaya.exe`. Windows may say it does not know the program: *More info*, then *Run anyway*. When the firewall asks, allow **Private networks**, otherwise friends cannot reach a room on this PC. A graphics card with 4 GB is right for High; with 2 GB choose Medium or Low.

## Play
Home has a switch: **Same Wi-Fi** or **Online**. Everybody needs the same version of the game.

### Same Wi-Fi
1. Everybody joins the same Wi-Fi, or the hotspot of one phone.
2. One player presses **Create room**. The host plays too.
3. The others press **Join room** and tap the room, or type its 6-digit code.
4. The host taps the place to play in, **The shop** or **The flat** (for 4 players or more), and presses **Start**.

If a room does not show and the code does not help: some routers and all guest networks keep devices apart. Open a hotspot on one phone and let everybody join that.

### Online
1. Everybody chooses **Online**, on any internet connection.
2. One player presses **Create room** and sends the 6-digit code to the others. The host plays too, and keeps the game open.
3. The others press **Join room** and type the code.

The devices connect directly to each other; there is no server in between that could help out. Some networks do not allow that, most often mobile data, and then the game says so. What helps: another network, or somebody else opening the room, best on their Wi-Fi at home. Players in an online room can technically see each other's internet address, as in every game that connects directly, so share codes with friends only.

### Buttons
| | Phone | Windows |
|---|---|---|
| Move, look | left thumb, swipe on the right | WASD, mouse |
| Jump | Jump | Space |
| Hider: become, lock, turn, whistle | the buttons; drag Lock sideways to turn | E, left click, wheel, Q |
| Hunter: shoot | Fire, tap or hold | left click |
| Menu | the small button | Esc |

## Build
Godot 4.8 and its export templates; for Android also the Android SDK (platform 36, build tools 36.1) and Java 17.

```
tools/setup_godot_android.sh ANDROID_SDK JAVA_HOME
godot --headless --import
tools/export.sh            # build/estoghomaya.apk and build/estoghomaya-windows.zip
```

Or run the workflow **Build** on GitHub; it publishes the files as the pre-release *test*.
Exported APKs get a throwaway signature. `tools/sign.sh in.apk out.apk KEY PASSWORD-FILE` puts on the game's own one, whose key is not in this repository. A Play Store release needs yet another key.

### Remaking the assets
Only needed to change them; the finished ones are in `assets/`. The order is in `PROGRESS.md`. Every downloaded asset with its source and licence is in `tools/assets.json`, everything is CC0 or (fonts) Open Font License.

## Test
```
T="godot --headless --fixed-fps 60 --path . res://tests/run.tscn --"
$T --do=tests/test_rules.gd                    # every rule, room codes, choosing the address
$T --do=tests/test_reach.gd robot              # walks everywhere: robot, can, detergent_box, rice_sack ...; add flat for the other map
tests/net.sh list; tests/net.sh code           # eight copies play a whole round; MAP=flat for the other map
tests/leave.sh                                 # people leaving, full room, other version
xvfb-run godot --path . --rendering-method mobile res://tests/run.tscn -- --do=tests/test_same.gd --set=phone --preset=low
tests/online.sh 100 3                          # online rounds between separate networks, on a slow line (Linux, root; see tests/lab.sh)
```
The workflows **Android test** and **Windows test** open the released files in an Android emulator and on a Windows machine and play rounds between them and other copies. **Online test** lets the two meet in online rooms from two different places.

## The room list for online play
A Firebase Realtime Database on the free plan holds the code and the connection details for the seconds two devices need to find each other, and nothing else. Its address is in `scripts/config.gd`, its rules in `docs/database.rules.json` (Firebase console, Realtime Database, Rules). Two public STUN servers tell a device its own address.

## Where things are
`scripts/config.gd` all numbers · `rules.gd` the referee · `net.gd` network · `online.gd` online rooms · `stun.gd` what kind of network this is · `https.gd` requests to the room list · `room.gd` the room and its messages · `match.gd` a round · `graphics.gd` graphics settings · `platform.gd` differences between Android and Windows · `i18n/strings.csv` all text · `GAME.md` the description · `DECISIONS.md` small choices · `PROGRESS.md` where the work stands
