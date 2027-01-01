# Fishing

A quiet hour by the water. It is a pastime: every fish goes back, it earns no money and changes nothing in your company. The only thing you ever pay for is a rod.

## How to fish

1. **Get a rod.** Open the tackle box with **SHIFT+F** (or MENU > FISHING), or buy one on the shop's LEISURE page (**B**).
2. **Find water.** Walk to any beach, bank, quay or pier, or out on the ice. A FISH HERE tag shows over your head.
3. **Press F.** You sit down on your cooler.
4. **Cast.** Hold **SPACE** and let go. The meter goes up and down: further out is where the rare fish are. On the ice you just drop the line.
5. **Wait.** The bobber twitches now and then. When it goes under, press **SPACE**. If you are too slow, fresh bait goes on and you wait again.
6. **Reel in.** Hold **SPACE** to reel. When the fish pulls, let go. Too much tension snaps the line; too much slack and it shakes the hook.

The left mouse button works like SPACE, and so does A on a gamepad (X sits you down). Walk away or press **Esc** to stop. Sales calls and your manager's reports wait while you sit there.

## Rods and bait

| Rod | Price | Line takes | Reel | Time to answer a bite | Rare fish |
| --- | --- | --- | --- | --- | --- |
| Cane Pole | $45 | 100% | 100% | 1.1 s | 1.0x |
| Spinning Rod | $180 | 135% | 125% | 1.35 s | 1.3x |
| Carbon Pro Rod | $650 | 180% | 150% | 1.6 s | 1.8x |

Bait is free. Worms, a minnow lure and dough balls each suit different fish.

## Where the fish are

| Water | Where | Fish |
| --- | --- | --- |
| The Sea | HQ City's beaches | Mackerel, striped bass, red snapper, flounder |
| The Harbour | Supply Port's quay and pier, the bay at Hosting Exchange | Mackerel, striped bass, flounder |
| Ridge Lake | Partner Ridge | Bluegill, perch, largemouth bass, carp, catfish, pike |
| The River | The Frontier's River Valley, below Cascade Dam | Rainbow and brown trout, smallmouth bass, carp, catfish, salmon |
| The Reservoir | Above Cascade Dam | Perch, rainbow trout, smallmouth bass, walleye, lake trout, pike |
| The Frozen Lake | The Frontier's Snow Country | Perch, arctic char, walleye, lake trout, pike |

Each water also has one legend. The first time you land one, it makes the news. The hour matters as well: catfish and walleye come out at night, bass and brown trout at dawn and dusk. The WHERE TO FISH page of the tackle box lists what each kind likes. Now and then something that is not a fish comes up.

The fish log keeps how many you caught and your biggest of each kind, in centimetres and kilograms or inches and pounds (MENU > UNITS). It is saved with your campaign.

## For developers

- `Godot/systems/fishing.gd`: all rules and numbers, the state kept in `player["fishing"]`, and `Session`, one sitting from cast to catch. It draws nothing.
- `Godot/scripts/fishing_spot.gd`: finds the water, takes the keys and draws the seated player, rod, line and catch. HQ City and the region maps each host one; the calls a host answers are listed at the top.
- `Godot/scripts/fishing_hud.gd`, `fishing_desk.gd`, `fishing_art.gd`: the meters and the catch card, the tackle box, and the drawing of fish and gear.
- `tools/generate_fishing_art.py` paints `Godot/art/fishing/`. `SPECIES` is in the order of its picture.
- A region map tells its fish by its water: a current is a river, a swell is the harbour, otherwise a lake. `water_fish` in a layout names them outright.

## Tests

- `Godot/tests/test_fishing.gd` (`FISHING PASS`) plays the rules several hundred times, then fishes on every map that has water with real key presses, and checks that no money moves.
- `tools/test_fishing_contract.py` checks the lists and pictures.
- `Godot/scripts/capture_fishing.gd` writes the screenshots.
