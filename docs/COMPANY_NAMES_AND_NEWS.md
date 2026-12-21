# Company names, rebrands and the categorized news (v0.223)

The tunables live in `Godot/systems/brand_names.gd`. The game logic is in the "v0.223" section of `Godot/scripts/world_v165.gd`, and the UI is `Godot/scripts/news_desk.gd`.

## The HASHWIRE desk (I)

You can open it with **I** (in HQ City or on any region map), with MENU > HASHWIRE [I], or with MENU > RENAME CO., which opens it on the name tab. Tab cycles the tabs, and Esc or I closes the desk.

- **HEADLINES.** Every headline is filed under **DEALS**, **STOCK**, **REBRANDS**, **STAFF** or **MARKETS**. The desk keeps the last 150 headlines in the save, and the chips filter by category. The scrolling ticker shows each headline with its category tag.
- **YOUR NAME.** Rename your company at any time.
- **NAME CHANGES.** Every company with its former names, and a log of every name change on the map.

## Renaming your company

**Cost.** $40K in filings plus $12K a claimed site for new signs.

**The name changes everywhere at once:** the HUD, the map, the front office, the leaderboard, the stock desk, and open poaching and bid offers. Old headlines keep the name you had at the time.

**Name score.** The live preview scores the name as you type:

| Rule | Score |
| --- | --- |
| Sounds like a miner (hash, mining, grid, joule, ...) | +2 |
| Sounds established (Holdings, Group, Labs, ...) | +1 |
| Hype word (AI, Quantum, Moon, ...) | +3, then a sag |
| Short and clean, with nothing else to go on | +1 |
| An old name of yours back again | +1 |
| More than 4 words or 22 characters | -2 |
| ALL CAPS | -1 |
| Numbers (without hype) | -1 |
| Each rename in the past year | -3 |

**Reactions:**

- **Market.** The share price and market cap move 1.2% per point, fading over about 45 days. A hype name sags up to 5% below where it started after the first month.
- **Staff.** Morale changes for every non-founder: +2 for a score of 3 or more, -3 for a negative score, -1 otherwise.
- **HASHWIRE.** A REBRANDS headline with an analyst's take, plus a quote from a rival founder.

**Trademark claims.** A name that matches a rival's is refused outright. A name that is only close draws a claim: one or two letters off, one name starting with the other, or the same distinctive first word.

- You have 30 days to **SETTLE**. That costs 1% of the rival's market cap, at least $150K, paid to the rival.
- A rename that clears the look-alike drops the claim for free.
- If you do neither, a court fines you twice the settlement and puts your previous name back.

## Rival rebrands

- **After a takeover**, there's a 50% chance the buyer takes a merged name ("Parallax Hexforge", "Parallax & Hexforge", ...).
- **Distressed rivals** have a 6% chance a month to rebrand "to leave their troubles behind".
- **Dominant rivals** have a 2% chance a month to "go global" (X Global, X Holdings, ...).
- **Cooldown.** A rival renames at most once a year.
- **Shares.** A rival keeps its share count through a rename, so your stakes are unchanged. A founder's comeback company is a new company.

## Inbox categories

The franchise inbox has filter chips: **ALL**, **STAFF** (poaching, bids, morale, draft), **CONTRACTS** (expiring deals, cap) and **CORPORATE**. CORPORATE holds:

- trademark claims (urgent);
- hostile bids on your stock (urgent);
- the market's reaction to your latest rename;
- rival rebrands from the last 45 days.

Clicking a CORPORATE item opens the right desk.

## Tests

- `Godot/tests/test_v223_names.gd` (`V223 PASS`) covers:
  - categorizing, look-alike checks, scoring and the sentiment curve;
  - your rename: its cost, the name changing everywhere, the headline and fatigue;
  - trademark claims, settling, and the court order;
  - rival renames, which keep their share count;
  - merger renames;
  - the desk's tabs.
- `Godot/scripts/capture_v223.gd` writes the screenshots.
