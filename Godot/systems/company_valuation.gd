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
