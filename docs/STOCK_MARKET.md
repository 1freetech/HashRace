# Stock market, IPO and subsidiaries (v0.222)

Open the **STOCK DESK** with **O**. You can also reach it from STOCK DESK on the shop's COMPANIES page, or from STOCK DESK [O] on the leaderboard (L). It works in HQ City and on every region map. Tab cycles the tabs, and Esc or O closes the desk.

The tunables live in `Godot/systems/company_valuation.gd`. The game logic is in the "v0.222" section of `Godot/scripts/world_v165.gd`, and the UI is `Godot/scripts/stock_desk.gd`.

## YOUR STOCK

- **Owners pie.** Shows the founders (you), each rival holding your stock, and the public float.
- **IPO.** You can go public once your market cap is at least **$20M** and your standing is STABLE, STRONG or DOMINANT. You can sell 10, 20, 30 or 40% of the company. New shares are priced 10% under fair value, and the banks take 7%.
- **Issue.** A listed company can sell 5% or 10% more stock: 5% under the price, 4% fee, once every 90 days.
- **Buy back.** Retire 2% or 5% of the shares at a 3% premium.
- **Listing costs.** A listed company pays $180K a year, charged monthly.

## Raids

Each month, every STRONG or DOMINANT rival has a 12% chance to buy 2 to 5% of your float. When one holds **20%**, it launches a hostile bid with a 30-day deadline and an alert. When the deadline comes:

- If the founders own at least 50%, the bid fails.
- Otherwise the raider takes board seats and skims **8%** of every profitable month until you get rid of it.

You have two answers:

- **Greenmail.** Buy their stake back at a 25% premium.
- **White knight.** Sell new shares to a friendly fund at a 10% discount. You raise cash, the raider is diluted below 20% and the bid dies, but your own share falls too.

## MARKET (stakes in rivals)

- You can buy 1% or 5% of any rival. Each buy costs 2% slippage, and the price climbs as your stake grows. SELL ALL takes a 2% haircut.
- A stake lowers the buyout and merger price by your share.
- At **50%** you control the company: a merger offer always passes, and the button reads TAKE CONTROL.
- If another rival takes over a company you hold a stake in, you are paid your share in cash.
- Stakes count toward your book value.

## SUBSIDIARIES

A company you buy out or merge with becomes a subsidiary. It keeps its name, staff, machines and sites.

- **Running costs.** A subsidiary earns $30 a miner a month in brand hosting. It pays $25K a month in HQ costs, plus $10 a miner, plus its payroll.
- **RENAME.** Type a new name and press RENAME.
- **FOLD IN.** Costs 8% of the purchase price, with a minimum of $100K. The HQ and brand income stop. The staff join your roster (any over the roster cap go to the free-agent market). Each folded company saves 0.5% of your power bill, up to 2%.
- **SELL OFF.** Spins the company back out at its fair value, minus a 5% fee. Its model's machines, power and land leave with it, and so do its sites, except sites that hold your modules. The rival slot comes back as an independent company under the subsidiary's name.

## Tests

- `Godot/tests/test_v222_stock.gd` (`V222 PASS`) covers the IPO, issues, buybacks, stakes and control, takeover cash-outs, raids, greenmail, white knights, board seats, and renaming, folding in and selling off subsidiaries.
- `Godot/scripts/capture_v222.gd` writes four screenshots to `visual-proof/`.
