# Career, unlocks, takeover fights and fleet companies (v0.225)

Press **Z** (or MENU > CAREER) to open the career desk. It has three tabs: SCORECARD, MILESTONES & UNLOCKS and FLEET COMPANIES.

## Scorecard

Every campaign ends with a scorecard: when the calendar runs out, when you meet the objective, or when a raider takes your company over. Points come from:

- company value
- peak hashrate
- your best calendar year
- league awards
- rivals absorbed
- takeovers fought off
- halvings survived
- going public
- the objective
- service runs
- fleet companies

A campaign that ends in a takeover keeps 60% of its points. The grades are:

| Grade | Points |
|---|---|
| S | 1,100 or more |
| A | 800 or more |
| B | 550 or more |
| C | 300 or more |
| D | below 300 |

The last 20 campaigns are listed under PAST CAMPAIGNS ON THIS COMPUTER.

## Milestones and unlocks

Milestones are saved on this computer in `user://hashrace_legacy.json`, not in a save game. Each one is earned once, in any campaign, and unlocks its reward for every campaign after.

| Milestone | How | Unlocks |
|---|---|---|
| Ring the Bell | Take your company public | Palettes: Opening Bell, Ticker |
| Corporate Appetite | Buy out or merge with a rival | Logo: Laurel |
| Consolidator | Absorb three rivals in one campaign | Charter: Corporate Raider; scenario: Hash War |
| Poison Pill | Defeat a hostile takeover bid | Charter: Fortress Board |
| Leveraged Survivor | Get through a halving while owing more than you hold | Scenario: Long Winter |
| Clean Sweep | Win five or more league awards in one season | Palette: Bullion |
| Road Warrior | Complete 25 service runs | Logo: Freight Wheel |
| Freight Empire | Found a logistics company | Charter: Freight Heritage |
| Field Service | Found a mobile repair company | Charter: Repair Shop Roots |
| Mission Accomplished | Meet the campaign objective | Scenario: Supercycle |
| Exahash Club | Run 1 EH/s of your own hashrate | Logo: Exahash Crown |
| Unicorn | Reach a company value of $1B | Charter: Public Pedigree |
| Banner Year | Earn $25M profit in one calendar year | Palette: Black Gold |
| Long Haul | Play a campaign to the end of its calendar | Logo: Veteran Star |

Locked logos and colors show in BRAND & NAME, dimmed and with how to unlock them. Vehicles unlock with money instead (below).

### Founding charters

You choose a charter on the campaign setup screen. Standard is always open.

| Charter | Start |
|---|---|
| Freight Heritage | A box truck and a cargo van; logistics needs 2 trucks and 6 runs |
| Repair Shop Roots | A cargo van and a level 1 training facility; repair needs no trainer |
| Corporate Raider | $5M more cash and $5M more debt; rival buyouts cost 10% less |
| Fortress Board | Hostile bidders need 10 points more of your stock before they can bid |
| Public Pedigree | Brand reputation 45 and half-price IPO fees |

### Market scenarios

| Scenario | Effect |
|---|---|
| Long Winter | Prices drift down |
| Supercycle | Prices drift up hard |
| Hash War | Hashrate grows fast and raiders bid twice as often |

## Vehicles

**Vehicles unlock with money.** Every vehicle unlocks the first time your cash reaches its price, and it stays unlocked for the rest of the campaign even if you spend the cash. Whatever your starting cash already covers is open from day one. When your cash first covers a new one:

- a **NEW VEHICLES AVAILABLE!** banner pops up with an OPEN DEALER button
- HASHWIRE runs the headline
- the dealer tags it NEW on your next visit

Locked vehicles show at the dealer, dimmed, with how much cash you need and how far along you are.

There are new cars and a new WORK VEHICLES section at the dealer:

| Vehicle | Price | Top speed | Cargo | Notes |
|---|---|---|---|---|
| Luxury Grand Tourer | $240K | 305 km/h | | Unlocks at $240K cash |
| Hypercar | $520K | 350 km/h | | Unlocks at $520K cash; fastest on the map |
| Cargo Van | $46K | 160 km/h | 28 crates | Work vehicle |
| Heavy-Duty Crew Truck | $88K | 185 km/h | 24 crates | Work vehicle |
| Box Truck | $98K | 130 km/h | 60 crates | Work vehicle |

You can own any number of each work vehicle; use +1 to add one. Upkeep is charged for every unit.

## Fleet companies

These are on the FLEET COMPANIES tab of the career desk.

- **Logistics.** Founding costs $250K. You need 3 trucks (box truck, heavy truck or pickup) and 12 service runs. Each truck hauls outside freight each month: box truck $20K, heavy truck $15K, pickup $6K, scaled by how busy the fleet is. Each truck costs a $5K-a-month driver plus 32% running costs. Your service-run crews cost 30% less and arrive a day sooner.
- **Mobile hashboard repair.** Founding costs $180K. You need a cargo van and a training facility at level 2, or level 1 with an alumni trainer. Each van does about 18 board jobs a month at $1,400 a ticket. Each van costs a $6,500-a-month technician plus 30% parts. Box trucks help too if you have no logistics company. Your own board and PSU faults get a half-price, next-day crew.

Both companies settle every 30 days and level up every six months of trading, which makes them busier. They add their value to your company's market value.

## Takeover fights

Once you are listed, a raider who builds a big enough stake makes a **hostile tender offer** at a premium. The stock desk shows:

- how much of the public float would sell if the offer closed today
- whether the raider would win the vote

If the raider ends up with more than 50%, your company is **taken over**. The campaign ends and the scorecard opens.

Your defenses are:

- **Buy their stake** (greenmail)
- **White knight**: a friendly fund buys in
- **Counter-bid**: buy 25% of the raider. This blocks the bid, and it is the Pac-Man defense.
- **Keeping over 50%** yourself

Defeating a bid earns Poison Pill.

**Activist funds** buy a slice of your float and make a demand: a buyback, or selling a subsidiary, within 60 days. Meet it and the fund turns friendly and votes with you. Miss it and the fund votes with the next raider, and you lose reputation. You can also buy the fund out at a 15% premium.
