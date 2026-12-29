# What you buy, who learns, who talks (v0.232)

Press **C** anywhere (or RATINGS in the drawer) for the company desk:
RATINGS, RESEARCH and SCOUTING REPORTS.

## Every purchase raises a rating

A department's rating is its people plus your gear. Gear is everything the
company owns: machines, items, vehicles, robots, sites and their halls, grid
connections, lots and the businesses on them, cooling retrofits, partners,
companies and stakes, the pool, the chip lab and your own brands.

- Each thing gives points to one or more of the nine departments. The first
  one counts most and a department's gear tops out at +14.
- The rating works through the same bounded team effects as staff do:
  uptime, faults, power bill, interest, build cost, learning speed, research
  and security incidents. It never changes a machine's specs.
- Rivals get gear ratings on the same curve from the fleet and power they run.
- The first of a new kind gives +1 skill to the employee who takes it over.
  More of the same gives hands-on XP. Selling and buying again teaches
  nothing: the game remembers the most you have owned.
- The shop shows both, "Company rating" and "Your people", before you buy.

## R&D building and the research lead

Build an **R&D Lab** on any lot you own ($450,000, one per company). It grows
to Lv4 on bigger lots. One employee leads the program: your best researcher,
or anyone you pick on the RESEARCH tab.

| Level | Research points | Breakthroughs open |
| --- | --- | --- |
| Lv1 R&D Lab | x1.3 | 2 |
| Lv2 R&D Center | x1.6 | 4 |
| Lv3 Silicon Research Campus | x2.0 | 5 |
| Lv4 Advanced Computing Institute | x2.5 | 6 |

The lead's research skill multiplies the points by up to x1.4 more. Points
earn patents, as before, and breakthroughs. All six together make every chip
you design draw about 9.6% less power per terahash and hash about 9% more. The
building and lead also shorten chip and machine design (up to x1.8) and add up
to 9 points to the odds that first silicon works. Without a building nothing
changes from earlier versions.

## Scouting reports on everyone

Your team, founders, company and partner representatives, suppliers, rival
staff, free agents, the draft class, the people on the maps, BOLT, robots and
the Hall of Fame. Founders' ratings are the numbers that drive how they bid,
borrow and hold grudges. Representatives' and locals' ratings are flavor and
change nothing. Point at anyone on a region map for a short version; at HQ use
SCOUT REPORT when you talk to a representative.

## Dialogue and HASHWIRE stories

People talk about what is true today: what you just bought, the lab, the
bitcoin price, the halving, your rank, debt, morale. HASHWIRE runs a story
every 5 to 11 days from live facts, does not repeat one for weeks or months,
and follows some up later if they still hold. The journal adds three offers
with a cost and an effect: a profile, a masterclass and a university project.

## Code

| File | Role |
| --- | --- |
| `Godot/systems/purchase_impact.gd` | Points per thing, the curve, who takes it over |
| `Godot/systems/research_program.gd` | Lab and lead speed, the six breakthroughs |
| `Godot/systems/scouting_book.gd` | Files on everyone who isn't an employee |
| `Godot/systems/character_lore.gd` | Their backgrounds (docs/CHARACTER_BACKGROUNDS.md) |
| `Godot/systems/dialogue_bank.gd` | Lines and the facts each needs |
| `Godot/systems/story_wire.gd` | Stories, gaps and follow-ups |
| `Godot/scripts/impact_desk.gd` | The C desk |
| `Godot/tests/test_v232_impact.gd` | Plays all of it in a campaign |

A new item, vehicle, robot, business or partner needs a line in
`purchase_impact.gd`, and a new character needs one in `scouting_book.gd` and a background in
`character_lore.gd`.
The test fails until it has one.
