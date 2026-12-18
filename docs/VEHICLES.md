# Personal vehicles (v0.205)

| Vehicle | Price | Speed (x walking) |
| --- | --- | --- |
| E-bike | $1,800 | 1.7x |
| Motorcycle | $14,000 | 2.6x |
| Company car | $42,000 | 3.3x |

- Buy at the vehicle dealer. Press SHIFT+V anywhere, or V when you own nothing. You keep a vehicle once you have bought it, and it is saved with the campaign (`player["vehicles"]`).
- V gets on and off. Getting back on picks the last vehicle you rode, else your fastest.
- Riding is manual. WASD steers just like walking, only faster. You can go anywhere you can walk, in HQ City and on every region map.
- There is no public transport. The world map (G) still travels between regions straight away.

## The rider

On a bike the player sits down, drawn by `draw_ride` in `Godot/scripts/vehicle_art.gd`:

- The player's own sprite (the display-atlas cell for the facing) is cut at the hip line, which is row 62 of the 60x90 cell, and set on the seat.
- Side on, the leg bends from the hip forward to the knee and down to the foot peg. On the e-bike the foot follows the turning pedal.
- From the front or back, both legs bend out round the bike, and the fairing or mudguard is drawn over them.
- The legs and boots are painted in the suit and boot colours read from the same sprite, so they match any outfit.
- In the car the driver sits inside.

## One scale for every vehicle

Every vehicle is drawn at one shared size in proportion to the characters: `SCALE` in `Godot/scripts/vehicle_scale.gd`, currently 2.0. A figure is about 115 px tall, so a motorcycle wheel is about a third of the rider's height and a car is about four fifths of a person tall. The scale covers the cars, vans and buses in traffic, freight trucks, tankers, snowmobiles, and your own bikes and car.

Each piece of art is drawn at its original size and scaled around its ground point, so vehicles keep their sizes relative to each other. Lengths, footprints, lot truck spacing and traffic gaps all use the scaled sizes. To resize every vehicle together, change that one number.

The catalog is `Godot/systems/vehicles.gd` and the dealer panel is `Godot/scripts/vehicle_shop.gd`.

## Detailed art (v0.206)

`Godot/scripts/vehicle_parts.gd` draws every vehicle in detail: bodies shaded from top to bottom, glass with a sky reflection, tyres with rims, hubs and wheel arches, and lamps, bumpers, mirrors, door seams and handles. That covers cars, vans and buses in traffic, the container trucks and tankers, and the player's car seen end on. The motorcycle has cast wheels, disc brakes, a finned engine, an exhaust and a tank highlight. The e-bike has spoked wheels, a battery with charge LEDs and a chain. Sizes are unchanged, so footprints and traffic spacing stay the same.

The lot buildings got the same pass through `Godot/scripts/building_parts.gd`. That covers the warehouse, glass tower, data centre, greenhouse, diner and gas station:
- light washing down the walls, with a shadow where they meet the ground and under the eaves;
- rain streaks, downpipes, and wall lamps that throw light down the wall;
- bollards, vents, rooftop condensers and cameras;
- framed windows with sills and reflections.

Each building also has its own new details:
- warehouse: dock seals and racking inside the open bays;
- glass tower: blinds and a window-cleaning cradle;
- data centre: generator stacks;
- greenhouse: tomato vines on stakes, grow lights, open roof vents and gable fans;
- diner: pendant lamps and a neon OPEN sign;
- gas station: pump card readers and nozzles, the light under the canopy, and a propane cage.

Building sizes and footprints are unchanged, so lot layouts are not affected.

`Godot/scripts/capture_art_gallery.gd` renders three boards: every vehicle (`art-vehicles.png`), the bikes and car in all four facings with their riders (`art-riders.png`), and the six buildings (`art-buildings.png`).

## Checks

- `Godot/tests/test_vehicles.gd` covers buying, riding and getting off, cash, speed in HQ City and on every region map, and the dealer. It checks that the rider's hips sit on the seat in every facing, that the vehicle scale fits the characters, and that no region still runs a bus.
- `Godot/scripts/capture_vehicles.gd` captures each vehicle in each facing in HQ City and on a region map, both dealer states, and a rider beside the traffic.
