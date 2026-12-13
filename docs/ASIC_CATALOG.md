# ASIC catalog and mixed fleet

Source: `Godot/systems/asic_catalog.gd` (data and maths); fleet hooks are at the end of `Godot/scripts/world_v165.gd`.

## Machines
- **Real lineup (on sale when the campaign opens, Jan 2027):** 17 Bitmain, MicroBT and Canaan models from the S19j Pro (29.5 J/TH) to the S23 Hyd (9.5 J/TH). Specs are manufacturers' published nominal figures (approximate).
- **Projected generations:** each halving ships three new machines, air, immersion and hydro, named for the halving epoch they open (E5 = 2028–2032). They are projections, not announced products.
  - Frontier efficiency follows the game's network metric of about 10% better a year, so each 4-year epoch multiplies the gap to a 2.0 J/TH physical floor by 0.9^4. Gains shrink as chips near the floor.
  - Immersion runs 5% and air 15% above the hydro frontier's J/TH. Hashrate per unit grows 40% a generation, so unit power stays about 3–9 kW.

| Halving | Hydro machine | TH/s | J/TH |
| --- | --- | --- | --- |
| Start (2027) | Antminer S23 Hyd | 580 | 9.5 |
| 1st (2028) | E5 Hydro | 812 | 6.9 |
| 2nd (2032) | E6 Hydro | 1,137 | 5.2 |
| 3rd (2036) | E7 Hydro | 1,592 | 4.1 |
| 4th (2040) | E8 Hydro | 2,228 | 3.4 |
| 5th (2044) | E9 Hydro | 3,119 | 2.9 |

## Prices
Price per TH/s depends on a machine's J/TH relative to the current frontier, anchored to the Luxor Hashrate Index tiers of Nov 15 2026 (<14 J/TH $18.28/TH, 14–19 $6.03, 19–25 $2.74, 25–38 $1.60), interpolated between anchors. As the frontier improves, every existing machine slides down the curve and a TH/s gets cheaper. Halving build-up and recovery multipliers and machine discounts still apply.

## Fleet
- The fleet is a list of lots (`player["asic_lots"]`), one per model, saved with the campaign. Older saves start with one lot of their legacy platform.
- The ASIC Market has PREV/NEXT MODEL buttons and shows each model's daily margin, payback and margin after the next halving. Hydro and immersion models need top-level cooling. Models more than 3.5× the frontier's J/TH leave sale.
- Buying, leasing, used auctions and sea orders add the selected model; orders keep the model they were placed with. Acquired rivals arrive on the rival's model. Scrapping and returns remove the least efficient machines first.
- Platform unlocks are retired: the old UPGRADE PLATFORM action now points players to the ASIC Market.
- Rivals run the catalog model their research level reaches. The list grows every halving, so a rival that stops researching falls behind.
- F6 lists each lot's daily margin now and after the next halving.
