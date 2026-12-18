# Vehicles and the city bus (v0.205)

## Your own vehicles

| Vehicle | Price | Speed (x walking) |
| --- | --- | --- |
| E-bike | $1,800 | 1.7x |
| Motorcycle | $14,000 | 2.6x |
| Company car | $42,000 | 3.3x |

- Buy at the vehicle dealer. Press SHIFT+V anywhere, or V when you own nothing. You keep a vehicle once you have bought it, and it is saved with the campaign (`player["vehicles"]`).
- V gets on and off. Getting back on picks the last vehicle you rode, else your fastest.
- Riding is manual. WASD steers just like walking, only faster. You can go anywhere you can walk, in HQ City and on every region map.
- The catalog is `Godot/systems/vehicles.gd`, the art is `Godot/scripts/vehicle_art.gd`, and the dealer panel is `Godot/scripts/vehicle_shop.gd`.

## One scale for every vehicle

Every vehicle is drawn at one shared size next to the characters: `SCALE` in `Godot/scripts/vehicle_scale.gd`, currently 1.5. That covers the cars, vans and buses in traffic, freight trucks, tankers, parked cars, snowmobiles, the bus you ride, and your own bikes and car. Bus stops use `STOP_SCALE`. Each piece of art is drawn at its original size and scaled around its ground point, so vehicles keep their sizes relative to each other. Lengths, footprints, lot truck spacing and traffic gaps all use the scaled sizes. To resize every vehicle together, change that one number.

## City bus (region maps)

- Each region map builds its bus network from its roads (`Godot/scripts/transit_net.gd`). Nodes sit where roads cross or end. A stop stands about every 760 px along each road. Stops go on open pavement on a kerb and stay clear of scenery, lots, building fronts and the gates. Each one is named after the nearest place that no other stop has taken, or after the area and a number ("FRONTIER 3").
- Press E at a stop to see the nearest stops with their ride times, plus coaches to every region with a gate on that map.
- A ride costs $3 at any distance. The bus drives itself along the roads and the shortest route, and you cannot steer. It drops you on the kerb at the stop you picked. A coach drives to the road end and travels on to the next region.
- There is no bus in HQ City; walk or ride your own vehicle there. The world map (G) still travels between regions straight away.

## Checks

- `Godot/tests/test_vehicles_transit.gd` covers buying, riding and getting off, cash and speed on both maps, and the dealer. On every region map it checks that stops are walkable, off the road and off lots, that a road route joins every pair of stops with no corner-cutting, and that a coach can reach every gate. It also checks the fare, an automatic ride to the stop, and that a rider with no money cannot board.
- `Godot/scripts/capture_vehicles.gd` captures each vehicle in each facing, both dealer states, a stop and its menu, and a bus ride.
