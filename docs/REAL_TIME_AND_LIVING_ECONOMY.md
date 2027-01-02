# Real time, hours of the day, and the living economy

## The clock

The campaign now runs on a clock rather than on turns. Real seconds become
game minutes at the speed you choose. The panel sits at the top right.

| Button | Speed | What it means |
|---|---|---|
| `\|\|` | Paused | Plan, build and negotiate. A new campaign opens paused at 08:00. |
| `>` | LIVE | 1 game minute per second. A day lasts 24 minutes, and a block lands every 10 seconds. |
| `>>` | 1 hour per second | A day lasts 24 seconds. |
| `>>>` | 1 day per second | A year takes about 6 minutes. |
| `>>>>` | 1 week per second | A year takes about 52 seconds. |

Keys: **P** pauses and resumes, **,** slows down, **.** speeds up.

The panel shows:

- the weekday, time and date;
- the block height, seconds to the next block, and your BTC per block;
- the power price this hour, the temperature, and solar and wind output;
- today's running result, a countdown to the halving, and any events
  underway.

**END TURN still works as "skip".** The DAY, WEEK, MONTH, QUARTER, YEAR and
CUSTOM buttons skip ahead with the same preview and confirm step as before.

### How time settles

All time passes through one path. The clock's `settle_days()` runs the same
settlement a confirmed END TURN runs, without the preview or the popup. It
settles in chunks that end:

- at each midnight;
- at the next scheduled event: a delivery, a build going live, the halving,
  or a contract expiring.

So a delivery due at 14:20 arrives at 14:20, with a toast stamped with that
time. The settlement code already gives the same results however time is
split, which `test_live_halving_campaign.gd` checks, so the clock reuses it
unchanged.

- A clock day pays what that day's preview said it would; the live test checks
  this.
- The clock autosaves monthly instead of every day.
- Time stops while a dialogue box is open, during a negotiation, and while a
  skip is waiting for confirmation.
- A slow frame drops time rather than piling up a backlog.

### When the clock pauses or slows itself

| Event | What happens |
|---|---|
| Halving tomorrow | Slows to 1 hour per second. |
| Last 12 blocks before the halving | Drops to LIVE, a block every 10 seconds. |
| The halving block | Pauses with the new subsidy. |
| A rival goes into receivership | Pauses. |
| An ally offers a deal | Pauses. |
| A hostile takeover | Pauses. |
| Runway under 30 days while losing money | Pauses. |
| A major event: energy crisis, carbon fee, moratorium | Pauses. |
| A minor event, a grid curtailment call, a delivery | Shows a notice. |

## Hours of the day (`Godot/systems/intraday.gd`)

- **Power price by hour.** Cheap overnight, a dip around solar noon, and an
  expensive 4–9 pm peak (about 1.6× the daily average). The curve averages
  exactly 1.0.
- **Run policy.** Set it with the RUN button on the clock panel:
  - **ALWAYS:** mine every hour.
  - **SKIP PEAK:** stop from 4 to 9 pm.
  - **SMART:** mine only the hours whose price is below what your fleet earns
    per kWh.
- **Heat.** The temperature follows the season and the time of day; heatwaves
  add 8 °C. Air-cooled machines lose 2% of their hashrate per degree above
  32 °C, and each cooling level raises that limit by 4 °C.
- **Grid curtailment calls,** from 17:00 to 20:00:
  - Power costs 3× during the window.
  - Demand-response members switch off and are paid as before.
  - SMART switches off by itself.
  - A fixed contract is shielded.
- **A fixed contract** is a flat price: no hourly curve and no curtailment
  premium.
- **Solar and wind** follow the sun and the night (the panel shows both).
- **Day and night lighting** at LIVE and 1 hour per second. Faster speeds stay
  in daylight so the screen doesn't flicker.
- **Electric light after dark.** From about 18:15 the lights fade in, and they
  go out between 06:00 and 07:00:
  - every street lamp glows and throws a pool of light on the pavement;
  - every building shows the rooms behind its own windows, with lit doors,
    signs and neon bands (rivals in their company colour). Mining companies,
    chip fabs and AI halls keep most rooms lit all night, while offices, the
    bank and the land office thin out after 22:00;
  - deployed campus equipment shows a beacon and a status light, and powered
    site props (switchgear, telecom, cameras) show small status LEDs;
  - the racks on your HQ's ground floor, the container's fans and the mining
    hall's trim glow while the fleet is hashing. They go out when the run
    policy or a grid call stops the machines;
  - a rival in receivership or taken over goes dark.

  The glows are additive and unshaded (`Godot/scripts/night_lights.gd`), so
  the night tint does not dim them. The lit rooms are painted by
  `tools/generate_facility_night_sheet.py` from the same drawing code as the
  buildings, and `Godot/scripts/facility_night.gd` picks which are lit. The garden lamps on each
  building's grounds are in `Godot/scripts/city_grounds.gd`.
- **The region maps have the same day and night.** The clock stands still while
  you are out in a region, so a region keeps the light of the hour you left
  HQ City at. END TURN moves the date by whole days and not the hour, and the
  hour comes along when you drive on to the next region. Street lamps, windows,
  neon, screens, vehicles, cranes, flares and your own sites shine;
  `Godot/scripts/region_night.gd` says what shines on each kind of scenery. The
  pictures in the all-maps view are daylight.

Each settlement is shaped by these curves over its exact hours. With ALWAYS, no
heat and no curtailment, the factors are exactly 1, so the day-averaged
economy is unchanged.

## The living economy (`Godot/systems/world_events.gd`)

### Events

Each event has a yearly chance and a length, and is rolled as time settles,
including during skips.

| Event | Chance a year | Length | Effect |
|---|---|---|---|
| Energy crisis | 22% | 60–180 days | Market power ×1.35. A fixed contract shields you. |
| Carbon fee | 10% | 1–2 years | Every power bill ×1.07. |
| Mining moratorium | 9% | 6–12 months | No new mining builds in one region. |
| Chip breakthrough | 14% | 5–7 months | New ASIC prices ×0.85. |
| Fab shortage | 14% | 4–8 months | New ASIC prices ×1.25. |
| Fee spike | 45% | 1–4 weeks | Transaction fees ×3 (at most 0.85 BTC a block), removed when it ends. |
| Heatwave (summer only) | 70% | 1–2 weeks | +8 °C, and 3× the chance of a curtailment call. |
| Grid emergency | 25% | 2–4 weeks | 4× the chance of a curtailment call. |
| Rate shock | 12% | — | Federal rate +1.5 points. |

### Rivals compete each month

- **Power contracts.** Rivals lock fixed power for 2–3 years at 8% under
  market, and that price runs their margin. Cautious engineers and old money
  hedge three times as often as other founders.
- **Land.** Stable and stronger rivals claim open sites. To claim or lease one,
  you first buy it from them. The first press quotes the price, the second
  pays. The premium is 60% of the claim cost, raised by any grudge; allies
  charge nothing extra.
- **Grid queue.** Every megawatt rivals build joins the utility's queue ahead of
  yours. While it's long, your substation orders cost up to 50% more and take
  up to 60 days longer. The queue shrinks about 10% a month.
- **Hostile takeovers.** A strong or dominant rival with 1.2× the price in cash
  can buy a distressed or bankrupt rival at its fire-sale price, taking its
  fleet, power, land, debt and cash. The target's rep then says who bought
  them. Its founder cashes out and comes back a year later, with no grudge
  against you. If the target was your ally, you lose the ally.

## Consolidation, and a fix

- **One way time passes.** The turn is defined in nine layers of the world
  script, but only one actually settles (`world_v090.gd`). It never calls the
  layers below it, so the four `_end_quarter` bodies below it never run. The
  clock and END TURN now both settle through that one path. Those four bodies
  are pinned by text-based contract tests in `tools/`, so removing them is left
  for a dedicated cleanup.
- **Fix: the operator's day-to-day never ran.** Energy, focus and social decay
  and queued routines live in `world_life_ops.gd`, which is below that line.
  Every settlement now applies them, so operator ratings move uptime (±2.5%)
  and research and partner costs (±8%) as designed.

## Files

- `Godot/systems/game_clock.gd`: speeds, time text, blocks, lighting.
- `Godot/scripts/night_lights.gd`: the glow layer for electric lights.
- `Godot/systems/intraday.gd`: hourly prices, policies, heat, curtailment.
- `Godot/systems/world_events.gd`: the event catalogue and rolls.
- `Godot/scripts/world_v165.gd`, section "Real time": the clock loop,
  settlement, alerts, the HUD and the living-economy rules.
- Tests: `Godot/tests/test_live_clock_economy.gd`. Proof screenshots:
  `Godot/scripts/capture_clock.gd`.
