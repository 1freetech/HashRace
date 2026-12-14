extends RefCounted
## The real-time campaign clock. Real seconds become game minutes at the
## chosen speed. At LIVE a game day lasts 24 real minutes: one game minute per
## second, and a Bitcoin block (every 10 game minutes) every 10 seconds.
##
## Time is a float of campaign days (0.0 = 1 Jan, 00:00). The world settles
## money at boundaries (each midnight, plus deliveries, builds, the halving
## and contract expiries), so settlement stays in whole, testable chunks; the
## clock only decides when the next chunk is due.

const MINUTES_PER_DAY := 1440.0
const BLOCK_MINUTES := 10.0
## The hour a new campaign opens at.
const START_HOUR := 8.0
const SPEEDS: Array = [
    {"id": "pause", "label": "||", "name": "PAUSED", "minutes_per_sec": 0.0},
    {"id": "live", "label": ">", "name": "LIVE: day = 24 min", "minutes_per_sec": 1.0},
    {"id": "hour", "label": ">>", "name": "1 HOUR / SEC", "minutes_per_sec": 60.0},
    {"id": "day", "label": ">>>", "name": "1 DAY / SEC", "minutes_per_sec": 1440.0},
    {"id": "week", "label": ">>>>", "name": "1 WEEK / SEC", "minutes_per_sec": 10080.0},
]
const PAUSE := 0
const LIVE := 1
const HOUR := 2
const DAY := 3
const WEEK := 4
const WEEKDAYS := ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
## 1 Jan 2027 is a Friday.
const START_WEEKDAY := 4

static func speed(idx: int) -> Dictionary:
    return SPEEDS[clampi(idx, 0, SPEEDS.size() - 1)]

## Game days that pass in `real_seconds` at speed idx.
static func advance(idx: int, real_seconds: float) -> float:
    return float(speed(idx)["minutes_per_sec"]) * maxf(0.0, real_seconds) / MINUTES_PER_DAY

static func hour_of(day: float) -> float:
    return fposmod(day, 1.0) * 24.0

static func clock_text(day: float) -> String:
    var minutes := int(floorf(fposmod(day, 1.0) * MINUTES_PER_DAY + 1e-6))
    @warning_ignore("integer_division")
    return "%02d:%02d" % [(minutes / 60) % 24, minutes % 60]

static func weekday(day: float) -> String:
    return WEEKDAYS[posmod(int(floorf(day)) + START_WEEKDAY, 7)]

## The next midnight strictly after `day`.
static func next_midnight(day: float) -> float:
    return floorf(day + 1e-6) + 1.0

## Real seconds until the next block at speed idx (INF when paused).
static func seconds_to_block(day: float, idx: int) -> float:
    var rate := float(speed(idx)["minutes_per_sec"])
    if rate <= 0.0:
        return INF
    var minute := fposmod(day * MINUTES_PER_DAY, BLOCK_MINUTES)
    return (BLOCK_MINUTES - minute) / rate

## Blocks between two moments (10 game minutes each).
static func blocks_between(from_day: float, to_day: float) -> int:
    return maxi(0, int(ceil((to_day - from_day) * MINUTES_PER_DAY / BLOCK_MINUTES - 1e-6)))

## Lighting tint for the hour: full daylight 7-18, dusk and dawn ramps, a cool
## night. Fast speeds stay in daylight so the screen does not strobe.
## How strongly electric lights shine (0 by day, 1 at night). Street lights
## and windows come on at dusk and go off after sunrise; at day speed and
## faster the map stays in daylight, so the lights stay off as well.
static func night(day: float, idx: int) -> float:
    if idx >= DAY:
        return 0.0
    var h := hour_of(day)
    if h >= 7.0 and h < 18.25:
        return 0.0
    if h >= 18.25 and h < 19.5:
        return (h - 18.25) / 1.25
    if h >= 6.0 and h < 7.0:
        return 1.0 - (h - 6.0)
    return 1.0

static func light(day: float, idx: int) -> Color:
    if idx >= DAY:
        return Color(1, 1, 1)
    var h := hour_of(day)
    var night := Color(0.46, 0.52, 0.74)
    var dusk := Color(0.95, 0.78, 0.66)
    if h >= 7.0 and h < 18.0:
        return Color(1, 1, 1)
    if h >= 18.0 and h < 19.5:
        return Color(1, 1, 1).lerp(dusk, (h - 18.0) / 1.5)
    if h >= 19.5 and h < 21.0:
        return dusk.lerp(night, (h - 19.5) / 1.5)
    if h >= 5.5 and h < 7.0:
        return night.lerp(Color(1, 1, 1), (h - 5.5) / 1.5)
    return night
