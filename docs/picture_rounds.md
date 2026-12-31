# Picture rounds

The 12 cameras of `tools/godot/views.gd`, drawn by both renderers, judged against section 6 of GAME.md. The five weakest things of each round and what was done.

## Round 1
1. **Some goods glow orange (Windows) or are black (Android).** 290 of 2,443 light probes stood inside posts and boards. They now step aside, and any that still see almost nothing take the light of their neighbours.
2. **The shutter looks like clear glass with dots.** Its slats were one-sided and faced the street. They have two sides now, and the street behind is less bright.
3. **Shelf wood is flat brown.** The oak scan has very little contrast. Changed to the scan of a worn cabinet, turned so that its grain runs along the boards.
4. **White labels burn out in the sun while lower shelves are nearly black.** Less sun, more light from the sky in the bake, less orange in both.
5. **Shelves too empty for "very full".** Goods now stand on every shelf, up to three high.

Smaller: spices in the open sacks looked like paper scraps on Android, now rounder and more of them.

## Round 2
1. **The open sacks hold confetti.** Each colour channel of a bean varied by itself, so rice and beans came out pink and green. Now a whole bean is lighter or darker, and beans and lentils have calmer colours.
2. **On Android the beans are loose paper scraps** that poke through the cloth. Twice as many now, smaller, lying flat, and kept inside the rim.
3. **Android's sacks are visibly many-sided.** Nearly twice the corners round the rim.
4. **The white side of the cash register burns out in the sun.** Its paint is a fifth darker.
5. **The back shelves on Windows are duller than on Android.** A little more even light in the dark parts.

## Round 3
1. **Beans, tea, candies and the robot's eyes look like dark metal.** An engine material without its texture counts as bare metal. They are painted surfaces now, so rice is white and lentils are orange in the shade too.
2. **On Android the edge of every sun stripe is a row of dots.** Twice the samples and a narrower edge on High and Ultra.
3. **The store room on Windows is nearly black away from its lamp.** A stronger lamp and more even light.
4. **The coffee label has a stray ">" over the cup.** It was meant to be steam; now it looks like steam.
5. **The fridge glass hardly shines.** Stronger reflections, clearer between the finger marks.

Also seen: black paint lids and bells in the first pictures were only reflections that had not arrived yet; the cameras now wait for them.

# The flat (1.2.0)
16 cameras of its own (`MAP=flat tests/views.sh`), judged the same way.

## Round 1
1. **Every door frame and shutter looks scraped down to the wood.** The marks for worn edges were lost when the pieces were joined, so the whole surface counted as an edge. Frames are cream and shutters green now, worn only where hands and boxes touch.
2. **The salon, the dining room and the bedroom are washed out.** The light that comes in from the street was six times too strong. The sun's stripes can be seen on the floor again.
3. **The rooms behind are far too bright near their windows**, white tiles have no lines left. Less light from the light well.
4. **The open bathroom door hides half of the bathroom.** It has no door leaf now, and the bedroom's is folded flat against the wall.
5. **Slits between furniture and walls look like places to hide, but whoever falls in cannot get out**: the test robot found 116 such spots. All are closed.

## Round 2
1. **A white line runs down the bedroom wall.** The end of the bent street picture came through it. The street stands further out.
2. **On Android 1 to 4 million triangles of shadows in every picture.** Lamps pushed one another out of the shadow store and were drawn again and again. Each has a place of its own now, and what cannot be seen from the camera's place is not drawn: 0.05 to 0.5 million, once.
3. **The store room hides everything in the dark.** Its lamp is two thirds stronger.
4. **Things in the next room were lit through the wall.** Now a thing is lit by the lamp of the room it stands in, and a hider in the same place in the same way.
5. **Some cameras look at the back of a chair or into a cupboard.** Moved, so that they show the rooms.

## Round 3
1. **The fridge and the stove in the kitchen are plain white patches that glow** (Windows). Their paint is a quarter darker and the kitchen lamp weaker; edges and handles can be seen again.
2. **On Android the candlestick falls apart into strips.** Its seams are closed before it is made simpler, and it keeps more of its shape.
3. **The street behind the balcony drowns in haze** (Windows). Half the dust in the air.
4. **The lobby is the dullest room.** A stronger bulb.
5. **The children's room, the lobby and the hall were photographed from behind a bed rail, a cupboard and a chair.** New cameras, higher up.

## After round 3
1. **Things on a table or a shelf disappeared from some places** (`tests/test_sight.gd` found it). The hiding of what is behind furniture took round furniture for square boxes. Only walls hide now, and 300 random places show everything that is there.
2. **Going from page to page the camera flew through walls.** In the flat it goes dark for a moment and stands in the other room.
3. **Hunters step out of their box into a hall that is nearly black.** Its lamp is nearly twice as strong.
4. **Beside and under the front door there was an open gap.** It has a frame and a step like the other doors.
