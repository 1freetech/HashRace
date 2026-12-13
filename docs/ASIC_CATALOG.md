# ASIC catalog and mixed fleet

Source: `Godot/systems/asic_catalog.gd` (data and maths); fleet hooks are at the end of `Godot/scripts/world_v165.gd`.

## Machines
- **Real lineup (on sale when the campaign opens, Jan 2027):** 19 Bitmain, MicroBT and Canaan models from the S19j Pro (29.5 J/TH) to the top hydro unit (1,300 TH/s at 8.9 J/TH, 11.57 kW), which sets the opening frontier. Specs are manufacturers' published nominal figures (approximate).
- **Projected generations:** each halving ships a five-machine range named for the halving epoch it opens (E5 = 2028–2032). They are projections, not announced products.
  - Frontier efficiency follows the game's network metric of about 10% better a year, so each 4-year epoch multiplies the gap to a 2.0 J/TH physical floor by 0.9^4. Gains shrink as chips near the floor.
  - Most buyers run air, so each generation has three cheaper air tiers beside immersion and hydro. Their J/TH sits against the hydro frontier the way today's lineup does against 8.9 J/TH (S21 XP 1.5x, S21 Pro 1.7x, S21 2.0x). Hashrate per unit grows 40% a generation.

| Model (2028 halving) | TH/s | kW | J/TH | Price |
| --- | --- | --- | --- | --- |
| E5 Air Lite | 265 | 3.3 | 12.4 | ~$1.1k |
| E5 Air | 302 | 3.2 | 10.5 | ~$2.3k |
| E5 Air Pro | 378 | 3.3 | 8.8 | ~$4.8k |
| E5 Immersion | 420 | 2.9 | 6.9 | ~$6.8k |
| E5 Hydro | 1,820 | 11.9 | 6.5 | ~$30.7k |

| Halving | Hydro machine | TH/s | J/TH | kW | Price |
| --- | --- | --- | --- | --- | --- |
| Start (2027) | Antminer S23 Hyd 3U | 1,300 | 8.9 | 11.6 | ~$29.9k |
| 1st (2028) | E5 Hydro | 1,820 | 6.5 | 11.9 | ~$30.7k |
| 2nd (2032) | E6 Hydro | 2,548 | 5.0 | 12.7 | ~$32.7k |
| 3rd (2036) | E7 Hydro | 3,567 | 4.0 | 14.1 | ~$36.4k |
| 4th (2040) | E8 Hydro | 4,994 | 3.3 | 16.4 | ~$42.3k |
| 5th (2044) | E9 Hydro | 6,992 | 2.8 | 19.9 | ~$51.3k |

## Prices
Price per TH/s depends on a machine's J/TH relative to the current frontier, anchored to the Luxor Hashrate Index tiers of Nov 15 2026 (<14 J/TH $18.28/TH, 14–19 $6.03, 19–25 $2.74, 25–38 $1.60) at tier midpoints, with the 8.9 J/TH frontier at $23/TH, interpolated between anchors. As the frontier improves, every existing machine slides down the curve and a TH/s gets cheaper. Halving build-up and recovery multipliers and machine discounts still apply.

## Fleet
- The fleet is a list of lots (`player["asic_lots"]`), one per model, saved with the campaign. Older saves start with one lot of their legacy platform.
- The ASIC Market has PREV/NEXT MODEL buttons and shows each model's daily margin, payback and margin after the next halving. Hydro and immersion models need top-level cooling. Models more than 3.5× the frontier's J/TH leave sale.
- Buying, leasing, used auctions and sea orders add the selected model; orders keep the model they were placed with. Acquired rivals arrive on the rival's model. Scrapping and returns remove the least efficient machines first.
- Platform unlocks are retired: the old UPGRADE PLATFORM action now points players to the ASIC Market.
- Rivals run the catalog model their research level reaches. The list grows every halving, so a rival that stops researching falls behind.
- F6 lists each lot's daily margin now and after the next halving.
