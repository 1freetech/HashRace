# Lot businesses and their levels (v0.204)

Every open lot holds one business. Each business is built at Lv1 and then
**grows in place**, one level at a time, as far as its lot has room. The
training facility (v0.203) uses the same rule.

- **Lv1 of everything fits every lot.**
- Buildings (diner, repair, offices, freight, greenhouse, AI) need a lot
  with enough acres **and** enough frontage for the level's row of
  buildings.
- Solar, battery storage and hosting need room for the panels, battery
  units or containers of that level.
- An upgrade costs the Lv1 price × the scale it adds × 1.1, takes the days
  below, and is built **while the level below keeps running and earning**.
  You can't start the next upgrade until the current one is finished.
- Revenue, upkeep, power drawn, power sold (solar) and hosted load all
  scale with the level. Region fit applies as before.
- Each running level of an ASIC repair business adds +0.1% fleet uptime
  (a Lv3 plant counts 3), up to +0.3% in total.
- The lot menu (walk up and press E) shows how far each business can grow
  on that lot. For a business already built there, it shows an UPGRADE
  button, or the lots that would fit the next level.

| Business | Lv1 | Lv2 | Lv3 | Lv4 | Lv5 |
| --- | --- | --- | --- | --- | --- |
| Diner | Diner & Fuel Stop, 20d | Truck Stop ×2.2, 35d, 1.5 ac | Travel Plaza ×4, 55d, 2.4 ac | | |
| ASIC repair | Repair Shop, 25d | Repair Center ×2.2, 40d, 1.5 ac | Refurbishment Plant ×4, 60d, 2.4 ac | | |
| Offices | Co-working, 45d | Office Block ×2.2, 75d, 1.5 ac | Office Campus ×4, 120d, 2.4 ac | | |
| Freight | Freight Depot, 40d | Distribution Center ×2.2, 60d, 1.5 ac | Logistics Hub ×4, 90d, 2.4 ac | | |
| Greenhouse | Heat-recovery Greenhouse, 35d | Greenhouse Range ×2.2, 50d, 1.5 ac | Agri-tech Campus ×4, 75d, 2.4 ac | | |
| AI | Inference Hall, 90d | AI Campus ×2.2, 150d, 2.4 ac | AI Supercluster ×4, 240d, 3.4 ac | | |
| Solar | 1.5 MW, 50d | 3 MW, 65d | 5 MW, 90d | 8 MW, 120d | 11 MW, 150d |
| Battery storage | 4 MWh, 45d | 8 MWh, 60d | 16 MWh, 90d | 32 MWh, 120d | |
| Hosting yard | 1 MW, 35d | 2 MW, 45d | 4 MW, 60d | 7 MW, 90d | 11 MW, 120d |
| R&D building (one per company) | R&D Lab, 40d | R&D Center ×2.6, 70d, 1.5 ac | Silicon Research Campus ×6, 110d, 2.4 ac | Advanced Computing Institute ×14, 160d, 3.0 ac | |
| Training facility | Training Room | Technical Laboratory | Engineering Academy | Research University | Advanced Technology Institute |

The R&D building earns no money: see [PURCHASE_IMPACT.md](PURCHASE_IMPACT.md).
The training facility's costs, upkeep and lot needs are in
[FRANCHISE.md](FRANCHISE.md).

## Highest level each lot can hold

| Lot | Acres | Diner | Repair | Offices | Freight | Greens | Solar | Storage | AI | Hosting | Training |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E1–E3 | 2.65 | 3 | 3 | 3 | 3 | 3 | 2 | 3 | 2 | 3 | 3 |
| N1 | 1.45 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 2 |
| N2 | 1.60 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 1 | 1 | 2 |
| N3 | 3.45 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 4 | 4 |
| S1 | 2.47 | 2 | 2 | 3 | 2 | 2 | 2 | 2 | 1 | 3 | 3 |
| S2 | 1.61 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 2 | 1 |
| NW1 | 2.64 | 3 | 3 | 3 | 3 | 3 | 2 | 2 | 2 | 3 | 3 |
| NW2 | 2.73 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 2 | 3 | 3 |
| NW3 | 3.00 | 2 | 3 | 3 | 2 | 2 | 3 | 3 | 2 | 3 | 3 |
| NE1 | 2.64 | 3 | 3 | 3 | 3 | 3 | 2 | 2 | 2 | 3 | 3 |
| NE2 | 3.64 | 3 | 3 | 3 | 3 | 3 | 4 | 3 | 3 | 4 | 5 |
| SE1 | 4.51 | 3 | 3 | 3 | 3 | 3 | 5 | 4 | 2 | 5 | 4 |
| SE2, SE3 | 4.6–4.8 | 3 | 3 | 3 | 3 | 3 | 5 | 4 | 3 | 5 | 5 |
| SW1 | 3.15 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 3 | 4 |
| SW2 | 2.47 | 2 | 2 | 3 | 2 | 2 | 2 | 2 | 1 | 3 | 3 |

### Main-street lots

These 18 lots lie where the region maps used to have car parks, most of them
between two offices. They are small, so most businesses stay at Lv1 there,
but they are cheap to buy. Three maps have lots for the first time: Canyon
Polytech (PT), Westgate (WG) and Ironworks Junction (IW).

| Lot | Acres | Diner | Repair | Offices | Freight | Greens | Solar | Storage | AI | Hosting | Training |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E4, NE3, SE4, SW3 | 1.0–1.2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| N4, N5 | 1.81 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 2 |
| N6, NW4, S3, S4 | 1.2–1.8 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 |
| NW5 | 1.47 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 2 |
| NW6, PT1 | 2.4 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 3 | 2 |
| WG1 | 3.08 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 3 | 4 |
| WG2 | 1.92 | 2 | 2 | 2 | 2 | 2 | 1 | 2 | 1 | 2 | 2 |
| IW1, IW2 | 3.1–3.4 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 2 | 4 | 4 |
| IW3 | 1.92 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 1 | 2 | 2 |

### Neon Bay's city lots

Three vacant lots in each district: Neon Heights (NH), Neon Bay Core (NC) and
Neon Foundry (NF). The land costs 11 to 20 times the market price and building
on it costs 20 to 35% more, but offices, diners and AI earn more here than
anywhere else. What each region does to a business is in
[REGIONS_AND_LANDMARKS.md](REGIONS_AND_LANDMARKS.md).

| Lot | Acres | Diner | Repair | Offices | Freight | Greens | Solar | Storage | AI | Hosting | Training |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| NC1, NH1, NH2 | 1.3–1.5 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 |
| NC2 | 1.86 | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 2 | 2 |
| NF1, NF2 | 1.8–2.2 | 1 | 1 | 1 | 1 | 1 | 2 | 2 | 1 | 2 | 1 |
| NC3, NH3, NF3 | 2.0–2.6 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 | 2 | 2 |

## Code

| File | What |
| --- | --- |
| `Godot/scripts/lot_catalog.gd` | `LEVELS`, `level_spec`, `level_fits`, `max_level`, `fill_capacity`, the layouts by level (`_level_row`, `compose`) |
| `Godot/scripts/world_v197.gd` | `rgn_build_business` (build or upgrade), `rgn_upgrade_business`, `rgn_lot_running_level`, quotes and daily money by running level |
| `Godot/scripts/region_map.gd` | lot menu: UP TO LvN on each build button, UPGRADE or the lots that fit |
| `Godot/scripts/validate_v193_regions.gd` | lays out every level of every business on every lot it fits: no overlaps, nothing off the lot; tests the upgrade flow |
| `Godot/scripts/capture_lot_levels.gd` | screenshots of businesses at several levels, an upgrade going up, lot menus |
