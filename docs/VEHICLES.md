# Personal vehicles (v0.205)

| Vehicle | Price | Speed (x walking) |
| --- | --- | --- |
| Motorcycle | $14,000 | 2.6x |
| City Hatchback | $24,000 | 2.9x |
| Company Sedan | $42,000 | 3.3x |
| Pickup Truck | $55,000 | 3.4x |
| Executive SUV | $68,000 | 3.5x |
| Electric Sedan | $85,000 | 3.8x |
| Sports Coupe | $140,000 | 4.4x |

v0.209 added the car range. Each model has its own side, front and back art in `Godot/scripts/car_models.gd`:
- hatchback: an upright hatch with a roof spoiler;
- pickup: a single cab with a bed, toolbox, tailgate and tow hitch;
- SUV: tall, with three side windows, roof rails, black cladding and a spare wheel on the back;
- electric sedan: a fastback with light bars front and back, no grille, aero wheels and flush handles;
- sports coupe: low, with a rear wing, a side intake, ten-spoke wheels with red calipers, quad exhausts and a splitter.

The company sedan keeps its key (`"car"`), so saves that own it keep it. The dealer shows a picture of each vehicle in its row.

- Buy at the vehicle dealer. Press SHIFT+V anywhere, or V when you own nothing. You keep a vehicle once you have bought it, and it is saved with the campaign (`player["vehicles"]`).
- V gets on and off. Getting back on picks the last vehicle you rode, else your fastest.
- Riding is manual. WASD steers just like walking, only faster. You can go anywhere you can walk, in HQ City and on every region map.
- v0.207 dropped the e-bike. An old save that owned one simply no longer lists it.
- There is no public transport. The world map (G) still travels between regions straight away.

## The rider

On the motorcycle the player sits on it, drawn by `draw_ride` in `Godot/scripts/vehicle_art.gd`. Since v0.208 the character sheet has a riding pose: a sixth column (`Palettes.RIDE_POSE`) next to idle and the four walk frames. The rider is that cell of the player's own display atlas, so the hair, headphones, suit, shoulder pads, knee pads, gloves and sneakers on the bike are the same pixels the player walks in, and every outfit and colour carries over.

`tools/generate_character_variants.py` builds the pose from the default sheet, together with the rest of the character art (`character_base_compact.png`, the style masks and the NPC cast atlas):
- **Side on:** the thighs run forward with the knees level with the hip, the lower legs drop to the pegs, and the arm reaches forward with the glove on the grip. The far leg is shaded darker.
- **From the front or back:** the legs are spread out to the pegs and lifted, as a seated rider's look.

The generator also writes `Palettes.RIDE_POINTS`: where the hip, the glove and the sole are in each riding cell. `draw_ride` pins the cell so its hip lands on the seat, and lays out the bike's bars and foot pegs from the glove and sole points, so the hands always meet the grips and the sneakers always meet the pegs. After the art changes, Godot has to re-import it (`godot --headless --path Godot --import`).

- **The motorcycle** is a naked sport bike:
  - cast wheels with a rim stripe, drilled discs and red calipers;
  - a red trellis frame, a finned engine with a radiator, and an exhaust that sweeps under the tail;
  - a gold upside-down fork, a sculpted tank with a stripe, and a split seat;
  - an LED head and tail lamp, a flyscreen, a mirror, a plate and signals.
- **In the car** the driver sits inside.

## One scale for every vehicle

Every vehicle is drawn at one shared size in proportion to the characters: `SCALE` in `Godot/scripts/vehicle_scale.gd`, currently 2.0. A figure is about 115 px tall, so a motorcycle wheel is about a third of the rider's height and a car is about four fifths of a person tall. The scale covers the cars, vans and buses in traffic, freight trucks, tankers, snowmobiles, and your own bikes and car.

Each piece of art is drawn at its original size and scaled around its ground point, so vehicles keep their sizes relative to each other. Lengths, footprints, lot truck spacing and traffic gaps all use the scaled sizes. To resize every vehicle together, change that one number.

The catalog is `Godot/systems/vehicles.gd` and the dealer panel is `Godot/scripts/vehicle_shop.gd`.

## Detailed art (v0.206)

`Godot/scripts/vehicle_parts.gd` draws every vehicle in detail: bodies shaded from top to bottom, glass with a sky reflection, tyres with rims, hubs and wheel arches, and lamps, bumpers, mirrors, door seams and handles. That covers cars, vans and buses in traffic, the container trucks and tankers, and the player's car seen end on. The motorcycle has cast wheels, disc brakes, a finned engine, an exhaust and a tank highlight. Sizes are unchanged, so footprints and traffic spacing stay the same.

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

v0.208 gives the rest of the buildings the same pass:
- county hall: real glass in the arched and square windows, a fanlight over the door, lit lamps and the portico's shadow;
- grid: the control house (framed door and windows, roof condenser), the battery containers (rating and hazard plates, a cable box, a beacon), and the turbine hall (glazed clerestory, lamps, downpipes, bollards and a camera);
- farm: the barn (sunlit boards, weathering, a barn lamp, door rail and framed windows), the farmhouse (glazed windows with sills, a panelled door, the porch shadow and lamp), and the log cabin (plank door, a lantern, window sills and glow);
- the hydro powerhouse: glazed windows with sills, downpipes, a hazard sign and bollards;
- the chip fab: glazed clerestory, a lit personnel door, dock bumpers and dock light, a vent and a camera;
- the semis at the port docks: a shaded roof fairing, mirrors, a grille, exhaust stacks, clearance lamps and the air lines;
- the partner offices: grounded on their apron, with a lit entrance and bollards.

The last bus stop signs are gone from the region maps.

`Godot/scripts/capture_art_gallery.gd` renders five boards: every vehicle (`art-vehicles.png`), the motorcycle and car in all four facings, with and without the rider (`art-riders.png`), every car model in all four facings (`art-cars.png`), the six lot buildings (`art-buildings.png`), and the county hall, grid, farm, fab and port buildings (`art-buildings2.png`).

## Checks

- `Godot/tests/test_vehicles.gd` covers buying, riding and getting off, cash, speed in HQ City and on every region map, and the dealer. It checks that the rider's hips sit on the seat in every facing, that the vehicle scale fits the characters, and that no region still runs a bus.
- `Godot/scripts/capture_vehicles.gd` captures each vehicle in each facing in HQ City and on a region map, both dealer states, and a rider beside the traffic.

## Driver, paint, traffic and running costs (v0.213)

- **The driver.** In a car you can see yourself through the glass, in your
  own skin tone, hair colour, suit and visor:
  - side on, at the wheel behind the front side window (`DRIVER_SIDE`);
  - from the front, on the car's left;
  - from behind, through the rear window.

  `VehicleArt.draw_driver` draws it, using `vehicle_driver_look()` from
  the world.
- **Paint.** RESPRAY ($800) at the dealer moves an owned vehicle to the next
  colour: Factory, Racing Red, Midnight Blue, Forest Green, Pearl White,
  Graphite, Sunburst Yellow, Hash Orange, Neon Lime. The colour is saved
  per vehicle in `player["vehicle_paint"]`.
- **Traffic.** On the region maps, cars in traffic are now a mix of sedans,
  hatchbacks, pickups, SUVs, electric sedans and the odd sports coupe
  (`GridScenery.traffic_model`).
- **Running costs.** Every vehicle you own pays a yearly upkeep (insurance
  and servicing), charged daily at settlement. Riding also costs fuel per
  km, where a map km is 1,000 px of travel:

| Vehicle | Upkeep a year | Fuel per km |
|---|---|---|
| Motorcycle | $900 | $0.80 |
| City Hatchback | $1,400 | $1.00 |
| Company Sedan | $2,100 | $1.40 |
| Pickup Truck | $2,600 | $2.00 |
| Executive SUV | $3,200 | $2.20 |
| Electric Sedan | $2,800 | $0.40 |
| Sports Coupe | $6,500 | $3.00 |

- **The garage.** The dealer shows each vehicle's running costs and paint.
  It also shows the garage's yearly upkeep, total spent so far and km
  ridden. SELL returns 55% of the price.

## Display units (v0.214)

MENU > UNITS switches the game between metric and imperial. The game keeps
its own numbers in km, C and acres; the setting changes only how they read.

| | Metric | Imperial |
| --- | --- | --- |
| Distance ridden | km | miles |
| Top speed | km/h | mph |
| Fuel | $ per km | $ per mile |
| Temperature | C | F |
| Land | hectares | acres |

Each vehicle now lists a top speed on the dealer card: 160 km/h for the
motorcycle up to 290 km/h for the sports coupe. The setting is saved in
`user://hashrace_settings.cfg`, so it carries over to every career.
`systems/units.gd` holds the conversions.

A few older screens from before the region maps still show acres in both
modes. These are the company stats card, rival scanner readouts and the
early land-parcel prompts.

## Detailed cars and the driver at the wheel (v0.215)

`scripts/car_models.gd` now draws every car: the company sedan, hatchback,
pickup, SUV, electric sedan and sports coupe. Traffic uses the same art.

- **Bodies.** Each outline is corner-cut (Chaikin) into a smooth curve; a
  third value in a point keeps that corner sharp. The paint is a multi-stop
  gradient: a sky reflection on the roof, a bright shoulder over the
  beltline, a dark horizon reflection across the doors, and a rocker that
  goes dark with a little light bounced off the road. The outline is cut
  into one band per pair of stops. The bands are cached per model and
  facing, so each frame only recolours them.
- **Glass.** Windows show a dark cabin, seats and headrests, the steering
  wheel and (from the front) the dashboard and mirror. The driver is drawn
  next, then a translucent reflection and the rubber seal on top.
- **The driver.** The player's own character sprite (riding pose) sits
  behind the driver's glass, clipped exactly to the window. It is seen side
  on, from the front (on the car's left, the viewer's right) or from
  behind. The display atlas is shrunk to 0.6 once and cached, so it lands on
  screen pixel for pixel. Where images can't be read back (headless runs),
  a drawn head in the player's colours stands in.
- **Wheels.** Tyre with tread and a lit sidewall, rim lip and barrel, brake
  disc and caliper, spokes in each model's style (split five-spoke, five,
  six, ten, or the EV's closed aero face), centre cap and lug nuts. The
  spokes blur when moving.
- **Details.** Lamp clusters with projectors and light strips, mirrors with
  repeaters, door shut lines and handles, fuel or charge doors, side
  markers, plates, wipers, a high-level brake lamp, aerial fins, exhausts
  and each model's own kit (bed and toolbox, roof rails and spare wheel,
  wing and intakes, glass roof).
- **Traffic.** Moving cars have a driver in silhouette. Vans, trucks and
  buses have a driver too, and buses carry passengers. Their wheels have the
  new rim lip, disc and motion blur.

## Detailed motorcycle (v0.216)

The motorcycle in `scripts/vehicle_art.gd` is redrawn in the same style as
the cars. The seat, grip and peg points are unchanged, so the rider sits
where they did before.

- **Paint.** The tank, tail, side panel and fenders use glossy multi-stop
  gradients with a highlight streak. The tank has a knee recess and a fuel
  cap, and the side panel carries a race number.
- **Metal.** Polished chrome for the swing arm, the can and the fork
  sliders. The headers turn from gold to blue-violet heat tint as they run
  back, and the can has a perforated heat shield and a carbon end cap.
- **Engine and frame.** Finned cylinders, cam cover bolts, a clutch cover
  with a bolt ring and an oil sight glass, a radiator with a gloss shroud,
  and a welded trellis frame.
- **Wheels.** Tread blocks, sidewall lettering, a rim lip with a colour
  stripe, a wave-drilled disc, Y spokes, a radial caliper and a valve. The
  spokes blur when moving.
- **Details.** A chain and sprocket with teeth, a piggyback shock, a
  stitched seat, a plate with its lamp, levers, mirror glass, a projector
  headlamp and a TFT dash. From the front and back you see the end-on tyre
  with chevron tread, twin projectors, the fork, the plate and the LED tail.
