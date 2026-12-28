# Numbers

Counted by `tools/godot/views.gd` on Ultra in the 12 fixed views. Shadows are counted apart: the sun's are drawn in every picture, the lamps' only when something moves near them. Together they are at most 365,000 triangles and 208 draws on Android and 1,210,000 and 308 on Windows.

| View | Windows triangles / draws | and shadows | Android triangles / draws | and shadows |
|---|---|---|---|---|
| corner | 442,030 / 94 | 600,783 / 137 | 122,792 / 58 | 153,517 / 79 |
| whole_front | 642,923 / 165 | 566,861 / 143 | 209,346 / 124 | 155,903 / 84 |
| counter | 419,228 / 94 | 334,848 / 67 | 117,193 / 62 | 82,394 / 22 |
| from_the_floor | 589,254 / 149 | 506,579 / 112 | 190,975 / 123 | 136,251 / 58 |
| store | 421,339 / 94 | 562,031 / 145 | 141,510 / 64 | 155,535 / 84 |
| store_racks | 230,842 / 44 | 297,000 / 74 | 66,592 / 21 | 85,382 / 33 |
| close_shelf | 171,923 / 42 | 298,734 / 78 | 53,938 / 22 | 83,736 / 44 |
| from_the_top | 654,010 / 170 | 484,749 / 110 | 212,702 / 134 | 139,305 / 59 |
| shutter | 299,293 / 72 | 283,669 / 71 | 85,910 / 50 | 78,578 / 40 |
| back_shelves | 333,934 / 83 | 558,605 / 129 | 116,549 / 63 | 146,703 / 69 |
| fridge | 233,203 / 63 | 225,921 / 53 | 68,531 / 40 | 65,915 / 18 |
| sacks | 356,922 / 54 | 644,689 / 145 | 102,327 / 29 | 157,417 / 84 |

Limits of GAME.md: 3,000,000 / 1,500 on Windows, 300,000 / 250 on Android. APK up to 300 MB, Windows zip up to 1.2 GB.

No frame rate is given anywhere: every machine used so far draws without a graphics card, which says nothing about a real one.
