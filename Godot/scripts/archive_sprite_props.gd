extends Node2D
class_name HashRaceArchiveSpriteProps

# Site props: the switchgear, cooling, safety and utility kit in the fenced
# equipment yards. Each item is full-resolution pixel art drawn at its final
# size by tools/generate_site_props.py (no runtime upscaling). The old 32 px
# sheets stay in art/props/hr_sprite_sheets as the source reference; SHEETS
# keeps their grouping so stations, interactions and saves are unchanged.
const LIVE_PROP_TARGET_HEIGHT_PX := 72.0
const LIVE_PROP_MAX_WIDTH_PX := 96.0
const LIVE_PROP_COLLISION_HEIGHT := 16.0
const LIVE_PROP_SPACING_PX := 108.0
const SITE_PROP_DIR := "res://art/props/site_props/"

const SHEETS = [
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_ats_handhole_bollards_96x32.png","cell":32,"names":["ats","handhole","bollards"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_cooling_electrical_energy_96x32.png","cell":32,"names":["cooling_unit","electrical_unit","energy_unit"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_harmonicfilter_bench_lightning_192x64.png","cell":64,"names":["harmonic_filter","bench","lightning_protection"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_loadbank_eyewash_cablereel_96x32.png","cell":32,"names":["load_bank","eyewash","cable_reel"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_mv_hydrant_truckscale_96x32.png","cell":32,"names":["mv_equipment","hydrant","truck_scale"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_mvtermination_diag_weather_96x32.png","cell":32,"names":["mv_termination","diagnostic_station","weather_station"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_power_cooling_washdown_96x32.png","cell":32,"names":["power_service","cooling_service","washdown_station"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_pump_salt_trench_96x32.png","cell":32,"names":["pump","salt_storage","trench"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_security_firewall_cctv_oilwater_96x32.png","cell":32,"names":["security_firewall","cctv","oil_water_separator"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_statcom_fiberped_gate_96x32.png","cell":32,"names":["statcom","fiber_pedestal","gate_control"]},
    {"path":"res://art/props/hr_sprite_sheets/2026-10-04_telecom_air_drain_192x64.png","cell":64,"names":["telecom","compressed_air","drain"]},
]

const CLUSTER_ANCHORS = [
    Vector2i(400, 700), Vector2i(730, 700), Vector2i(1060, 700), Vector2i(1390, 700),
    Vector2i(400, 820), Vector2i(730, 820), Vector2i(1060, 820), Vector2i(1390, 820),
    Vector2i(400, 940), Vector2i(730, 940), Vector2i(1060, 940),
]

const NONBLOCKING = {
    "handhole": true,
    "bench": true,
    "eyewash": true,
    "hydrant": true,
    "weather_station": true,
    "cctv": true,
    "drain": true,
}

var live_sprites: Array[Sprite2D] = []
var collision_footprints: Array[Rect2] = []
var loaded_sheet_count: int = 0

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    y_sort_enabled = true
    _build_props()
    call_deferred("_connect_navigation_refresh")

func _build_props() -> void:
    # Each prop is drawn at full size (tools/generate_site_props.py writes one
    # PNG per item, one image pixel per world pixel), so nothing is upscaled.
    # SHEETS still names the items and groups them into the same stations.
    for sheet_index in range(SHEETS.size()):
        var spec: Dictionary = SHEETS[sheet_index]
        var names: Array = Array(spec["names"])
        var sheet_ok := true
        for cell_index in range(names.size()):
            var cell_texture: Texture2D = _site_prop_texture(String(names[cell_index]))
            if cell_texture == null:
                sheet_ok = false
                continue
            var pixel_art := Vector2i(cell_texture.get_size())
            var sprite := Sprite2D.new()
            sprite.name = "ArchiveProp_%s" % String(names[cell_index]).to_pascal_case()
            sprite.texture = cell_texture
            sprite.centered = true
            # Authored at display size: no Sprite2D scaling, nearest filtering,
            # feet on the shared ground line.
            sprite.scale = Vector2.ONE
            sprite.offset = Vector2(0.0, -float(pixel_art.y) * 0.5)
            sprite.position = _ground_position(sheet_index, cell_index)
            sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
            sprite.set_meta("hashrace_archive_sheet", String(spec["path"]))
            sprite.set_meta("hashrace_archive_sheet_index", sheet_index)
            sprite.set_meta("hashrace_archive_cell", cell_index)
            sprite.set_meta("hashrace_site_prop_art", SITE_PROP_DIR + String(names[cell_index]) + ".png")
            sprite.set_meta("hashrace_authored_scale", true)
            sprite.set_meta("hashrace_pixel_grid_size", pixel_art)
            sprite.set_meta("hashrace_live_display_height_px", float(pixel_art.y))
            # The live world's painter interleaves equipment with player and
            # facility feet. Keep the node for interactions/tint/placement, but
            # do not also draw its child canvas on top of the entire world.
            var host := get_parent()
            if host != null and host.has_method("_v080_draw_archive_prop"):
                sprite.set_meta("hashrace_world_depth_drawn", true)
                sprite.visible = false
            add_child(sprite)
            live_sprites.append(sprite)

            var prop_name: String = String(names[cell_index])
            if not NONBLOCKING.has(prop_name):
                var display_width: float = float(pixel_art.x)
                var collision_width: float = clampf(display_width * 0.72, 34.0, 72.0)
                collision_footprints.append(Rect2(
                    sprite.position.x - collision_width * 0.5,
                    sprite.position.y - LIVE_PROP_COLLISION_HEIGHT,
                    collision_width,
                    LIVE_PROP_COLLISION_HEIGHT
                ))
        if sheet_ok:
            loaded_sheet_count += 1

## The full-size drawing for one item. Falls back to reading the PNG directly
## when the project has not been imported yet (fresh headless checkouts).
func _site_prop_texture(item: String) -> Texture2D:
    var path := SITE_PROP_DIR + item + ".png"
    if ResourceLoader.exists(path):
        var imported := load(path) as Texture2D
        if imported != null:
            return imported
    var image := Image.load_from_file(ProjectSettings.globalize_path(path))
    if image == null or image.is_empty():
        push_error("HashRaceArchiveSpriteProps: missing site prop art %s" % path)
        return null
    return ImageTexture.create_from_image(image)

func _ground_position(sheet_index: int, cell_index: int) -> Vector2:
    var anchor: Vector2i = CLUSTER_ANCHORS[sheet_index]
    return Vector2(float(anchor.x) + float(cell_index - 1) * LIVE_PROP_SPACING_PX, float(anchor.y))

func _connect_navigation_refresh() -> void:
    var host: Node = get_parent()
    if host == null:
        return
    var inventory: Variant = host.get("infrastructure_inventory")
    var inventory_object: Object = inventory as Object
    if inventory_object != null and inventory_object.has_signal("deployment_changed"):
        var callback := Callable(self, "_register_navigation")
        if not inventory_object.is_connected("deployment_changed", callback):
            inventory_object.connect("deployment_changed", callback, CONNECT_DEFERRED)
    _register_navigation()

func _register_navigation() -> void:
    var host: Node = get_parent()
    if host == null:
        return
    var navigation: Variant = host.get("grid_nav")
    if navigation == null or not navigation.has_method("block_rect"):
        return
    for footprint in collision_footprints:
        navigation.call("block_rect", footprint)

func live_sprite_count() -> int:
    return live_sprites.size()

func live_sheet_count() -> int:
    return loaded_sheet_count

func debug_ready() -> bool:
    if loaded_sheet_count != SHEETS.size() or live_sprites.size() != 33:
        return false
    if collision_footprints.size() < 20:
        return false
    for sprite in live_sprites:
        if sprite == null or sprite.texture == null or sprite.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
            return false
        var displayed_size: Vector2 = sprite.texture.get_size() * sprite.scale
        if sprite.scale != Vector2.ONE:
            return false
        if displayed_size.x > LIVE_PROP_MAX_WIDTH_PX + 1.0:
            return false
        if displayed_size.y > LIVE_PROP_TARGET_HEIGHT_PX + 1.0:
            return false
        # Some legitimate overview props are intentionally shallow (handholes,
        # trench/drain cells) or narrow (pedestals). Reject only sprites that
        # are tiny in both dimensions rather than invalidating their aspect ratio.
        if displayed_size.x < 18.0 and displayed_size.y < 18.0:
            return false
    return true
