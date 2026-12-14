# Rival founders who remember you

Every rival company has a founder: a named person with a temper. Founders
remember what you did to them, and they act on it.

Code: `Godot/systems/rival_founders.gd` holds the data and rules.
`Godot/scripts/world_v165.gd` (section "Rival founders") applies them.
Tests: `Godot/tests/test_live_rival_founders.gd`. Proof screenshots:
`Godot/scripts/capture_founders.gd`.

## The founders

| Company | Founder | Archetype |
|---|---|---|
| Vantablock | Mara Quill | Grinder |
| Neon Halo | Lux Moreau | Showboat |
| Arclight | Tessa Arkwright | Dealmaker |
| Iron Comet | Bram Kowal | Grinder |
| Zerohour | Kit Ramsey | Risk-taker |
| Bluefire | Sol Navarro | Vulture |
| Signal Peak | Wren Okafor | Contrarian |
| Parallax | Remy Laurent | Dealmaker |
| Hexforge | Ada Brandt | Cautious engineer |
| Epoch Prime | Gideon Pryce | Old money |

The reps you talk to in town (Valeria Efficia at Hexforge and so on) speak for
the founder. The rep's dialogue shows four things about the founder:

- their archetype;
- their attitude: NEUTRAL, GRUDGE n (0 to 100) or ALLY;
- a line in their voice;
- the last thing they remember about you.

### What an archetype changes

| Archetype | Auction appetite | Grudge | Fades per month | Ally deal chance | Pre-halving borrowing | Revenge at full grudge |
|---|---|---|---|---|---|---|
| Risk-taker | 0.90 | ×1.4 | 2 | 20% | 25% of cash | +14% |
| Cautious engineer | 0.30 | ×0.6 | 6 | 25% | 6% | +5% |
| Showboat | 0.75 | ×1.1 | 3 | 20% | 18% | +9% |
| Grinder | 0.45 | ×0.8 | 4 | 20% | 12% | +6% |
| Dealmaker | 0.50 | ×0.7 | 5 | 35% | 12% | +7% |
| Vulture | 0.80 | ×1.0 | 2 | 15% | 10% | +10% |
| Contrarian | 0.60 | ×0.9 | 3 | 20% | 15% | +8% |
| Old money | 0.55 | ×1.2 | 1 | 20% | 8% | +9% |

The pre-halving borrowing rate replaces the old flat 15%. Risk-takers now go
into a halving with more debt than engineers do, so they win bigger and fail
harder.

## Memory

### Used auctions

A founder may bid against you for a used lot. The bidder is the hungriest
active founder who can afford half the lot. Hunger comes from three things:

- archetype appetite;
- standing (strong companies bid harder);
- any grudge they already hold.

Allies never bid against you. A bid happens with a chance of 60% of the
bidder's appetite, capped at 75%.

- **You win:** you pay a premium of 4–20% over the lot price. The founder takes
  a grudge (35 points × temper) and marks your next power deal for revenge.
  Your relationship with them drops by 10.
- **You can't cover the premium:** they take the lot into their own fleet.

### Revenge on your next power deal

A founder with a grudge waits for your next power deal and undercuts it. That
can be either of two things:

- **A fixed power contract:** your rate rises by the archetype's revenge × (0.5 +
  grudge/200).
- **A POWER CONTRACT negotiation with any rival:** the deal costs more and the
  counterparty gets greedier.

Revenge is spent once and halves the grudge. Grudges fade every month. Below
10, the founder lets it go.

A grudge-holder you negotiate with directly is harder at the table: greed +25,
your leverage −15. An ally is easier: greed −25, leverage +15.

### Rescue

A company in receivership, or DISTRESSED by its own books, offers a RESCUE at
its rep. The bailout costs six months of its running cost plus a third of its
debt, never under $50k. After a rescue:

- the company leaves receivership and trades again;
- the founder becomes an ALLY and the grudge is cleared;
- they repay 110% of the bailout in monthly instalments once they have six
  months of costs in cash;
- each month there is a chance, set by their archetype, that they send a deal:
  - a lot of their machines (that your cooling can run) at 25% under the used
    market, open for 90 days (TAKE ALLY DEAL at their rep);
  - or a tip: 4–7% off your next fixed power contract.

### Buyouts and comebacks

When you buy a company, through a merger or a fire sale, its founder cashes
out: 30% of the price, at least $250k. A year later they come back as a new
company in the same town:

| Founder | Comeback company |
|---|---|
| Lux Moreau | Afterglow Hash |
| Kit Ramsey | Zero Day Mining |
| Ada Brandt | Forgeworks Digital |
| … | (see `FOUNDERS` in the code) |

They start with half their cash in machines their standing would buy, a grudge
of 70 × temper aimed at your power deals, and a relationship of 10.

## Where it shows

- **Rep dialogue:** the founder line, what they remember, and the RESCUE and
  TAKE ALLY DEAL buttons. The four deal types moved behind MAKE A DEAL, so the
  button row fits the box.
- **HASHWIRE ticker and region news:** outbids, undercuts, rescues, cash-outs,
  comebacks, ally deals and tips, and quotes when a founder's company becomes
  DOMINANT.
- **F6 report:** a RIVAL FOUNDERS section with each founder's attitude.
- **Saves:** founders and memory live on the rival records. Pending comebacks
  are kept in `player["founder_returns"]`. Both are saved with the campaign.
