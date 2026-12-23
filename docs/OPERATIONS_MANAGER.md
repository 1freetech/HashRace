# The operations manager and robots (v0.229)

BOLT advises. The operations manager (OM) acts. Open the operations desk with
F10, MENU > OPS DESK, or by talking to the manager.

## Who can do the job

- **Someone from your roster.** MAKE OPERATIONS MANAGER on their card (F7,
  ROSTER) or on the operations desk. They keep their usual role, get extra pay
  (12% of the market salary for their OM rating; founders get none) and earn
  45 XP a month before training bonuses. If they are poached, retire or are
  released, the job is open again and you're told.
- **A robot**, bought or leased on the ROBOTS page of the shop (B). It reacts
  in half the time, never leaves and doesn't learn, but takes a firmware update
  once a year (+2 to every rating, three at most).

The OM rating (0-99) is 40% operations, 20% leadership, 15% diagnostics, 15%
finance and 10% electrical. From 40 to 95 it improves:

| | Rating 40 | Rating 95 |
|---|---|---|
| Crew sent after a fault | 3 days | 12 hours (robots: half) |
| Crew price | list | 15% off |
| Checks on hours, machines, power | every 14 days | every day |
| Uptime | +0 | +0.6 points |
| Power contract price | market terms | 3% better |

## Rules

Faults (monthly crew budget), run schedule, machines that have been switched
off for 30 days, power contracts (1, 3 or 5 years, or none) and how often they
report. The manager only does what the rules allow. Power contracts are off
until you allow them. They are signed after a month of prices, when power is no
dearer than its recent average and no energy crisis is on. A fault you are
already hauling parts for is left to you.

## Reports

The manager waits by your HQ and walks up to you with a report: cash and
monthly profit, what they did, what needs your decision, or one suggestion.
You keep control while they walk over, and the clock holds while they talk.
Reports are at least four real minutes apart (90 seconds when something new
needs you). They never start while anyone is talking, a screen is open, you're
building or you're driving. Past reports are on the operations desk.

## Robots

Six models from the $74K four-legged Patch P2 (patrol only) to the $1.45M
Paragon X9. Each has ten ratings on the staff scale, an overall rating (the
mean of its best six), and specs: size, weight, battery, speed, lift, on-board
AI, sensors and weather rating. Leasing costs 3.5% of the price a month with
service included. Owned robots pay monthly upkeep and can be sold.

Every robot also patrols: each cuts equipment faults by 4-12%, up to 30% in
all, including the one that manages.

## Code

- `systems/ops_manager.gd`: robots, ratings, rules (pure data and maths)
- `scripts/world_v165.gd`, "v0.229": state, actions, reports, shop entries
- `scripts/ops_manager_npc.gd`: the walk-up character (extends BOLT's)
- `scripts/om_desk.gd`, `scripts/robot_art.gd`: the desk and the robots' art
- `tests/test_v229_ops_manager.gd`, `scripts/capture_v229.gd`
