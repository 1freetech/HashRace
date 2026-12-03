# Modular Mining Hall

From a live campaign select **NAV → INFRASTRUCTURE → FACILITIES**. The starter C-01 site has 1,200 machine slots; each full acre above the first provides 400 more so land expansion can scale past a single hall. The $850,000 Modular Mining Hall adds 1,200 slots when deployed. The ASIC exchange still requires enough cash and energized power. A hall can't be stored while its machine slots are in use or be stacked on the single pad. A stored hall can be redeployed without being repurchased.

The hall reuses the C-01 collision shape on an adjusted pad that clears the neighboring building. The starting C-01 art is unchanged and returns if the hall is stored. While the hall is active, **TURN** rotates among the four supplied up/down/left/right frames without changing the footprint.

## Art source

The transparent atlas uses the user-provided HashRace manufacturing factory sheet (source SHA-256 `a950ffe99d18babb9483255ca960d854d0196376b20349c56ba1ead6021085cd`). The crops preserve the authored silhouette and the game’s own markings; the outer sheet backdrop, divider and facing captions are not drawn in-world. To reproduce with Pillow:

```sh
python tools/extract_modular_hall_atlas.py SOURCE.png Godot/art/buildings/modular_mining_hall_atlas.png
```

## Test

```sh
godot --headless --path Godot --editor --import
godot --headless --path Godot -s res://tests/test_modular_hall_live.gd
```
