# Brand identity: logos and reputation (v0.224)

The logo art is in `Godot/systems/logo_art.gd`: 48 vector logos and 16 palettes, drawn at any size. The game logic is in the "v0.224" section of `Godot/scripts/world_v165.gd`, and the BRAND & LOGO tab is in `Godot/scripts/news_desk.gd`.

## Choosing a logo

Open MENU > BRAND & NAME, or press **I** and choose the BRAND & LOGO tab.

**Preview.** The big preview at the top shows the selected logo beside your company name. Click any of the 48 logos or 16 colors to preview it there.

**The 48 logos:**

| | |
| --- | --- |
| Shapes | Hex Block, Facet, Chevrons, Cube, Prism, Hive, Triad, Split, Loop, Links, Spiral |
| Mining and power | Bolt, Pickaxe, Gear, Anvil, Pylon, Turbine, Sun Grid, Drop, Frost, Flame |
| Tech | Circuit, Chip, Chain Stack, Bars, Pulse, Atom, Orbit |
| Emblems | Crown, Shield, Star, Key, Compass, Target, Watcher, Wing, Rocket, Ascent, Gate, Crescent, Leaf, Twin Peaks, Wave, Coin |
| Monograms (your initials) | Monogram Ring, Monogram Hex, Monogram Crest, Monogram Slab |

Coin also shows your first initial. Monograms update when you rename.

**The 16 palettes:** NEON, EMBER, GLACIER, VIOLET, GOLD, CRIMSON, MINT, STEEL, MAGENTA, OCEAN, FOREST, SUNSET, MIDNIGHT, COPPER, LIME and MONO.

**Cost:**
- **New colors** for your current logo are free and keep your reputation.
- **A new logo** costs $25K plus $8K a claimed site (signs and uniforms). Your reputation drops to 85% of what it was, and HASHWIRE runs "unveils a new logo".

Your first logo is chosen from your company name; change it any time.

## Where logos show

- **HQ sign.** Your logo sits beside your name on the HQ nameplate in the city. Rival HQ nameplates show theirs.
- **Leaderboard.** Every row has the company's logo.
- **HASHWIRE.** Each headline shows the logo of the first company it names.

Every rival has a logo, chosen from its original name, in its company color.

## Brand reputation

Reputation runs from 0 to 100 and starts at 20.

**Monthly change.** It moves each month with your standing:

| Standing | Change |
| --- | --- |
| DOMINANT | +4 |
| STRONG | +3 |
| STABLE | +2 |
| STRETCHED | 0 |
| DISTRESSED | -4 |

You also get +1 a month once you've kept the same name and logo for a year.

**Tiers:** UNKNOWN, NEW FACE (10), KNOWN (30), RESPECTED (55) and HOUSEHOLD NAME (80).

**Effects:**
- **Market cap:** up to +5% (0.05% a point).
- **Hiring:** free agents and rival staff you poach ask up to 8% less (0.08% a point). Extensions and draft picks are unaffected.

**What lowers it:**
- A rename, including a court-ordered one, keeps 75%. The rename preview shows the drop.
- A new logo keeps 85%.

## Tests

- `Godot/tests/test_v224_brand.gd` (`V224 PASS`) covers:
  - all 48 logos drawing without errors;
  - initials;
  - rival logos;
  - free color changes;
  - a paid logo change and its reputation hit;
  - reputation's effect on market cap and hiring;
  - the monthly change;
  - a rename's reputation hit;
  - matching a nameplate or headline to its company;
  - applying a logo from the desk.
- `Godot/scripts/capture_v224.gd` writes the screenshots.
