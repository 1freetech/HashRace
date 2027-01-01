extends Node2D
## The HQ trophy case: one gold cup per award your company has won (Company
## of the Year gets the big orange one), and the training facility's sign
## once you build one. Sits on the ground beside the HQ.

const GOLD := Color("ffc93c")
const GOLD_D := Color("b8860b")
const GOLD_L := Color("fff1a8")
const COTY := Color("ff7a1a")
const GREEN := Color("39ff14")
const CASE_W := 96.0
const CASE_H := 58.0
const PER_ROW := 6

var world: Node

func setup(owner_world: Node) -> void:
    world = owner_world
    name = "FranchiseHQ"
    z_index = 38
    position = world.call("franchise_hq_anchor")

func _process(_delta: float) -> void:
    if world != null:
        var want: Vector2 = world.call("franchise_hq_anchor")
        if want.distance_to(position) > 0.5:
            position = want
            queue_redraw()

## The sign and its frame are neon: as bright at night as by day.
func _lit(c: Color) -> Color:
    return world.call("night_bright", c) if world.has_method("night_bright") else c

func _cup(at: Vector2, big: bool) -> void:
    var c := COTY if big else GOLD
    var s := 2.2 if big else 1.6
    # bowl, handles, stem, base
    draw_rect(Rect2(at + Vector2(-3, -9) * s, Vector2(6, 5) * s), c, true)
    draw_rect(Rect2(at + Vector2(-3, -9) * s, Vector2(6, 1) * s), GOLD_L, true)
    draw_rect(Rect2(at + Vector2(-4, -8) * s, Vector2(1, 2) * s), c, true)
    draw_rect(Rect2(at + Vector2(3, -8) * s, Vector2(1, 2) * s), c, true)
    draw_rect(Rect2(at + Vector2(-1, -4) * s, Vector2(2, 2) * s), GOLD_D, true)
    draw_rect(Rect2(at + Vector2(-3, -2) * s, Vector2(6, 2) * s), GOLD_D, true)

func _draw() -> void:
    if world == null:
        return
    var fr: Dictionary = world.get("franchise")
    if fr.is_empty():
        return
    var me: Dictionary = (fr.get("companies", {}) as Dictionary).get("player", {})
    var trophies: Array = me.get("trophies", [])
    # A glass cabinet on a stone plinth.
    var case_rect := Rect2(Vector2(-CASE_W * 0.5, -CASE_H), Vector2(CASE_W, CASE_H))
    draw_rect(Rect2(Vector2(-CASE_W * 0.5 - 2, -2), Vector2(CASE_W + 14, 11)), Color(0.05, 0.10, 0.06, 0.28), true)
    draw_rect(Rect2(Vector2(CASE_W * 0.5 + 2, -CASE_H + 10), Vector2(6, CASE_H)), Color(0.05, 0.10, 0.06, 0.24), true)
    draw_rect(Rect2(Vector2(-CASE_W * 0.5 - 6, -4), Vector2(CASE_W + 12, 10)), Color("151a22"), true)
    draw_rect(Rect2(Vector2(-CASE_W * 0.5 - 5, -3), Vector2(CASE_W + 10, 3)), Color("d9d4c3"), true)
    draw_rect(Rect2(Vector2(-CASE_W * 0.5 - 5, 0), Vector2(CASE_W + 10, 5)), Color("a8a491"), true)
    # Frame, dark back wall, and the lamp under the lid.
    draw_rect(case_rect.grow(2.0), Color("151a22"), true)
    draw_rect(case_rect.grow(1.0), Color("7d8a92"), true)
    draw_rect(case_rect, Color(0.03, 0.07, 0.07), true)
    draw_rect(Rect2(case_rect.position, Vector2(CASE_W, 12)), _lit(Color(0.20, 0.34, 0.27)), true)
    draw_rect(Rect2(case_rect.position + Vector2(0, 12), Vector2(CASE_W, 10)), _lit(Color(0.10, 0.19, 0.16)), true)
    draw_rect(Rect2(case_rect.position, Vector2(CASE_W, 2)), _lit(GREEN), true)
    # Two glass shelves; an empty case shows its words between them.
    if not trophies.is_empty():
        draw_rect(Rect2(Vector2(-CASE_W * 0.5, -CASE_H * 0.5 - 3), Vector2(CASE_W, 2)), Color(0.55, 0.85, 0.75, 0.55), true)
    draw_rect(Rect2(Vector2(-CASE_W * 0.5, -5), Vector2(CASE_W, 2)), Color(0.55, 0.85, 0.75, 0.55), true)
    var shown := mini(trophies.size(), PER_ROW * 2)
    for i in range(shown):
        var t: Dictionary = trophies[trophies.size() - shown + i]
        @warning_ignore("integer_division")
        var row := i / PER_ROW
        var col := i % PER_ROW
        var at := Vector2(-CASE_W * 0.5 + 10.0 + float(col) * 15.2, -CASE_H * 0.5 - 3.0 + float(row) * 27.0)
        _cup(at, String(t.get("id", "")) == "coty")
    # Daylight on the glass doors.
    for x: float in [-34.0, -24.0, 20.0]:
        var wide := 7.0 if x < -30.0 or x > 0.0 else 3.0
        draw_colored_polygon(PackedVector2Array([Vector2(x + 14, -CASE_H + 2), Vector2(x + 14 + wide, -CASE_H + 2),
            Vector2(x - 12 + wide, -6), Vector2(x - 12, -6)]), Color(0.85, 1.0, 0.95, 0.09))
    draw_rect(Rect2(Vector2(-1, -CASE_H + 2), Vector2(2, CASE_H - 4)), Color("7d8a92"), true)
    var font := ThemeDB.fallback_font
    var label := "TROPHIES %d" % trophies.size()
    var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
    draw_rect(Rect2(Vector2(-w * 0.5 - 6, -CASE_H - 21), Vector2(w + 12, 19)), Color(0, 0, 0, 0.92), true)
    draw_rect(Rect2(Vector2(-w * 0.5 - 6, -CASE_H - 21), Vector2(w + 12, 19)), _lit(GREEN), false, 1.0)
    draw_string(font, Vector2(-w * 0.5, -CASE_H - 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _lit(COTY))
    if trophies.is_empty():
        draw_string(font, Vector2(-CASE_W * 0.5, -CASE_H * 0.5 + 5), "WIN AWARDS", HORIZONTAL_ALIGNMENT_CENTER, CASE_W, 12, _lit(Color(0.45, 0.7, 0.5)))
    var level := int(me.get("facility", 0))
    if level > 0:
        var info: Dictionary = preload("res://systems/franchise_staff.gd").facility(level)
        var at: String = world.call("franchise_facility_lot") if world.has_method("franchise_facility_lot") else ""
        var sign := "%s  Lv.%d%s" % [String(info["name"]).to_upper(), level, ("  @ " + String(preload("res://scripts/lot_catalog.gd").lot(at).get("name", "")).to_upper()) if at != "" else ""]
        var sw := font.get_string_size(sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
        draw_rect(Rect2(Vector2(-sw * 0.5 - 6, 6), Vector2(sw + 12, 17)), Color(0, 0, 0, 0.92), true)
        draw_rect(Rect2(Vector2(-sw * 0.5 - 6, 6), Vector2(sw + 12, 17)), _lit(GREEN), false, 1.0)
        draw_string(font, Vector2(-sw * 0.5, 19), sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _lit(GREEN))
