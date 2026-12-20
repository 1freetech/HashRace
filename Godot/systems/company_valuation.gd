extends RefCounted
## v0.221 Company valuation: what the market pays for a mining company.
##
## Book value is what the company owns less what it owes. The market adds a
## multiple of a year's earnings that depends on how healthy the books look
## (the same DISTRESSED..DOMINANT bands rivals already use). Market cap never
## falls below a slice of book value: a buyer could always sell the parts.

## Earnings multiple by standing band.
const MULTIPLES := {"DISTRESSED": 1.5, "STRETCHED": 3.5, "STABLE": 6.0, "STRONG": 9.0, "DOMINANT": 12.0}
## Share of book value the market counts on top of earnings.
const BOOK_WEIGHT := 0.85
## The market cap floor, as a share of book value.
const BOOK_FLOOR := 0.45
const MIN_CAP := 50000.0
## Premium over market cap a buyer pays to take control.
const CONTROL_PREMIUM := 0.30
## A friendly merger needs the board to agree, but costs less.
const MERGER_PREMIUM := 0.05
## Each company you already bought makes the next one dearer (regulators,
## nervous boards).
const ANTITRUST_STEP := 0.20
## A board weighs a merger offer below a buyout: the odds the old
## negotiation rules give, times this, capped.
const MERGER_ODDS := 0.6
const MERGER_ODDS_CAP := 80.0
## Days between friendly merger offers to the same board.
const MERGER_COOLDOWN_DAYS := 30.0
## Value of one acquired site's claim on top of its land.
const SITE_CLAIM_VALUE := 250000.0
## Valuation samples kept for the change columns (one every 30 days).
const HISTORY_DAYS := 30.0
const HISTORY_POINTS := 24

## Shares outstanding: fixed per company name so share prices are stable.
static func shares(name: String, is_player: bool) -> float:
    if is_player:
        return 1000000.0
    var h := absi(name.hash())
    return float(2 + h % 18) * 100000.0

static func multiple(band: String) -> float:
    return float(MULTIPLES.get(band, 6.0))

## {book, annual, mcap, ev, pe, price, multiple}
static func value(assets: float, debt: float, cash: float, daily_profit: float, band: String, share_count: float) -> Dictionary:
    var book := assets - debt
    var annual := daily_profit * 365.0
    var mult := multiple(band)
    var earned := maxf(0.0, annual) * mult + minf(0.0, annual) * 1.5
    var mcap := maxf(maxf(book, 0.0) * BOOK_FLOOR, book * BOOK_WEIGHT + earned)
    mcap = maxf(MIN_CAP, mcap)
    var pe := mcap / annual if annual > 0.0 else -1.0
    return {"book": book, "annual": annual, "mcap": mcap, "ev": mcap + debt - cash, "pe": pe,
        "price": mcap / maxf(1.0, share_count), "multiple": mult}

## Tender (hostile buyout) price: guaranteed, at a control premium.
static func tender_price(mcap: float, fire_factor: float, culture: float, bought_before: int) -> float:
    return maxf(100000.0, mcap * (1.0 + CONTROL_PREMIUM) * fire_factor * culture * antitrust(bought_before))

## Friendly merger price: cheaper, but the board can say no.
static func merger_price(mcap: float, fire_factor: float, culture: float, bought_before: int) -> float:
    return maxf(100000.0, mcap * (1.0 + MERGER_PREMIUM) * fire_factor * culture * antitrust(bought_before))

static func antitrust(bought_before: int) -> float:
    return 1.0 + ANTITRUST_STEP * float(maxi(0, bought_before))

## Percent change between two samples (0 when there is no history).
static func change(now: float, before: float) -> float:
    if before <= 0.0:
        return 0.0
    return (now - before) / before * 100.0

# --- v0.222 The stock market -------------------------------------------------------

## Smallest market cap a bank will take public, and the standings it will.
const IPO_MIN_MCAP := 20000000.0
const IPO_BANDS := ["STABLE", "STRONG", "DOMINANT"]
## Floats you can choose at the IPO (share of the company sold).
const IPO_FLOATS := [0.10, 0.20, 0.30, 0.40]
## IPOs are priced a little under fair value so the first day pops.
const IPO_DISCOUNT := 0.10
const IPO_FEE := 0.07
## Follow-on offerings: sold at a discount, smaller fee, at most every 90 days.
const ISSUE_DISCOUNT := 0.05
const ISSUE_FEE := 0.04
const ISSUE_COOLDOWN_DAYS := 90.0
const ISSUE_SIZES := [0.05, 0.10]
const BUYBACK_PREMIUM := 0.03
const BUYBACK_SIZES := [0.02, 0.05]
## A listed company pays for audits, the exchange and investor relations.
const LISTING_COST_YEAR := 180000.0
## Buying a rival's stock pushes the price up as your stake grows.
const STAKE_SLIPPAGE := 0.02
const STAKE_IMPACT := 0.5
const STAKE_SELL_HAIRCUT := 0.02
const STAKE_SIZES := [0.01, 0.05]
## At this stake you hold the votes: a merger offer passes.
const CONTROL_STAKE := 0.5
## Raiders: a strong rival may buy into your float; at this stake it bids.
const RAID_CHANCE := 0.12
const RAID_STEP_MIN := 0.02
const RAID_STEP_MAX := 0.05
const RAID_BID_STAKE := 0.20
const RAID_DEADLINE_DAYS := 30.0
## Buying a raider's stake back costs this premium (greenmail).
const GREENMAIL_PREMIUM := 0.25
## A white knight takes new shares at a discount until the raider is below
## the bid stake.
const KNIGHT_DISCOUNT := 0.10
## A raider that wins board seats takes this share of a profitable month.
const BOARD_SKIM := 0.08

## Shares to sell so the buyers own `float_share` of the company afterwards.
static func ipo_new_shares(existing: float, float_share: float) -> float:
    return existing * float_share / maxf(0.01, 1.0 - float_share)

## Price per share for a stake purchase that brings your stake to `after`.
static func stake_buy_price(price: float, after: float) -> float:
    return price * (1.0 + STAKE_SLIPPAGE + after * STAKE_IMPACT)

# --- v0.222 Subsidiaries ---------------------------------------------------------------

## A subsidiary keeps its own HQ and managers: base cost plus per miner.
const SUB_OVERHEAD_BASE := 25000.0
const SUB_OVERHEAD_PER_MINER := 10.0
## Its hosting clients stay with the brand: revenue per miner a month.
const SUB_BRAND_PER_MINER := 30.0
## Folding it in costs this share of what you paid (systems, signage,
## severance), at least the floor.
const FOLD_COST_SHARE := 0.08
const FOLD_COST_MIN := 100000.0
## Shared procurement after folding in: power bill saving per folded
## company, capped.
const FOLD_POWER_SAVING := 0.005
const FOLD_POWER_SAVING_CAP := 0.02
## Bankers take this share when you sell one off.
const SELL_FEE := 0.05
