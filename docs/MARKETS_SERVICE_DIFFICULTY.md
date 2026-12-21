# Difficulty, the hashprice desk and service runs (v0.217)

## Difficulty

Pick a difficulty on the campaign setup screen with the **DIFFICULTY** button under the scenario options. In a running campaign it's under **MENU > DIFFICULTY**. There are four presets, and each one sets every slider. Moving any slider turns the run into **CUSTOM**. 100% is the game as it was balanced before v0.217, and Medium is 100% on every slider.

| Slider | What it scales | Easy | Medium | Hard | Expert |
|---|---|---|---|---|---|
| Starting cash | Cash on day one (fixed once the campaign starts) | 200% | 100% | 70% | 45% |
| Market swings | How far the BTC price moves (log returns, scaled) | 70% | 100% | 125% | 160% |
| Power prices | Your power bill, applied at its root so quotes, fixed contracts and bills agree | 85% | 100% | 110% | 125% |
| Hardware prices | New ASIC list prices | 85% | 100% | 110% | 125% |
| Loan interest | The lender's spread over the Fed rate | 70% | 100% | 125% | 160% |
| Rival strength | Rivals' starting cash, their good months (×) and their bad months (÷) | 70% | 100% | 130% | 170% |
| Crises and events | How often energy crises, heatwaves, fee spikes and rate shocks start (0 = off) | 60% | 100% | 130% | 180% |
| Breakdowns | How often sites call in faults (0 = off) | 50% | 100% | 140% | 200% |
| Rush time | The seconds a rush delivery allows | 150% | 100% | 80% | 65% |

The panel's **OVERALL CHALLENGE** bar averages every slider across its range: 0 is the easiest possible run and 100 the hardest. Your last choice is saved in `user://hashrace_settings.cfg` and becomes the default for the next campaign. The run's own values are saved with the campaign (`player["difficulty"]`). Older saves load at Medium.

Code: `Godot/systems/difficulty.gd` holds the presets and settings, and `Godot/scripts/difficulty_panel.gd` is the panel. `_diff_mult(key)` in `world_overworld.gd` returns 1.0, and `world_v165.gd` overrides it to return the run's slider values.

## The hashprice desk (K)

Hashprice is what a unit of hashrate earns in a day:

$/PH/day = 144 × (subsidy + fees) × BTC price ÷ network PH/s

It falls as the network grows. At a halving it drops by the subsidy's share of revenue; fees are not halved. It swings with the BTC price and with fees. The MARKET tab shows:

- a chart of hashprice and the BTC price;
- the network, the fee share and the halving countdown;
- your own hashrate and how much of it is hedged.

The desk prices everything off its own forward curve. Today's hashprice drifts down about 33% a year from network growth and is cut at the next halving. The game's real path can come in above or below that curve.

- **SWAP (sell forward).** You sell 25% or 50% of your hashrate for 90, 180 or 365 days at a fixed strike, which is the curve's average less a spread of 3% plus about 0.4% a month. Each day you receive (strike − hashprice) × PH: you're paid when hashprice falls and you pay when it rallies. The desk holds 10% of the notional as collateral, and you get it back when the swap ends or is closed.
- **FLOOR (buy a put).** You pay a premium up front, priced as a put on the term's average with 65% annual volatility plus a 15% markup. Strikes are 70%, 80% or 90% of spot. Each day you receive max(0, strike − hashprice) × PH. You can't lose more than the premium.
- **Close early.** A swap closes at its mark-to-market against the curve. If the value is in your favour the desk keeps 3%. The desk buys a floor back at 70% of its fair value.
- Hedges together are capped at 90% of the hashrate you run.
- **Fire sales.** Once a month, a rival in the DISTRESSED band may list some of its most efficient miners at 40% to 60% of used value, the deeper its trouble the steeper the cut. The listing lasts 21 days. Buy half or all of it: the rival gets your cash, and the lot ships in 10 days like a used lot, with about 5% dead on arrival.

The Power Contract Desk (Grid & Government, south) also opens the hashprice desk.

## Service runs (J)

Each site with live mining modules calls in about five faults a year at Medium. The rate is scaled by the Breakdowns slider and by your maintenance staff's fault multiplier. Fans and pumps fail three times as often in a heatwave. A site has at most one open fault, and the company at most three.

| Fault | Parts from (Supply Port, east) | Share of the site down |
|---|---|---|
| Hashboard failures | ASIC Market | 3–7% |
| Power supplies burned out | ASIC Market | 2–5% |
| Fan wall failure | Immersion & Cooling | 5–10% |
| Cooling pump failure | Immersion & Cooling | 12–25% |
| Switchgear tripped | Transformer Yard | 18–35% |
| Pool link down | none: reset it on site | 30–55% |

The share that is down comes off your uptime, weighted by the site's share of your MW. Every five days a fault goes unfixed it gets 50% worse, up to 60% of the site. From the second step on, about 1% of the site's machines die each time. Bigger sites need more crates.

**Doing the run.**

1. Go to the store and press E. Then **LOAD PARTS** (you pay for them).
2. Drive to the site and press E at its sign. Then **UNLOAD**.

Each trip carries what your vehicle holds: on foot 1 crate, motorcycle 1, sports coupe 2, hatchback 4, sedan or EV 5, SUV 8, pickup 16.

**Cargo.** A hard stop at speed is a knock, meaning the walker loses more than 55% of its speed in one frame while above 55% of top speed. Each knock damages the load by 8%, scaled by speed and divided by the vehicle's handling: the pickup's tie-downs take it best, and a motorcycle backpack worst. Broken crates are lost.

**The rush clock** runs in real seconds from loading: 50 s plus 45 s per map crossed, scaled by the Rush time slider. It pauses while a panel is open. Deliver in time and the vendor's warranty refunds the parts and your reputation rises. **RETURN THE LOAD** gives back half its value, less damage.

**Send a crew instead.** The service board offers a crew for $6,000 plus parts and $1,500 labour per crate. It arrives in about three days, sooner with better maintenance staff, and the site stays down until then.

**Pickup deals.** About 2.5 times a year, the ASIC Market offers 30 to 120 of the current model at 25% off, collect only, for six days. Three miners fit in a crate, so a pickup truck hauls 48. Unload at any of your sites and they're installed if there's room; anything that doesn't fit goes back at cost. Deliver in rush time for a 5% early-install rebate.

Code: `Godot/systems/service_runs.gd` (faults, crews, knocks, rush), `Godot/systems/hash_market.gd` (pricing), `Godot/scripts/ops_desk.gd` (the desk), and the v0.217 section at the end of `Godot/scripts/world_v165.gd`. The region maps (`region_map.gd`) add the store and site buttons, the HUD line and knock detection. Test: `Godot/tests/test_v217_markets_runs.gd`. Proof: `Godot/scripts/capture_v217.gd`.
