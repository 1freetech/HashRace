extends Control

# v0.193 world map, drawn like a classic handheld town map: nine regions on
# a 3 x 3 grid (v0.195 filled the corners; the Westlands added nine
# more regions, so the grid is 6 x 3). compact = the always-on corner
# minimap; otherwise the full G-key map screen with region status, alerts,
# news and click-to-travel.

signal travel_requested(region_id: String)
signal open_requested

const Catalog = preload("res://scripts/region_catalog.gd")

var compact: bool = true
var world: Node = null
var current_region: String = "center"
var _cell_rects: Dictionary = {}

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    set_process(true)

func _process(_delta: float) -> void:
    if visible:
        queue_redraw()

func _world_call(method: String, args: Array = [], fallback: Variant = null) -> Variant:
    if is_instance_valid(world) and world.has_method(method):
        return world.callv(method, args)
    return fallback

func _layout() -> void:
    _cell_rects.clear()
    if compact:
        var cell := size / Vector2(float(Catalog.GRID_COLS), float(Catalog.GRID_ROWS))
        for id in Catalog.GRID_CELL:
            var g: Vector2i = Catalog.GRID_CELL[id]
            _cell_rects[id] = Rect2(Vector2(g) * cell + Vector2(2.0, 2.0), cell - Vector2(4.0, 4.0))
    else:
        # 3 rows x 140 + 2 gaps x 14 = 448 px, ending at y 506: clear of the
        # news box, which starts 170 px above the bottom (y 530 at 700 tall).
        # Six columns share the width.
        var cols := float(Catalog.GRID_COLS)
        var gap := Vector2(10.0, 14.0)
        var cell_size := Vector2(minf(290.0, floorf((size.x - 48.0 - gap.x * (cols - 1.0)) / cols)), 140.0)
        var origin := Vector2((size.x - (cell_size.x * cols + gap.x * (cols - 1.0))) * 0.5, 58.0)
        for id in Catalog.GRID_CELL:
            var g2: Vector2i = Catalog.GRID_CELL[id]
            _cell_rects[id] = Rect2(origin + Vector2(g2) * (cell_size + gap), cell_size)

func _draw() -> void:
    _layout()
    var font := ThemeDB.fallback_font
    var blink := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 180.0)
    if compact:
        draw_rect(Rect2(Vector2.ZERO, size), Color("061015d9"), true)
        draw_rect(Rect2(Vector2.ZERO, size), Color("28596b"), false, 2.0)
    else:
        draw_rect(Rect2(Vector2.ZERO, size), Color("061015f4"), true)
        draw_rect(Rect2(Vector2.ZERO, size), Color("64ff8c"), false, 3.0)
        draw_string(font, Vector2(24.0, 38.0), "WORLD MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("64ff8c"))
        var date_text := String(_world_call("rgn_date_text", [float(world.get("elapsed_campaign_days")) if is_instance_valid(world) else 0.0], ""))
        draw_string(font, Vector2(220.0, 36.0), "%s   •   click a region to travel   •   G / Esc to close" % date_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("b8dce5"))
    # Roads between neighbouring regions.
    for link in Catalog.LINKS:
        if _cell_rects.has(link[0]) and _cell_rects.has(link[1]):
            draw_line((_cell_rects[link[0]] as Rect2).get_center(), (_cell_rects[link[1]] as Rect2).get_center(), Color("3a4a52"), 6.0 if not compact else 3.0)
    for id in _cell_rects:
        var rect: Rect2 = _cell_rects[id]
        var region: Dictionary = Catalog.region(String(id))
        var accent: Color = region["accent"]
        var ground: Color = region["ground"]
        var alt: Color = region["ground_alt"]
        draw_rect(rect, ground, true)
        # A little terrain texture so each region reads differently.
        var step := 6.0 if compact else 14.0
        var y := rect.position.y + 2.0
        var row := 0
        while y < rect.end.y - 2.0:
            var x := rect.position.x + 2.0 + (step * 0.5 if row % 2 == 1 else 0.0)
            while x < rect.end.x - 2.0:
                draw_rect(Rect2(Vector2(x, y), Vector2(2.0, 2.0)), alt, true)
                x += step
            y += step
            row += 1
        var here := String(id) == current_region
        var border := accent if not here else Color(1.0, 1.0, 1.0, 0.4 + 0.6 * blink)
        draw_rect(rect, border, false, 2.0 if compact else (4.0 if here else 2.0))
        var alerts := int(_world_call("rgn_region_alerts", [String(id)], 0))
        if compact:
            var tag := "HQ" if String(id) == "center" else Catalog.neighbour_direction(String(id))
            draw_string(font, rect.position + Vector2(0.0, rect.size.y * 0.5 + 5.0), tag, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, Color.WHITE)
            if here:
                draw_circle(rect.get_center() + Vector2(0.0, rect.size.y * 0.28), 3.0, Color(1.0, 0.3, 0.3, blink))
            if alerts > 0:
                draw_circle(rect.position + Vector2(rect.size.x - 6.0, 6.0), 5.0, Color("ffcf72"))
        else:
            draw_rect(Rect2(rect.position, Vector2(rect.size.x, 30.0)), Color(0.0, 0.0, 0.0, 0.45), true)
            # Six columns are narrow: long names step down a size or two.
            var name_size := 16
            while name_size > 11 and font.get_string_size(String(region["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > rect.size.x - 20.0:
                name_size -= 1
            draw_string(font, rect.position + Vector2(10.0, 21.0), String(region["name"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, name_size, accent)
            draw_string(font, rect.position + Vector2(10.0, 50.0), String(region["subtitle"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 13, Color.WHITE)
            var status := String(_world_call("rgn_region_status", [String(id)], ""))
            draw_rect(Rect2(rect.position + Vector2(6.0, rect.size.y - 40.0), Vector2(rect.size.x - 12.0, 32.0)), Color(0.0, 0.0, 0.0, 0.55), true)
            draw_string(font, rect.position + Vector2(12.0, rect.size.y - 19.0), status, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 11, Color("dffaff"))
            if here:
                draw_string(font, rect.position + Vector2(10.0, 76.0), "YOU ARE HERE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.45, 0.45, 0.5 + 0.5 * blink))
            if alerts > 0:
                var badge := rect.position + Vector2(rect.size.x - 22.0, 15.0)
                draw_circle(badge, 12.0, Color("ffcf72"))
                draw_string(font, badge + Vector2(-12.0, 5.0), str(alerts), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 12, Color("061015"))
    if not compact:
        var news_top := size.y - 170.0
        draw_rect(Rect2(Vector2(24.0, news_top), Vector2(size.x - 48.0, 150.0)), Color("0b1b22"), true)
        var next_label := String(_world_call("rgn_next_event_label", [], ""))
        draw_string(font, Vector2(36.0, news_top + 22.0), "NEXT EVENT: %s" % (next_label if next_label != "" else "none scheduled"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 72.0, 13, Color("ffcf72"))
        var news: Array = world.get("rgn_news") if is_instance_valid(world) else []
        var line_y := news_top + 46.0
        for i in range(mini(5, news.size())):
            draw_string(font, Vector2(36.0, line_y), String(news[i]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 72.0, 12, Color("b8dce5"))
            line_y += 21.0
        if news.is_empty():
            draw_string(font, Vector2(36.0, line_y), "No news yet. Claim a Frontier site, order miners at the Supply Port, or sign partners on Partner Ridge.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 72.0, 12, Color("b8dce5"))

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
            accept_event()
            if compact:
                open_requested.emit()
                return
            _layout()
            for id in _cell_rects:
                if (_cell_rects[id] as Rect2).has_point(mb.position):
                    travel_requested.emit(String(id))
                    return
