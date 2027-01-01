# Hash Race v0.193: Regions, 10 GW Sites and the 2140 Calendar

## World map

HQ City (the existing live world) sits in the middle of five regions laid out like a classic handheld town map.

| Region | Direction | What lives there |
|---|---|---|
| HQ City | centre | Company headquarters, banks, rivals, league office (unchanged) |
| Partner Ridge | north | All nine partners (sign at list price), Lenders' Row, Silicon Campus (chip levels), Cooling Lab |
| The Frontier | west | Four build sites: Wind Plains, River Valley (hydro), Oil Fields (flare gas), Snow Country |
| Supply Port | east | ASIC market (bulk buy 10 to 100,000, fill all room), used-miner auction, transformer yard, cooling dealer, scrap, container dock |
| Grid & Government | south | Grid operator (demand response), power contract desk (fixed 1/3/5/10 years), permits office, county hall |

Travel: walk into the glowing gate in the middle of a map edge, or press **G** for the world map and click a region. A minimap sits in the corner of every map. Regions are separate scenes; SceneManager keeps the live world alive underneath, and every regional action calls back into it, so there is one economy. END TURN and turn length work from any region.

Partner negotiation (the battle screen) stays with the reps who walk HQ City; Partner Ridge signs at the reputation-adjusted list price.

## Frontier sites (1 MW to 10 GW)

- Claim a site (20 acres). The first 10 MW of grid service is included.
- One purchase = one module. Module sizes unlock as the site grows:

| Tier | Site MW | Modular | Hall |
|---|---|---|---|
| Starter | 0+ | 1 MW container, 21 days | 5 MW steel shed, 120 days |
| Industrial | 10+ | 2.5 MW hydro container, 30 days | 25 MW hall, 180 days |
| Campus | 100+ | 10 MW pod, 45 days | 100 MW hall, 270 days |
| Mega | 1,000+ | 50 MW pod row, 60 days | 500 MW mega-hall, 365 days |

- **Modular**: higher cost per MW, mines as soon as each unit lands, slightly worse cooling (+3% power, -0.4% uptime), can be demolished for 25% salvage.
- **Hall**: about 25-30% cheaper per MW, denser land use, better cooling (-3% power, +0.6% uptime), mines nothing until finished.
- Hard cap: 10 GW per site, including modules under construction.
- Substations: 10 MW → 50 → 250 → 1,000 → 3,000 → 10,000 MW, ordered at the Supply Port with 150-730 day lead times.
- Any single module of 100 MW or more needs a large-load permit (South). Approval odds scale with reputation; a denial refunds half the fee.
- Each finished module adds energized MW and ~300 machine slots per MW. Site power prices blend into company power cost by MW share (wind x0.82, hydro x0.70, flare gas x0.55, snow x0.90), with biome uptime effects.

## Calendar and turns

- The campaign opens **1 Jan 2027 at block 981,984** (subsidy 3.125 BTC).
- 144 blocks/day, halving every 210,000 blocks: 2028, 2032, … The subsidy is computed in satoshis from block height and reaches zero around 2140.
- Fee floor rises as the subsidy shrinks; eras: HALVING → TRANSITION → FEE ERA → NO SUBSIDY LEFT.
- Turn lengths: Day, Week, Month, Quarter, Year, Custom (1 day to 100 years). Hotkeys 1-6, C cycles.
- Every turn stops early at the next event: halving, module going live, substation/used-lot delivery, permit decision, contract expiry.
- **NEXT EVENT** mode (N, or the calendar panel button): each turn runs straight to the next event (max 10 years).
- Campaign length: any whole number of years (1 to 10,000), quick picks 1/4/10/25/50/100 and **UNTIL 2140** (114 years).

## Code map

- `scripts/world_v193.gd`: calendar, block clock, turn stops, sites, orders, contracts, demand response, gates, HUD. Sits between `world_v164.gd` and `world_v165.gd` so the live scene still roots at `world_v165.gd`. All identifiers use the `rgn_` prefix (v0.192 already used `v193_` for the market ticker).
- `scripts/region_map.gd` + `scenes/region.tscn`: outer region maps.
- `scripts/region_world_map.gd`: minimap and full world map.
- `tools/generate_world_map.py`: paints both (`art/map/`) and writes `scripts/world_map_data.gd`. It reads the board from `region_catalog.gd`; a new region needs a `draw_<id>` landmark and a minimap picture there. `scripts/capture_world_map.gd` takes proof pictures.
- `scripts/region_catalog.gd`, `scripts/site_modules.gd`: data.
- `scripts/validate_v193_regions.gd`: headless runtime validator (in `desktop-release.yml`).
