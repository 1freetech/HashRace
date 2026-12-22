# Your own mining pool and your own mining chip (v0.226)

Both businesses are built so you can play them with a few clicks. You can also dig into the details.

- **Quick setups and ★ RECOMMENDED tags** on every choice.
- **A live WHAT YOU'LL GET card** that shows the result of your choices before you commit.
- **A plain-language tab** (HOW POOLS WORK, HOW CHIPS ARE MADE) that explains the real process.
- **A one-time alert** when your company first qualifies for either business.

## Mining pool (F8, or MENU > MINING POOL)

A pool combines many miners' hashrate so that blocks come every few days instead of every few years. Each miner is paid for its share of the work, and you keep a fee.

**To found one** you need 2 PH/s of your own hashrate and $400K. Pick one of three setups:

| Setup | Payouts | Fee | Servers | For |
|---|---|---|---|---|
| Starter ★ | PPLNS | 1.0% | Basic | A first pool: no luck risk |
| Balanced | PPS+ | 2.2% | Redundant | Steadier growth; needs a cash reserve |
| Premium | FPPS | 2.8% | Global | The most appeal; needs scale and a big reserve |

**Blocks and luck.** The network finds about 4,320 blocks a month, and a pool expects its share of them. The real count each month is luck, modeled as a Poisson spread. The YOUR POOL tab charts the blocks you expected against the blocks you found.

**Payout schemes** decide who carries that luck:

- **PPLNS:** members are paid from the blocks the pool actually finds, so they carry the luck. You only keep the fee, and you can never lose more than your server costs.
- **PPS+ and FPPS:** members are paid a fixed rate for every share, so you carry the luck. You need cash in reserve: the game shows how much and won't let you switch without it. Miners prefer the steady pay and accept a higher fee.

**What draws members:**

- the payout scheme
- a fair fee compared with the usual fee for that scheme
- reliable servers (fewer stale shares, less DDoS risk)
- reputation (it grows every quiet month and drops after an attack or late payouts)
- size: bigger pools pay more smoothly

Members move about a third of the way toward where your settings put them each month.

**Events:**

- DDoS attacks on weak servers
- hosting firms joining with big blocks of hashrate
- fee wars between rival pools
- orphaned blocks (a block that loses a race with another pool's block doesn't count)
- a payout shortfall, if bad luck empties your cash under PPS+ or FPPS

**Your own machines mine in the pool.** Their earnings don't change, but they make the pool bigger and its luck smoother. The pool adds about two years of its average monthly profit to your company's value.

## Choose your mining pool (SHOP > CHOOSE YOUR MINING POOL, or the pool desk's tab)

Eight rival pools share the network with your own. Each has its own payout scheme, fee, servers and incentive:

| Pool | Payouts | Fee | Incentive |
|---|---|---|---|
| Ironvault Pool | FPPS | 2.5% | none: the biggest and smoothest |
| Lantern Mining Pool | PPS+ | 2.0% (locked) | none: where your fleet starts |
| Stratum Nine | FPPS | 1.6% | 90 days fee-free for new members |
| Meridian Hash | FPPS | 2.8% | +1.5% extra reward from better block templates |
| Copperhash | PPLNS | 0.9% | none |
| OpenHash Collective | PPLNS | 0% | none: non-custodial, small, basic servers |
| Halcyon Pool | PPS+ | 2.2% | 0.6-point fee rebate after six months |
| Granite Pool | FPPS | 3.0% | +1.0% from merge mining |

**Where your fleet mines changes what it earns.** The game's mining revenue has always been net of a 2% pool fee, so Lantern changes nothing. A cheaper fee or a bonus earns more and a dearer pool earns less. PPLNS pools pay by luck, so a month can swing either way, and the smaller the pool, the bigger the swing. Moving your fleet is free and takes effect at once. While you run your own pool, your fleet mines there.

**Market share follows where hashrate actually goes.** Every month:

- **Loyal hashrate stays put:** most of the network (big farms on long contracts) stays with its pool.
- **Shopping miners move:** about 8% of the network drifts a third of the way toward the most appealing pools, judged by scheme, fee, servers, reputation and size. Your own pool competes for the same miners.
- **Company fleets switch:** every company's fleet points at one pool, and a rival moves its whole fleet when another pool pays clearly more.
- **Hosting firms move in lumps:** they shift their clients' machines in blocks of several EH/s.
- **Pools react:**
  - one that keeps losing share cuts its fee
  - a big one may raise its fee
  - one may launch a promotion
  - DDoS outages cost members
  - a pool near 30% of all blocks draws centralization worries and loses miners

The market tab shows each pool's share, hashrate and three-month trend, plus a feed of where hashrate moved. A ★ marks the pool that pays your fleet the most. In the shop, each pool's card shows its terms and what your fleet would earn there.

## Chip lab (F9, or MENU > CHIP LAB)

**To open a lab** you need a company value of $20M and $2M. Then you design a chip in five choices:

1. **Process node:**
   - 7 nm (cheap, trails the market)
   - 5 nm ★ (level with the best machines)
   - 3 nm (beats every machine on sale)
   - 2 nm (the frontier; unlocks after you ship a chip)

   Smaller nodes cost more for the mask set ($8M to $90M), have worse first-pass odds and lower yield.
2. **Design focus:** Efficiency (best J/TH), Balanced ★, or Hashrate (more TH/s per machine).
3. **Cooling:** Air ★ fits any site. Hydro gives far more hashrate per machine but needs the top cooling level.
4. **Team:** Lean (25 engineers, $400K a month), Standard ★ (60 engineers, $900K) or Large (120 engineers, $1.7M). A bigger team is faster and safer.
5. **Verification:** Standard, or Thorough ★ (one more month, much likelier to work first time).

**What you'll get.** The preview shows:

- the chip's TH/s and J/TH, and how it compares with the best machine of the same cooling on sale
- the full budget (team plus mask set) and the months to first silicon
- the odds it works first time
- what a machine costs to build compared with what it costs to buy

**The project** runs on its own through Architecture, RTL design, Verification and Physical design. Then:

1. **Tape-out:** you pay for the mask set.
2. **The fab:** about 3 months.
3. **Bring-up:** first silicon either works, has a minor bug, or has a major bug.
   - **Minor bug:** ship it as is at 12% worse J/TH, or pay for a metal-layer respin (15% of the mask cost, 2 months).
   - **Major bug:** pay for a full respin (50% of the mask cost, 4 months) or shelve the chip.

   Each respin improves the odds.

**Production.** Order batches of 100 to 5,000 miners; they take about 60 days to build.

- **Cost:** about 42% of what the same machine sells for, adjusted by the node's yield.
- **Install:** batches install themselves as they arrive if you have room, or you can install from the warehouse later. They become their own lot in your fleet.
- **Sell:** you can sell to other miners at 88% of the market price, up to 2,000 a month.

**Staying ahead.** Every halving, suppliers ship better machines, so a chip that leads today falls behind. Each chip you ship makes the next one likelier to work.

## From chip to machine to brand (v0.227)

### Name your chip

The chip's name is the sixth choice on DESIGN A CHIP, and the game suggests one. It's free to change until tape-out. After the chip ships, renaming it costs $100K for new markings, datasheets and a launch, on the BUILD A MACHINE tab. Machines have their own names.

### Build a machine (F9 > BUILD A MACHINE)

A chip that passes bring-up becomes a die you can build machines around. It also comes with a ready-made reference machine. A machine is three hashboards of dies, a power supply, fans or cold plates, a control board and firmware. You pick:

| Choice | Options | What it changes |
|---|---|---|
| Hashboards | Compact, Standard ★, Dense | chips per board: hashrate, power, build cost |
| Clocks | Eco, Stock ★, Turbo | Eco: −15% TH/s for 10% better J/TH. Turbo: +12% TH/s for 8% worse J/TH |
| Power supply | Standard 94%, Titanium 96.5% ★ | 2.6% less power for $120 more a machine |
| Cooling | Standard, Quiet fans or premium plates | a little less power, +4% appeal to buyers |
| Firmware | Stock, Autotuning ★ | 3% better J/TH, +5% appeal, $0.8M engineering |

Then you name it (2 to 24 characters). Engineering and certification cost $1.5M or more and take about 60 days, and the preview shows exactly what you'll get first. The finished machine joins your product line: you can build it, install it in your own racks, sell it, or rename it later for $250K.

### Sell under your own brand (F9 > MINER SALES)

Launching your brand costs $5M for a sales team, a test lab and a warranty depot. After that, every month:

- **Demand:** the world's miners buy about 2.5% of the installed fleet again, split into an air market and a hydro market.
- **How buyers choose:** they compare each maker's best machine on **value**, meaning lifetime profit per dollar of price plus the site capacity (power, cooling, racks) the machine needs. That's why efficient machines win even at a higher price. Then they weigh brand trust, the warranty and how long they'd wait for delivery.
- **Your settings, per machine:**
  - price, from 70% to 130% of what a machine that good normally sells for
  - warranty: 6 months, 1 year or 2 years
  - production capacity: 1,000 to 20,000 a month (reserving the lines costs $35 per unit of capacity a month)

  The live preview shows your share, orders, how many you can build, and profit, with a tip on what to adjust.
- **Backlog:** orders beyond capacity wait. If the wait passes two months, buyers cancel and trust falls. Shipping on time builds trust.
- **Warranty repairs:** machines fail in the field, about 4% a year, and you repair them while the warranty lasts. A bad batch (likelier on newer nodes) fails far more often and costs trust.
- **Rival customers:** rival companies buy your machines into their real fleets.
- **Market share:** the market-share chart shows Bitmain, MicroBT, Canaan and your brand month by month. When newer machines overtake yours, buyers drift away, and the game tells you it's time to design the successor.

Your machines also appear in the shop's MINERS section under your brand. A profitable brand adds to your company value.
