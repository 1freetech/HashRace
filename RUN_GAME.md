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

## Controls

| Key | What it does |
| --- | --- |
| Arrow keys | Walk around the campus |
| E / F | Inspect the equipment or person you are facing |
| R | Repair faulty equipment you are standing at |
| P | Pause or resume the clock |
| , / . | Slow the clock down / speed it up |
| G | Open the world map (or walk through a green gate) |
| F5 | Save the campaign |
| F6 | Company report |
| Esc | Close the open panel |

## Checks

The CI workflows in `.github/workflows/` run the headless tests and the
screenshot proofs. A single test runs like this:

```bash
godot --headless --path Godot --script res://tests/test_live_clock_economy.gd
```
