# Franchise & Player Development (v0.201, front office v0.202, facility on your lot v0.203)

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
| `Godot/systems/franchise_contracts.gd` | Contracts, personas, scouting reports, free-agent offers and decisions, the draft and rookie scale (v0.202) |
| `Godot/systems/franchise_league.gd` | 27 stats in 8 categories, scopes, records, the 9 awards and Company of the Year scoring |
| `Godot/scripts/world_v165.gd` (franchise section at the end) | Daily tick, XP events, settlement and preview effects, season close, rival offseason, save |
| `Godot/scripts/franchise_panel.gd` | The hub: Leaders, Awards, Roster, Prospects, Training, Records + Hall of Fame |
| `Godot/scripts/franchise_hq.gd` | Trophy case and training-facility sign beside your HQ |
| `Godot/tests/test_franchise.gd` | Headless regression (`FRANCHISE PASS`) |
| `Godot/scripts/capture_franchise.gd` | Screenshot proof (`FRANCHISE PROOF PASS`) |
| `Godot/tests/test_front_office.gd` | Contracts, free agency and draft regression (`FRONT OFFICE PASS`) |
| `Godot/scripts/capture_front_office.gd` | Front office screenshot proof (`FRONT OFFICE PROOF PASS`) |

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

Your founding crew of three works for equity and never needs a contract.
The roster cap grows with the fleet (4 + 1 per 120 machines, up to 30).

## Contracts (v0.202)

Everyone else signs for 1 to 20 years. The longest deal anyone would offer
grows with talent (the higher of OVR and POT: about 1 year at 52, 20 at 90+)
and shrinks with age (nobody signs past about 64). Inside that range, a
person's **persona** picks the part they want:

| Persona | Wants | Term |
| --- | --- | --- |
| Security seeker | a long deal; trades salary for years | longest 40% |
| Bets on themself | a short deal and a real role | shortest 20% |
| Top dollar | the biggest salary | middle |
| Wants to win | trophies in the case (your prestige) | short-middle |
| Lifelong learner | your training facility | middle |
| Wants to lead | to be the best in their field on your roster | middle |
| Loyal | the company that backed them (hometown discount) | long |
| Startup builder | a smaller company | middle |

Salary is fixed for the contract. Fair value comes from the rating, and a
long deal for someone still growing pays for part of that growth. A
signing bonus is paid up front. In the last two years of a deal you can
negotiate an extension; when a deal runs out at the end of the season, the
person goes to the market and remembers you (loyalty counts for your
offers). Rivals re-sign most of their good people and let the rest go.

### Contract value (v0.209)

Every contract has a dollar value, the way sports deals are reported:
salary times years, plus the signing bonus. A 5-year deal at $15,700 a year
with a $4,000 bonus reads **5 yrs, $82.5K ($15.7K a year + $4.0K bonus)**.
- Contracts store it as `contract["total"]` (`FContracts.contract_total`;
  `total_of` works it out for older saves).
- Each roster row shows its deal's value, length and years left. The header
  adds up what is still owed across the roster.
- The employee card shows the whole deal and the amount still owed.
- Competing offers, your ask, extensions, signing news and the draft log all
  give the value with the term.
- On the negotiation screen you still type salary per year. Under the ask it
  shows what that number comes to over the whole term.

You can put any term from 1 to 20 years on the table, for anyone. Terms
outside what the person wants, or past what the market would give them,
lower the term fit, so their asking salary goes up.

### Real pay, buyouts and poaching (v0.210)

**Salaries** follow real engineering pay. Fair value is
`FStaff.salary_for_rating`: $38,000 plus 79 x (OVR - 40)^2, rounded to $500.

| OVR | Fair salary a year |
|---|---|
| 40 or less | $38,000 |
| 55 | $56,000 |
| 65 | $87,000 |
| 80 | $164,500 |
| 99 | $313,000 |

Training costs $6,000 x (1 + facility level). A market scouting report
costs $20,000 x the same multiplier, and scouting one person costs $6,000 x it.

**Releasing someone** under contract pays a buyout of half what is still
owed (`FContracts.buyout`, `BUYOUT_SHARE` 0.5). The buyout is dead money: the
roster header shows the running total. Founders cost nothing to release. If
you can't pay the buyout, the release is refused. The first RELEASE click
shows the price, and a second click confirms it. Released people go to the
open market.

**Rival payroll budgets.** Each rival can spend 45% of its mining margin on
people: revenue minus power, equipment and interest, plus 3% of its cash, with
a floor of $80,000 a year. Rivals bid on free agents, re-sign, hire between
seasons and make draft picks only when the budget carries the salary. A rival
always keeps at least three people. At mid-season, a rival more than 60% over
budget releases its worst-value deal, with the buyout capped at 15% of its
cash. The rival mining model already books a basic site crew (about
$150,000 a year), so only pay above that costs a rival extra.
If you can't pay a rookie's salary and bonus, your auto pick passes.

**Term at the table.** The negotiation screen has a TERM - N YRS + row under
your number. Changing the term asks the employee again. Their number and
yours scale with the change, and they say what the new term costs ("6 years?
Then it's $91,000 a year."). The agreed term is the one that gets signed.

**Poaching.** Once someone has finished a season with you, a rival may try
to take them, if they have 58+ OVR or 74+ potential and the rival has the room
and the budget.
- The rival offers 12-35% over the larger of their salary and their market
  value, for a term they like. You get a POACH ATTEMPT log line, a news post
  and a toast. Their roster row is tagged WANTED.
- You have 10 days (`POACH_DECIDE_DAYS`) to respond. The employee card shows
  the offer, the decision date, the transfer fee and a term picker.
  - COUNTER (face to face) opens retention talks, "KEEP THEM: <RIVAL> IS
    BIDDING", even outside the last two contract years. Their ask tracks the
    rival bid. If they walk out, they leave right away.
  - MATCH AT ASK signs them at their ask straight away.
  - Either way, a deal is a new contract of kind `retention`.
- If you don't respond, on decision day they compare the rival deal with
  staying: their current salary, the years left and your context, plus a
  small loyalty edge. If they leave, they join the rival on a `poached`
  contract. The rival pays you a transfer fee of 25% of what was still owed
  on the contract (`POACH_FEE_SHARE`). If they stay, you get a STAYS log line.
- At most two poach attempts run at once.

### Poaching rival staff (v0.211)

The **RIVALS** tab lists every active rival company. Pick one to see its
roster, sorted by OVR, with each person's deal. Pick a person to open their
card: scouting report, contract, and a **LURE THEM AWAY** box.

- **Who you can approach.** Anyone except founders. They must have signed
  before this season, and you need roster room (bids out count against the cap).
  You can have at most two bids out at once (`BID_MAX_ACTIVE`).
- **Their ask.** They weigh staying put: their current salary for the years
  left, plus a small loyalty edge (`_fr_stay_option`). Leaving costs at least a
  10% raise (`POACH_MIN_RAISE`).
- **The fee.** The card shows the ask for the term you pick and the transfer
  fee: 25% of what is left on their deal (`franchise_transfer_fee`). It also
  shows how likely their company is to match (`franchise_match_chance`).
  Matching is less likely when:
  - the bid is well over their market value;
  - the rival's payroll budget or cash can't carry the raise;
  - the person is below the rival's roster average.
- **Making the bid.** Use **BID (face to face)** for the negotiation screen
  ("POACH: LURE THEM FROM <RIVAL>"), or **BID AT ASK** to pay exactly what they
  ask. Either way, agreeing puts a bid on the table, and you need the
  signing bonus plus the fee on hand.
- **The rival's answer.** The rival has 7 days (`BID_MATCH_DAYS`) to match.
  - If it matches, the person stays on your money, on a `retention` deal, and
    won't take your calls for 60 days.
  - If it doesn't, they join you on a `poached` deal: you pay the bonus and
    the rival gets the fee. If you can't cover the bonus and fee by then, or
    your roster is full, the move falls through.
- **Walking out.** If they walk out of talks, they won't talk to you for 45 days.

### Morale (v0.212)

Every employee has a morale score from 0 to 100 (`FStaff.morale`). New
people start at 70 (neutral), founders at 80. The roster shows each person's
mood and marks unhappy people with ☹. The employee card shows the score, the
mood word and where it is heading, with the main reason.

| Mood | Morale |
|---|---|
| Fired up | 85+ |
| Happy | 68-84 |
| Content | 52-67 |
| Unhappy | 35-51 |
| Miserable | under 35 |

**What morale changes**
- **Working rating:** (morale - 70) x 0.1 is added to their rating in team
  effects, from -5 to +2 points.
- **XP gain:** a multiplier of 0.75 + morale / 280, between 0.75 and 1.1.
- **Loyalty when a rival calls:** a rival's poach decision adds
  (morale - 70) / 250 to how much they value staying. Rivals also go after
  unhappy people first.
- **Their ask:** someone under 60 morale asks up to 30% more for a new deal.
- **Reopening a deal:** anyone under 52 will talk about a new deal at any
  time, not only in the last two years.

**What moves morale**
- **Monthly drift:** once a month, each person's morale moves a quarter of
  the way toward a target (`franchise_morale_target`):
  - Pay against market: (salary / market - 1) x 60, from -25 to +10.
    Founders get +8 instead.
  - Your prestige: x 1.5, up to +10.
  - Facility level: +1 per level.
  - Over the soft cap: -4.
- **One-off events:**

| Event | Change |
|---|---|
| A new deal or extension | +12 |
| Formal training | +3 |
| A teammate is cut | -3 for everyone |
| A teammate is poached by a rival | -8 for everyone |
| A rival bid you didn't counter (they stayed anyway) | -10 for them |
| Just signed | starts at 78 |
| Poached from a rival | starts at 80 |

### Lifting morale, rival moods and clauses (v0.213)

**Ways to lift morale**
- **Retention bonus** (BONUS on the employee card): 8% of their salary,
  at least $5,000. It adds +10 morale and can be given once every 120 days
  per person.
- **Team offsite** (PAYROLL tab): $3,000 per person on the roster. Everyone
  gets +5 morale, once every 90 days.

**Rival staff moods.** Rival employees' morale drifts every month, the same
way yours does. The target comes from:
- pay against market;
- the rival's prestige;
- "budget cuts" (-5) when the rival is over its payroll budget.

Rival rosters show each person's mood, and the rival card says why. A
miserable rival employee is easier to lure in two ways:
- staying is worth (morale - 70) / 250 less to them;
- the rival is less likely to match your bid, by
  (70 - morale) / 150.

**Clauses.** Use the toggles under the term picker on free agents,
extensions, retention talks and rival bids. They change the ask, are written
onto the contract, and show in the contract line.

| Clause | Ask | Effect |
|---|---|---|
| Team option | +5% | In the last year, EXERCISE TEAM OPTION adds one year at the same salary (once). |
| Uptime bonus | -6% | At season end, pays 12% of salary if fleet uptime was 97% or more (+3 morale); a miss costs 2 morale. |
| No-poach | +8% | Rivals can't approach them while the deal runs. |

**Deeper rival rosters.** Each rival's mining model now books a crew that
grows with its fleet: $120K plus $300 a machine. Its payroll budget is that
crew, plus 45% of its margin, plus 3% of its cash. Rivals now start with 4-9
people and settle at about 3-6 after the halving.

### Inbox and payroll forecast (v0.213)

The **INBOX** tab, first in the hub, shows a count of open items. It lists
everything waiting on you, urgent items first:
- poach attempts on your staff;
- your bids out;
- unhappy or miserable staff;
- deals in their last year, and any team options;
- luxury tax;
- draft day and the class announcement;
- a suggested offsite when team morale is low.

Click an item to jump to the right tab with that person selected. On the
right, the tab shows the latest front-office news.

The PAYROLL tab adds a **next-season forecast**:
- salary on deals that run into next season;
- what it would take to re-sign everyone whose deal ends (their market
  value, plus extra for unhappy people);
- projected payroll against the cap, and the luxury tax that would follow;
- each expiring person, with what they earn now and what they would ask.

### Payroll and the soft cap (v0.212)

The **PAYROLL** tab shows the team's finances.
- **Cap bar:** payroll against the soft cap. The cap is $300K + $1,000 per
  machine (`franchise_salary_cap`).
- **Luxury tax:** payroll above the cap pays a tax of 50 cents per dollar over
  (`LUXURY_TAX_RATE`). It is charged daily with payroll and booked as
  `lux_tax` in settlement.
- **Totals:** what is still owed, dead money and team morale.
- **Committed salary:** for the next six seasons (`franchise_commitments`).
- **Who earns what:** a table sorted by salary, with OVR, mood, salary, years
  left, amount owed, buyout and pay against market value. Underpaid people
  are marked in orange, and they are the ones drifting unhappy.

## Free agency

The market is open all year and always holds at least seven people:
people between jobs, staff from folded rivals, expired contracts and
undrafted graduates. Each has a unique scouting report (background, best
tools, weakness, ceiling, persona and quote, the term they want). Potential
shows as a range; a scouting visit narrows it to within a point and
reveals work ethic, a hidden learning-speed factor (0.8-1.25×).

Rivals with roster room bid on agents who fill a need or have upside (up to
four offers each). On their decision day an agent takes the best offer by
their own measure: money relative to fair value, how well the term fits,
and your prestige, facility, role, loyalty and company size weighted by
persona. With no offers they wait and their price slowly drops.

Your options: **NEGOTIATE** opens the negotiation screen with the agent,
who speaks for themself, quotes the best rival offer and pushes back on a
term they don't want; or **SIGN AT ASK** pays their number. Their number
is whatever beats the best rival offer by their measure. Walk away or let
them walk out and they stop taking your calls for a while.

## The draft

A graduating class (ages 21-23, no experience, with schools and degrees)
is announced every 1 March: two picks per company plus eight. The draft
is held on 1 June. Companies pick in reverse order of last season's
Company of the Year scores (this season's before the first one closes),
two rounds. When you're on the clock the hub opens on DRAFT: pick, AUTO-PICK
or PASS. If you leave, your scouts pick for you. Rookies sign rookie-scale
deals (5 years for picks 1-5, 4 to pick 12, then 3; earlier picks earn
more). Undrafted graduates become free agents.

## BOLT's scripts

The first F7 brings BOLT over for a tour of the front office, and BOLT
calls you over when each draft class is announced. Esc skips.

## Training facilities (on your land since v0.203)

The facility is a real building on a lot you own, one per company. Since v0.204 every lot business grows the same way (see [LOT_BUSINESSES.md](LOT_BUSINESSES.md)). Buy an
open lot (G world map, or walk up to a FOR SALE sign), then build a
TRAINING ROOM there from the lot menu or the TRAINING tab. It grows in place,
one level at a time, as long as the lot is big enough. While an upgrade is
under construction staff keep training at the level below.

| Level | Building | Cost | XP | Build | Upkeep/mo | Power | Lot needed |
| --- | --- | --- | --- | --- | --- | --- | --- |
| none | - | - | 0.85× | - | - | - | - |
| 1 | Training Room | $25K | 1.00× | 14d | $400 | 15 kW | any lot |
| 2 | Technical Laboratory | $150K | 1.25× | 30d | $2.5K | 60 kW | 1.4+ acres |
| 3 | Engineering Academy | $750K | 1.50× | 60d | $12K | 200 kW | 2.4+ acres |
| 4 | Research University | $5M | 1.75× | 120d | $60K | 600 kW | 3.0+ acres |
| 5 | Advanced Technology Institute | $25M | 2.00× | 180d | $200K | 1.5 MW | 3.6+ acres |

Bigger levels also need a wide enough frontage. Lv3 fits most lots; Lv4 needs Lakeside Woods, Windmill Flat, Exchange Green,
Broker's Meadow, Greenhouse Rise or Harbour View; Lv5 only the last three.
The TRAINING tab lists every lot with the highest level it holds and its
price. Your construction staff make the build cheaper and faster. Demolishing
the building or selling the lot takes the facility away. Saves from before
v0.203 that had a facility with no lot get its full cost refunded.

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
