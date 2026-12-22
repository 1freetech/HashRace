extends CanvasLayer
## v0.221 The financial leaderboard: every mining company ranked by market
## cap, with its books, its trend, and a BUY button that opens the buyout.
## L opens and closes it (HQ City and the region maps).

const VALUATION = preload("res://systems/company_valuation.gd")
const UNITS = preload("res://systems/units.gd")
const LOGO = preload("res://systems/logo_art.gd")
const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const DIM := Color("8a96a0")
const ROW_H := 44.0

## [title, key, width, kind]. kind: money, price, pct, num, text, mult.
const VALUATION_COLS := [
    ["#", "rank", 40.0, "rank"], ["COMPANY", "name", 230.0, "text"], ["MARKET CAP", "mcap", 130.0, "money"],
    ["SHARE", "price", 90.0, "price"], ["30 DAYS", "change_30", 86.0, "pct"], ["1 YEAR", "change_365", 86.0, "pct"],
    ["TREND", "trend", 120.0, "spark"], ["EV", "ev", 110.0, "money"], ["BOOK", "book", 110.0, "money"],
    ["P/E", "pe", 70.0, "mult"], ["STANDING", "band", 110.0, "band"], ["", "buy", 110.0, "buy"],
]
const FINANCIAL_COLS := [
    ["#", "rank", 40.0, "rank"], ["COMPANY", "name", 230.0, "text"], ["CASH", "cash", 110.0, "money"],
    ["DEBT", "debt", 100.0, "money"], ["BTC", "btc", 90.0, "btc"], ["HASHRATE", "th", 110.0, "hash"],
    ["J/TH", "fleet_jth", 70.0, "jth"], ["POWER", "mw", 90.0, "mw"], ["LAND", "acres", 90.0, "land"],
    ["SITES", "sites", 60.0, "num"], ["PROFIT/MO", "monthly", 120.0, "money"], ["MINERS", "machines", 90.0, "num"],
    ["", "buy", 110.0, "buy"],
]

class Table extends Control:
    var board: CanvasLayer
    var rows: Array = []
    var cols: Array = []
    var sort_key := "mcap"
    var hover := -1

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseMotion:
            var r := int(((event as InputEventMouseMotion).position.y - 36.0) / ROW_H)
            hover = r if r >= 0 and r < rows.size() else -1
            queue_redraw()
        if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
            var p := (event as InputEventMouseButton).position
            var x := 0.0
            var col_key := ""
            for col in cols:
                if p.x >= x and p.x < x + float(col[2]):
                    col_key = String(col[1])
                x += float(col[2])
            if p.y < 36.0:
                if col_key != "" and col_key not in ["buy", "trend", "name"]:
                    board.call("sort_by", col_key)
                return
            var r := int((p.y - 36.0) / ROW_H)
            if r >= 0 and r < rows.size() and col_key == "buy":
                var row: Dictionary = rows[r]
                if not bool(row["is_player"]) and not bool(row["merged"]):
                    board.call("buy", int(row["idx"]))

    func _draw() -> void:
        var font := ThemeDB.fallback_font
        draw_rect(Rect2(0, 0, size.x, 36.0), Color(0.08, 0.12, 0.15))
        var x := 0.0
        for col in cols:
            var title := String(col[0])
            if String(col[1]) == sort_key and title != "":
                draw_colored_polygon(PackedVector2Array([Vector2(x + float(col[2]) - 18.0, 15.0), Vector2(x + float(col[2]) - 8.0, 15.0), Vector2(x + float(col[2]) - 13.0, 22.0)]), GREEN)
            draw_string(font, Vector2(x + 8.0, 24.0), title, HORIZONTAL_ALIGNMENT_LEFT, float(col[2]) - 10.0, 13, GREEN if String(col[1]) == sort_key else DIM)
            x += float(col[2])
        for i in range(rows.size()):
            var row: Dictionary = rows[i]
            var y := 36.0 + i * ROW_H
            var bg := Color(0.05, 0.07, 0.09) if i % 2 == 0 else Color(0.07, 0.09, 0.11)
            if bool(row["is_player"]):
                bg = Color(0.08, 0.2, 0.11)
            elif i == hover:
                bg = Color(0.1, 0.13, 0.16)
            draw_rect(Rect2(0, y, size.x, ROW_H - 2.0), bg)
            var gone := bool(row["merged"])
            var cx := 0.0
            for col in cols:
                _cell(Rect2(cx, y, float(col[2]), ROW_H - 2.0), row, col, gone)
                cx += float(col[2])
        if rows.is_empty():
            draw_string(font, Vector2(16.0, 70.0), "No companies yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DIM)

    func _cell(r: Rect2, row: Dictionary, col: Array, gone: bool) -> void:
        var font := ThemeDB.fallback_font
        var key := String(col[1])
        var kind := String(col[3])
        var text := ""
        var color := Color("e8eef2") if not gone else Color("5c6670")
        var base := Vector2(r.position.x + 8.0, r.position.y + 27.0)
        match kind:
            "rank":
                text = "—" if gone else "#%d" % int(row.get("rank", 0))
                if not gone and int(row.get("rank", 0)) == 1:
                    color = Color("ffd84d")
            "text":
                # v0.224 The company's logo.
                var lg: Dictionary = board.call("company_logo", int(row["idx"]))
                var lp: Color = lg["p"]
                var lc := Vector2(r.position.x + 20.0, r.position.y + 22.0)
                draw_circle(lc, 17.0, Color(0.02, 0.03, 0.04))
                LOGO.draw(self, lc, 14.0, int(lg["id"]), lp if not gone else lp.darkened(0.6), lg["q"], String(row["name"]))
                var name := String(row["name"]) + ("  (YOU)" if bool(row["is_player"]) else "")
                draw_string(font, base + Vector2(34.0, -4.0), name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 46.0, 15, GREEN if bool(row["is_player"]) else color)
                var sub := String(board.call("gone_text", row)) if gone else String(row.get("founder", String(board.call("person_label")) if bool(row["is_player"]) else ""))
                draw_string(font, base + Vector2(34.0, 12.0), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 46.0, 11, DIM)
                return
            "money":
                text = String(board.call("money", float(row.get(key, 0.0))))
                if key == "monthly" and not gone:
                    color = GREEN if float(row[key]) >= 0.0 else RED
            "price":
                text = "$%.2f" % float(row.get(key, 0.0))
            "pct":
                var v := float(row.get(key, 0.0))
                text = "%+.1f%%" % v
                if not gone:
                    color = GREEN if v > 0.05 else (RED if v < -0.05 else DIM)
            "mult":
                var pe := float(row.get(key, -1.0))
                text = "%.1f×" % pe if pe > 0.0 else "n/a"
            "btc":
                text = "%.1f" % float(row.get(key, 0.0))
            "hash":
                text = String(board.call("hash_text", float(row.get(key, 0.0))))
            "jth":
                text = "%.1f" % float(row.get(key, 0.0))
            "mw":
                text = "%.1f MW" % float(row.get(key, 0.0))
            "land":
                text = String(board.call("land_text", float(row.get(key, 0.0))))
            "num":
                text = str(int(row.get(key, 0)))
            "band":
                text = String(row.get("band", ""))
                if not gone:
                    color = {"DISTRESSED": RED, "STRETCHED": AMBER, "STABLE": Color("cfd6dc"), "STRONG": Color("7fe3ff"), "DOMINANT": GREEN}.get(text, color)
            "spark":
                if not gone:
                    _spark(Rect2(r.position + Vector2(8.0, 9.0), r.size - Vector2(16.0, 18.0)), board.call("history", int(row["idx"])), float(row["mcap"]))
                return
            "buy":
                if gone or bool(row["is_player"]):
                    return
                var can := bool(board.call("can_buy", int(row["idx"])))
                var box := Rect2(r.position + Vector2(6.0, 7.0), r.size - Vector2(12.0, 14.0))
                draw_rect(box, Color(0.1, 0.25, 0.14) if can else Color(0.12, 0.12, 0.14))
                draw_rect(box, GREEN if can else Color("3a434c"), false, 1.5)
                draw_string(font, box.position + Vector2(0.0, 19.0), "BUY OUT" if can else "PRICE", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, GREEN if can else DIM)
                return
        draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12.0, 15, color)

    func _spark(r: Rect2, hist: Array, now: float) -> void:
        var pts: Array = hist.duplicate()
        pts.append(now)
        if pts.size() < 2:
            draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), DIM, 1.0)
            return
        var lo := INF
        var hi := -INF
        for v in pts:
            lo = minf(lo, float(v))
            hi = maxf(hi, float(v))
        var span := maxf(hi - lo, absf(hi) * 0.02 + 1.0)
        var line := PackedVector2Array()
        for i in range(pts.size()):
            line.append(Vector2(r.position.x + r.size.x * float(i) / float(pts.size() - 1), r.end.y - (float(pts[i]) - lo) / span * r.size.y))
        draw_polyline(line, GREEN if float(pts[-1]) >= float(pts[0]) else RED, 1.5, true)

class ShareBar extends Control:
    var board: CanvasLayer
    var rows: Array = []

    func _draw() -> void:
        var font := ThemeDB.fallback_font
        var total := 0.0
        for row in rows:
            if not bool(row["merged"]):
                total += float(row["mcap"])
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.09))
        if total <= 0.0:
            return
        var x := 0.0
        for row in rows:
            if bool(row["merged"]):
                continue
            var w := size.x * float(row["mcap"]) / total
            var c: Color = board.call("company_color", int(row["idx"]))
            draw_rect(Rect2(x, 0.0, w, size.y), c.darkened(0.15))
            draw_rect(Rect2(x, 0.0, w, size.y), Color(0, 0, 0, 0.6), false, 1.0)
            if bool(row["is_player"]):
                draw_rect(Rect2(x, 0.0, w, size.y), Color.WHITE, false, 2.0)
            if w > 70.0:
                draw_string(font, Vector2(x + 6.0, size.y * 0.5 + 5.0), "%s %.0f%%" % [String(row["name"]).substr(0, 10), float(row["mcap"]) / total * 100.0], HORIZONTAL_ALIGNMENT_LEFT, w - 8.0, 12, Color("0b0f14"))
            x += w

var world: Node
var panel: Panel
var summary: Label
var note: Label
var table: Table
var share_bar: ShareBar
var deals_box: RichTextLabel
var tab := "valuation"
var tab_buttons: Dictionary = {}
var sort_key := "mcap"
var rows: Array = []
var quotes: Dictionary = {}

func setup(owner_world: Node) -> void:
    world = owner_world
    layer = 64
    visible = false
    panel = Panel.new()
    panel.position = Vector2(16.0, 14.0)
    panel.size = Vector2(1408.0, 872.0)
    panel.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.03, 0.04, 0.05, 1.0)
    box.border_color = GREEN
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := _label(Vector2(22.0, 12.0), Vector2(600.0, 34.0), 26, Color("ff9f43"))
    title.text = "FINANCIAL LEADERBOARD"
    summary = _label(Vector2(22.0, 48.0), Vector2(1100.0, 24.0), 16, GREEN)
    var x := 22.0
    for t in [["valuation", "VALUATION"], ["financials", "FINANCIALS"], ["deals", "DEALS"]]:
        var b := Button.new()
        b.text = String(t[1])
        b.toggle_mode = true
        b.position = Vector2(x, 80.0)
        b.size = Vector2(140.0, 32.0)
        b.focus_mode = Control.FOCUS_NONE
        b.pressed.connect(set_tab.bind(String(t[0])))
        panel.add_child(b)
        tab_buttons[String(t[0])] = b
        x += 148.0
    var shop := Button.new()
    shop.text = "COMPANIES FOR SALE  [B]"
    shop.position = Vector2(1000.0, 80.0)
    shop.size = Vector2(220.0, 32.0)
    shop.focus_mode = Control.FOCUS_NONE
    shop.pressed.connect(buy.bind(-1))
    panel.add_child(shop)
    var desk := Button.new()
    desk.text = "STOCK DESK  [O]"
    desk.position = Vector2(830.0, 80.0)
    desk.size = Vector2(170.0, 32.0)
    desk.focus_mode = Control.FOCUS_NONE
    desk.pressed.connect(_open_desk)
    panel.add_child(desk)
    var close_b := Button.new()
    close_b.text = "CLOSE  [L]"
    close_b.position = Vector2(1236.0, 12.0)
    close_b.size = Vector2(150.0, 34.0)
    close_b.focus_mode = Control.FOCUS_NONE
    close_b.pressed.connect(close)
    panel.add_child(close_b)
    table = Table.new()
    table.board = self
    table.position = Vector2(22.0, 124.0)
    table.size = Vector2(1364.0, 600.0)
    panel.add_child(table)
    deals_box = RichTextLabel.new()
    deals_box.position = Vector2(22.0, 124.0)
    deals_box.size = Vector2(1364.0, 600.0)
    deals_box.bbcode_enabled = true
    deals_box.add_theme_font_size_override("normal_font_size", 16)
    deals_box.visible = false
    deals_box.set_meta("neon_skip", true)
    panel.add_child(deals_box)
    var share_title := _label(Vector2(22.0, 736.0), Vector2(600.0, 20.0), 13, DIM)
    share_title.text = "SHARE OF THE INDUSTRY'S MARKET CAP"
    share_bar = ShareBar.new()
    share_bar.board = self
    share_bar.position = Vector2(22.0, 760.0)
    share_bar.size = Vector2(1364.0, 34.0)
    panel.add_child(share_bar)
    note = _label(Vector2(22.0, 804.0), Vector2(1364.0, 60.0), 13, Color("cfd6dc"))
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _label(pos: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
    var l := Label.new()
    l.position = pos
    l.size = size
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    l.clip_text = true
    panel.add_child(l)
    return l

func open() -> void:
    visible = true
    refresh()

func close() -> void:
    visible = false

func set_tab(id: String) -> void:
    tab = id
    refresh()

func sort_by(key: String) -> void:
    sort_key = key
    refresh()

func refresh() -> void:
    if world == null or not visible:
        return
    rows = world.call("val_table")
    quotes = {}
    for row in rows:
        if not bool(row["is_player"]) and not bool(row["merged"]):
            quotes[int(row["idx"])] = world.call("acq_quote", int(row["idx"]))
    var live: Array = rows.filter(func(r: Dictionary) -> bool: return not bool(r["merged"]))
    var gone: Array = rows.filter(func(r: Dictionary) -> bool: return bool(r["merged"]))
    var key := sort_key
    live.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _num(a, key) > _num(b, key))
    var s: Dictionary = world.call("val_summary")
    summary.text = "You are #%d of %d by market cap: %s, %.1f%% of an industry worth %s." % [int(s["rank"]), live.size(), money(float(s["mcap"])), float(s["share"]), money(float(s["total"]))]
    for id in tab_buttons.keys():
        (tab_buttons[id] as Button).button_pressed = id == tab
    table.visible = tab != "deals"
    deals_box.visible = tab == "deals"
    table.cols = VALUATION_COLS if tab == "valuation" else FINANCIAL_COLS
    table.sort_key = sort_key
    table.rows = live + gone
    table.queue_redraw()
    share_bar.rows = rows
    share_bar.queue_redraw()
    if tab == "deals":
        deals_box.text = _deals_text()
    note.text = "Market cap = %.0f%% of book value + a year's profit × a multiple set by standing (distressed 1.5× … dominant 12×). BUY OUT pays market cap + a %d%% control premium and folds in their cash, debt, BTC, miners, power, land and sites; distressed companies sell at a discount, and each company you already own adds %d%%. Click a column to sort." % [
        VALUATION.BOOK_WEIGHT * 100.0, int(VALUATION.CONTROL_PREMIUM * 100.0), int(VALUATION.ANTITRUST_STEP * 100.0)]

func _num(row: Dictionary, key: String) -> float:
    if key == "rank":
        return -float(row.get("rank", 99))
    if key == "band":
        return float(["DISTRESSED", "STRETCHED", "STABLE", "STRONG", "DOMINANT"].find(String(row.get("band", ""))))
    if key == "pe":
        var pe := float(row.get("pe", -1.0))
        return -pe if pe > 0.0 else -INF
    if key in ["debt", "fleet_jth"]:
        return -float(row.get(key, 0.0))
    return float(row.get(key, 0.0))

func _deals_text() -> String:
    var lines: Array = ["[color=#64ff8c][b]YOUR ACQUISITIONS[/b][/color]"]
    var mine: Array = world.call("acq_list")
    if mine.is_empty():
        lines.append("[color=#8a96a0]None yet. Buy a rival out from the COMPANIES tab of the shop (B), or the BUY OUT buttons here.[/color]")
    for d in mine:
        lines.append("Day %d  •  %s %s for %s  •  %s miners, %d site%s" % [int(d["day"]), "Bought out" if String(d["how"]) == "buyout" else "Merged with",
            String(d["name"]), money(float(d["paid"])), str(int(d["machines"])), int(d["sites"]), "" if int(d["sites"]) == 1 else "s"])
    lines.append("")
    lines.append("[color=#ffb347][b]RIVAL TAKEOVERS[/b][/color]")
    var any := false
    for row in rows:
        if bool(row["merged"]) and int(row.get("acquired_by", -1)) >= 0:
            lines.append(gone_text(row).capitalize() + ": " + String(row["name"]))
            any = true
    if not any:
        lines.append("[color=#8a96a0]No rival has swallowed another yet.[/color]")
    return "\n".join(lines)

# --- called by the table ----------------------------------------------------------

func company_color(idx: int) -> Color:
    return world.call("company_color", idx)

func company_logo(idx: int) -> Dictionary:
    return world.call("company_logo", idx)

func money(v: float) -> String:
    return String(world.call("_v193_short", v))

func hash_text(th: float) -> String:
    return String(world.call("_val_hash", th))

func land_text(acres: float) -> String:
    return UNITS.land(acres, 0)

func history(idx: int) -> Array:
    return world.call("val_history", idx)

func person_label() -> String:
    var who := String((world.get("player") as Dictionary).get("person_name", ""))
    return "%s, your company" % who if who != "" else "your company"

func gone_text(row: Dictionary) -> String:
    var by := int(row.get("acquired_by", -1))
    if by == -2:
        return "acquired by you"
    if by >= 0 and by < (world.get("rivals") as Array).size():
        return "acquired by %s" % String((world.get("rivals")[by] as Dictionary)["name"])
    return "merged"

func can_buy(idx: int) -> bool:
    var q: Dictionary = quotes.get(idx, {})
    return bool(q.get("can_tender", false))

## Opens the shop's COMPANIES page on this company (idx -1: the whole page).
func buy(idx: int) -> void:
    close()
    var host := get_parent()
    var shop: CanvasLayer = null
    if host != null and host != world and host.has_method("open_shop_catalog"):
        host.call("open_shop_catalog", "COMPANIES")
        shop = host.get("shop_catalog")
    else:
        world.call("open_shop_catalog", "COMPANIES")
        shop = world.get("shop_catalog")
    if shop != null and idx >= 0:
        shop.call("select", "company:%d" % idx)

func _unhandled_input(event: InputEvent) -> void:
    if not visible or not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
        return
    var k := event as InputEventKey
    match k.keycode:
        KEY_ESCAPE, KEY_L:
            close()
        KEY_TAB:
            var order := ["valuation", "financials", "deals"]
            set_tab(order[(order.find(tab) + 1) % order.size()])
        KEY_B:
            buy(-1)
        _:
            return
    get_viewport().set_input_as_handled()

func _open_desk() -> void:
    close()
    var host := get_parent()
    if host != null and host != world and host.has_method("open_stock_desk"):
        host.call("open_stock_desk")
    else:
        world.call("open_stock_desk")
