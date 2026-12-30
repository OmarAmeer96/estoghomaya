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

Limits of GAME.md: 3,000,000 / 1,500 on Windows, 300,000 / 250 on Android. APK up to 330 MB (it is 305), Windows zip up to 1.2 GB (it is 1.1 GB).

### The flat
The same in its 16 views. The shadows of a lamp are drawn when it comes into sight and when something moves in its room; the first pictures count those of all lamps in sight.

| View | Windows triangles / draws | and shadows | Android triangles / draws | and shadows |
|---|---|---|---|---|
| salon_corner | 253,333 / 99 | 218,591 / 69 | 74,138 / 39 | 64,851 / 33 |
| salon_whole | 259,906 / 112 | 223,618 / 74 | 83,363 / 47 | 211,015 / 43 |
| salon_shutters | 403,052 / 106 | 441,821 / 110 | 94,349 / 51 | 263,294 / 55 |
| dining | 657,521 / 253 | 512,875 / 147 | 197,055 / 122 | 323,149 / 73 |
| bedroom | 174,252 / 78 | 306,550 / 78 | 63,009 / 37 | 73,673 / 37 |
| family | 710,925 / 302 | 483,622 / 158 | 232,383 / 123 | 765,731 / 90 |
| family_back | 641,028 / 258 | 425,507 / 120 | 201,217 / 107 | 140,502 / 79 |
| kitchen | 194,876 / 79 | 36 / 3 | 62,025 / 29 | 36 / 3 |
| bathroom | 129,720 / 78 | 368,477 / 117 | 48,244 / 20 | 114,174 / 71 |
| kids | 320,513 / 138 | 345,136 / 101 | 102,383 / 47 | 93,589 / 53 |
| store | 252,984 / 72 | 326,079 / 92 | 82,856 / 47 | 81,909 / 29 |
| entrance | 383,138 / 158 | 157,844 / 64 | 114,628 / 53 | 54,369 / 27 |
| lobby | 358,572 / 129 | 269,771 / 70 | 96,407 / 30 | 63,190 / 28 |
| balcony | 642,980 / 249 | 543,232 / 170 | 194,057 / 115 | 428,739 / 101 |
| laundry | 238,928 / 118 | 302,761 / 83 | 85,485 / 38 | 66,092 / 17 |
| floor | 481,800 / 167 | 504,753 / 152 | 146,433 / 82 | 155,401 / 84 |

## Picture memory
Counted by `tests/memory.gd` with the whole shop on screen, at 1600x900 and 1600x720. A bigger screen needs a little more.

| | High | Ultra | Medium |
|---|---|---|---|
| Windows | 2.0 GB | 2.2 GB | 1.1 GB |
| Android | | 0.6 GB | 0.4 GB |

The flat needs 2.5 GB on High, 1.3 GB on Medium and 1.0 GB on Low on Windows, and 0.6 GB on High and Ultra and 0.5 GB on Medium on Android (everything the graphics card holds, not pictures alone).

On Low, Windows needs 0.9 GB. A graphics card with 2 GB should stay on Medium or Low.

No frame rate is given anywhere: every machine used so far draws without a graphics card, which says nothing about a real one.
