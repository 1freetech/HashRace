extends Control

# The world map: all 21 regions on a 7 x 3 board. compact = the always-on
# corner minimap, one small picture per region; otherwise the full G-key map
# screen, one painted country (tools/generate_world_map.py) with region
# status, alerts, news and click-to-travel. The full map follows the game
# clock: after dark its windows, signs and street lamps shine.

signal travel_requested(region_id: String)
signal open_requested

const Catalog = preload("res://scripts/region_catalog.gd")
const GameClock = preload("res://systems/game_clock.gd")
const Data = preload("res://scripts/world_map_data.gd")
const DAY_MAP: Texture2D = preload("res://art/map/world_map.png")
const NIGHT_MAP: Texture2D = preload("res://art/map/world_map_night.png")
const BITS: Texture2D = preload("res://art/map/world_map_bits.png")
const ICONS: Texture2D = preload("res://art/map/minimap.png")

const GREEN := Color("39ff14")
const ORANGE := Color("ff7a1a")
## Longer text in a calmer green.
const SOFT_GREEN := Color("a8e6a0")
## One art pixel on the canvas.
const PX := 2.0
const MAP_TOP := 46.0
const FOOT_TOP := 524.0
const EDGE := 19.0
const PLATE_WIDTH := 158.0
## Cars and trucks on the roads of the full map.
const TRAFFIC := 18

var compact: bool = true
var world: Node = null
var current_region: String = "center"
var hovered: String = ""
var _cell_rects: Dictionary = {}
var _frame: StyleBoxFlat
var _wrapped: Dictionary = {}

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    mouse_exited.connect(func() -> void: hovered = "")
    set_process(true)
    if not compact:
        _frame = StyleBoxFlat.new()
        _frame.bg_color = Color(0.0, 0.0, 0.0, 0.97)
        _frame.border_color = GREEN
        _frame.set_border_width_all(2)
        _frame.set_corner_radius_all(4)
        _frame.shadow_color = Color(GREEN, 0.2)
        _frame.shadow_size = 9
        var close := Button.new()
        close.name = "CloseButton"
        close.text = "CLOSE  [Esc]"
        close.focus_mode = Control.FOCUS_NONE
        close.add_theme_font_size_override("font_size", 13)
        close.position = Vector2(size.x - EDGE - 112.0, 9.0)
        close.size = Vector2(112.0, 28.0)
        close.pressed.connect(func() -> void: visible = false)
        add_child(close)

func _process(_delta: float) -> void:
    if visible:
        queue_redraw()

func _world_call(method: String, args: Array = [], fallback: Variant = null) -> Variant:
    if is_instance_valid(world) and world.has_method(method):
        return world.callv(method, args)
    return fallback

func _layout() -> void:
    _cell_rects.clear()
    for id in Catalog.GRID_CELL:
        var g := Vector2(Catalog.GRID_CELL[id] as Vector2i)
        if compact:
            var cell := size / Vector2(float(Catalog.GRID_COLS), float(Catalog.GRID_ROWS))
            _cell_rects[id] = Rect2(g * cell + Vector2(2.0, 2.0), cell - Vector2(4.0, 4.0))
        else:
            _cell_rects[id] = Rect2(map_rect().position + g * Data.CELL * PX, Data.CELL * PX)

## Where the painted country sits on the full map screen.
func map_rect() -> Rect2:
    var board := Data.CELL * PX * Vector2(float(Catalog.GRID_COLS), float(Catalog.GRID_ROWS))
    return Rect2(Vector2(floorf((size.x - board.x) * 0.5), MAP_TOP), board)

func region_at(at: Vector2) -> String:
    _layout()
    for id in _cell_rects:
        if (_cell_rects[id] as Rect2).has_point(at):
            return String(id)
    return ""

func _draw() -> void:
    _layout()
    var blink := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 180.0)
    if compact:
        _draw_minimap(blink)
    else:
        _draw_map(blink)

# --- The corner minimap -------------------------------------------------------

func _draw_minimap(blink: float) -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.92), true)
    for id in _cell_rects:
        var rect: Rect2 = _cell_rects[id]
        var here := String(id) == current_region
        draw_texture_rect_region(ICONS, rect, Rect2(Vector2(Catalog.GRID_CELL[id] as Vector2i) * Data.ICON, Data.ICON))
        if here or String(id) == hovered:
            draw_rect(rect.grow(1.0), Color(GREEN if here else ORANGE, 0.55 + 0.45 * blink if here else 1.0), false, 2.0)
        if int(_world_call("rgn_region_alerts", [String(id)], 0)) > 0:
            var badge := Rect2(rect.position + Vector2(rect.size.x - 6.0, -1.0), Vector2(7.0, 7.0))
            draw_rect(badge, Color.BLACK, true)
            draw_rect(badge.grow(-1.0), ORANGE, true)

# --- The full map ---------------------------------------------------------------

func _draw_map(blink: float) -> void:
    var font := ThemeDB.fallback_font
    var paper := map_rect()
    draw_style_box(_frame, Rect2(Vector2.ZERO, size))
    draw_string(font, Vector2(EDGE, 32.0), "WORLD MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ORANGE)
    var date_text := String(_world_call("rgn_date_text", [float(world.get("elapsed_campaign_days")) if is_instance_valid(world) else 0.0], ""))
    draw_string(font, Vector2(180.0, 30.0), "%s   •   click a region to travel   •   G / Esc to close" % date_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GREEN)

    var light := _daylight()
    var night: float = light["night"]
    var tint: Color = light["tint"]
    draw_texture_rect(DAY_MAP, paper, false, tint)
    _draw_traffic(paper, tint, night)
    if night > 0.0:
        draw_texture_rect(NIGHT_MAP, paper, false, Color(1.0, 1.0, 1.0, night))
    _draw_life(paper, tint, night)
    draw_rect(paper.grow(1.0), Color(GREEN, 0.45), false, 1.0)

    for id in _cell_rects:
        _draw_plate(font, String(id), _cell_rects[id])
    if hovered != "" and _cell_rects.has(hovered) and hovered != current_region:
        _draw_corners(_cell_rects[hovered], ORANGE)
    if _cell_rects.has(current_region):
        var home: Rect2 = _cell_rects[current_region]
        _draw_corners(home, Color(GREEN, 0.55 + 0.45 * blink))
        _draw_here(font, home, blink)
    _draw_foot(font)

## Night and dusk by the game clock, like HQ City's own light.
func _daylight() -> Dictionary:
    var player: Variant = world.get("player") if is_instance_valid(world) else null
    if not player is Dictionary or not (player as Dictionary).has("clock_day"):
        return {"night": 0.0, "tint": Color.WHITE}
    var t := float((player as Dictionary)["clock_day"])
    var speed: Variant = world.get("clock_speed")
    var pace := int(speed) if speed != null else GameClock.LIVE
    if pace == GameClock.PAUSE:
        pace = int(world.get("clock_resume_speed"))
    return {"night": GameClock.night(t, pace), "tint": GameClock.light(t, pace)}

## A name and what is going on there, on neon black.
func _draw_plate(font: Font, id: String, rect: Rect2) -> void:
    var region: Dictionary = Catalog.region(id)
    var lines := status_lines(String(_world_call("rgn_region_status", [id], "")))
    var font_size := text_size(lines)
    var step := 13.0 if lines.size() <= 2 else 11.0
    var plate := Rect2(rect.position + Vector2(floorf((rect.size.x - PLATE_WIDTH) * 0.5), Data.PLATE_Y * PX), Vector2(PLATE_WIDTH, 18.0 + step * float(lines.size())))
    var lit := id == hovered or id == current_region
    var edge: Color = ORANGE if id == hovered else (GREEN if lit else Color(region["accent"] as Color, 0.75))
    draw_rect(plate, Color(0.0, 0.0, 0.0, 0.90), true)
    draw_rect(plate, edge, false, 1.0)
    draw_rect(Rect2(plate.position, Vector2(4.0, plate.size.y)), region["accent"] as Color, true)
    var alerts := int(_world_call("rgn_region_alerts", [id], 0))
    var name_width := PLATE_WIDTH - 14.0 - (18.0 if alerts > 0 else 0.0)
    var title := String(region["name"])
    draw_string(font, plate.position + Vector2(10.0, 14.0), title, HORIZONTAL_ALIGNMENT_LEFT, name_width, _fit(font, title, name_width, 13), ORANGE)
    for i in range(lines.size()):
        draw_string(font, plate.position + Vector2(10.0, 15.0 + step * float(i + 1) - 1.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, PLATE_WIDTH - 12.0, font_size, GREEN)
    if alerts > 0:
        var badge := plate.position + Vector2(PLATE_WIDTH - 10.0, 2.0)
        draw_circle(badge, 10.0, Color.BLACK)
        draw_circle(badge, 8.5, ORANGE)
        draw_string(font, badge + Vector2(-10.0, 4.0), str(alerts), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, Color.BLACK)

static func _fit(font: Font, text: String, width: float, from_size: int) -> int:
    var font_size := from_size
    while font_size > 9 and _width(font, text, font_size) > width:
        font_size -= 1
    return font_size

## A status line in rows that fit a plate: one or two at size 11, or up to
## three smaller ones.
func status_lines(status: String) -> PackedStringArray:
    if not _wrapped.has(status):
        if _wrapped.size() > 200:
            _wrapped.clear()
        var rows := _wrap(status, 11)
        _wrapped[status] = rows if rows.size() <= 2 else _wrap(status, 10)
    return _wrapped[status]

static func text_size(lines: PackedStringArray) -> int:
    if lines.size() > 2:
        return 10
    for line in lines:
        if _width(ThemeDB.fallback_font, line, 11) > PLATE_WIDTH - 13.0:
            return 10
    return 11

## Breaks at the bullets, and inside a piece only when that piece alone is
## too long.
static func _wrap(status: String, font_size: int) -> PackedStringArray:
    var font := ThemeDB.fallback_font
    var width := PLATE_WIDTH - 13.0
    var out := PackedStringArray()
    var row := ""
    for piece in status.split(" • ", false):
        var longer := piece if row == "" else row + " • " + piece
        if _width(font, longer, font_size) <= width:
            row = longer
            continue
        if row != "":
            out.append(row)
        row = ""
        for word in piece.split(" ", false):
            var more := word if row == "" else row + " " + word
            if row != "" and _width(font, more, font_size) > width:
                out.append(row)
                row = word
            else:
                row = more
    if row != "":
        out.append(row)
    return out

static func _width(font: Font, text: String, font_size: int) -> float:
    return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

## Brackets round a region.
func _draw_corners(rect: Rect2, color: Color) -> void:
    var r := rect.grow(-1.0)
    var arm := 18.0
    for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
        var at: Vector2 = corner
        var way := Vector2(1.0 if at.x < r.get_center().x else -1.0, 1.0 if at.y < r.get_center().y else -1.0)
        draw_rect(Rect2(at, Vector2(arm * way.x, 3.0 * way.y)).abs(), color, true)
        draw_rect(Rect2(at, Vector2(3.0 * way.x, arm * way.y)).abs(), color, true)

func _draw_here(font: Font, rect: Rect2, blink: float) -> void:
    var chip := Rect2(rect.position + Vector2(rect.size.x * 0.5 - 46.0, 3.0 + roundf(blink * 2.0)), Vector2(92.0, 17.0))
    draw_rect(chip, Color(0.0, 0.0, 0.0, 0.92), true)
    draw_rect(chip, GREEN, false, 1.0)
    var tip := Vector2(chip.get_center().x, chip.end.y)
    draw_colored_polygon(PackedVector2Array([tip + Vector2(-5.0, 0.0), tip + Vector2(5.0, 0.0), tip + Vector2(0.0, 6.0)]), GREEN)
    draw_string(font, chip.position + Vector2(0.0, 12.5), "YOU ARE HERE", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 11, GREEN)

## Below the map: the region under the mouse (or your own) and the news.
func _draw_foot(font: Font) -> void:
    var height := size.y - FOOT_TOP - 12.0
    var about := Rect2(Vector2(EDGE, FOOT_TOP), Vector2(574.0, height))
    var news_box := Rect2(Vector2(about.end.x + 14.0, FOOT_TOP), Vector2(size.x - EDGE - about.end.x - 14.0, height))
    for box: Rect2 in [about, news_box]:
        draw_rect(box, Color(0.02, 0.06, 0.03, 1.0), true)
        draw_rect(box, Color(GREEN, 0.45), false, 1.0)
    var id := hovered if hovered != "" else current_region
    var region: Dictionary = Catalog.region(id)
    var pad := about.position + Vector2(14.0, 0.0)
    var width := about.size.x - 28.0
    draw_rect(Rect2(about.position, Vector2(4.0, about.size.y)), region["accent"] as Color, true)
    draw_string(font, pad + Vector2(0.0, 24.0), String(region["name"]), HORIZONTAL_ALIGNMENT_LEFT, width, 18, ORANGE)
    draw_string(font, pad + Vector2(0.0, 46.0), String(region["subtitle"]), HORIZONTAL_ALIGNMENT_LEFT, width, 14, GREEN)
    draw_multiline_string(font, pad + Vector2(0.0, 70.0), String(region.get("blurb", "")), HORIZONTAL_ALIGNMENT_LEFT, width, 13, 3, SOFT_GREEN)
    # What the region is good and bad at, and what is going on there.
    for i in range(2):
        var row := _edge_line(font, "rgn_region_good" if i == 0 else "rgn_region_bad", id, "GOOD: " if i == 0 else "WATCH OUT: ", width)
        draw_string(font, pad + Vector2(0.0, height - 48.0 + 18.0 * float(i)), row, HORIZONTAL_ALIGNMENT_LEFT, width, 12, GREEN if i == 0 else ORANGE)
    draw_string(font, pad + Vector2(0.0, height - 12.0), String(_world_call("rgn_region_status", [id], "")), HORIZONTAL_ALIGNMENT_LEFT, width, 12, SOFT_GREEN)

    var at := news_box.position + Vector2(14.0, 24.0)
    width = news_box.size.x - 28.0
    var next_label := String(_world_call("rgn_next_event_label", [], ""))
    draw_string(font, at, "NEXT EVENT: %s" % (next_label if next_label != "" else "none scheduled"), HORIZONTAL_ALIGNMENT_LEFT, width, 13, ORANGE)
    var news: Array = world.get("rgn_news") if is_instance_valid(world) else []
    for i in range(mini(5, news.size())):
        draw_string(font, at + Vector2(0.0, 26.0 + 23.0 * float(i)), String(news[i]), HORIZONTAL_ALIGNMENT_LEFT, width, 12, SOFT_GREEN)
    if news.is_empty():
        draw_multiline_string(font, at + Vector2(0.0, 26.0), "No news yet. Claim a Frontier site, order miners at the Supply Port, or sign partners on Partner Ridge.", HORIZONTAL_ALIGNMENT_LEFT, width, 12, 3, SOFT_GREEN)

## A region's strong or weak points: as many as fit on one line.
func _edge_line(font: Font, method: String, id: String, head: String, width: float) -> String:
    var row := ""
    for most in range(1, 8):
        var longer := head + String(_world_call(method, [id, most], ""))
        if longer == row or _width(font, longer, 12) > width:
            break
        row = longer
    return "" if row == head else row

# --- What moves on the map ------------------------------------------------------

func _bit(paper: Rect2, kind: String, frame: int, at: Vector2, tint: Color) -> void:
    if at.y < 0.0:
        return  # Steam leaves the map at its upper edge.
    var row: Array = Data.BITS[kind]
    var shape := Vector2(float(row[1]), float(row[2]))
    draw_texture_rect_region(BITS, Rect2(paper.position + at.floor() * PX, shape * PX), Rect2(Vector2(shape.x * float(frame), float(row[0])), shape), tint)

## Turbines turn, steam rises, the flares burn and the sea catches the sun.
func _draw_life(paper: Rect2, tint: Color, night: float) -> void:
    var now := float(Time.get_ticks_msec()) / 1000.0
    for i in range(Data.MOVING.size()):
        var piece: Array = Data.MOVING[i]
        var kind := String(piece[0])
        var at := Vector2(float(piece[1]), float(piece[2]))
        match kind:
            "blades":
                _bit(paper, kind, int(now * 7.0 + float(i) * 1.7) % 4, at - Vector2(8.0, 8.0), tint)
            "flame":
                # Fire is its own light.
                _bit(paper, kind, int(now * 8.0 + float(i)) % 4, at - Vector2(2.0, 7.0), Color.WHITE)
            _:
                var big := kind == "cloud"
                var shape := Vector2(float(Data.BITS[kind][1]), float(Data.BITS[kind][2]))
                for puff in range(3):
                    var age := fposmod(now * (0.22 if big else 0.4) + float(puff) / 3.0 + float(i) * 0.37, 1.0)
                    var rise := Vector2(age * age * (9.0 if big else 6.0), -age * (12.0 if big else 14.0))
                    _bit(paper, kind, int(age * 4.0), at + rise - Vector2(floorf(shape.x * 0.5), shape.y - 2.0), Color(tint, 1.0 - age * 0.4))
    for i in range(Data.GLINTS.size()):
        var shine := sin(now * 1.3 + float(i) * 2.1)
        if shine > 0.35:
            var spot: Array = Data.GLINTS[i]
            var long := 3.0 if shine > 0.75 else 2.0
            draw_rect(Rect2(paper.position + Vector2(float(spot[0]), float(spot[1])) * PX, Vector2(long, 1.0) * PX), Color(0.82, 0.94, 1.0, (shine - 0.2) * (0.8 - 0.55 * night)), true)

## Cars and trucks drive the roads from one side of the country to the other.
func _draw_traffic(paper: Rect2, tint: Color, night: float) -> void:
    var now := float(Time.get_ticks_msec()) / 1000.0
    var across: Array = Data.ACROSS.keys()
    var down: Array = Data.DOWN.keys()
    for i in range(TRAFFIC):
        var sideways := i % 3 != 2
        var lane: int = across[i % across.size()] if sideways else down[(i * 5) % down.size()]
        var bends: String = Data.ACROSS[lane] if sideways else Data.DOWN[lane]
        # The road starts and ends at the outermost crossings.
        var first := Data.ROAD.x if sideways else Data.ROAD.y
        var last := float(bends.length()) - (Data.CELL.x - Data.ROAD.x if sideways else Data.CELL.y - Data.ROAD.y)
        var forward := i % 2 == 0
        var pace := 5.0 + float((i * 7) % 5)
        var gone := fposmod(now * pace + float(i) * 97.0, last - first)
        var along := first + gone if forward else last - gone
        var off := float(bends.unicode_at(clampi(int(along), 0, bends.length() - 1)) - 48)
        var way := (0 if forward else 2) if sideways else (1 if forward else 3)
        # Right-hand traffic: rightbound cars keep south, southbound keep west.
        var at := Vector2(along, float(lane) + off + (2.0 if forward else 0.0)) if sideways \
            else Vector2(float(lane) + off - 3.0 + (0.0 if forward else 2.0), along)
        _bit(paper, "traffic", way * 4 + i % 4, at, tint)
        if night > 0.0:
            var ahead := [Vector2(5.0, 0.0), Vector2(0.0, 5.0), Vector2(-3.0, 0.0), Vector2(0.0, -3.0)][way] as Vector2
            draw_rect(Rect2(paper.position + (at.floor() + ahead) * PX, Vector2(3.0, 2.0) * PX if sideways else Vector2(2.0, 3.0) * PX), Color(1.0, 0.93, 0.70, 0.55 * night), true)

# --- Mouse ----------------------------------------------------------------------

func _get_tooltip(at_position: Vector2) -> String:
    if not compact:
        return ""
    var id := region_at(at_position)
    return tooltip_text if id == "" else "%s\n%s" % [String(Catalog.region(id)["name"]), tooltip_text]

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        hovered = region_at((event as InputEventMouseMotion).position)
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if compact or hovered != "" else Control.CURSOR_ARROW
        return
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
            accept_event()
            if compact:
                open_requested.emit()
                return
            var id := region_at(mb.position)
            if id != "":
                travel_requested.emit(id)
