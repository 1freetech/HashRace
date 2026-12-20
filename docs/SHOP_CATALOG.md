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

# v0.219: the catalog as a market

## Compare

Pin up to three items with PIN TO COMPARE, or press P, then open COMPARE in the header. The columns line up every spec row. In each row the better value is green: lower is better for price, efficiency, payback, power, upkeep, delivery and fuel; higher is better for hashrate, profit, output, slots, uptime, speed and cargo. Pinning a fourth item drops the oldest.

## Per-site quotes

QUOTE AT cycles between the fleet's average power price and each of your power pools (region sites, rented capacity, the HQ City grid). Miner profit and payback are quoted at that price. A model bought while a pool is selected is placed at that pool, the same as the Supply Port's placement control.

## Delivery, stock and rivals

| List price | Lead time | Shelf stock |
| --- | --- | --- |
| under $60k | in stock | 8 |
| under $400k | 5 days | 4 |
| under $2M | 14 days | 2 |
| $2M and up | 30 days | 1 |

You pay when you order. The item arrives (and is installed, or put in storage if there's no room) after the lead time, with a news line. A sold-out item takes its lead time plus 10 days to come back. Every day there's a 2% chance a rival buys one of each built-to-order item, and you get a news line when they take the last one. EXPEDITE halves the lead time for 35% more.

## Used & refurb

Each month brings four lots of older models, at 62–95% condition, from closing hosting sites, liquidations, refurb benches and salvage. Price = new price × (0.25 + 0.4 × condition). Each refurbished machine adds wear equal to 1 − condition. The fleet loses uptime equal to 25% of average wear, capped at 8%, and halved with a repair lab deployed. SELL BACK sends your least efficient machines to a broker at scrap value. Selling a whole model to a rival is still done at the Supply Port.

## Finance

Items of $200k and up can be financed: 20% down, then 36 level monthly payments at your lender's rate plus 1%. With no lender yet, the rate is the federal rate plus 6%, scaled by the interest slider. Payments come out of cash at every settlement. The header shows orders in flight and the monthly total of your equipment notes.

## Next steps

The header names your tightest limit:
- out of machine slots, then FACILITY items;
- out of power, then transformers or a generator;
- cooling below level 2, then the cooling retrofit, now sold in COOLING;
- otherwise, the miner with the fastest payback.

Matching cards wear a NEXT STEP badge. Each item's detail lists what it NEEDS and its NEXT STEP.

## Price trends

Miner prices are sampled weekly, for up to 52 points. Cards carry a sparkline, green when the price is down since the first sample and red when it's up. The detail shows the change over the period.

## Site plan

For plant with its own campus pad, SITE PLAN shows a live view of the HQ City campus (a viewport sharing the world) with the item drawn in green on the pad it will take. It outlines the one you already have, or says that no pad is clear. You can build or order straight from the plan. It is available in HQ City, where the campus is.

Test: `tests/test_v219_shop_market.gd`. Screenshots: `scripts/capture_v219.gd`.
