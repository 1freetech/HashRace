extends RefCounted
## v0.218 Pictures for the shop catalog (shop_catalog.gd).
##
## Items that already have campus art (the 128-px atlas sheets, the energy
## master atlas and the single PNGs) are shown with that art, scaled to the
## card. Items without art, and every ASIC model, get a detailed vector
## illustration drawn here on a 240 x 170 design canvas fitted to the card.
## Vehicles are drawn by shop_catalog.gd itself (VehicleArt sets its own
## transform, so it needs a scaled node).

const EnergyVisuals = preload("res://systems/energy_visual_catalog.gd")
const Hall = preload("res://scripts/modular_mining_hall.gd")
const FishingArt = preload("res://scripts/fishing_art.gd")

const DESIGN := Vector2(240.0, 170.0)

## Item id -> [art script, facing]: the campus atlas sheets.
const SHEET_ART := {
    "dry_cooler": ["res://scripts/dry_cooler_art.gd", 2],
    "hydro_loop": ["res://scripts/hydro_loop_art.gd", 2],
    "electrical_substation": ["res://scripts/electrical_substation_art.gd", 0],
    "backup_gen": ["res://scripts/backup_generator_art.gd", 2],
    "fuel_tank": ["res://scripts/fuel_tank_art.gd", 0],
    "kva_transformer": ["res://scripts/kva_transformer_art.gd", 0],
    "lpg_generator": ["res://scripts/lpg_generator_art.gd", 0],
    "methane_generator": ["res://scripts/methane_generator_art.gd", 2],
    "coal_plant": ["res://scripts/coal_plant_art.gd", 0],
    "ai_rack_system": ["res://scripts/ai_operations_rack_art.gd", 0],
    "geothermal_generator": ["res://scripts/geothermal_plant.gd", 0],
    "oil_field": ["res://scripts/oil_pumpjack.gd", 2],
}
## Item id -> a single picture.
const PNG_ART := {
    "battery": "res://art/energy/battery_storage.png",
    "diesel_generator": "res://art/energy/diesel_generator.png",
    "hydrogen_fuel_cell": "res://art/energy/hydrogen_fuel_cell.png",
    "solar_array": "res://art/energy/solar_array_overview.png",
    "container": "res://art/buildings/c01_mining_container.png",
    "switchgear": "res://art/props/site_props/mv_equipment.png",
}
## Item id -> energy master atlas id.
const ENERGY_ART := {"gas_turbine": "gas_turbine", "hydro_turbine": "hydro_turbine", "nuclear_smr": "nuclear_smr"}

const RobotArt = preload("res://scripts/robot_art.gd")

## Art ids drawn here.
const DRAWN := ["asic_air", "asic_hydro", "asic_immersion", "microturbine", "immersion_tank", "pump_skid",
    "transformer_1mw", "transformer_5mw", "fire_system", "warehouse", "core_switch", "fiber", "monitoring",
    "repair_lab", "spares", "thermal_camera", "semi_deal", "security", "wind_farm", "pdu",
    "land_site", "land_lot", "landmark", "company", "pool", "robot"]

## Chassis colours by maker: [body, accent].
const MAKER_COLORS := {
    "Bitmain": [Color("a3aab1"), Color("f0b429")],
    "MicroBT": [Color("c5cbd1"), Color("2f7fd8")],
    "Canaan": [Color("e6e9ec"), Color("1aa0c8")],
    "Projected": [Color("5a636c"), Color("64ff8c")],
}

static var _cache := {}

## [texture, source rect] for an item with campus art, or [] for one drawn here.
static func texture_for(art: String) -> Array:
    if _cache.has(art):
        return _cache[art]
    var out: Array = []
    if SHEET_ART.has(art):
        var spec: Array = SHEET_ART[art]
        var script: GDScript = load(String(spec[0]))
        var tex: Texture2D = script.call("texture", int(spec[1])) if script != null else null
        if tex != null:
            out = [tex, Rect2(Vector2.ZERO, tex.get_size())]
    elif PNG_ART.has(art) and ResourceLoader.exists(String(PNG_ART[art])):
        var tex := load(String(PNG_ART[art])) as Texture2D
        if tex != null:
            out = [tex, Rect2(Vector2.ZERO, tex.get_size())]
    elif ENERGY_ART.has(art):
        var tex := EnergyVisuals.master_texture()
        if tex != null:
            out = [tex, EnergyVisuals.source_region(String(ENERGY_ART[art]), "down")]
    elif art.begins_with("rod_"):
        out = [FishingArt.TACKLE_TEX, FishingArt.tackle_region(art.trim_prefix("rod_"))]
    elif art == "modular_dc":
        var tex := Hall.atlas()
        if tex != null:
            out = [tex, Hall.frame(1)]
    _cache[art] = out
    return out

## True when the art id has a picture: campus art or a drawing.
static func has_art(art: String) -> bool:
    return not texture_for(art).is_empty() or art in DRAWN

## Draws the item's picture fitted to `rect`. t animates fans, blades and lights.
static func draw_item(c: CanvasItem, rect: Rect2, entry: Dictionary, t: float = 0.0) -> void:
    var art := String(entry.get("art", entry.get("id", "")))
    var tex := texture_for(art)
    if not tex.is_empty():
        _draw_texture(c, rect, tex[0], tex[1])
        return
    var s := minf(rect.size.x / DESIGN.x, rect.size.y / DESIGN.y)
    var origin := rect.position + (rect.size - DESIGN * s) * 0.5
    c.draw_set_transform(origin, 0.0, Vector2(s, s))
    match art:
        "asic_air": _asic_air(c, entry, t)
        "asic_hydro": _asic_hydro(c, entry, t)
        "asic_immersion": _asic_immersion(c, entry, t)
        "microturbine": _microturbine(c, t)
        "immersion_tank": _immersion_tank(c, t)
        "pump_skid": _pump_skid(c, t)
        "transformer_1mw": _transformer_pad(c)
        "transformer_5mw": _transformer_big(c, t)
        "fire_system": _fire_system(c, t)
        "warehouse": _warehouse(c, t)
        "core_switch": _core_switch(c, t)
        "fiber": _fiber(c, t)
        "monitoring": _monitoring(c, t)
        "repair_lab": _repair_lab(c, t)
        "spares": _spares(c)
        "thermal_camera": _thermal_camera(c, t)
        "semi_deal": _semi_deal(c, t)
        "security": _security(c, t)
        "wind_farm": _wind_farm(c, t)
        "pdu": _pdu(c, t)
        "land_site": _land_site(c, entry, t)
        "land_lot": _land_lot(c, entry, t)
        "landmark": _landmark(c, entry, t)
        "company": _company(c, entry, t)
        "pool": _pool(c, entry, t)
        "robot": RobotArt.draw_shop(c, String(entry.get("model", "")), t)
        _: _crate_fallback(c)
    if entry.has("condition") and art.begins_with("asic_"):
        _wear(c, float(entry["condition"]))
    c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_texture(c: CanvasItem, rect: Rect2, tex: Texture2D, src: Rect2) -> void:
    var s := minf(rect.size.x / src.size.x, rect.size.y / src.size.y) * 0.94
    # Whole steps keep pixel art crisp once it is blown up.
    if s >= 2.0:
        s = floorf(s)
    var size := src.size * s
    var pos := rect.position + Vector2((rect.size.x - size.x) * 0.5, rect.size.y - size.y - rect.size.y * 0.03)
    _ellipse(c, Vector2(rect.position.x + rect.size.x * 0.5, pos.y + size.y - size.y * 0.04), size.x * 0.42, maxf(3.0, size.y * 0.05), Color(0, 0, 0, 0.3))
    c.draw_texture_rect_region(tex, Rect2(pos.round(), size), src)

# ---------------------------------------------------------------- helpers

static func _ellipse(c: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
    var pts := PackedVector2Array()
    for i in range(28):
        var a := TAU * float(i) / 28.0
        pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
    c.draw_colored_polygon(pts, col)

static func _shadow(c: CanvasItem, cx: float, y: float, rx: float) -> void:
    _ellipse(c, Vector2(cx, y), rx, 7.0, Color(0, 0, 0, 0.34))

## A box seen from the front, its top and right side going back by `d`
## (up and right: d.x > 0, d.y < 0).
static func _block(c: CanvasItem, x: float, y: float, w: float, h: float, d: Vector2, col: Color) -> void:
    var top := PackedVector2Array([Vector2(x, y), Vector2(x + d.x, y + d.y), Vector2(x + w + d.x, y + d.y), Vector2(x + w, y)])
    var side := PackedVector2Array([Vector2(x + w, y), Vector2(x + w + d.x, y + d.y), Vector2(x + w + d.x, y + h + d.y), Vector2(x + w, y + h)])
    c.draw_colored_polygon(top, col.lightened(0.22))
    c.draw_colored_polygon(side, col.darkened(0.3))
    c.draw_rect(Rect2(x, y, w, h), col)
    c.draw_rect(Rect2(x, y, w, h * 0.16), Color(1, 1, 1, 0.08))
    c.draw_rect(Rect2(x, y + h * 0.72, w, h * 0.28), Color(0, 0, 0, 0.12))
    var ol := col.darkened(0.62)
    c.draw_polyline(PackedVector2Array([Vector2(x, y + h), Vector2(x, y), Vector2(x + d.x, y + d.y), Vector2(x + w + d.x, y + d.y),
        Vector2(x + w + d.x, y + h + d.y), Vector2(x + w, y + h), Vector2(x, y + h)]), ol, 1.2)
    c.draw_line(Vector2(x + w, y), Vector2(x + w, y + h), ol, 1.0)
    c.draw_line(Vector2(x + w, y), Vector2(x + w + d.x, y + d.y), ol, 1.0)

## A point on a block's top face: u across the front, v back into the depth.
static func _top_pt(x: float, y: float, w: float, d: Vector2, u: float, v: float) -> Vector2:
    return Vector2(x + u * w + v * d.x, y + v * d.y)

## A point on a block's right side face: v back into the depth, h down.
static func _side_pt(x: float, y: float, w: float, d: Vector2, v: float, dy: float) -> Vector2:
    return Vector2(x + w + v * d.x, y + v * d.y + dy)

static func _vents(c: CanvasItem, r: Rect2, n: int, col: Color) -> void:
    var step := r.size.y / float(n)
    for i in range(n):
        var y := r.position.y + (float(i) + 0.5) * step
        c.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), col, maxf(1.0, step * 0.45))
        c.draw_line(Vector2(r.position.x, y + step * 0.3), Vector2(r.end.x, y + step * 0.3), Color(1, 1, 1, 0.08), 0.8)

static func _led(c: CanvasItem, p: Vector2, col: Color, on: bool = true) -> void:
    if on:
        c.draw_circle(p, 3.0, Color(col, 0.22))
        c.draw_circle(p, 1.5, col)
    else:
        c.draw_circle(p, 1.5, col.darkened(0.7))

static func _text(c: CanvasItem, p: Vector2, s: String, size: int, col: Color) -> void:
    c.draw_string(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

static func _hazard(c: CanvasItem, r: Rect2) -> void:
    c.draw_rect(r, Color("f2c230"))
    var rp := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
    var x := r.position.x - r.size.y
    while x < r.end.x:
        var para := PackedVector2Array([Vector2(x, r.end.y), Vector2(x + r.size.y, r.position.y), Vector2(x + r.size.y + 4.0, r.position.y), Vector2(x + 4.0, r.end.y)])
        for piece in Geometry2D.intersect_polygons(para, rp):
            c.draw_colored_polygon(piece, Color("1f1f1f"))
        x += 8.0

static func _pipe(c: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
    c.draw_polyline(pts, col.darkened(0.5), w + 2.0)
    c.draw_polyline(pts, col, w)
    var hi := PackedVector2Array()
    for p in pts:
        hi.append(p + Vector2(0, -w * 0.25))
    c.draw_polyline(hi, col.lightened(0.4), maxf(0.8, w * 0.28))

## A cylinder standing up: x, y = top-left of the body.
static func _cyl_v(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
    var strips := 8
    for i in range(strips):
        var k := float(i) / float(strips - 1)
        var shade := col.lightened(0.28 * (1.0 - absf(k - 0.32) * 2.2)) if k < 0.5 else col.darkened(0.35 * (k - 0.32))
        c.draw_rect(Rect2(x + w * float(i) / float(strips), y, w / float(strips) + 0.6, h), shade)
    _ellipse(c, Vector2(x + w * 0.5, y + h), w * 0.5, w * 0.16, col.darkened(0.35))
    c.draw_rect(Rect2(x, y, w, h), col.darkened(0.6), false, 1.0)
    _ellipse(c, Vector2(x + w * 0.5, y), w * 0.5, w * 0.16, col.lightened(0.3))

## A cylinder lying down: x, y = top-left of the body.
static func _cyl_h(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
    var strips := 8
    for i in range(strips):
        var k := float(i) / float(strips - 1)
        var shade := col.lightened(0.3 * (1.0 - k * 2.0)) if k < 0.5 else col.darkened(0.4 * (k - 0.5))
        c.draw_rect(Rect2(x, y + h * float(i) / float(strips), w, h / float(strips) + 0.6), shade)
    c.draw_rect(Rect2(x, y, w, h), col.darkened(0.6), false, 1.0)
    _ellipse(c, Vector2(x + w, y + h * 0.5), h * 0.18, h * 0.5, col.darkened(0.15))

static func _fan(c: CanvasItem, center: Vector2, r: float, t: float, frame: Color) -> void:
    c.draw_rect(Rect2(center - Vector2(r + 3.0, r + 3.0), Vector2(r + 3.0, r + 3.0) * 2.0), frame.darkened(0.25))
    c.draw_rect(Rect2(center - Vector2(r + 3.0, r + 3.0), Vector2(r + 3.0, r + 3.0) * 2.0), frame.darkened(0.6), false, 1.0)
    c.draw_circle(center, r + 1.0, Color("0f1113"))
    for i in range(7):
        var a := t * 11.0 + TAU * float(i) / 7.0
        var blade := PackedVector2Array([
            center + Vector2.from_angle(a - 0.15) * r * 0.26,
            center + Vector2.from_angle(a + 0.2) * r * 0.93,
            center + Vector2.from_angle(a + 0.62) * r * 0.9,
            center + Vector2.from_angle(a + 0.38) * r * 0.26,
        ])
        c.draw_colored_polygon(blade, Color("3d444b") if i % 2 == 0 else Color("353b41"))
    c.draw_arc(center, r * 0.62, 0.0, TAU, 32, Color(0.75, 0.8, 0.85, 0.3), 0.8)
    c.draw_arc(center, r * 0.95, 0.0, TAU, 32, Color(0.75, 0.8, 0.85, 0.3), 0.8)
    for k in range(4):
        var a := PI * 0.25 + PI * 0.5 * float(k)
        c.draw_line(center, center + Vector2.from_angle(a) * r, Color(0.75, 0.8, 0.85, 0.35), 0.9)
        c.draw_circle(center + Vector2(cos(a), sin(a)).sign() * (r + 0.5), 1.3, frame.lightened(0.3))
    c.draw_circle(center, r * 0.27, Color("23272c"))
    c.draw_circle(center, r * 0.13, Color("8c949b"))

static func _handwheel(c: CanvasItem, p: Vector2, r: float) -> void:
    c.draw_arc(p, r, 0.0, TAU, 20, Color("c8302a"), 2.0)
    for k in range(3):
        c.draw_line(p, p + Vector2.from_angle(TAU * float(k) / 3.0) * r, Color("c8302a"), 1.4)
    c.draw_circle(p, 1.6, Color("5a1210"))

static func _gauge(c: CanvasItem, p: Vector2, r: float, t: float) -> void:
    c.draw_circle(p, r + 1.0, Color("2b2f33"))
    c.draw_circle(p, r, Color("eef1f3"))
    c.draw_arc(p, r * 0.75, PI * 0.8, PI * 1.6, 8, Color("2fae5a"), 1.0)
    c.draw_arc(p, r * 0.75, PI * 1.6, PI * 2.2, 8, Color("d8402e"), 1.0)
    var a := PI * 1.35 + sin(t * 1.3) * 0.15
    c.draw_line(p, p + Vector2.from_angle(a) * r * 0.8, Color("1a1a1a"), 1.0)

static func _maker_colors(entry: Dictionary) -> Array:
    return MAKER_COLORS.get(String(entry.get("maker", "")), [Color("8f979e"), Color("64ff8c")])

static func _label_plate(c: CanvasItem, r: Rect2, title: String, sub: String, accent: Color) -> void:
    c.draw_rect(r, Color("16191c"))
    c.draw_rect(Rect2(r.position, Vector2(3.0, r.size.y)), accent)
    _text(c, r.position + Vector2(6.0, r.size.y * 0.5 + 1.0), title, 8, Color("eef1f3"))
    if sub != "":
        _text(c, r.position + Vector2(6.0, r.size.y - 2.0), sub, 6, accent)

# ---------------------------------------------------------------- miners

static func _asic_air(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var cols := _maker_colors(entry)
    var body: Color = cols[0]
    var accent: Color = cols[1]
    var d := Vector2(34.0, -20.0)
    _shadow(c, 124.0, 150.0, 100.0)
    _block(c, 34.0, 66.0, 148.0, 80.0, d, body)
    # Hashboard edges and heat-sink fins along the side.
    for i in range(14):
        var v := (float(i) + 0.5) / 14.0
        c.draw_line(_side_pt(34.0, 66.0, 148.0, d, v, 6.0), _side_pt(34.0, 66.0, 148.0, d, v, 74.0), body.darkened(0.5), 1.0)
    for row in range(3):
        c.draw_line(_side_pt(34.0, 66.0, 148.0, d, 0.05, 20.0 + 20.0 * row), _side_pt(34.0, 66.0, 148.0, d, 0.95, 20.0 + 20.0 * row), Color("2f8f4c"), 1.6)
    # The two front fans of a dual-fan face.
    _fan(c, Vector2(73.0, 106.0), 29.0, t, body)
    _fan(c, Vector2(143.0, 106.0), 29.0, t, body)
    # Power supply bolted on top, its cord looping down the side.
    var px := 58.0
    var py := 58.0
    _block(c, px, py, 96.0, 10.0, Vector2(14.0, -8.0), Color("2f3439"))
    for i in range(9):
        c.draw_line(Vector2(px + 6.0 + i * 9.5, py + 2.0), Vector2(px + 6.0 + i * 9.5, py + 8.0), Color("15181b"), 2.0)
    _text(c, Vector2(px + 4.0, py - 2.0), String(entry.get("maker", "")).to_upper(), 7, accent)
    _pipe(c, PackedVector2Array([Vector2(px + 108.0, py), Vector2(196.0, 52.0), Vector2(212.0, 70.0), Vector2(214.0, 130.0), Vector2(226.0, 146.0)]), 2.0, Color("1d2024"))
    # Status lights and the network port.
    _led(c, Vector2(42.0, 140.0), Color("3dff7a"), fmod(t, 1.2) < 0.9)
    _led(c, Vector2(49.0, 140.0), Color("ff4d4d"), false)
    c.draw_rect(Rect2(160.0, 136.0, 10.0, 7.0), Color("1a1d20"))
    c.draw_rect(Rect2(161.5, 137.5, 7.0, 3.0), Color("c9a227"))
    # Model sticker on the top.
    var p0 := _top_pt(34.0, 66.0, 148.0, d, 0.12, 0.25)
    c.draw_rect(Rect2(p0 + Vector2(-2.0, -4.0), Vector2(30.0, 7.0)), Color("f5f5f0"))
    c.draw_rect(Rect2(p0 + Vector2(1.0, -2.0), Vector2(16.0, 3.0)), Color("27313a"))

static func _asic_hydro(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var cols := _maker_colors(entry)
    var body: Color = cols[0]
    var accent: Color = cols[1]
    var d := Vector2(28.0, -16.0)
    _shadow(c, 118.0, 150.0, 104.0)
    # Rack rails either side.
    c.draw_rect(Rect2(12.0, 40.0, 8.0, 108.0), Color("2a2e33"))
    c.draw_rect(Rect2(186.0, 40.0, 8.0, 108.0), Color("2a2e33"))
    for i in range(12):
        c.draw_rect(Rect2(14.0, 44.0 + i * 8.5, 4.0, 3.0), Color("101214"))
        c.draw_rect(Rect2(188.0, 44.0 + i * 8.5, 4.0, 3.0), Color("101214"))
    for slot in range(2):
        var y := 58.0 + 46.0 * slot
        _block(c, 20.0, y, 166.0, 38.0, d, body if slot == 1 else body.darkened(0.12))
        # Perforated faceplate.
        for gx in range(22):
            for gy in range(4):
                c.draw_circle(Vector2(46.0 + gx * 5.2, y + 9.0 + gy * 6.5), 1.0, body.darkened(0.55))
        # Handles.
        c.draw_rect(Rect2(24.0, y + 6.0, 6.0, 26.0), body.darkened(0.4))
        c.draw_rect(Rect2(176.0, y + 6.0, 6.0, 26.0), body.darkened(0.4))
        c.draw_rect(Rect2(150.0, y + 7.0, 20.0, 9.0), Color("16191c"))
        c.draw_rect(Rect2(150.0, y + 7.0, 3.0, 9.0), accent)
        _led(c, Vector2(156.0, y + 26.0), Color("3dff7a"), fmod(t + slot * 0.4, 1.1) < 0.8)
        _led(c, Vector2(162.0, y + 26.0), Color("ffb02e"), fmod(t * 2.0 + slot, 3.0) < 0.3)
        c.draw_rect(Rect2(165.0, y + 22.0, 8.0, 6.0), Color("1a1d20"))
        # Water quick-connects on the side face: cold in, warm out.
        var pin := _side_pt(20.0, y, 166.0, d, 0.35, 14.0)
        var pout := _side_pt(20.0, y, 166.0, d, 0.7, 14.0)
        c.draw_circle(pin, 4.0, Color("1f5fbf"))
        c.draw_circle(pin, 2.0, Color("9cc7ff"))
        c.draw_circle(pout, 4.0, Color("c0392b"))
        c.draw_circle(pout, 2.0, Color("ffb3a8"))
        _pipe(c, PackedVector2Array([pin, pin + Vector2(10.0, 4.0), Vector2(226.0, y + 34.0), Vector2(230.0, 150.0)]), 3.0, Color("2b6fd6"))
        _pipe(c, PackedVector2Array([pout, pout + Vector2(8.0, 6.0), Vector2(234.0, y + 30.0), Vector2(238.0, 150.0)]), 3.0, Color("c8402e"))
    _text(c, Vector2(48.0, 52.0), String(entry.get("maker", "")).to_upper() + "  HYDRO", 8, accent)
    # Coolant flow ticks moving along the supply line.
    var k := fmod(t * 0.6, 1.0)
    c.draw_circle(Vector2(226.0, 98.0).lerp(Vector2(230.0, 150.0), k), 1.4, Color("cfe6ff"))

static func _asic_immersion(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var cols := _maker_colors(entry)
    var body: Color = cols[0]
    var accent: Color = cols[1]
    _shadow(c, 120.0, 152.0, 108.0)
    # Cut-away tank: back wall, fluid, the miner, front glass.
    c.draw_rect(Rect2(16.0, 34.0, 208.0, 116.0), Color("1b2a33"))
    c.draw_rect(Rect2(16.0, 34.0, 208.0, 116.0), Color("0d1418"), false, 2.0)
    var d := Vector2(30.0, -18.0)
    _block(c, 44.0, 78.0, 132.0, 60.0, d, body.darkened(0.15))
    # No fans: open heat-sink fins across the top and face.
    for i in range(26):
        var u := (float(i) + 0.5) / 26.0
        c.draw_line(_top_pt(44.0, 78.0, 132.0, d, u, 0.05), _top_pt(44.0, 78.0, 132.0, d, u, 0.95), body.darkened(0.55), 1.4)
    for i in range(18):
        var x := 50.0 + i * 7.0
        c.draw_line(Vector2(x, 84.0), Vector2(x, 132.0), body.darkened(0.42), 1.6)
    c.draw_rect(Rect2(58.0, 120.0, 46.0, 12.0), Color("16191c"))
    c.draw_rect(Rect2(58.0, 120.0, 3.0, 12.0), accent)
    _text(c, Vector2(64.0, 129.0), String(entry.get("maker", "")).to_upper(), 7, Color("eef1f3"))
    _led(c, Vector2(166.0, 126.0), Color("3dff7a"), fmod(t, 1.0) < 0.75)
    # Dielectric fluid up to the line, with a light ripple and rising bubbles.
    var level := 56.0 + sin(t * 1.6) * 1.2
    c.draw_rect(Rect2(18.0, level, 204.0, 150.0 - level), Color(0.25, 0.75, 0.95, 0.26))
    var wave := PackedVector2Array()
    for i in range(41):
        var x := 18.0 + i * 5.1
        wave.append(Vector2(x, level + sin(x * 0.12 + t * 3.0) * 1.1))
    c.draw_polyline(wave, Color(0.7, 0.95, 1.0, 0.75), 1.3)
    for b in range(9):
        var bx := 60.0 + fmod(b * 37.0, 120.0)
        var by := 140.0 - fmod(t * 22.0 + b * 19.0, 140.0 - level)
        c.draw_arc(Vector2(bx + sin(t * 2.0 + b) * 2.0, by), 1.6 + float(b % 3) * 0.5, 0.0, TAU, 10, Color(0.85, 0.97, 1.0, 0.7), 0.8)
    # Glass front and the tank rim.
    c.draw_rect(Rect2(16.0, 34.0, 208.0, 116.0), Color(1, 1, 1, 0.05))
    c.draw_line(Vector2(30.0, 40.0), Vector2(60.0, 146.0), Color(1, 1, 1, 0.1), 6.0)
    c.draw_rect(Rect2(12.0, 30.0, 216.0, 6.0), Color("38464f"))
    _pipe(c, PackedVector2Array([Vector2(224.0, 70.0), Vector2(236.0, 70.0), Vector2(236.0, 150.0)]), 3.0, Color("2b6fd6"))

# ---------------------------------------------------------------- energy, power, cooling

static func _microturbine(c: CanvasItem, t: float) -> void:
    _shadow(c, 124.0, 150.0, 108.0)
    _block(c, 16.0, 130.0, 196.0, 14.0, Vector2(18.0, -10.0), Color("3b3f44"))
    _hazard(c, Rect2(16.0, 140.0, 196.0, 4.0))
    _block(c, 26.0, 62.0, 150.0, 68.0, Vector2(18.0, -10.0), Color("d9dde1"))
    # Louvred intake panels and the access doors.
    for p in range(3):
        _vents(c, Rect2(34.0 + p * 48.0, 72.0, 38.0, 30.0), 8, Color("8a9298"))
        c.draw_rect(Rect2(32.0 + p * 48.0, 70.0, 42.0, 54.0), Color("9aa2a8"), false, 1.0)
        c.draw_rect(Rect2(66.0 + p * 48.0, 108.0, 4.0, 8.0), Color("4a5157"))
    # Exhaust stack with heat shimmer.
    _cyl_v(c, 140.0, 22.0, 18.0, 36.0, Color("6d757c"))
    for i in range(3):
        var y := 18.0 - fmod(t * 14.0 + i * 6.0, 18.0)
        c.draw_arc(Vector2(149.0 + sin(t * 3.0 + i) * 3.0, y), 4.0, PI, TAU, 8, Color(1, 1, 1, 0.18), 1.2)
    # Control cabinet with a running display.
    _block(c, 178.0, 78.0, 32.0, 52.0, Vector2(10.0, -6.0), Color("2f353b"))
    c.draw_rect(Rect2(182.0, 84.0, 24.0, 14.0), Color("0c1a12"))
    for i in range(5):
        var h := 4.0 + 6.0 * absf(sin(t * 1.7 + i))
        c.draw_rect(Rect2(184.0 + i * 4.5, 96.0 - h, 3.0, h), Color("3dff7a"))
    _led(c, Vector2(186.0, 106.0), Color("3dff7a"))
    _led(c, Vector2(193.0, 106.0), Color("ffb02e"), fmod(t, 2.0) < 0.4)
    _text(c, Vector2(34.0, 120.0), "MT-4000  MICROTURBINE", 7, Color("3a4248"))
    _pipe(c, PackedVector2Array([Vector2(4.0, 126.0), Vector2(26.0, 126.0)]), 4.0, Color("e0b12a"))

static func _immersion_tank(c: CanvasItem, t: float) -> void:
    var x := 30.0
    var y := 76.0
    var w := 140.0
    var d := Vector2(44.0, -30.0)
    _shadow(c, 120.0, 150.0, 104.0)
    _block(c, x, y, w, 70.0, d, Color("2f4554"))
    # Fluid surface with the tops of submerged miners.
    var top := PackedVector2Array([_top_pt(x, y, w, d, 0.04, 0.08), _top_pt(x, y, w, d, 0.96, 0.08), _top_pt(x, y, w, d, 0.96, 0.92), _top_pt(x, y, w, d, 0.04, 0.92)])
    c.draw_colored_polygon(top, Color("1d3c4a"))
    for col in range(8):
        for row in range(2):
            var u0 := 0.08 + col * 0.11
            var v0 := 0.16 + row * 0.4
            var slot := PackedVector2Array([_top_pt(x, y, w, d, u0, v0), _top_pt(x, y, w, d, u0 + 0.07, v0), _top_pt(x, y, w, d, u0 + 0.07, v0 + 0.3), _top_pt(x, y, w, d, u0, v0 + 0.3)])
            c.draw_colored_polygon(slot, Color("586470"))
    c.draw_colored_polygon(top, Color(0.3, 0.8, 1.0, 0.28))
    for i in range(6):
        var p := _top_pt(x, y, w, d, 0.1 + fmod(i * 0.17 + t * 0.03, 0.8), 0.2 + fmod(i * 0.31, 0.6))
        c.draw_arc(p, 1.5 + fmod(t * 2.0 + i, 2.0), 0.0, TAU, 10, Color(0.85, 0.97, 1.0, 0.5), 0.7)
    # The lid hinged open at the back.
    var b0 := _top_pt(x, y, w, d, 0.0, 1.0)
    var b1 := _top_pt(x, y, w, d, 1.0, 1.0)
    var lid := PackedVector2Array([b0, b1, b1 + Vector2(10.0, -34.0), b0 + Vector2(10.0, -34.0)])
    c.draw_colored_polygon(lid, Color("3d5868"))
    c.draw_polyline(PackedVector2Array([b0, b0 + Vector2(10.0, -34.0), b1 + Vector2(10.0, -34.0), b1]), Color("13202a"), 1.2)
    c.draw_line(b0 + Vector2(5.0, -17.0), b1 + Vector2(5.0, -17.0), Color(1, 1, 1, 0.1), 3.0)
    # Front: level gauge, label and the coolant lines to the CDU.
    c.draw_rect(Rect2(x + 10.0, y + 12.0, 8.0, 44.0), Color("0e171c"))
    c.draw_rect(Rect2(x + 11.0, y + 22.0, 6.0, 33.0), Color("4fc3f7"))
    _text(c, Vector2(x + 26.0, y + 24.0), "IMMERSION", 9, Color("cfe6f2"))
    _text(c, Vector2(x + 26.0, y + 34.0), "800 kW DIELECTRIC", 6, Color("8fb3c4"))
    _hazard(c, Rect2(x, y + 64.0, w, 6.0))
    _block(c, 190.0, 104.0, 30.0, 42.0, Vector2(10.0, -6.0), Color("40505c"))
    _gauge(c, Vector2(205.0, 116.0), 6.0, t)
    _pipe(c, PackedVector2Array([Vector2(x + w, y + 20.0), Vector2(188.0, y + 20.0), Vector2(196.0, 104.0)]), 3.0, Color("2b6fd6"))
    _pipe(c, PackedVector2Array([Vector2(x + w, y + 36.0), Vector2(180.0, y + 36.0), Vector2(180.0, 128.0), Vector2(190.0, 128.0)]), 3.0, Color("c8402e"))

static func _pump_skid(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 150.0, 108.0)
    _block(c, 14.0, 132.0, 200.0, 12.0, Vector2(16.0, -10.0), Color("e0b12a"))
    # Suction and discharge headers behind the pumps.
    _pipe(c, PackedVector2Array([Vector2(8.0, 58.0), Vector2(232.0, 58.0)]), 11.0, Color("2a63b8"))
    _pipe(c, PackedVector2Array([Vector2(8.0, 82.0), Vector2(232.0, 82.0)]), 9.0, Color("2a63b8"))
    for p in range(2):
        var bx := 30.0 + p * 98.0
        # Riser with a valve.
        _pipe(c, PackedVector2Array([Vector2(bx + 66.0, 104.0), Vector2(bx + 66.0, 58.0)]), 6.0, Color("2a63b8"))
        _handwheel(c, Vector2(bx + 66.0, 72.0), 6.0)
        # Motor, guard and volute.
        _cyl_h(c, bx, 102.0, 44.0, 28.0, Color("1f5fbf"))
        for f in range(6):
            c.draw_line(Vector2(bx + 4.0 + f * 7.0, 103.0), Vector2(bx + 4.0 + f * 7.0, 129.0), Color("15428a"), 1.2)
        c.draw_rect(Rect2(bx + 44.0, 108.0, 12.0, 16.0), Color("f2c230"))
        c.draw_circle(Vector2(bx + 68.0, 116.0), 14.0, Color("7b8389"))
        c.draw_circle(Vector2(bx + 68.0, 116.0), 9.0, Color("969ea4"))
        c.draw_circle(Vector2(bx + 68.0, 116.0), 3.0, Color("51585e"))
        var a := t * 8.0
        c.draw_line(Vector2(bx + 68.0, 116.0), Vector2(bx + 68.0, 116.0) + Vector2.from_angle(a) * 7.0, Color("3a4046"), 1.4)
        _gauge(c, Vector2(bx + 84.0, 96.0), 5.5, t + p)
    _text(c, Vector2(20.0, 50.0), "DUAL PUMP SKID  250 kW", 7, Color("cfd6dc"))

static func _transformer_pad(c: CanvasItem) -> void:
    _shadow(c, 124.0, 150.0, 104.0)
    _block(c, 30.0, 138.0, 170.0, 10.0, Vector2(26.0, -16.0), Color("9a9a94"))
    _block(c, 46.0, 62.0, 134.0, 76.0, Vector2(24.0, -14.0), Color("4f6b4a"))
    # Double doors, hasp and the cooling louvres on the side.
    c.draw_line(Vector2(113.0, 66.0), Vector2(113.0, 134.0), Color("2d3f2a"), 1.4)
    c.draw_rect(Rect2(108.0, 96.0, 10.0, 8.0), Color("8b9389"))
    for i in range(10):
        c.draw_line(_side_pt(46.0, 62.0, 134.0, Vector2(24.0, -14.0), 0.15, 10.0 + i * 5.5), _side_pt(46.0, 62.0, 134.0, Vector2(24.0, -14.0), 0.85, 10.0 + i * 5.5), Color("2d3f2a"), 1.5)
    # Warning sign and nameplate.
    c.draw_colored_polygon(PackedVector2Array([Vector2(80.0, 74.0), Vector2(92.0, 94.0), Vector2(68.0, 94.0)]), Color("f2c230"))
    c.draw_polyline(PackedVector2Array([Vector2(80.0, 74.0), Vector2(92.0, 94.0), Vector2(68.0, 94.0), Vector2(80.0, 74.0)]), Color("1f1f1f"), 1.0)
    c.draw_polyline(PackedVector2Array([Vector2(81.0, 79.0), Vector2(77.0, 86.0), Vector2(82.0, 86.0), Vector2(78.0, 92.0)]), Color("1f1f1f"), 1.2)
    c.draw_rect(Rect2(124.0, 74.0, 44.0, 16.0), Color("dfe3dc"))
    _text(c, Vector2(127.0, 85.0), "1000 kVA", 8, Color("1f2a1d"))
    _text(c, Vector2(56.0, 128.0), "PAD-MOUNT", 7, Color("b9c9b4"))
    _pipe(c, PackedVector2Array([Vector2(196.0, 120.0), Vector2(224.0, 120.0), Vector2(230.0, 148.0)]), 4.0, Color("2a2a2a"))

static func _transformer_big(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 110.0)
    _block(c, 22.0, 140.0, 190.0, 8.0, Vector2(16.0, -10.0), Color("5b5f63"))
    # Radiator banks either side of the main tank.
    for side in range(2):
        var rx := 24.0 if side == 0 else 168.0
        for f in range(9):
            c.draw_rect(Rect2(rx + f * 4.6, 70.0, 3.2, 68.0), Color("6d7479").darkened(0.1 * float(f % 2)))
        c.draw_rect(Rect2(rx - 1.0, 66.0, 44.0, 5.0), Color("50575c"))
        c.draw_rect(Rect2(rx - 1.0, 136.0, 44.0, 5.0), Color("50575c"))
    _block(c, 66.0, 58.0, 100.0, 82.0, Vector2(18.0, -12.0), Color("7a8186"))
    # Conservator tank on its stand.
    c.draw_rect(Rect2(78.0, 30.0, 4.0, 18.0), Color("50575c"))
    c.draw_rect(Rect2(150.0, 30.0, 4.0, 18.0), Color("50575c"))
    _cyl_h(c, 70.0, 16.0, 92.0, 16.0, Color("80878c"))
    # High-voltage bushings: stacked porcelain sheds.
    for b in range(3):
        var bx := 88.0 + b * 26.0
        for s in range(7):
            var w := 12.0 if s % 2 == 0 else 8.0
            c.draw_rect(Rect2(bx - w * 0.5, 34.0 + s * 3.4, w, 3.0), Color("8a5a3c").lightened(0.1 * float(s % 2)))
        c.draw_circle(Vector2(bx, 33.0), 2.4, Color("c9a227"))
    # Nameplate, gauges and the cooling fans on the radiators.
    c.draw_rect(Rect2(84.0, 76.0, 52.0, 22.0), Color("dfe3e6"))
    _text(c, Vector2(88.0, 88.0), "5 MVA", 10, Color("23292e"))
    _text(c, Vector2(88.0, 96.0), "69 / 13.8 kV", 6, Color("3e464c"))
    _gauge(c, Vector2(150.0, 84.0), 6.0, t)
    _gauge(c, Vector2(150.0, 102.0), 5.0, t + 1.0)
    for side in range(2):
        var center := Vector2(45.0 if side == 0 else 189.0, 124.0)
        c.draw_circle(center, 10.0, Color("2a2e33"))
        for k in range(4):
            var a := t * 6.0 + PI * 0.5 * float(k)
            c.draw_line(center, center + Vector2.from_angle(a) * 9.0, Color("8a9298"), 2.0)
    _hazard(c, Rect2(66.0, 132.0, 100.0, 5.0))

static func _pdu(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 150.0, 104.0)
    for u in range(3):
        var x := 24.0 + u * 64.0
        _block(c, x, 40.0, 56.0, 104.0, Vector2(12.0, -8.0), Color("3a4148"))
        c.draw_rect(Rect2(x + 6.0, 48.0, 44.0, 16.0), Color("0c1418"))
        var amps := 120.0 + 40.0 * sin(t * 0.8 + u)
        _text(c, Vector2(x + 8.0, 60.0), "%3.0f A" % amps, 9, Color("3dff7a"))
        # Breaker rows.
        for r in range(6):
            for k in range(4):
                var on := (r * 4 + k + u) % 7 != 0
                c.draw_rect(Rect2(x + 8.0 + k * 10.0, 72.0 + r * 10.0, 7.0, 7.0), Color("1a1d20"))
                c.draw_rect(Rect2(x + 9.5 + k * 10.0, 73.0 + r * 10.0 + (0.0 if on else 3.0), 4.0, 3.0), Color("d9dde1") if on else Color("d8402e"))
        _led(c, Vector2(x + 46.0, 136.0), Color("3dff7a"), fmod(t + u * 0.3, 1.4) < 1.0)
    _pipe(c, PackedVector2Array([Vector2(30.0, 40.0), Vector2(30.0, 22.0), Vector2(220.0, 22.0)]), 4.0, Color("1d2024"))
    _pipe(c, PackedVector2Array([Vector2(94.0, 40.0), Vector2(94.0, 26.0)]), 4.0, Color("1d2024"))
    _pipe(c, PackedVector2Array([Vector2(158.0, 40.0), Vector2(158.0, 26.0)]), 4.0, Color("1d2024"))

# ---------------------------------------------------------------- facility, network, upkeep

static func _warehouse(c: CanvasItem, t: float) -> void:
    var d := Vector2(30.0, -20.0)
    _shadow(c, 124.0, 152.0, 112.0)
    _block(c, 10.0, 60.0, 184.0, 88.0, d, Color("8e979e"))
    # Corrugated cladding.
    for i in range(46):
        c.draw_line(Vector2(12.0 + i * 4.0, 62.0), Vector2(12.0 + i * 4.0, 146.0), Color("737c83"), 1.0)
    # Roll-up doors and dock bumpers.
    for dr in range(3):
        var dx := 26.0 + dr * 58.0
        c.draw_rect(Rect2(dx, 98.0, 40.0, 50.0), Color("5b646b"))
        for s in range(12):
            c.draw_line(Vector2(dx, 100.0 + s * 4.0), Vector2(dx + 40.0, 100.0 + s * 4.0), Color("4a5258"), 1.0)
        c.draw_rect(Rect2(dx - 3.0, 136.0, 3.0, 10.0), Color("1d1d1d"))
        c.draw_rect(Rect2(dx + 40.0, 136.0, 3.0, 10.0), Color("1d1d1d"))
        c.draw_rect(Rect2(dx + 14.0, 92.0, 12.0, 3.0), Color("ffe08a") if fmod(t + dr, 3.0) < 2.5 else Color("8a7a4a"))
    # Roof exhaust fans and the sign.
    for f in range(4):
        var p := _top_pt(10.0, 60.0, 184.0, d, 0.15 + f * 0.22, 0.5)
        _block(c, p.x - 8.0, p.y - 6.0, 16.0, 6.0, Vector2(5.0, -3.0), Color("5b646b"))
    c.draw_rect(Rect2(66.0, 70.0, 72.0, 14.0), Color("101418"))
    _text(c, Vector2(72.0, 81.0), "HASH RACE", 10, Color("64ff8c"))
    # Side wall louvres for the exhaust air.
    for i in range(5):
        c.draw_line(_side_pt(10.0, 60.0, 184.0, d, 0.2, 20.0 + i * 10.0), _side_pt(10.0, 60.0, 184.0, d, 0.8, 20.0 + i * 10.0), Color("454c52"), 3.0)

static func _core_switch(c: CanvasItem, t: float) -> void:
    _shadow(c, 124.0, 152.0, 70.0)
    var d := Vector2(22.0, -14.0)
    _block(c, 74.0, 22.0, 88.0, 128.0, d, Color("1f2327"))
    c.draw_rect(Rect2(80.0, 28.0, 76.0, 116.0), Color("121518"))
    for u in range(9):
        var y := 32.0 + u * 12.4
        c.draw_rect(Rect2(82.0, y, 72.0, 10.0), Color("3a4148") if u % 3 != 0 else Color("2d4d6d"))
        for p in range(12):
            c.draw_rect(Rect2(86.0 + p * 5.2, y + 2.5, 4.0, 3.5), Color("0d0f11"))
            var lit := fmod(t * 4.0 + p * 0.7 + u * 1.3, 3.0) < 2.2
            c.draw_rect(Rect2(86.5 + p * 5.2, y + 7.0, 1.5, 1.2), Color("3dff7a") if lit else Color("ffb02e"))
        _led(c, Vector2(150.0, y + 5.0), Color("3dff7a"), fmod(t + u, 2.0) < 1.6)
    # Patch cables bundled down the side.
    var colors := [Color("2f7fd8"), Color("f2c230"), Color("2f7fd8"), Color("e34b4b"), Color("2f7fd8")]
    for i in range(5):
        var y0 := 38.0 + i * 22.0
        _pipe(c, PackedVector2Array([Vector2(154.0, y0), Vector2(176.0 + i * 3.0, y0 + 10.0), Vector2(190.0 + i * 4.0, 146.0)]), 1.6, colors[i])
    _text(c, Vector2(84.0, 18.0), "CORE  400G", 8, Color("9fb4c8"))

static func _fiber(c: CanvasItem, t: float) -> void:
    _shadow(c, 90.0, 150.0, 70.0)
    # Two conduits rising from a handhole into the pedestal.
    _block(c, 20.0, 140.0, 80.0, 8.0, Vector2(18.0, -10.0), Color("4a4f53"))
    _block(c, 46.0, 54.0, 46.0, 86.0, Vector2(16.0, -10.0), Color("4f7a4a"))
    c.draw_rect(Rect2(52.0, 64.0, 34.0, 20.0), Color("dfe3dc"))
    _text(c, Vector2(55.0, 74.0), "FIBER", 8, Color("2c3b29"))
    _text(c, Vector2(55.0, 82.0), "2 x 100G", 6, Color("2c3b29"))
    c.draw_rect(Rect2(86.0, 102.0, 4.0, 10.0), Color("8b9389"))
    # Splice closure dome.
    _cyl_v(c, 120.0, 82.0, 26.0, 50.0, Color("2a2d31"))
    c.draw_rect(Rect2(118.0, 104.0, 30.0, 6.0), Color("1a1c1f"))
    # The two diverse routes carry light pulses to the edge.
    var routes := [
        PackedVector2Array([Vector2(92.0, 120.0), Vector2(120.0, 124.0)]),
        PackedVector2Array([Vector2(146.0, 112.0), Vector2(176.0, 100.0), Vector2(236.0, 92.0)]),
        PackedVector2Array([Vector2(146.0, 124.0), Vector2(180.0, 132.0), Vector2(236.0, 136.0)]),
    ]
    for r in range(routes.size()):
        _pipe(c, routes[r], 4.0, Color("f07c22"))
    for r in [1, 2]:
        var route: PackedVector2Array = routes[r]
        for k in range(3):
            var f := fmod(t * 0.8 + k * 0.33 + r * 0.17, 1.0)
            var p := route[0].lerp(route[1], f * 2.0) if f < 0.5 else route[1].lerp(route[2], (f - 0.5) * 2.0)
            c.draw_circle(p, 3.2, Color(0.6, 0.95, 1.0, 0.3))
            c.draw_circle(p, 1.4, Color("e6fbff"))
    _text(c, Vector2(176.0, 86.0), "ROUTE A", 6, Color("ffcf72"))
    _text(c, Vector2(176.0, 150.0), "ROUTE B", 6, Color("ffcf72"))

static func _monitoring(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 104.0)
    # Server rack.
    _block(c, 20.0, 40.0, 70.0, 108.0, Vector2(16.0, -10.0), Color("23282d"))
    for u in range(6):
        var y := 48.0 + u * 16.0
        c.draw_rect(Rect2(26.0, y, 58.0, 13.0), Color("3a4148"))
        for k in range(6):
            c.draw_rect(Rect2(30.0 + k * 5.0, y + 3.0, 3.0, 7.0), Color("2b3035"))
        _led(c, Vector2(68.0, y + 6.5), Color("3dff7a"), fmod(t * 2.0 + u * 0.7, 2.0) < 1.5)
        _led(c, Vector2(76.0, y + 6.5), Color("2f9fff"), fmod(t * 3.0 + u, 1.0) < 0.5)
    # Desk with the fleet dashboard.
    _block(c, 104.0, 118.0, 116.0, 8.0, Vector2(12.0, -8.0), Color("6b5a48"))
    c.draw_rect(Rect2(112.0, 126.0, 4.0, 24.0), Color("3a3f44"))
    c.draw_rect(Rect2(208.0, 126.0, 4.0, 24.0), Color("3a3f44"))
    c.draw_rect(Rect2(156.0, 102.0, 10.0, 16.0), Color("2a2e33"))
    c.draw_rect(Rect2(112.0, 40.0, 100.0, 64.0), Color("1a1d20"))
    c.draw_rect(Rect2(116.0, 44.0, 92.0, 56.0), Color("08130c"))
    for g in range(4):
        c.draw_line(Vector2(116.0, 54.0 + g * 12.0), Vector2(208.0, 54.0 + g * 12.0), Color(0.2, 0.5, 0.3, 0.35), 0.6)
    var line := PackedVector2Array()
    for i in range(24):
        var x := 118.0 + i * 3.8
        line.append(Vector2(x, 80.0 - 10.0 * sin(i * 0.5 + t * 0.9) - i * 0.5))
    c.draw_polyline(line, Color("3dff7a"), 1.4)
    _text(c, Vector2(119.0, 52.0), "FLEET 99.4%", 7, Color("9fffb8"))
    c.draw_rect(Rect2(186.0, 88.0, 18.0, 8.0), Color("ff4d4d") if fmod(t, 2.0) < 0.6 else Color("5a1e1e"))
    c.draw_rect(Rect2(128.0, 112.0, 46.0, 5.0), Color("2a2e33"))

static func _repair_lab(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 108.0)
    # Tool board on the wall behind.
    c.draw_rect(Rect2(20.0, 18.0, 200.0, 64.0), Color("cfc5b0"))
    for gx in range(24):
        for gy in range(7):
            c.draw_circle(Vector2(26.0 + gx * 8.0, 24.0 + gy * 8.5), 0.8, Color("9a8f78"))
    c.draw_rect(Rect2(34.0, 30.0, 4.0, 30.0), Color("c8402e"))
    c.draw_rect(Rect2(46.0, 28.0, 4.0, 34.0), Color("f2c230"))
    c.draw_rect(Rect2(58.0, 32.0, 6.0, 24.0), Color("2f7fd8"))
    c.draw_arc(Vector2(84.0, 40.0), 8.0, 0.0, PI, 10, Color("4a5157"), 2.0)
    # Bench.
    _block(c, 14.0, 96.0, 200.0, 10.0, Vector2(14.0, -12.0), Color("8a6a44"))
    c.draw_rect(Rect2(22.0, 106.0, 6.0, 44.0), Color("4a5157"))
    c.draw_rect(Rect2(198.0, 106.0, 6.0, 44.0), Color("4a5157"))
    c.draw_rect(Rect2(22.0, 132.0, 182.0, 4.0), Color("4a5157"))
    # A hashboard on the mat: green board, a grid of chips.
    var board := PackedVector2Array([Vector2(56.0, 96.0), Vector2(66.0, 86.0), Vector2(160.0, 86.0), Vector2(150.0, 96.0)])
    c.draw_colored_polygon(PackedVector2Array([Vector2(46.0, 98.0), Vector2(58.0, 84.0), Vector2(170.0, 84.0), Vector2(160.0, 98.0)]), Color("2a5a8a"))
    c.draw_colored_polygon(board, Color("1f7a3c"))
    for i in range(14):
        for j in range(2):
            var p := Vector2(63.0 + i * 6.4 + j * 3.5, 94.0 - j * 4.5)
            c.draw_rect(Rect2(p, Vector2(4.0, 2.6)), Color("b9c2ca"))
    var hot := 63.0 + fmod(floorf(t * 1.5), 14.0) * 6.4
    c.draw_circle(Vector2(hot + 2.0, 93.0), 3.0, Color(1.0, 0.5, 0.2, 0.45))
    # Microscope arm over the board.
    c.draw_rect(Rect2(150.0, 46.0, 6.0, 40.0), Color("dfe3e6"))
    c.draw_rect(Rect2(118.0, 46.0, 38.0, 6.0), Color("dfe3e6"))
    _cyl_v(c, 112.0, 48.0, 12.0, 20.0, Color("2a2e33"))
    c.draw_circle(Vector2(118.0, 72.0), 3.0, Color(0.7, 0.9, 1.0, 0.6))
    # Soldering station.
    _block(c, 176.0, 76.0, 24.0, 14.0, Vector2(6.0, -4.0), Color("2f353b"))
    _text(c, Vector2(178.0, 86.0), "%d°" % int(350 + 5 * sin(t)), 7, Color("ff7a1a"))
    _pipe(c, PackedVector2Array([Vector2(200.0, 82.0), Vector2(208.0, 72.0), Vector2(196.0, 64.0)]), 1.5, Color("1d2024"))

static func _spares(c: CanvasItem) -> void:
    _shadow(c, 120.0, 152.0, 104.0)
    # Pallet.
    for s in range(5):
        c.draw_rect(Rect2(26.0 + s * 40.0, 138.0, 28.0, 10.0), Color("9a7448"))
    c.draw_rect(Rect2(22.0, 134.0, 190.0, 5.0), Color("b8905c"))
    var boxes := [[28.0, 96.0, 60.0, 38.0, "FANS"], [92.0, 96.0, 60.0, 38.0, "PSU"], [156.0, 96.0, 54.0, 38.0, "BOARDS"],
        [42.0, 58.0, 62.0, 38.0, "CHIPS"], [108.0, 58.0, 70.0, 38.0, "CABLES"]]
    for b in boxes:
        _block(c, float(b[0]), float(b[1]), float(b[2]), float(b[3]), Vector2(14.0, -9.0), Color("c99a62"))
        c.draw_rect(Rect2(float(b[0]) + float(b[2]) * 0.5 - 3.0, float(b[1]), 6.0, float(b[3])), Color("d9b37f"))
        c.draw_rect(Rect2(float(b[0]) + 4.0, float(b[1]) + 10.0, 30.0, 12.0), Color("f5f2ea"))
        _text(c, Vector2(float(b[0]) + 6.0, float(b[1]) + 19.0), String(b[4]), 6, Color("2b2b2b"))
    # A loose fan and the wrap's sheen.
    _fan(c, Vector2(204.0, 64.0), 12.0, 0.0, Color("4a5157"))
    c.draw_line(Vector2(30.0, 60.0), Vector2(70.0, 130.0), Color(1, 1, 1, 0.12), 5.0)
    c.draw_line(Vector2(140.0, 54.0), Vector2(180.0, 130.0), Color(1, 1, 1, 0.1), 4.0)

static func _thermal_camera(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 108.0)
    # Open case with foam.
    _block(c, 18.0, 112.0, 190.0, 36.0, Vector2(20.0, -14.0), Color("23272b"))
    var foam := PackedVector2Array([_top_pt(18.0, 112.0, 190.0, Vector2(20.0, -14.0), 0.04, 0.12), _top_pt(18.0, 112.0, 190.0, Vector2(20.0, -14.0), 0.96, 0.12),
        _top_pt(18.0, 112.0, 190.0, Vector2(20.0, -14.0), 0.96, 0.9), _top_pt(18.0, 112.0, 190.0, Vector2(20.0, -14.0), 0.04, 0.9)])
    c.draw_colored_polygon(foam, Color("3a3f44"))
    # Camera body, grip and lens.
    c.draw_rect(Rect2(46.0, 40.0, 92.0, 56.0), Color("2f353b"))
    c.draw_rect(Rect2(46.0, 40.0, 92.0, 8.0), Color("f2c230"))
    c.draw_colored_polygon(PackedVector2Array([Vector2(98.0, 96.0), Vector2(126.0, 96.0), Vector2(132.0, 128.0), Vector2(106.0, 128.0)]), Color("23272b"))
    c.draw_rect(Rect2(138.0, 50.0, 24.0, 36.0), Color("1d2024"))
    c.draw_circle(Vector2(170.0, 68.0), 16.0, Color("15181b"))
    c.draw_circle(Vector2(170.0, 68.0), 11.0, Color("2a2440"))
    c.draw_circle(Vector2(166.0, 64.0), 3.5, Color(0.8, 0.7, 1.0, 0.45))
    # Screen: a heat map of a rack with one hot board.
    var sr := Rect2(52.0, 52.0, 52.0, 38.0)
    c.draw_rect(sr, Color("1a1f6a"))
    var spots := [[Vector2(64.0, 62.0), 9.0, Color("6a2ca0")], [Vector2(84.0, 74.0), 12.0, Color("c83a6a")],
        [Vector2(80.0 + sin(t) * 2.0, 72.0), 7.0, Color("ff8a2a")], [Vector2(81.0 + sin(t) * 2.0, 71.0), 3.5, Color("fff07a")]]
    for s in spots:
        c.draw_circle(s[0], s[1], s[2])
    c.draw_rect(sr, Color("0c0e10"), false, 1.5)
    c.draw_line(Vector2(78.0, 58.0), Vector2(78.0, 66.0), Color(1, 1, 1, 0.8), 0.8)
    c.draw_line(Vector2(74.0, 62.0), Vector2(82.0, 62.0), Color(1, 1, 1, 0.8), 0.8)
    _text(c, Vector2(108.0, 62.0), "%d°C" % int(78 + 4 * sin(t)), 8, Color("ffcf72"))
    _led(c, Vector2(112.0, 82.0), Color("3dff7a"))

static func _semi_deal(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 104.0)
    # The supply contract under the wafer.
    var doc := PackedVector2Array([Vector2(110.0, 60.0), Vector2(214.0, 52.0), Vector2(222.0, 146.0), Vector2(118.0, 152.0)])
    c.draw_colored_polygon(doc, Color("f4f1e8"))
    for i in range(8):
        var y := 70.0 + i * 9.0
        c.draw_line(Vector2(124.0, y + 2.0 - i * 0.5), Vector2(204.0, y - 4.0 - i * 0.5), Color("a9a396"), 1.2)
    c.draw_circle(Vector2(198.0, 132.0), 9.0, Color("b32626"))
    c.draw_circle(Vector2(198.0, 132.0), 6.0, Color("d94040"))
    _text(c, Vector2(124.0, 66.0), "SUPPLY AGREEMENT", 6, Color("4a4538"))
    # The wafer: dies in a grid clipped to the disc, with a moving sheen.
    var center := Vector2(78.0, 92.0)
    var r := 54.0
    c.draw_circle(center, r + 2.0, Color("4a4f60"))
    c.draw_circle(center, r, Color("7d86a6"))
    for gx in range(-9, 10):
        for gy in range(-9, 10):
            var p := center + Vector2(gx * 6.0, gy * 6.0)
            if p.distance_to(center) < r - 5.0:
                var hue := fmod(0.62 + (p.x + p.y) * 0.002 + sin(t * 0.7) * 0.03, 1.0)
                c.draw_rect(Rect2(p - Vector2(2.4, 2.4), Vector2(4.8, 4.8)), Color.from_hsv(hue, 0.35, 0.85))
    c.draw_colored_polygon(PackedVector2Array([center + Vector2(-6.0, r + 2.0), center + Vector2(6.0, r + 2.0), center + Vector2(0.0, r - 5.0)]), Color("2a2e3a"))
    var sx := center.x - r + fmod(t * 30.0, r * 2.0)
    c.draw_line(Vector2(sx - 10.0, center.y - r * 0.6), Vector2(sx + 10.0, center.y + r * 0.6), Color(1, 1, 1, 0.18), 7.0)
    # A packaged ASIC chip.
    c.draw_rect(Rect2(146.0, 98.0, 30.0, 30.0), Color("1d2024"))
    for k in range(6):
        c.draw_rect(Rect2(148.0 + k * 4.6, 95.0, 2.0, 3.0), Color("d9a441"))
        c.draw_rect(Rect2(148.0 + k * 4.6, 128.0, 2.0, 3.0), Color("d9a441"))
    c.draw_rect(Rect2(152.0, 104.0, 18.0, 18.0), Color("b9c2ca"))
    _text(c, Vector2(153.0, 116.0), "3nm", 7, Color("2a2e33"))

static func _security(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 110.0)
    # Chain-link fence with barbed wire on top.
    c.draw_rect(Rect2(10.0, 66.0, 220.0, 80.0), Color(0.6, 0.65, 0.7, 0.08))
    for i in range(30):
        var x := 10.0 + i * 8.0
        c.draw_line(Vector2(x, 66.0), Vector2(x + 40.0, 146.0), Color("8f979e"), 0.7)
        c.draw_line(Vector2(x + 40.0, 66.0), Vector2(x, 146.0), Color("8f979e"), 0.7)
    for p in range(4):
        c.draw_rect(Rect2(12.0 + p * 70.0, 60.0, 4.0, 88.0), Color("5a6168"))
    for k in range(16):
        c.draw_arc(Vector2(20.0 + k * 13.0, 60.0), 5.0, 0.0, TAU, 8, Color("9aa2a8"), 0.8)
    # Camera pole with a pan camera and a floodlight.
    c.draw_rect(Rect2(150.0, 22.0, 6.0, 128.0), Color("3a4046"))
    var pan := sin(t * 0.8) * 0.25
    var head := Vector2(153.0, 30.0)
    var dir := Vector2.from_angle(PI + pan)
    var cam := PackedVector2Array([head + dir * 4.0 + Vector2(0, -6.0), head + dir * 30.0 + Vector2(0, -7.0), head + dir * 30.0 + Vector2(0, 5.0), head + dir * 4.0 + Vector2(0, 6.0)])
    c.draw_colored_polygon(cam, Color("e6e9ec"))
    c.draw_circle(head + dir * 30.0, 4.0, Color("15181b"))
    _led(c, head + dir * 8.0 + Vector2(0, -2.0), Color("ff4d4d"), fmod(t, 1.0) < 0.5)
    c.draw_colored_polygon(PackedVector2Array([head + dir * 30.0, head + dir * 30.0 + Vector2.from_angle(PI + pan + 0.45) * 70.0, head + dir * 30.0 + Vector2.from_angle(PI + pan + 0.9) * 70.0]), Color(1.0, 1.0, 0.8, 0.06))
    c.draw_rect(Rect2(156.0, 46.0, 20.0, 10.0), Color("2a2e33"))
    c.draw_rect(Rect2(158.0, 48.0, 16.0, 6.0), Color("fff2b8"))
    # Card reader on the gate post.
    _block(c, 186.0, 92.0, 18.0, 28.0, Vector2(6.0, -4.0), Color("23272b"))
    c.draw_rect(Rect2(189.0, 96.0, 12.0, 8.0), Color("0c1418"))
    _led(c, Vector2(195.0, 112.0), Color("3dff7a") if fmod(t, 4.0) < 1.0 else Color("ff4d4d"))
    c.draw_rect(Rect2(30.0, 100.0, 70.0, 20.0), Color("f4f1e8"))
    c.draw_rect(Rect2(30.0, 100.0, 70.0, 6.0), Color("c8302a"))
    _text(c, Vector2(34.0, 117.0), "AUTHORIZED ONLY", 6, Color("2b2b2b"))

static func _wind_farm(c: CanvasItem, t: float) -> void:
    # Rolling ground.
    var hill := PackedVector2Array([Vector2(0.0, 132.0)])
    for i in range(25):
        var x := i * 10.0
        hill.append(Vector2(x, 128.0 - 8.0 * sin(x * 0.02 + 0.6)))
    hill.append(Vector2(240.0, 170.0))
    hill.append(Vector2(0.0, 170.0))
    c.draw_colored_polygon(hill, Color("4a7a3c"))
    c.draw_rect(Rect2(0.0, 150.0, 240.0, 20.0), Color("3b6630"))
    var turbines := [[Vector2(60.0, 124.0), 0.56, 0.0], [Vector2(196.0, 126.0), 0.46, 1.7], [Vector2(124.0, 146.0), 0.8, 0.9]]
    for tb in turbines:
        var base: Vector2 = tb[0]
        var k: float = tb[1]
        var hub := base + Vector2(0.0, -118.0 * k)
        c.draw_colored_polygon(PackedVector2Array([base + Vector2(-4.0 * k, 0.0), base + Vector2(4.0 * k, 0.0), hub + Vector2(1.8 * k, 0.0), hub + Vector2(-1.8 * k, 0.0)]), Color("eef1f3"))
        c.draw_line(base + Vector2(2.0 * k, 0.0), hub + Vector2(1.0 * k, 0.0), Color("b9c2ca"), 1.2 * k)
        c.draw_rect(Rect2(hub + Vector2(-3.0 * k, -4.0 * k), Vector2(14.0 * k, 7.0 * k)), Color("dfe3e6"))
        for b in range(3):
            var a := t * 1.6 + float(tb[2]) + TAU * float(b) / 3.0
            var tip := hub + Vector2.from_angle(a) * 60.0 * k
            var side := Vector2.from_angle(a + PI * 0.5) * 3.5 * k
            c.draw_colored_polygon(PackedVector2Array([hub + side, tip, hub - side * 0.4]), Color("f5f7f8"))
            c.draw_line(hub, tip, Color("c9d0d6"), 0.6)
        c.draw_circle(hub, 3.0 * k, Color("cfd6dc"))
        _led(c, hub + Vector2(4.0 * k, -5.0 * k), Color("ff4d4d"), fmod(t + float(tb[2]), 2.0) < 1.0)

static func _fire_system(c: CanvasItem, t: float) -> void:
    _shadow(c, 120.0, 152.0, 104.0)
    _block(c, 18.0, 140.0, 170.0, 8.0, Vector2(12.0, -8.0), Color("5a5f63"))
    _pipe(c, PackedVector2Array([Vector2(26.0, 34.0), Vector2(200.0, 34.0), Vector2(200.0, 14.0), Vector2(236.0, 14.0)]), 5.0, Color("c8302a"))
    for i in range(5):
        var x := 28.0 + i * 30.0
        _cyl_v(c, x, 52.0, 22.0, 88.0, Color("c8302a"))
        c.draw_rect(Rect2(x + 4.0, 80.0, 14.0, 26.0), Color("f4f1e8"))
        c.draw_rect(Rect2(x + 4.0, 80.0, 14.0, 5.0), Color("2b2b2b"))
        c.draw_rect(Rect2(x + 9.0, 40.0, 4.0, 12.0), Color("8a9298"))
        _gauge(c, Vector2(x + 11.0, 46.0), 4.0, t + i)
        c.draw_line(Vector2(x + 11.0, 40.0), Vector2(x + 11.0, 34.0), Color("8a9298"), 2.0)
    # Releasing panel with its strobe.
    _block(c, 186.0, 72.0, 34.0, 48.0, Vector2(8.0, -5.0), Color("b52a25"))
    c.draw_rect(Rect2(190.0, 78.0, 26.0, 12.0), Color("101214"))
    _text(c, Vector2(192.0, 87.0), "ARMED", 6, Color("3dff7a"))
    var strobe := fmod(t, 1.5) < 0.15
    c.draw_circle(Vector2(203.0, 104.0), 6.0, Color("ffefef") if strobe else Color("8a2020"))
    if strobe:
        c.draw_circle(Vector2(203.0, 104.0), 14.0, Color(1.0, 0.3, 0.3, 0.25))
    _text(c, Vector2(30.0, 132.0), "CLEAN AGENT", 7, Color("ffd9d6"))

static func _crate_fallback(c: CanvasItem) -> void:
    _shadow(c, 120.0, 150.0, 80.0)
    _block(c, 60.0, 70.0, 110.0, 76.0, Vector2(22.0, -14.0), Color("c99a62"))
    c.draw_rect(Rect2(108.0, 70.0, 12.0, 76.0), Color("d9b37f"))

## Scuffs, dust and a refurb tag on a second-hand miner: more of both the
## worse its condition.
static func _wear(c: CanvasItem, cond: float) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = int(cond * 1000.0)
    var marks := int((1.0 - cond) * 60.0)
    for i in range(marks):
        var p := Vector2(rng.randf_range(40.0, 200.0), rng.randf_range(50.0, 146.0))
        if i % 3 == 0:
            c.draw_line(p, p + Vector2(rng.randf_range(4.0, 12.0), rng.randf_range(-2.0, 2.0)), Color(0.85, 0.85, 0.8, 0.35), 0.8)
        else:
            c.draw_circle(p, rng.randf_range(0.8, 2.2), Color(0.45, 0.35, 0.22, 0.3))
    var tag := Rect2(128.0, 14.0, 96.0, 26.0)
    c.draw_rect(tag, Color("d7a86e"))
    c.draw_rect(tag, Color("6b4a22"), false, 1.0)
    _text(c, tag.position + Vector2(6.0, 19.0), "REFURB %d%%" % roundi(cond * 100.0), 14, Color("2a1d0c"))

# ---------------------------------------------------------------- v0.221 land and companies

## The ground of a parcel seen at an angle: a quad from the front edge back.
static func _parcel(c: CanvasItem, ground: Color) -> PackedVector2Array:
    var quad := PackedVector2Array([Vector2(34.0, 64.0), Vector2(214.0, 64.0), Vector2(236.0, 150.0), Vector2(6.0, 150.0)])
    c.draw_colored_polygon(quad, ground)
    # Mown stripes and tufts.
    for i in range(9):
        var v := float(i) / 9.0
        var y := lerpf(66.0, 148.0, v)
        var x0 := lerpf(34.0, 6.0, v)
        var x1 := lerpf(214.0, 236.0, v)
        c.draw_line(Vector2(x0 + 2.0, y), Vector2(x1 - 2.0, y), ground.lightened(0.07) if i % 2 == 0 else ground.darkened(0.06), 3.0)
    for i in range(26):
        var tx := 20.0 + fmod(float(i) * 37.3, 200.0)
        var ty := 74.0 + fmod(float(i) * 23.7, 70.0)
        c.draw_line(Vector2(tx, ty), Vector2(tx - 1.5, ty - 4.0), ground.darkened(0.25), 1.0)
        c.draw_line(Vector2(tx, ty), Vector2(tx + 1.5, ty - 4.0), ground.darkened(0.25), 1.0)
    return quad

static func _stake(c: CanvasItem, p: Vector2, t: float) -> void:
    c.draw_line(p, p + Vector2(0.0, -16.0), Color("d9c7a0"), 2.0)
    var wave := sin(t * 4.0 + p.x) * 1.5
    c.draw_colored_polygon(PackedVector2Array([p + Vector2(1.0, -16.0), p + Vector2(10.0, -13.0 + wave), p + Vector2(1.0, -10.0)]), Color("ff7a1a"))

static func _dashed(c: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
    for i in range(pts.size()):
        var a := pts[i]
        var b := pts[(i + 1) % pts.size()]
        var n := int(a.distance_to(b) / 8.0)
        for k in range(0, n, 2):
            c.draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, 1.5)

static func _sale_sign(c: CanvasItem, p: Vector2, line1: String, line2: String, col: Color) -> void:
    c.draw_rect(Rect2(p.x - 2.0, p.y - 34.0, 4.0, 36.0), Color("6b4a2a"))
    c.draw_rect(Rect2(p.x - 30.0, p.y - 58.0, 60.0, 30.0), Color("f4f1e8"))
    c.draw_rect(Rect2(p.x - 30.0, p.y - 58.0, 60.0, 30.0), col, false, 2.0)
    c.draw_rect(Rect2(p.x - 30.0, p.y - 58.0, 60.0, 9.0), col)
    _text(c, Vector2(p.x - 26.0, p.y - 51.0), line1, 7, Color.WHITE)
    _text(c, Vector2(p.x - 26.0, p.y - 35.0), line2, 9, Color("1d2228"))

static func _pole_line(c: CanvasItem, y: float) -> void:
    var tops: Array = []
    for i in range(5):
        var x := 18.0 + i * 52.0
        c.draw_line(Vector2(x, y), Vector2(x, y - 34.0), Color("5a4630"), 2.0)
        c.draw_line(Vector2(x - 7.0, y - 30.0), Vector2(x + 7.0, y - 30.0), Color("5a4630"), 2.0)
        tops.append(Vector2(x, y - 30.0))
    for i in range(tops.size() - 1):
        var a: Vector2 = tops[i]
        var b: Vector2 = tops[i + 1]
        for side in [-6.0, 6.0]:
            var pts := PackedVector2Array()
            for k in range(9):
                var u := float(k) / 8.0
                pts.append(a.lerp(b, u) + Vector2(side, sin(u * PI) * 4.0))
            c.draw_polyline(pts, Color("20262b"), 1.0)

static func _pine(c: CanvasItem, p: Vector2, h: float, col: Color) -> void:
    c.draw_rect(Rect2(p.x - 1.5, p.y - 4.0, 3.0, 5.0), Color("4b3522"))
    for k in range(3):
        var w := h * (0.42 - k * 0.1)
        var y := p.y - 3.0 - k * h * 0.26
        c.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w, y), Vector2(p.x + w, y), Vector2(p.x, y - h * 0.45)]), col.darkened(k * 0.08))

static func _land_site(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var biome := String(entry.get("biome", ""))
    var ground: Color = entry.get("color", Color("8a7b48"))
    # Sky and the horizon behind the parcel.
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 64.0), Color("1c2a3a"))
    c.draw_rect(Rect2(0.0, 40.0, 240.0, 24.0), Color("2b3d4f"))
    if biome == "hydro":
        c.draw_colored_polygon(PackedVector2Array([Vector2(0, 64), Vector2(60, 34), Vector2(120, 64)]), Color("3b4f5e"))
        c.draw_colored_polygon(PackedVector2Array([Vector2(90, 64), Vector2(170, 26), Vector2(240, 64)]), Color("34485a"))
    else:
        c.draw_colored_polygon(PackedVector2Array([Vector2(0, 64), Vector2(0, 52), Vector2(50, 46), Vector2(110, 54), Vector2(170, 44), Vector2(240, 50), Vector2(240, 64)]), ground.darkened(0.45))
    _pole_line(c, 64.0)
    var quad := _parcel(c, ground)
    match biome:
        "hydro":
            c.draw_colored_polygon(PackedVector2Array([Vector2(150, 64), Vector2(176, 64), Vector2(236, 128), Vector2(236, 150), Vector2(206, 150)]), Color("3d7fa6"))
            for i in range(4):
                var y := 80.0 + i * 16.0 + fmod(t * 8.0, 16.0)
                c.draw_line(Vector2(170.0 + (y - 64.0) * 0.7, y), Vector2(178.0 + (y - 64.0) * 0.7, y), Color("9fd3f0"), 1.0)
        "flare":
            c.draw_rect(Rect2(178.0, 54.0, 4.0, 40.0), Color("5d6166"))
            var flick := 4.0 + sin(t * 9.0) * 2.0
            c.draw_colored_polygon(PackedVector2Array([Vector2(176, 54), Vector2(184, 54), Vector2(180, 54 - 10 - flick)]), Color("ffb02e"))
            c.draw_colored_polygon(PackedVector2Array([Vector2(178, 54), Vector2(182, 54), Vector2(180, 54 - 5 - flick * 0.5)]), Color("fff0a0"))
        "cold", "forest", "timber":
            for i in range(6):
                _pine(c, Vector2(164.0 + i * 12.0, 96.0 + (i % 2) * 10.0), 26.0, Color("2f5a3a"))
        _:
            # Wind country: turbines on the far edge.
            for i in range(3):
                var base := Vector2(150.0 + i * 30.0, 70.0)
                c.draw_line(base, base + Vector2(0.0, -40.0), Color("e9edf0"), 2.0)
                var hub := base + Vector2(0.0, -40.0)
                for b in range(3):
                    var a := t * 2.0 + i + TAU * b / 3.0
                    c.draw_line(hub, hub + Vector2(cos(a), sin(a)) * 13.0, Color("f4f6f7"), 1.5)
    _dashed(c, quad, Color(1, 1, 1, 0.7))
    for p in quad:
        _stake(c, p + Vector2(0.0, -1.0), t)
    var owned := int(entry.get("owned_count", 0)) > 0
    _sale_sign(c, Vector2(76.0, 132.0), "LAND", "SOLD" if owned else "FOR SALE", Color("64ff8c") if owned else Color("e34b4b"))

static func _land_lot(c: CanvasItem, entry: Dictionary, t: float) -> void:
    # A city lot: skyline behind, a curb and sidewalk in front.
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 64.0), Color("1b2633"))
    var heights := [30.0, 44.0, 22.0, 52.0, 36.0, 26.0, 48.0, 32.0]
    for i in range(heights.size()):
        var h: float = heights[i]
        var r := Rect2(i * 30.0, 64.0 - h, 26.0, h)
        c.draw_rect(r, Color("2c3b4b"))
        for wy in range(int(h / 8.0)):
            for wx in range(3):
                var lit := fmod(float(i * 7 + wy * 3 + wx) + floorf(t * 0.5), 5.0) < 2.0
                c.draw_rect(Rect2(r.position.x + 3.0 + wx * 8.0, r.position.y + 3.0 + wy * 8.0, 4.0, 4.0), Color("ffd37a") if lit else Color("3b4c5e"))
    var quad := _parcel(c, entry.get("color", Color("5f9b4c")))
    for i in range(3):
        var p := Vector2(196.0 - i * 18.0, 84.0 + i * 6.0)
        c.draw_rect(Rect2(p.x - 1.5, p.y, 3.0, 8.0), Color("4b3522"))
        c.draw_circle(p, 9.0, Color("3f7a3a"))
        c.draw_circle(p + Vector2(-3.0, -3.0), 5.0, Color("57964f"))
    c.draw_rect(Rect2(0.0, 150.0, 240.0, 8.0), Color("9aa3aa"))
    c.draw_rect(Rect2(0.0, 158.0, 240.0, 12.0), Color("3a4148"))
    for i in range(6):
        c.draw_rect(Rect2(10.0 + i * 40.0, 163.0, 20.0, 2.0), Color("e9d38a"))
    _dashed(c, quad, Color(1, 1, 1, 0.65))
    for p in quad:
        _stake(c, p + Vector2(0.0, -1.0), t)
    var owned := int(entry.get("owned_count", 0)) > 0
    _sale_sign(c, Vector2(70.0, 134.0), "LOT %s" % String(entry.get("id", "")), "YOURS" if owned else "FOR SALE", Color("64ff8c") if owned else Color("2f7fd8"))

## A Neon Bay landmark: a tower, a square with its fountain, or a works.
static func _landmark(c: CanvasItem, entry: Dictionary, t: float) -> void:
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 150.0), Color("17212c"))
    var heights := [46.0, 78.0, 58.0, 96.0, 64.0, 84.0, 52.0, 70.0]
    for i in range(heights.size()):
        var h: float = heights[i]
        c.draw_rect(Rect2(i * 30.0, 150.0 - h, 27.0, h), Color("223040"))
        for wy in range(int(h / 11.0)):
            if (i * 7 + wy * 5) % 4 != 0:
                c.draw_rect(Rect2(i * 30.0 + 4.0 + float((i + wy) % 3) * 7.0, 155.0 - h + wy * 11.0, 5.0, 4.0), Color("ffd37a", 0.55))
    c.draw_rect(Rect2(0.0, 150.0, 240.0, 20.0), Color("7d8287"))
    c.draw_rect(Rect2(0.0, 150.0, 240.0, 2.0), Color("a9aeb2"))
    _shadow(c, 120.0, 154.0, 70.0)
    match String(entry.get("mark", "tower")):
        "plaza":
            for ring in [[62.0, 17.0, Color("b9b2a2")], [54.0, 13.0, Color("3f8fc4")], [20.0, 6.0, Color("cfc9bb")]]:
                _ellipse(c, Vector2(120.0, 140.0), float(ring[0]), float(ring[1]), ring[2])
            c.draw_rect(Rect2(115.0, 96.0, 10.0, 42.0), Color("cfc9bb"))
            _ellipse(c, Vector2(120.0, 96.0), 26.0, 6.0, Color("cfc9bb"))
            for k in range(9):
                var u := fmod(t * 0.7 + float(k) / 9.0, 1.0)
                var side := -1.0 if k % 2 == 0 else 1.0
                c.draw_circle(Vector2(120.0 + side * u * 34.0, 84.0 - sin(u * PI) * 26.0 + u * 50.0), 2.4, Color("d8f1ff"))
        "works":
            var hull := PackedVector2Array([Vector2(76.0, 150.0), Vector2(90.0, 88.0), Vector2(88.0, 48.0), Vector2(152.0, 48.0), Vector2(150.0, 88.0), Vector2(164.0, 150.0)])
            c.draw_colored_polygon(hull, Color("d8d3c6"))
            c.draw_colored_polygon(PackedVector2Array([Vector2(134.0, 48.0), Vector2(152.0, 48.0), Vector2(150.0, 88.0), Vector2(164.0, 150.0), Vector2(142.0, 150.0), Vector2(132.0, 88.0)]), Color("b4ad9e"))
            _ellipse(c, Vector2(120.0, 48.0), 32.0, 6.0, Color("6f6b62"))
            for k in range(4):
                var u := fmod(t * 0.16 + float(k) * 0.25, 1.0)
                c.draw_circle(Vector2(120.0 + sin(u * 5.0 + k) * 8.0, 44.0 - u * 40.0), 9.0 + u * 10.0, Color(0.92, 0.95, 0.97, 0.45 * (1.0 - u)))
        _:
            _block(c, 84.0, 16.0, 66.0, 134.0, Vector2(18.0, -8.0), Color("2b6f8a"))
            for row in range(15):
                for col in range(5):
                    var lit := (row * 5 + col * 3) % 7 < 2
                    c.draw_rect(Rect2(88.0 + col * 12.4, 22.0 + row * 7.6, 9.0, 4.6), Color("ffe2a0") if lit else Color("6fc3d8"))
            c.draw_rect(Rect2(78.0, 136.0, 78.0, 14.0), Color("cfc9bb"))
            c.draw_rect(Rect2(108.0, 139.0, 18.0, 11.0), Color("2b3a46"))
    var owned := int(entry.get("owned_count", 0)) > 0
    _sale_sign(c, Vector2(52.0, 134.0), "LANDMARK", "YOURS" if owned else "FOR SALE", Color("64ff8c") if owned else Color("d6a21c"))

static func _company(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var col: Color = entry.get("color", Color("5ab0ff"))
    var name := String(entry.get("name", "CO"))
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 150.0), Color("17212c"))
    _shadow(c, 120.0, 152.0, 104.0)
    # Low wing, then the glass tower with the company colour in its glazing.
    var d := Vector2(22.0, -12.0)
    _block(c, 22.0, 102.0, 186.0, 48.0, d, Color("8d969d"))
    _block(c, 70.0, 22.0, 86.0, 128.0, d, col.darkened(0.45))
    for row in range(11):
        for colm in range(5):
            var lit := fmod(float(row * 5 + colm) * 1.7 + floorf(t * 0.7), 4.0) < 2.6
            c.draw_rect(Rect2(75.0 + colm * 16.0, 28.0 + row * 10.0, 12.0, 6.0), col.lightened(0.35) if lit else col.darkened(0.15))
    for i in range(10):
        c.draw_rect(Rect2(28.0 + i * 17.0, 114.0, 12.0, 8.0), Color("cfe6f5"))
    c.draw_rect(Rect2(102.0, 128.0, 22.0, 22.0), Color("26313a"))
    # Rooftop logo and the name board.
    var initials := ""
    for word in name.split(" ", false):
        initials += word.substr(0, 1).to_upper()
    var top := _top_pt(70.0, 22.0, 86.0, d, 0.5, 0.5)
    c.draw_circle(top + Vector2(0.0, -12.0), 11.0, col)
    _text(c, top + Vector2(-8.0, -8.0), initials.substr(0, 2), 10, Color("0b0f14"))
    c.draw_rect(Rect2(26.0, 86.0, 40.0, 12.0), Color("0d1218"))
    _text(c, Vector2(29.0, 95.0), name.substr(0, 8).to_upper(), 6, col)
    # Ticker along the foot.
    c.draw_rect(Rect2(0.0, 152.0, 240.0, 18.0), Color("0b0f14"))
    var band := String(entry.get("band", "STABLE"))
    var up := band in ["STABLE", "STRONG", "DOMINANT"]
    var tick := "%s  %s  %s" % [initials, "+" if up else "-", band]
    var x := 240.0 - fmod(t * 30.0, 300.0)
    _text(c, Vector2(x, 165.0), tick, 10, Color("64ff8c") if up else Color("ff5a5a"))
    _text(c, Vector2(x + 300.0, 165.0), tick, 10, Color("64ff8c") if up else Color("ff5a5a"))


## A mining pool: its server racks and a ring showing its share of hashrate.
static func _pool(c: CanvasItem, entry: Dictionary, t: float) -> void:
    var col: Color = entry.get("color", Color("7fe3ff"))
    var share := clampf(float(entry.get("share", 0.1)), 0.0, 1.0)
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 170.0), Color("0f161d"))
    _shadow(c, 70.0, 150.0, 60.0)
    # Two server racks with blinking share lights.
    for k in range(2):
        var x := 22.0 + k * 52.0
        c.draw_rect(Rect2(x, 34.0, 44.0, 114.0), Color("2a333c"))
        c.draw_rect(Rect2(x + 2.0, 36.0, 40.0, 110.0), Color("161d24"))
        for u in range(9):
            var y := 40.0 + u * 12.0
            c.draw_rect(Rect2(x + 4.0, y, 36.0, 9.0), Color("232c35"))
            var on := fmod(float(u * 7 + k * 3) + floorf(t * 4.0), 5.0) < 3.0
            c.draw_rect(Rect2(x + 30.0, y + 3.0, 4.0, 3.0), col if on else col.darkened(0.6))
            c.draw_rect(Rect2(x + 7.0, y + 3.0, 14.0, 2.0), Color("3c4752"))
    # Share ring.
    var centre := Vector2(178.0, 82.0)
    c.draw_arc(centre, 40.0, 0.0, TAU, 48, Color("26313a"), 14.0)
    c.draw_arc(centre, 40.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(share, 0.01), 48, col, 14.0)
    _text(c, centre + Vector2(-22.0, 5.0), "%.1f%%" % (share * 100.0), 12, Color("e8f1f8"))
    # Hash lines streaming into the rack.
    for i in range(4):
        var px := fmod(t * 60.0 + i * 30.0, 120.0)
        c.draw_rect(Rect2(240.0 - px, 152.0 + (i % 2) * 6.0, 10.0, 2.0), col.darkened(0.2))
