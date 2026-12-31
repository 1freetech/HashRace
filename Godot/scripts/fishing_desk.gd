extends "res://scripts/desk_kit.gd"

# The tackle box (SHIFT+F, or MENU > FISHING): rods and bait, the fish log and
# where each kind lives. The rules are in systems/fishing.gd.

const Fishing = preload("res://systems/fishing.gd")
const FishArt = preload("res://scripts/fishing_art.gd")
const Hud = preload("res://scripts/fishing_hud.gd")
const Units = preload("res://systems/units.gd")

const LOG_COLUMNS := 5

## A picture from one of the two atlases on a bit of water or a plain card.
class Pic extends Control:
    var tex: Texture2D
    var region := Rect2()
    var tint := Color.WHITE
    var water := false
    func _draw() -> void:
        if water:
            for i in range(8):
                draw_rect(Rect2(0.0, size.y * float(i) / 8.0, size.x, size.y / 8.0 + 1.0), Color("1d5a78").lerp(Color("0a2233"), float(i) / 7.0), true)
        else:
            draw_rect(Rect2(Vector2.ZERO, size), Color("10161a"), true)
        FishArt.draw_in(self, tex, region, Rect2(Vector2.ZERO, size).grow(-4.0), tint)

func setup(owner_world: Node) -> void:
    build(owner_world, "FISHING  //  tackle box and fish log", Color("39ff14"),
        [["tackle", "RODS & BAIT"], ["log", "FISH LOG"], ["waters", "WHERE TO FISH"]], "Esc")

func state() -> Dictionary:
    return world.call("fishing_state")

func _pic(parent: Control, tex: Texture2D, region: Rect2, box: Vector2, water: bool = false, tint: Color = Color.WHITE) -> void:
    var p := Pic.new()
    p.tex = tex
    p.region = region
    p.water = water
    p.tint = tint
    p.custom_minimum_size = box
    p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(p)

func render() -> void:
    var s := state()
    summary.text = "%d of %d kinds in the log  •  %d fish caught and let go  •  %d casts" % [Fishing.species_caught(s), Fishing.fish_count(), Fishing.total_caught(s), int(s["casts"])]
    match tab:
        "log": _log(s)
        "waters": _waters(s)
        _: _tackle(s)

func _tackle(s: Dictionary) -> void:
    heading("HOW IT WORKS", GOLD)
    var how := card(Color(0.04, 0.09, 0.05))
    text(how, "Walk to any shore, pier or the ice and press F. Hold SPACE and let go to cast. When the bobber goes under, press SPACE. Then hold SPACE to reel, and let go whenever the fish pulls: too much tension snaps the line. It is only for fun: every fish goes back, and nothing here touches the company beyond the price of a rod.", 1310.0, 15)
    heading("RODS")
    for r in Fishing.RODS:
        var id := String(r["id"])
        var own: bool = id in s["rods"]
        var using := own and String(s["rod"]) == id
        var c := card(Color(0.05, 0.12, 0.06) if using else Color(0.06, 0.08, 0.1))
        _pic(c, FishArt.TACKLE_TEX, FishArt.tackle_region(id), Vector2(232.0, 104.0))
        var col := VBoxContainer.new()
        col.custom_minimum_size = Vector2(830.0, 0.0)
        col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        c.add_child(col)
        text(col, String(r["name"]), 820.0, 20, GOLD)
        text(col, String(r["blurb"]), 820.0, 14)
        text(col, "Line takes %d%% more pull  •  reels %d%% faster  •  %.1f seconds to answer a bite  •  rare fish %d%% likelier" % [
            roundi((float(r["forgive"]) - 1.0) * 100.0), roundi((float(r["reel"]) - 1.0) * 100.0), float(r["hook"]), roundi((float(r["luck"]) - 1.0) * 100.0)] if float(r["forgive"]) > 1.0
            else "All you need  •  %.1f seconds to answer a bite" % float(r["hook"]), 820.0, 13, CYAN)
        if using:
            text(c, "IN YOUR HANDS", 190.0, 15, GREEN)
        elif own:
            act(c, "USE THIS ROD", true, func() -> void: do(world.call("fishing_use_rod", id)), 190.0)
        else:
            act(c, "BUY  $%d" % int(r["price"]), float((world.get("player") as Dictionary).get("cash", 0.0)) >= float(r["price"]), func() -> void: do(world.call("fishing_buy_rod", id)), 190.0)
    heading("BAIT  (free with any rod)")
    var row := card()
    for b in Fishing.BAITS:
        var id := String(b["id"])
        var using := String(s["bait"]) == id
        var col := VBoxContainer.new()
        col.custom_minimum_size = Vector2(430.0, 0.0)
        row.add_child(col)
        _pic(col, FishArt.TACKLE_TEX, FishArt.tackle_region(id), Vector2(180.0, 72.0))
        text(col, String(b["name"]), 420.0, 17, GOLD)
        text(col, String(b["blurb"]), 420.0, 13)
        if using:
            text(col, "ON THE HOOK", 190.0, 15, GREEN)
        else:
            act(col, "USE", true, func() -> void: do(world.call("fishing_use_bait", id)), 120.0)

func _log(s: Dictionary) -> void:
    var log: Dictionary = s["log"]
    for part: Array in [["FISH", false], ["ODD FINDS", true]]:
        heading(String(part[0]))
        var grid := GridContainer.new()
        grid.columns = LOG_COLUMNS
        grid.add_theme_constant_override("h_separation", 10)
        grid.add_theme_constant_override("v_separation", 10)
        body.add_child(grid)
        for sp in Fishing.SPECIES:
            if Fishing.is_fish(sp) == bool(part[1]):
                continue
            _entry(grid, sp, log.get(String(sp["id"]), {}))

func _entry(grid: GridContainer, sp: Dictionary, row: Dictionary) -> void:
    var known := not row.is_empty()
    var rarity := int(sp["rarity"])
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(260.0, 262.0)
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.05, 0.07, 0.08)
    box.border_color = Color(Hud.RARITY_COLORS[rarity], 0.75 if known else 0.2)
    box.set_border_width_all(1)
    box.set_corner_radius_all(6)
    box.set_content_margin_all(10)
    p.add_theme_stylebox_override("panel", box)
    grid.add_child(p)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 2)
    p.add_child(col)
    _pic(col, FishArt.FISH_TEX, FishArt.fish_region(String(sp["id"])), Vector2(238.0, 136.0), true, Color.WHITE if known else Color(0.01, 0.06, 0.10, 0.85))
    if known:
        text(col, String(sp["name"]), 236.0, 16, Color("ff7a1a"))
        if Fishing.is_fish(sp):
            text(col, "Best %s" % Hud.size_text(float(row["cm"]), float(row["kg"])), 236.0, 13, GREEN)
        else:
            text(col, "Found %d" % int(row["n"]), 236.0, 13, GREEN)
        text(col, "%s  •  caught %d" % [String(Fishing.RARITY_NAMES[rarity]), int(row["n"])] if Fishing.is_fish(sp) else String(Fishing.RARITY_NAMES[rarity]), 236.0, 12, Hud.RARITY_COLORS[rarity])
        text(col, String(sp["note"]), 236.0, 11, DIM)
    else:
        text(col, "?  ?  ?", 236.0, 16, DIM)
        text(col, String(Fishing.RARITY_NAMES[rarity]), 236.0, 12, Color(Hud.RARITY_COLORS[rarity], 0.7))
        if Fishing.is_fish(sp):
            var homes: Array = (sp["in"] as Array).map(func(w: String) -> String: return String(Fishing.WATERS[w]["name"]).trim_prefix("The "))
            text(col, "Lives in: " + ", ".join(PackedStringArray(homes)), 236.0, 12, DIM)

func _waters(s: Dictionary) -> void:
    var times := {"": "any hour", "day": "best by day", "night": "best at night", "dusk": "best at dawn and dusk"}
    for key in Fishing.WATERS:
        var w: Dictionary = Fishing.WATERS[key]
        var c := card(Color(0.05, 0.08, 0.1), true)
        text(c, "%s  •  %s" % [String(w["name"]), String(w["where"])], 1320.0, 18, Color("ff7a1a"))
        for sp in Fishing.living_in(String(key)):
            var known: bool = (s["log"] as Dictionary).has(String(sp["id"]))
            var line := "%s  •  %s  •  %s  •  %s" % [String(sp["name"]) if known else "?  ?  ?", String(Fishing.RARITY_NAMES[int(sp["rarity"])]).to_lower(),
                String(times[String(sp["when"])]), "likes " + String(Fishing.bait(String(sp["bait"]))["name"]).to_lower()]
            text(c, line, 1320.0, 14, GREEN if known else DIM)
