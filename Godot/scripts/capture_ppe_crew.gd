extends SceneTree
## Runtime proof for the v0.190 PPE crew: work clothes + backpack by default,
## no scouter, gear drawn only when worn, site safety check on entry, Gear
## Locker purchases, and the full data center catalog.
## Run: xvfb-run -a godot --audio-driver Dummy --path Godot --rendering-method gl_compatibility --script res://scripts/capture_ppe_crew.gd

const Ppe = preload("res://scripts/ppe_catalog.gd")
const OUTPUT_DIR := "res://../visual-proof/ppe-crew"

var scene: Node2D

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("PPE CREW PROOF FAIL: " + message)
    quit(1)

func _frames(count: int) -> void:
    for _i in range(count):
        await process_frame

func _shot(name: String) -> bool:
    scene.queue_redraw()
    await _frames(6)
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        return false
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
    return image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT_DIR, name])) == OK

func _entity_index(kind: String) -> int:
    var entities: Array = scene.get("entities")
    for i in range(entities.size()):
        if String(Dictionary(entities[i]).get("kind", "")) == kind:
            return i
    return -1

func _run() -> void:
    var packed := load("res://scenes/world.tscn") as PackedScene
    scene = packed.instantiate() as Node2D
    root.add_child(scene)
    await _frames(12)
    await create_timer(0.3).timeout
    var player: Dictionary = scene.get("player")
    if player.is_empty():
        _fail("player missing")
        return
    player["cash"] = maxf(float(player["cash"]), 250000.0)

    # Default look: work clothes + backpack, no scouter, no site PPE.
    if not Ppe.equipped_in(player, "pack") == "field_backpack":
        _fail("new crew member should start with the field backpack on")
        return
    for slot in ["glasses", "ear", "gloves", "boots", "scouter"]:
        if Ppe.equipped_in(player, slot) != "":
            _fail("new crew member should not start with %s gear" % slot)
            return
    if not bool(scene.call("debug_v190_ppe_ready")):
        _fail("PPE runtime (catalog, audit, gear layers, locker) not ready")
        return
    var inventory = scene.get("infrastructure_inventory")
    if int(inventory.call("catalog_size")) < 66:
        _fail("data center catalog is incomplete")
        return

    var cam: Camera2D = scene.get("camera")
    var rep_pos: Vector2 = scene.get("rep_pos")
    if cam != null:
        cam.zoom = Vector2(2.6, 2.6)
        cam.position = rep_pos
    scene.call("_clear_detail_panels")
    var base_uptime := float(scene.call("_uptime_without_grid_penalty"))
    if not await _shot("01-starter-workwear"):
        _fail("capture failed")
        return

    # Site safety check at your own mining HQ.
    var hq := _entity_index("hq")
    scene.call("_open_entity", hq)
    await _frames(3)
    var title: Label = scene.get("dialog_title")
    if not String(title.text).begins_with("SITE SAFETY CHECK"):
        _fail("HQ did not run the site safety check without PPE: " + String(title.text))
        return
    if not await _shot("02-site-safety-check"):
        _fail("capture failed")
        return
    var cash_before := float(player["cash"])
    scene.call("_v190_gear_up_and_enter", hq, "mining")
    await _frames(3)
    if not Ppe.missing_for(player, "mining").is_empty():
        _fail("GEAR UP did not leave the player compliant")
        return
    if float(player["cash"]) >= cash_before:
        _fail("GEAR UP did not charge for the gear")
        return
    if String(title.text).begins_with("SITE SAFETY CHECK"):
        _fail("HQ still blocked after gearing up")
        return
    var text: Label = scene.get("dialog_text")
    if not String(text.text).begins_with("SITE // PPE OK") or not ("DATA CENTER" in String(text.text)):
        _fail("HQ dialog is missing the compact site status: " + String(text.text).left(120))
        return
    var geared_uptime := float(scene.call("_uptime_without_grid_penalty"))
    if not (geared_uptime > base_uptime):
        _fail("PPE compliance did not restore uptime (%.4f -> %.4f)" % [base_uptime, geared_uptime])
        return
    if not await _shot("03-hq-after-gear-up"):
        _fail("capture failed")
        return
    scene.call("_v190_open_site_audit")
    await _frames(2)
    var report_rows: VBoxContainer = scene.get("report_rows")
    if String(title.text) != "DATA CENTER AUDIT // EVERY SYSTEM ON SITE" or report_rows == null or report_rows.get_child_count() < 15:
        _fail("site audit page does not list every data center system")
        return
    if not await _shot("03b-site-audit"):
        _fail("capture failed")
        return

    # Full kit + scouter from the Gear Locker.
    for id in ["leather_gloves", "scouter", "first_aid_kit", "two_way_radio"]:
        Ppe.buy(player, id)
    scene.call("_clear_detail_panels")
    scene.queue_redraw()
    if not Ppe.is_equipped(player, "scouter") or not Ppe.is_equipped(player, "first_aid_kit"):
        _fail("bought gear is not worn / carried")
        return
    if not await _shot("04-full-ppe-with-scouter"):
        _fail("capture failed")
        return
    scene.call("_show_gear_locker", "electrical")
    await _frames(3)
    if not await _shot("05-gear-locker"):
        _fail("capture failed")
        return
    scene.call("_clear_detail_panels")

    # A partner substation needs electrical PPE on top of the basics.
    var utility := -1
    var entities: Array = scene.get("entities")
    for i in range(entities.size()):
        var e: Dictionary = entities[i]
        if String(e.get("kind", "")) == "partner" and Ppe.profile_for(e, scene.get("PARTNERS")) == "electrical":
            utility = i
    if utility < 0:
        _fail("no utility partner found")
        return
    scene.call("_open_entity", utility)
    await _frames(2)
    if not String(title.text).begins_with("SITE SAFETY CHECK"):
        _fail("substation did not require electrical PPE")
        return
    var fine_cash := float(player["cash"])
    scene.call("_v190_enter_without_ppe", utility, "electrical")
    await _frames(2)
    if not is_equal_approx(float(player["cash"]), fine_cash - 5000.0) or String(title.text).begins_with("SITE SAFETY CHECK"):
        _fail("entering without PPE did not fine and admit")
        return
    if not ("ON SITE:" in String(text.text)):
        _fail("institution equipment not listed")
        return

    # Negotiation table: the live player model and the real counterparty.
    var negotiation: Node = scene.call("start_negotiation", 0)
    if negotiation == null:
        _fail("negotiation did not open")
        return
    await create_timer(1.3).timeout
    var context_ok: bool = bool(negotiation.call("debug_ready"))
    var mine: TextureRect = negotiation.get("player_portrait")
    var live_texture: Texture2D = scene.get("v144_player_texture")
    if not context_ok or mine == null or (mine.texture as AtlasTexture).atlas != live_texture:
        _fail("negotiation portrait is not the live player model")
        return
    negotiation.call("debug_type_offer", "9,500")
    await _frames(2)
    if not await _shot("06-negotiation-table"):
        _fail("capture failed")
        return
    negotiation.queue_free()
    await _frames(2)

    print("PPE CREW PROOF PASS: starter workwear + backpack, no default scouter, HQ safety check, gear-up purchase, audit, uptime %.4f -> %.4f, electrical citation, locker; %s" % [base_uptime, geared_uptime, ProjectSettings.globalize_path(OUTPUT_DIR)])
    quit(0)
