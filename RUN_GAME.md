# Run Hash Race

Hash Race is a Godot 4.7.2 game. You can play a packaged build or run it
from source.

## Play a packaged build

Download the Windows or Linux build from the
[GitHub Releases page](https://github.com/1freetech/HashRace/releases),
extract it and start `HashRace`.

## Run from source

1. Install [Godot 4.7.2](https://godotengine.org/download) (the standard
   build; no .NET needed).
2. In the Godot project manager choose **Import** and pick
   `Godot/project.godot` from this repository.
3. Press **F5** (Run Project). The game opens on campaign setup, where you
   choose a company, region, market, power contract and goal.

From a terminal the same thing is:

```bash
godot --path Godot
```

## The tutorial robot

On a new campaign BOLT, the campus assistant humanoid robot, walks up to
your character and talks you through the game. Press SPACE (or click) to finish
a line or turn the page, and Esc to skip. Untick "Robot tutorial (BOLT)" on
the setup screen to start without it. BOLT then parks beside your HQ: walk
up and press E to hear the tutorial again.

## Controls

| Key | What it does |
| --- | --- |
| WASD / arrow keys | Walk around the campus |
| E / F | Inspect the equipment or person you are facing |
| R | Repair faulty equipment you are standing at |
| P | Pause or resume the clock |
| , / . | Slow the clock down / speed it up |
| G | Open the world map (or walk through a green gate) |
| V | Get on or off your own vehicle; with none owned, or SHIFT+V, open the vehicle dealer |
| F5 | Save the campaign |
| F6 | Company report |
| F7 | Franchise hub: league leaders, awards, roster and contracts, free agency, draft, training, records |
| M | Open or close the MENU drawer |
| B | Shop catalog: every item, land and lot for sale, and rival companies to buy |
| U | Build mode: drag and drop the buildings on your campus |
| L | Financial leaderboard: market cap, financials and deals |
| O | Stock desk: IPO, issues and buybacks, stakes in rivals, subsidiaries |
| I | HASHWIRE desk: headlines by category, brand and logo, rename your company, name changes |
| K / J | Market desk (hashprice hedges) / service desk (delivery and service runs) |
| Z | Career desk: scorecard, milestones and unlocks, fleet companies |
| F8 | Mining pool: found and run your own pool |
| F9 | Chip lab: design your own mining ASIC and build miners from it |
| Esc | Close the open panel (or skip the tutorial) |
| SPACE | Next tutorial line, while BOLT is talking |

## Checks

The CI workflows in `.github/workflows/` run the headless tests and the
screenshot proofs. A single test runs like this:

```bash
godot --headless --path Godot --script res://tests/test_live_clock_economy.gd
```
