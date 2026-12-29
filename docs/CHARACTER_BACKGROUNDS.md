# Character backgrounds (v0.233)

Everyone you can meet has a life outside the deal: where they come from, what
happened to them, what they want and who they know.

## Where to read them

- **Scouting reports.** Press C and open SCOUTING REPORTS, or press SCOUT
  REPORT while talking to someone. The report shows a portrait, ratings, the
  short file (best at, watch out), then BACKGROUND, WANTS and KNOWS. A name
  under KNOWS is a button: it opens that person's report.
- **Hover cards.** Point at a person on a region map to see where they are from
  and what they want.
- **Your own past.** Pick one of thirteen under YOUR PAST on the new-campaign
  screen. Each ready-made look brings its own, and the list swaps in any other.
  It is saved with the campaign and shown on your own report. It is a story: it
  changes no numbers.

## Who has one

| Group | People | Portrait |
| --- | --- | --- |
| Founders | 10 | Own look (`LOOKS`) |
| Company representatives | 10 | Their sprite on the map |
| Partner representatives | 9 | Their sprite on the map |
| Suppliers | 3 | Own look (`LOOKS`) |
| Locals and campus staff | 28 | Their sprite on the map |
| BOLT | 1 | BOLT's sheet |
| You | 13 pasts | Your own look |

Employees keep the report written by `franchise_contracts.gd`.

## Writing one

The data is in `Godot/systems/character_lore.gd`.

- **`story`** is two to four sentences. It follows straight on from the
  person's first line in `scouting_book.gd`, so don't repeat that line.
- **Don't name founders or company representatives in a story.** The company you
  play has neither in your campaign. Put them in `ties`; the report shows only
  ties to people who are around.
- **`ties` go both ways.** If A knows B, B's entry needs A, with B's side of it.
- **No ages or dates** that a long campaign would make wrong.
- **`ORIGINS` are written to "you"**, one per entry in `CHARACTER_PRESETS`, so
  any of them fits any name and look.

## Code

| File | Role |
| --- | --- |
| `Godot/systems/character_lore.gd` | Stories, ties, portrait looks, your pasts |
| `Godot/scripts/world_v165.gd` | `scouting_report`, `scouting_portrait`, `scouting_accent` |
| `Godot/scripts/impact_desk.gd` | The report card |
| `Godot/scripts/portrait_frame.gd` | The lit portrait frame, also in the dialog box |
| `Godot/scripts/campaign_setup.gd` | YOUR PAST |
| `Godot/tests/test_v232_impact.gd` | Every person has a background, ties match, portraits exist |
