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

Limits of GAME.md: 3,000,000 / 1,500 on Windows, 300,000 / 250 on Android. APK up to 330 MB (it is 305 MiB, 320 MB), Windows zip up to 1.2 GB (it is 1.1 GB).

### The flat
The same in its 16 views. The shadows of a lamp are drawn when it comes into sight and when something moves in its room; the first pictures count those of all lamps in sight.

| View | Windows triangles / draws | and shadows | Android triangles / draws | and shadows |
|---|---|---|---|---|
| salon_corner | 253,695 / 100 | 161,746 / 58 | 74,326 / 40 | 45,089 / 20 |
| salon_whole | 272,977 / 115 | 176,281 / 65 | 88,351 / 50 | 58,114 / 28 |
| salon_shutters | 404,674 / 107 | 375,709 / 98 | 97,661 / 53 | 240,926 / 41 |
| dining | 658,339 / 253 | 383,690 / 121 | 204,294 / 128 | 93,549 / 39 |
| bedroom | 178,376 / 83 | 292,514 / 84 | 65,905 / 40 | 58,914 / 24 |
| family | 711,985 / 304 | 402,589 / 134 | 272,997 / 161 | 494,734 / 51 |
| family_back | 641,028 / 258 | 355,842 / 99 | 210,896 / 115 | 99,440 / 46 |
| kitchen | 194,876 / 79 | 36 / 3 | 62,025 / 29 | 36 / 3 |
| bathroom | 129,720 / 78 | 333,902 / 107 | 48,244 / 20 | 89,170 / 47 |
| kids | 320,513 / 138 | 313,370 / 100 | 102,383 / 47 | 78,316 / 41 |
| store | 252,984 / 72 | 335,308 / 97 | 82,856 / 47 | 71,709 / 17 |
| entrance | 383,138 / 158 | 118,347 / 53 | 114,628 / 53 | 253,388 / 14 |
| lobby | 366,178 / 133 | 242,600 / 59 | 120,745 / 50 | 129,329 / 16 |
| balcony | 666,664 / 262 | 480,896 / 148 | 238,933 / 149 | 137,061 / 67 |
| laundry | 238,928 / 118 | 292,503 / 77 | 85,485 / 38 | 58,504 / 11 |
| floor | 481,800 / 167 | 418,199 / 130 | 157,478 / 93 | 112,606 / 51 |

## Picture memory
Counted by `tests/memory.gd` with the whole shop on screen, at 1600x900 and 1600x720. A bigger screen needs a little more.

| | High | Ultra | Medium |
|---|---|---|---|
| Windows | 2.0 GB | 2.2 GB | 1.1 GB |
| Android | | 0.6 GB | 0.4 GB |

The flat needs 2.5 GB on High, 1.3 GB on Medium and 1.0 GB on Low on Windows, and 0.6 GB on High and Ultra and 0.5 GB on Medium on Android (everything the graphics card holds, not pictures alone).

On Low, Windows needs 0.9 GB. A graphics card with 2 GB should stay on Medium or Low.

No frame rate is given anywhere: every machine used so far draws without a graphics card, which says nothing about a real one.
