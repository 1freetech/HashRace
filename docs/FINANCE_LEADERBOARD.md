# Land listings, valuations and acquisitions (v0.221)

## Land & lots in the shop

The shop catalog (B) has a **LAND & LOTS** page with everything you can buy to build on:

- **Mining sites.** Every site on the region maps (the four Frontier biomes and the corner parcels). Each card shows the region, starting land (20 acres), the power price, the grid service included, how far the site can grow, uptime, build cost, and who's selling. **BUY** claims it freehold and **LEASE** signs a ground lease (a fee now plus yearly rent). On a site you lease, **BUY THE LAND** buys the freehold. If a rival holds the site, it sells to you at a premium, the same as on the map.
- **Business lots.** Every open lot (lot_catalog.gd) with its acres, owner, location premium and the business that pays back soonest there. **BUY LOT** buys the land; build the business from the region map.

Owned sites and lots stay listed, marked as yours.

## Valuation

`systems/company_valuation.gd` values every company the same way:

- **Book value** is assets less debt. Assets are cash, BTC at today's price, miners at 70% of today's used price, power at $90k per MW, land at the land market, region sites, and (for you) lots and businesses. Equipment loans from the shop count as debt.
- **Market cap** is 85% of book value plus a year's profit times a multiple set by standing: DISTRESSED 1.5×, STRETCHED 3.5×, STABLE 6×, STRONG 9×, DOMINANT 12×. A loss subtracts 1.5× the yearly loss. Market cap never falls below 45% of book value, or $50k.
- **EV** is market cap plus debt less cash. **P/E** is market cap over a year's profit. The **share price** is market cap over a fixed share count (1M for you; 200k to 2M for a rival, set by its name).
- A sample is taken every 30 days, at settlement, for the 30-day and 1-year change and the trend line (24 samples are kept).

## The leaderboard (L)

Press **L** in HQ City or on a region map, or **LEADERBOARD** in the shop.

- **VALUATION**: rank, market cap, share price, 30-day and 1-year change, trend, EV, book, P/E, standing.
- **FINANCIALS**: cash, debt, BTC, hashrate, fleet J/TH, power, land, sites, profit a month, miners.
- **DEALS**: your acquisitions and rival takeovers.

Click a column header to sort. Your row is green. Companies that were bought out are shown greyed at the bottom. The bar along the bottom shows each company's share of the industry's market cap. **BUY OUT** on a row (or **COMPANIES FOR SALE**, or B) opens that company in the shop.

## Buying companies

The shop's **COMPANIES** page lists every independent rival with a picture of its HQ, its books and two offers:

- **BUY OUT** (a tender offer) costs market cap × 1.30 and always goes through.
- **MERGER OFFER** costs market cap × 1.05, but the board votes. The odds are 60% of the old merger negotiation odds (relationship, reputation, size, aggression, how distressed they are), capped at 80%. A rejected offer costs 5 relationship points, and you have to wait 30 days before asking the same board again.

Both prices are scaled by your culture's merger cost, the fire-sale discount for a distressed company, and **+20% for each company you already bought**.

When a deal closes, you pay the price and take over the company's cash, debt, BTC, miners (as their main model), power, land and region sites. If your halls can't hold the extra miners, their racks come with them. The company is marked as acquired by you, the founder cashes out (and may return later with a new company), and the news ticker reports the deal. The old one-time merger from a rival rep's dialog still works as before.

## Code

- `Godot/systems/company_valuation.gd`: the formulas.
- `Godot/scripts/world_v165.gd`, under "v0.221": `val_company`, `val_table`, `val_sample`, `acq_quote`, `acq_buyout`, `acq_merger`, `_acq_take`, `_shop_company_entries`, `_shop_land_entries`.
- `Godot/scripts/leaderboard.gd`: the leaderboard screen.
- `Godot/scripts/catalog_art.gd`: pictures for land sites, lots and company HQs.
- `Godot/tests/test_v221_finance.gd`, `Godot/scripts/capture_v221.gd`.
