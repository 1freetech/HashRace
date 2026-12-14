# Balance: company standing, rival behaviour and the simulator

## Company standing (`Godot/systems/company_standing.gd`)
Every company, rivals and the player, is rated from its own books. Nothing is relative to another company, so a rival's rating does not change because the player grew.

| Part | Weight | Measures |
| --- | --- | --- |
| Runway | 25% | Cash against 180 days of running costs (power + 0.38 $/machine/day) |
| Leverage | 15% | Debt against assets |
| Margin | 20% | Yearly operating margin, after interest, against assets |
| Trend | 15% | Cash this month against last month |
| Efficiency | 15% | Fleet J/TH against the frontier |
| Scale | 10% | Total assets ($1M neutral, $30M+ large) |

Bands keep the profile thresholds: DISTRESSED ≤ -0.45 < STRETCHED < -0.15 ≤ STABLE < 0.2 ≤ STRONG < 0.5 ≤ DOMINANT. The rating drives rival profiles, news, fire-sale prices and what each rival buys. F6 shows the player's own rating with its reasons.

## Rival behaviour each month
- **Retire:** machines that cannot cover their power and are over twice the frontier's J/TH are scrapped for 10% of their used value.
- **Repay:** outside the halving build-up, STABLE and stronger rivals pay 5% of their cash against debt.
- **Grow:** cash beyond 180 days of running costs is surplus. STABLE and stronger rivals spend a fifth of it a month on machines (their band's strategy model) for free power. STRONG and DOMINANT rivals also build new MW at $350k/MW.

## Network response
Alongside capitulation (network shrinks when the typical machine loses money), the network now expands faster when the typical machine earns over 2× its power cost. The fixed trends are lower: BTC +2%/quarter and network +1%/quarter before scenario and halving effects. Together these keep mining margins in a band instead of letting BTC price run away with them.

## Simulator (`Godot/scripts/balance_sim.gd`)
```bash
godot --headless --path Godot --script res://scripts/balance_sim.gd -- --runs 3 --years 12 --out ../docs/balance-report.md
```
It plays whole campaigns on quarterly turns for each market (bull, bear, crash) and each player mode, then reports year-by-year medians, final rival standings and the targets below. Three seeds take about two minutes. CI runs a 4-year, 1-seed smoke version.

- **passive:** the player never acts.
- **builder:** buys the fastest-payback machine on sale into free room each quarter (at most half its cash) and adds grid power when room runs out. It never builds sites or halls, so machine slots cap it at about 90 machines; it is a floor for player skill, not a model of it.

| Target | Why |
| --- | --- |
| Typical miner earns 0.8–3.5× its power cost every year | Mining stays a business: never permanently underwater, never free money |
| Median rival holds under 36 months of running costs | Rivals reinvest rather than hoard |
| Bear or crash markets put at least one rival into receivership | Bad markets have consequences |
| Median rival fleet under 3× the frontier's J/TH at the end | Fleets renew as generations ship |
| Building beats doing nothing in most campaigns | Playing is rewarded |

The latest three-seed report is in `docs/balance-report.md`: all five targets pass.
