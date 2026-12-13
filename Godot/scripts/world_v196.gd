extends "res://scripts/world_v195.gd"

# Hash Race v0.196: cargo you can watch.
#
# SEA FREIGHT  Used-miner lots and the new ORDER BY SEA miners travel in 40 ft
#              containers, 400 miners a box. An order spends its first days
#              at sea; for the last RGN_BERTH_DAYS it is at the Supply Port
#              on the HASH TRADER, and its boxes come off as the days run
#              down. On the map the cranes discharge your aboard boxes onto
#              the quay one by one, and every box that lands stays landed
#              (rgn_port_land). The order still delivers when its days run out.
# The port's manifest (rgn_port_manifest) drives what the map draws: your
# boxes in company orange on the ship, under the cranes and in the customs
# hold, each with its own container number on the hover card.

const RGN_V196_REVISION := 1
## Miners packed in one 40 ft container.
const RGN_BOX_MINERS := 400
## New miners ordered by sea: cheaper than the ASIC market, but slow.
const RGN_SEA_DISCOUNT := 0.12
const RGN_SEA_LEAD_DAYS := 45.0
## An order is at the quay for its last this-many days.
const RGN_BERTH_DAYS := 20.0
const RGN_SHIP_NAME := "HASH TRADER"
const RGN_SHIP_LINE := "Meridian Container Line"
## Your containers: company orange.
const RGN_CARGO_COLOR := Color("ff7a1a")

var rgn_order_seq: int = 0

# ---------------------------------------------------------------------------
# Orders: every order gets a number; sea orders carry boxes
# ---------------------------------------------------------------------------

func _rgn_is_sea(order: Dictionary) -> bool:
    return String(order.get("kind", "")) in ["used_miners", "sea_miners"]

## Number new orders and size their cargo.
func _rgn_stamp_orders() -> void:
    for o in rgn_orders:
        var order: Dictionary = o
        if order.has("id"):
            continue
        rgn_order_seq += 1
        order["id"] = rgn_order_seq
        order["lead"] = float(order.get("days_left", 0.0))
        if _rgn_is_sea(order):
            order["boxes"] = maxi(1, int(ceil(float(order.get("count", 0)) / float(RGN_BOX_MINERS))))
            order["landed_seen"] = 0

func _rgn_queued_miners() -> int:
    var queued := 0
    for o in rgn_orders:
        if _rgn_is_sea(o):
            queued += int((o as Dictionary).get("count", 0))
    return queued

## Used lots: the same deal as before, but the room check counts every
## container already on its way.
func rgn_order_used_miners(count: int) -> String:
    var n := mini(count, rgn_miner_room() - _rgn_queued_miners())
    if n <= 0:
        return "No free room for another used lot (deliveries already on their way fill it)."
    var cost := _rgn_unit_price() * (1.0 - RGN_USED_DISCOUNT) * float(n)
    if float(player["cash"]) < cost:
        return "Need %s for %s used miners." % [_rgn_money(cost), _rgn_group(n)]
    player["cash"] = float(player["cash"]) - cost
    rgn_orders.append({"kind": "used_miners", "count": n, "days_left": RGN_USED_LEAD_DAYS, "label": "Used miner lot (%s) arrives" % _rgn_group(n)})
    _rgn_stamp_orders()
    _refresh_ui()
    var boxes := int((rgn_orders.back() as Dictionary)["boxes"])
    return "Won a used lot of %s miners for %s (35%% off). %d container%s, on the quay in %d days, delivered in %d; about 5%% arrive dead." % [
        _rgn_group(n), _rgn_money(cost), boxes, "" if boxes == 1 else "s", int(RGN_USED_LEAD_DAYS - RGN_BERTH_DAYS), int(RGN_USED_LEAD_DAYS)]

## New miners shipped from the factory by sea: 12% off, 45 days.
func rgn_order_sea_miners(count: int) -> String:
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    var n := mini(count, rgn_miner_room() - _rgn_queued_miners())
    if n <= 0:
        return "No free room for more miners (deliveries already on their way fill it). Build site modules first."
    var unit := _rgn_unit_price() * (1.0 - RGN_SEA_DISCOUNT)
    n = mini(n, int(floor(float(player["cash"]) / maxf(1.0, unit))))
    if n <= 0:
        return "Need %s per %s shipped by sea." % [_rgn_money(unit), String(machine["name"])]
    player["cash"] = float(player["cash"]) - unit * float(n)
    rgn_orders.append({"kind": "sea_miners", "count": n, "days_left": RGN_SEA_LEAD_DAYS, "label": "%s × %s by sea arrive" % [_rgn_group(n), String(machine["name"])]})
    _rgn_stamp_orders()
    _refresh_ui()
    var boxes := int((rgn_orders.back() as Dictionary)["boxes"])
    return "Ordered %s × %s by sea for %s (12%% off). %d container%s on the %s: at the quay in %d days, installed in %d." % [
        _rgn_group(n), String(machine["name"]), _rgn_money(unit * float(n)), boxes, "" if boxes == 1 else "s", RGN_SHIP_NAME,
        int(RGN_SEA_LEAD_DAYS - RGN_BERTH_DAYS), int(RGN_SEA_LEAD_DAYS)]

func rgn_order_grid(i: int) -> String:
    var msg := super.rgn_order_grid(i)
    _rgn_stamp_orders()
    return msg

func rgn_order_permit(i: int) -> String:
    var msg := super.rgn_order_permit(i)
    _rgn_stamp_orders()
    return msg

func _rgn_complete_order(order: Dictionary) -> String:
    if String(order.get("kind", "")) == "sea_miners":
        var n := int(order["count"])
        player["machines"] = int(player["machines"]) + n
        return "%d containers cleared the port: %s new miners installed" % [int(order.get("boxes", 1)), _rgn_group(n)]
    if String(order.get("kind", "")) == "used_miners":
        return "%d containers cleared the port. %s" % [int(order.get("boxes", 1)), super._rgn_complete_order(order)]
    return super._rgn_complete_order(order)

# ---------------------------------------------------------------------------
# The port manifest
# ---------------------------------------------------------------------------

## Owner code on your containers: three letters of the company name + U.
func rgn_box_prefix() -> String:
    var letters := ""
    for ch in _rgn_company().to_upper():
        if ch >= "A" and ch <= "Z":
            letters += ch
    while letters.length() < 3:
        letters += "X"
    return letters.substr(0, 3) + "U"

## ISO-style container number for box n (1-based) of order id.
func rgn_box_code(order_id: int, n: int) -> String:
    var serial := order_id * 1000 + n
    return "%s %06d-%d" % [rgn_box_prefix(), serial, (serial * 7 + order_id) % 10]

## Every sea order, with how many of its boxes are at sea, aboard at the
## quay and landed.
func rgn_port_manifest() -> Array:
    var out: Array = []
    for o in rgn_orders:
        var order: Dictionary = o
        if not _rgn_is_sea(order) or not order.has("id"):
            continue
        var boxes := int(order.get("boxes", 1))
        var left := float(order.get("days_left", 0.0))
        var berthed := left <= RGN_BERTH_DAYS + 0.001
        var by_turn := 0
        if berthed:
            by_turn = int(floor(float(boxes) * clampf((RGN_BERTH_DAYS - left) / RGN_BERTH_DAYS, 0.0, 1.0)))
        var landed := clampi(maxi(int(order.get("landed_seen", 0)), by_turn), 0, boxes) if berthed else 0
        var used := String(order["kind"]) == "used_miners"
        out.append({"id": int(order["id"]), "kind": String(order["kind"]), "count": int(order.get("count", 0)), "boxes": boxes,
            "landed": landed, "aboard": boxes - landed if berthed else 0, "at_sea": 0 if berthed else boxes, "berthed": berthed,
            "days_left": left, "berth_in": maxf(0.0, left - RGN_BERTH_DAYS),
            "title": "Used miner lot" if used else "New miners by sea",
            "contents": "%s used %s" % [_rgn_group(mini(RGN_BOX_MINERS, int(order.get("count", 0)))), String(MACHINES[int(player["machine_tier"])]["name"])] if used
                else "%s new %s" % [_rgn_group(mini(RGN_BOX_MINERS, int(order.get("count", 0)))), String(MACHINES[int(player["machine_tier"])]["name"])]})
    return out

## A crane set one of order_id's boxes down on the quay. Landed boxes stay
## landed. Returns true when the count went up.
func rgn_port_land(order_id: int) -> bool:
    for o in rgn_orders:
        var order: Dictionary = o
        if int(order.get("id", -1)) != order_id or not _rgn_is_sea(order):
            continue
        for m in rgn_port_manifest():
            var entry: Dictionary = m
            if int(entry["id"]) == order_id and bool(entry["berthed"]) and int(entry["aboard"]) > 0:
                order["landed_seen"] = int(entry["landed"]) + 1
                return true
        return false
    return false

func rgn_port_company() -> Dictionary:
    return {"name": _rgn_company().to_upper(), "color": RGN_CARGO_COLOR, "prefix": rgn_box_prefix()}

## The dock's manifest as text lines.
func rgn_port_manifest_lines() -> Array:
    var lines: Array = []
    for m in rgn_port_manifest():
        var e: Dictionary = m
        var where := ""
        if bool(e["berthed"]):
            where = "%d landed, %d aboard the %s • delivered in %d days" % [int(e["landed"]), int(e["aboard"]), RGN_SHIP_NAME, int(ceil(float(e["days_left"])))]
        else:
            where = "at sea, at the quay in %d days • delivered in %d" % [int(ceil(float(e["berth_in"]))), int(ceil(float(e["days_left"])))]
        lines.append("#%d %s (%s miners): %d box%s — %s" % [int(e["id"]), String(e["title"]), _rgn_group(int(e["count"])), int(e["boxes"]), "" if int(e["boxes"]) == 1 else "es", where])
    return lines

# ---------------------------------------------------------------------------
# Codex cards for the port
# ---------------------------------------------------------------------------

func rgn_codex(ref: Dictionary) -> Dictionary:
    match String(ref.get("type", "")):
        "container":
            return _rgn_codex_container(int(ref.get("order", -1)), int(ref.get("n", 1)), String(ref.get("where", "")))
        "port_ship":
            return _rgn_codex_ship()
    return super.rgn_codex(ref)

func _rgn_codex_container(order_id: int, n: int, where: String) -> Dictionary:
    var entry: Dictionary = {}
    for m in rgn_port_manifest():
        if int((m as Dictionary)["id"]) == order_id:
            entry = m
    var card := _rgn_card(rgn_box_code(order_id, n), "40 FT CONTAINER  •  YOUR CARGO", RGN_CARGO_COLOR)
    if entry.is_empty():
        _rgn_row(card, "STATUS", "delivered", Color("64ff8c"))
        return card
    _rgn_row(card, "OWNER", "%s (you)" % _rgn_company(), Color("64ff8c"))
    _rgn_row(card, "CONTENTS", String(entry["contents"]))
    _rgn_row(card, "ORDER", "#%d %s • box %d of %d" % [order_id, String(entry["title"]), n, int(entry["boxes"])])
    var status := "in the customs hold, waiting to clear"
    if where == "aboard":
        status = "aboard the %s, waiting for a crane" % RGN_SHIP_NAME
    elif where == "crane":
        status = "coming off the %s now" % RGN_SHIP_NAME
    elif where == "landed":
        status = "just landed on the quay by the crane"
    _rgn_row(card, "STATUS", status, Color("ffcf72"))
    _rgn_row(card, "DELIVERS", "in %d days, %s" % [int(ceil(float(entry["days_left"]))), "to your free slots" if String(entry["kind"]) == "sea_miners" else "about 5% dead on arrival"])
    _rgn_row(card, "ALL BOXES", "%d landed, %d aboard" % [int(entry["landed"]), int(entry["aboard"])], Color("b8dce5"))
    return card

func _rgn_codex_ship() -> Dictionary:
    var card := _rgn_card(RGN_SHIP_NAME, "CONTAINER SHIP  •  AT BERTH", Color("8fd3ff"))
    _rgn_row(card, "LINE", RGN_SHIP_LINE)
    var aboard := 0
    var landed := 0
    var at_sea := 0
    for m in rgn_port_manifest():
        aboard += int((m as Dictionary)["aboard"])
        landed += int((m as Dictionary)["landed"])
        at_sea += int((m as Dictionary)["at_sea"])
    if aboard + landed + at_sea == 0:
        _rgn_row(card, "YOUR CARGO", "none • order miners by sea at the ASIC market, or bid on a used lot", Color("b8dce5"))
    else:
        _rgn_row(card, "YOUR CARGO", "%d aboard • %d landed • %d still at sea" % [aboard, landed, at_sea], RGN_CARGO_COLOR)
    _rgn_row(card, "HOW", "the cranes take your orange boxes off first", Color("b8dce5"))
    return card
