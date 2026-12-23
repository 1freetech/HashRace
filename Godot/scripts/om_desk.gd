extends "res://scripts/desk_kit.gd"
## v0.229 The operations desk (F10): who runs the day-to-day, the rules they
## follow, their reports, and the robots you own.

const OM = preload("res://systems/ops_manager.gd")
const RobotArt = preload("res://scripts/robot_art.gd")
const FStaff = preload("res://systems/franchise_staff.gd")

func setup(owner_world: Node) -> void:
    build(owner_world, "OPERATIONS  //  your manager, their rules and your robots", Color("ffb347"),
        [["manager", "YOUR MANAGER"], ["rules", "RULES"], ["reports", "REPORTS"], ["robots", "YOUR ROBOTS"]], "F10")

func render() -> void:
    var om: Dictionary = world.call("om_info")
    if om.is_empty():
        summary.text = "Nobody runs operations yet. Appoint someone from your roster, or buy or lease a robot."
    else:
        summary.text = "%s runs operations  •  OM rating %d  •  %s  •  crews spent %s of this month's budget" % [String(om["name"]), int(om["rating"]),
            "costs %s a month" % money(float(om["month_cost"])) if float(om["month_cost"]) > 0.0 else "founder, no extra pay", money(float(om["spent"]))]
    match tab:
        "rules": _rules(om)
        "reports": _reports(om)
        "robots": _robots()
        _: _manager(om)

func _manager(om: Dictionary) -> void:
    if not om.is_empty():
        heading("RUNNING OPERATIONS", GOLD)
        var c := card(Color(0.12, 0.1, 0.04))
        _picture(c, om["look"])
        var col := VBoxContainer.new()
        col.custom_minimum_size = Vector2(840.0, 0.0)
        c.add_child(col)
        text(col, "%s  •  %s" % [String(om["name"]), String(om["job"])], 840.0, 20, GOLD)
        var p: Dictionary = om["perks"]
        text(col, "Sends a crew within %s of a fault and gets %d%% off its bill  •  checks hours, machines and power every %s  •  uptime +%.2f points%s" % [
            _days(float(p["respond_days"])), int(roundf((1.0 - float(p["crew_mult"])) * 100.0)), _days(float(p["check_days"])), float(p["uptime"]) * 100.0,
            "  •  %.1f%% better power contracts" % (float(p["power_cut"]) * 100.0) if float(p["power_cut"]) > 0.0 else ""], 840.0, 15)
        text(col, String(om["note"]), 840.0, 13, DIM)
        act(c, "REPORT NOW", true, func() -> void:
            close()
            world.call("om_call_over"), 130.0)
        act(c, "STEP DOWN", true, func() -> void: do(world.call("om_dismiss")), 130.0)
    heading("FROM YOUR ROSTER" if om.is_empty() else "WHO ELSE COULD DO IT")
    text(body, "People get extra pay for the job (%d%% of the market salary for their rating), learn from it and keep their usual role. They can also leave. Operations and leadership count most." % int(OM.ALLOWANCE * 100.0), 1330.0, 13, DIM)
    var rows: Array = world.call("om_candidates")
    for r in rows:
        if String(r["type"]) == "person" and not bool(r["current"]):
            _candidate(r)
    heading("ROBOTS YOU OWN OR LEASE")
    var any := false
    for r in rows:
        if String(r["type"]) == "robot" and not bool(r["current"]):
            any = true
            _candidate(r)
    var c2 := card()
    text(c2, "Robots cost more, react in half the time, never quit and need no pay. They don't learn on the job, but firmware updates raise their ratings." if not any else "Compare every model, its ratings and its specs on the ROBOTS page of the shop.", 1080.0, 14, DIM)
    act(c2, "ROBOTS MARKET", true, _market, 200.0)

func _market() -> void:
    close()
    world.call("open_shop_catalog", "ROBOTS")

func _candidate(r: Dictionary) -> void:
    var c := card()
    _picture(c, r["look"], 54.0)
    text(c, "%s\n%s" % [String(r["name"]), String(r["job"])], 380.0, 15)
    text(c, "OM %d" % int(r["rating"]), 80.0, 22, GREEN if int(r["rating"]) >= 70 else (AMBER if int(r["rating"]) >= 55 else RED))
    meter(c, float(r["rating"]) / 99.0, 160.0, GREEN if int(r["rating"]) >= 70 else AMBER)
    text(c, String(r["detail"]), 370.0, 13, DIM)
    act(c, "MAKE MANAGER", true, func() -> void: do(world.call("om_appoint", String(r["type"]), int(r["id"]))), 170.0)

func _rules(om: Dictionary) -> void:
    var rules: Dictionary = world.call("om_rules")
    if om.is_empty():
        text(body, "Set these now if you like: they start working as soon as you appoint a manager.", 1330.0, 14, AMBER)
    var top := card()
    text(top, "Rules take effect at once. Your manager only does what these allow, and tells you what they did in the next report.", 1080.0, 14, DIM)
    act(top, "USE RECOMMENDED", true, func() -> void: do(world.call("om_use_recommended")), 200.0)
    for row in [["repairs", "FAULTS", OM.REPAIR_RULES], ["hours", "RUN SCHEDULE", OM.HOUR_RULES], ["machines", "OLD MACHINES", OM.MACHINE_RULES],
            ["power", "POWER CONTRACTS", OM.POWER_RULES], ["reports", "REPORTS TO YOU", OM.REPORT_RULES]]:
        var key := String(row[0])
        option_row(String(row[1]), row[2], String(rules[key]), String(OM.RECOMMENDED[key]), func(id: String) -> void: do(world.call("om_set_rule", key, id)))

func _reports(om: Dictionary) -> void:
    var pending: Array = world.call("om_pending_log")
    if not om.is_empty():
        heading("SINCE THE LAST REPORT", GOLD)
        var c := card(Color(0.05, 0.07, 0.09), true)
        if pending.is_empty():
            text(c, "Nothing to fix, sell or sign yet.", 1300.0, 15, DIM)
        for e in pending:
            text(c, "%s   %s" % [String(e["date"]), String(e["text"])], 1300.0, 14)
    var past: Array = world.call("om_reports")
    heading("PAST REPORTS")
    if past.is_empty():
        text(card(), "No reports yet.", 1300.0, 15, DIM)
    for r in past:
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, "%s  •  %s" % [String(r["date"]), String(r["who"])], 1300.0, 15, CYAN)
        text(c, "\n".join(r["pages"]), 1300.0, 14)

func _robots() -> void:
    var owned: Array = world.call("robot_rows")
    var fault_cut := (1.0 - float(world.call("robots_fault_mult"))) * 100.0
    heading("YOUR ROBOTS")
    text(body, "Robots on site duty cut equipment faults: %.0f%% fewer right now (at most %d%%). The operations manager's job doesn't stop a robot patrolling." % [fault_cut, int(OM.PATROL_CAP * 100.0)], 1330.0, 14, DIM)
    if owned.is_empty():
        text(card(), "You don't own or lease any robots.", 1300.0, 15, DIM)
    for r in owned:
        var c := card()
        _picture(c, {"robot": String(r["model"])}, 72.0)
        text(c, "%s\nRating %d  •  %s\n%s" % [String(r["name"]), int(r["ovr"]), "OM rating %d" % int(r["om"]) if bool(r["can_lead"]) else "patrol only", String(r["terms"])], 420.0, 15)
        text(c, "Firmware %d of %d. The next update adds %d to every rating." % [int(r["firmware"]), OM.FIRMWARE_MAX, OM.FIRMWARE_GAIN] if int(r["firmware"]) < OM.FIRMWARE_MAX else "Firmware is as new as it gets.", 260.0, 13, DIM)
        var uid := int(r["uid"])
        if bool(r["can_lead"]):
            act(c, "IS YOUR MANAGER" if bool(r["is_om"]) else "MAKE MANAGER", not bool(r["is_om"]), func() -> void: do(world.call("om_appoint", "robot", uid)), 150.0)
        act(c, "UPDATE %s" % money(float(r["firmware_cost"])), bool(r["can_update"]), func() -> void: do(world.call("robot_update", uid)), 150.0)
        act(c, "RETURN IT" if bool(r["leased"]) else "SELL %s" % money(float(r["resale"])), true, func() -> void: do(world.call("robot_sell", uid)), 150.0)
    act(card(), "ROBOTS MARKET", true, _market, 200.0)

static func _days(d: float) -> String:
    if d < 1.0:
        return "%d hours" % maxi(1, int(roundf(d * 24.0)))
    return "%.1f days" % d if absf(d - roundf(d)) > 0.05 else ("1 day" if int(roundf(d)) == 1 else "%d days" % int(roundf(d)))

## The manager's face: a robot or a member of the campus cast.
func _picture(parent: Control, look: Dictionary, height: float = 96.0) -> void:
    var tex := TextureRect.new()
    tex.custom_minimum_size = Vector2(height * 0.75, height)
    tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    if look.has("robot"):
        if String(look["robot"]) == "patch":
            tex.queue_free()
            var pic := PatchPic.new()
            pic.custom_minimum_size = Vector2(height * 1.4, height)
            parent.add_child(pic)
            return
        tex.texture = RobotArt.frames(String(look["robot"]))[0]
    else:
        var V := preload("res://scripts/character_variants.gd")
        var part := AtlasTexture.new()
        part.atlas = V.cast_texture()
        part.region = V.cast_region(int(look["cast"]), "down", 0)
        tex.texture = part
    parent.add_child(tex)

class PatchPic extends Control:
    func _draw() -> void:
        var s := minf(size.x / 240.0, size.y / 170.0)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
        RobotArt.draw_shop(self, "patch", 0.0)
