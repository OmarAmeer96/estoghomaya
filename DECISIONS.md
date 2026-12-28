# Small decisions

Things GAME.md leaves open, and what was chosen.

## Assets
- Textures and many models come from Poly Haven, more surfaces from ambientCG (both CC0). Things with a printed label are modelled and painted by the scripts in `tools/`, on top of scanned metal, paper, card and cloth.
- ambientCG's download server could not be reached from the cloud machine, so the workflow "Fetch assets" fetched those textures and committed them to `tools/materials`.
- The "transistor radio" is a small radio with a cassette player, and the kettle an old electric one, because those free models are much better than anything made by script.
- Computers use BC1/BC5 textures at 2K to 4K rather than BC7: they take half the space and import many times faster. Very smooth surfaces can show slightly rougher colour steps than BC7 would. Phones use ASTC for colour.
