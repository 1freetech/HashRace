# The Westlands: nine new regions

The world map was 3 x 3: HQ City and eight regions around it. The Westlands add three new columns to the west of the Frontier, Compute Park and Sage Flats. The board is now **6 x 3, 18 regions**, twice the old size.

Each new place is there for one of two reasons. Either real Bitcoin miners go to that kind of place for power, land or services, or the game already had the system but no building on the map to walk to.

| Cell | Region | Why it's on the map | What you can do there |
|---|---|---|---|
| 0,0 | **Old Station** | Miners buy closed coal plants because the grid connection is still live (Greenidge, Scrubgrass). | **Ash Pond Yard** (comes with 500 MW of grid service, up to 3 GW), **Old Coal Yard** (250 MW), rent pods at **Station 4 Colo**, order substations at the **Interconnect Office**. |
| 1,0 | **Ember Caldera** | Geothermal power at a volcano (El Salvador, Iceland, Kenya) is firm, cheap and green. | **Steam Field** and **Caldera Rim** parcels, buy or lease at the **Caldera Co-op**, sign **Magma Thermal** (15% cheaper power on both parcels). |
| 2,0 | **Cascade Dam** | Big hydro and its public utility (the Columbia River and Quebec model). | **Tailrace Bench** (x0.60 power), **Reservoir Point** (cold lake water), **Spillway Hosting** ($0.049/kWh all-in), fixed-price contracts at **Cascade PUD**. |
| 0,1 | **Sunbasin Solar** | At midday a big solar farm makes more than the grid can take. Miners soak up that spare power and get paid to switch off. | **Solar Flats** and **Playa Edge** parcels, demand response at the **Solar Dispatch**, sign **Sunvault Storage** (14% cheaper power on both parcels). |
| 1,1 | **Canyon Polytech** | The research program, chip lab and operations manager had no campus. | **Research Institute** (ratings, research, scouting), **Staff & Careers** (operations manager, milestones), **Polytech Chip Lab**, **Boardfix Repair Lab** (+0.6% uptime), **Research Park Lot**. |
| 2,1 | **Westgate** | The stock market, HASHWIRE news, mining pools and the league had no buildings. | **Westgate Stock Exchange**, **HASHWIRE Newsroom**, **Mining Pool HQ**, **League Tower**, and a live BTC and network board. |
| 0,2 | **Mesquite Gas Hub** | At pipeline hubs like Waha, gas sometimes trades below zero when the pipes are full. | **Compressor Pad** (x0.52 power, the cheapest on the map, less uptime) and **Pipeline Row**, sign **Mesquite Midstream** (15% cheaper power on both). |
| 1,2 | **Blackrock Landfill** | Landfill methane mining (Vespene, Nodal Power). The recycler also takes your e-waste. | **Gas Well Field** (small but cheap), **Recycling Row**, **Methane Pods** hosting, the **E-Waste Recycler** (scrap old miners), sign **Vesper Methane**. |
| 2,2 | **Ironworks Junction** | Vehicles, the parts catalog and service runs had no place on the map. | **Motor Row Dealer** (vehicles), **Parts Depot** (shop catalog), **Field Service Depot** (service runs), **Railside Lot**. |

## Roads

- The highways keep going west. Compute Park's main street leads to Cascade Dam, the Frontier highway to Westgate, and Sage Flats' Exchange Road to Ironworks Junction.
- Inside the Westlands every region connects to its neighbours: each main street runs east and west, and each lane runs north and south.
- Every new map uses the hub plan: a main street across the middle with the buildings on its north side, land or downtown on the south side, and a lane up and/or down.

## Rules that changed

- **Partner perks stack.** Two partners with the same perk now both count. Bonuses add up and multipliers multiply. Before, only the first signed partner with a perk counted. Coldplate Labs and Boardfix Repair Lab both add uptime.
- **`site_power` perk.** It cuts the power price on the listed parcels only. The Westlands energy partners use it.
- **Old saves** get the 13 new parcels unclaimed when they load.
- **World map and minimap** draw the 6 x 3 board. The all-maps view's widest step shows the whole board.

## Code map

- `scripts/west_catalog.gd`: board cells, roads and gates, buildings and the nine layouts.
- `scripts/corner_catalog.gd`: the new parcels, facilities and tech partners, added to the end of the shared lists so site indexes in saves stay the same.
- `scripts/region_catalog.gd`: `GRID_CELL` (6 x 3), `LINKS`, `WESTLANDS`, `is_hub()`, and region names in `REGIONS`.
- `scripts/region_map.gd`: panels for the new building kinds (`stock_exchange`, `newsroom`, `pool_hq`, `league`, `dealer`, `parts`, `service_depot`, `research`, `talent`, `chip_lab`), the `btc` board, and the pool, operations, chip lab and career desks over a region map.
- `scripts/validate_westlands.gd`: the headless check (in `smoke-test.yml`). It covers the board, gates at both ends of every road, walking from each arrival point to every gate and building on all 17 maps, every panel, the desks, buying and building on a new parcel, and the perks.
- `scripts/capture_westlands.gd`: a dev tool that takes pictures of the all-maps view and the world map.

## Neon Bay, the tech megalopolis (middle column)

The board is now 7 x 3. Neon Bay is column 3, between the Westlands and the
old map, so every road between the two halves runs through it: Cascade Dam,
Westgate and Ironworks lead east into it, and it leads on to Compute Park,
the Frontier and Sage Flats. It grew where power from the west meets the
miners and money of the east.

| District | Field | Talent center trains | Partners |
| --- | --- | --- | --- |
| Neon Heights | AI, cloud and chip design | semiconductor, network, cybersecurity | 10 (cheaper, leaner, better-connected machines) |
| Neon Bay Core | power trading, finance, heat networks | finance, leadership, electrical | 10 (cheaper power, demand response, heat sales, hash) |
| Neon Foundry | cooling, power supplies, transformers, refurbishing | mechanical, construction, mining operations | 10 (uptime, efficiency, discounts, faster substations) |

Each district signs ten tech partners, twice a tech park's five. Perks stack
with every other partner's.

Talent: every district's talent center holds a job fair once a month (four
local graduates in the district's fields join free agency, for 50k times one
plus the training facility level). Every new year each district's class
graduates too: one free agent per district, plus one for every five partners
signed there. Signed partners also raise the graduates' quality. Graduates
show "<District> graduate" or "<District> job fair" as their origin under
FREE AGENTS, which the talent center opens over the map.

Code: `scripts/metro_catalog.gd` (cells, gates, buildings, layouts, talent),
`metro_*` in `scripts/world_v165.gd` (job fair, yearly class), the
`talent_center` panel and `open_franchise_desk` in `scripts/region_map.gd`.
Two through streets per map (Main Street and Neon Avenue), buildings on the
north side of both.

### City blocks (street detail)

The three districts are laid out as real city blocks, the way top-down
town RPGs and city games build a downtown:

- **Street hierarchy.** Main Street and Neon Avenue carry the traffic. Tower
  Row runs behind Main Street, and the towers face it. Cross streets cut the
  strips into blocks: x 2500 and 3410 run all the way through, x 1020 runs
  only north of Main Street and x 740 only south of it, so they meet Main
  Street at T junctions the way an old grid does. Every crossing gets
  zebra stripes, and the Main Street and Neon Avenue crossings get signals.
- **Street wall.** Mid-rises (`city_scenery.gd`, kind `midrise`) stand
  shoulder to shoulder between the partner offices. Each has a shop or cafe
  on the ground floor (sign band, window display, awning), floors above and
  a roof seen from above. There are rows in the middle of the blocks and
  south of the avenue too. Glass and stucco in Neon Heights, stone in the
  Core, brick lofts with fire escapes and water tanks in the Foundry.
- **Paved ground** (`city_ground` in the layout) everywhere, with one
  pocket park (`parks`) per district behind the metro, plus the plaza.
- **Street furniture.** Trees in grates along the south side of both
  streets, bus stops where the buses run, a metro entrance at the lane and
  Main Street, a news kiosk, hydrants, lamps on every street.
- **Night-city detail.** Some mid-rises carry a glowing neon blade sign
  on their corner (it flickers now and then) or a lit billboard on the
  roof. Flats get balconies with plants, and cafes and delis put tables
  and parasols out front. Every crossing has green street-name blades
  (Main St, Neon Ave, Tower Row, Harbor St, Ledger St, Neon Ln, Bay St and
  Relay St), and stop lines are painted before the signals. Manhole
  covers and curb drains are painted on the roads.
- **Calmer traffic.** Four vehicles per lane on Main Street and three on
  Neon Avenue (there were nine and eight), about 60% fewer. There are more
  people on the sidewalks (54 walkers).
- The walls leave gaps for every cross street, the lane, the gate signs and
  the partners board. `metro_catalog.gd` `_fabric()` and `_wall()` place
  them. `scripts/capture_neon_streets.gd` takes street-level pictures.

## South Road (more sites)

Every Westlands map now runs further south (3600 x 3580): a second street,
South Road, at y 2280 with two more parcels below it, 18 new sites in all.
Each one has a reason to be there: Old Station's drained cooling pond and
Slag Hill on the 500 MW line; Fumarole Flats (a second steam tap) and
Obsidian Bench at Ember Caldera; Lower Cascade and cold Pine Hollow; Mirage
Flats (curtailed solar) and Battery Row at Sunbasin; Polytech's Old Airstrip
and microgrid Testbed; Westgate's Harbor Industrial park and East Rail
Yards; Mesquite's Stranded Wells and Salt Cavern; Blackrock's Cell 7 Cap and
Compost Works; Ironworks' Foundry Row and the Grain Elevator Yard. They are
appended to the end of PARCELS, so old saves keep their site numbers.
