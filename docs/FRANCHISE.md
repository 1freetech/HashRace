# Franchise & Player Development (v0.201)

Statistics, league leaders, awards, staff development and corporate growth
form one loop:

scout → sign → train → better ratings → better company stats → climb the
leaders → win awards → prestige, reputation, better prospects and cheaper
credit → reinvest.

Press **F7** (or FRANCHISE + LEAGUE in the drawer) to open the hub. Esc or X
closes it, and the clock holds while it is open.

## Code

| File | Role |
| --- | --- |
| `Godot/systems/franchise_staff.gd` | Employees: generation, OVR/POT, XP, training, aging, titles, retirement, Hall of Fame, team effects, facilities |
| `Godot/systems/franchise_league.gd` | 27 stats in 8 categories, scopes, records, the 9 awards and Company of the Year scoring |
| `Godot/scripts/world_v165.gd` (franchise section at the end) | Daily tick, XP events, settlement and preview effects, season close, rival offseason, save |
| `Godot/scripts/franchise_panel.gd` | The hub: Leaders, Awards, Roster, Prospects, Training, Records + Hall of Fame |
| `Godot/scripts/franchise_hq.gd` | Trophy case and training-facility sign beside your HQ |
| `Godot/tests/test_franchise.gd` | Headless regression (`FRANCHISE PASS`) |
| `Godot/scripts/capture_franchise.gd` | Screenshot proof (`FRANCHISE PROOF PASS`) |

The franchise state is saved in the campaign file under `franchise`.

## League Leaders

All ten companies are sampled every day. Scopes are this season, last
season, career (flow stats summed, rate stats averaged, level stats at their
best season) and all-time records.

| Category | Stats |
| --- | --- |
| Computing | total hashrate, operational hashrate, network share, hashrate growth |
| Efficiency | fleet J/TH, PUE, uptime |
| Energy | installed MW, energized MW, power cost |
| Hardware | ASIC count, average TH per machine, equipment age |
| Finance | revenue, net income, assets, debt, BTC reserve |
| Infrastructure | facilities, land, rack capacity |
| Personnel | employees, average OVR, average experience |
| Research | patents, research points, R&D spend |

## Awards

Awards are decided from the season's stats when the calendar year closes:
Hashrate Champion, Efficiency Champion (lowest J/TH), Energy Champion,
Hardware Champion, Operations Excellence (uptime), Financial Champion (net
income), Growth Champion (needs at least 1 PH/s at season start), Research
Excellence (patents, then research) and Company of the Year (weighted
across categories). Each award is a trophy and adds prestige (Company of the
Year counts triple). Your awards raise reputation and lower your lender
spread; prestige improves prospects. Staff awards: Engineer of the Year,
Rookie of the Year, Most Improved.

## Employees

Each employee has OVR, POT, age, experience, a specialty and ten attributes
(electrical, diagnostics, networking, mechanical, research, operations,
finance, construction, leadership, security). OVR weights the specialty's
primary attribute ×3 and its two secondaries ×1.5. Points cost 100 XP up to
potential and more above it: potential sets the expected ceiling and growth
speed, not a hard cap. Age slows learning, and decline starts after 55.
Retirement comes between 60 and 68. Retirees with a peak of 90+ or two
awards enter the Hall of Fame, and elite alumni stay on as consultants,
trainers or board members.

Your founding crew of three draws no salary. Hires cost a signing bonus and
a salary that joins the daily ops cost. The roster cap grows with the fleet
(4 + 1 per 120 machines, up to 30).

## Training facilities

| Level | Cost | XP multiplier |
| --- | --- | --- |
| none | - | 0.85× |
| 1 | $25K | 1.00× |
| 2 | $150K | 1.25× |
| 3 | $750K | 1.50× |
| 4 | $5M | 1.75× |
| 5 | $25M | 2.00× |

XP comes from daily operations, repairs, builds, security incidents, research
and formal training (one course per employee every 60 days). Rivals upgrade
their facilities and hire when they have the cash.

## Bounded effects

Staff ratings are measured against a 45-rated contractor baseline, so the
default crew carries no penalty. Elite staff add at most +2.5 pts uptime,
cut fault rates to 0.6×, fleet power to 0.96× (firmware tuning), interest to
0.8× and build time and cost to 0.8×, and semiconductor staff earn patents.
Staff never change a machine's rated hashrate or let the fleet exceed its
power supply.
