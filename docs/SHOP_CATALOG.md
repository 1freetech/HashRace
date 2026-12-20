# Shop catalog (v0.218)

Press **B**, or open **MENU > SHOP CATALOG**, in HQ City or on any region map. Press B or Esc to close it. Walking, and the rush clock on service runs, pause while it is open.

## Layout

- **Categories (left).** All items, Miners, Energy, Power, Cooling, Facility, Network, Maintenance, Resilience, Strategic and Vehicles, each with its item count. Tab and Shift+Tab move between them.
- **Cards (centre).** A picture, the name, the key stat (TH/s and J/TH, MW, uptime, cargo) and the price. Badges show OWNED or LOCKED. SORT cycles between price low to high, price high to low, and name. The arrow keys or WASD move the selection.
- **Detail (right).** A large animated picture: fans spin, turbine blades turn, coolant bubbles and lights blink. Below it are the full specs, a short buyer's guide, what you own, and the buttons.

## What it sells

| Kind | Source | Buttons |
| --- | --- | --- |
| ASIC models | `AsicCatalog.on_sale` (every model still worth selling) | BUY 1 / 10 / 100, FILL ROOM. Buying makes that model the Supply Port pick. Hydro and immersion models stay LOCKED until your sites have top-level cooling. |
| Infrastructure | `data/items/*.tres` (except the legacy rack items) | BUY + DEPLOY, BUY TO STORAGE, DEPLOY STORED. Items with a dedicated campus pad check that the pad is clear before charging. |
| Vehicles | `systems/vehicles.gd` | BUY, RIDE IT |

Miner prices include the difficulty hardware slider, the run phase and any semiconductor-stake discount. They are the same prices the Supply Port charges. Profit and payback come from the same quote model as the Supply Port.

## Pictures

`scripts/catalog_art.gd` draws every picture:

- Campus art where it exists: the 128-px atlas sheets (dry cooler, hydro loop, substation, backup, fuel tank, kVA transformer, LPG, methane, coal, AI rack, geothermal, oil field), the energy master atlas (gas, hydro, nuclear), the modular hall atlas and single PNGs (battery, diesel, hydrogen, solar, container, switchgear).
- Vector drawings for everything else, on a 240 x 170 canvas fitted to the card:
  - air, hydro and immersion miners, coloured by maker;
  - microturbine, immersion tank, pump skid, pad and substation transformers and the PDU bank;
  - warehouse, core switch, fiber, monitoring, repair lab, spares and thermal camera;
  - fire suppression, security, semiconductor stake and wind farm.
- Vehicles are drawn by `VehicleArt` on a scaled node.

Code: `scripts/shop_catalog.gd` (the panel), `systems/shop_catalog_data.gd` (categories and copy), `world_v165.gd` `shop_entries` / `shop_buy`. Test: `tests/test_v218_shop.gd`. Screenshots: `scripts/capture_v218.gd`.
