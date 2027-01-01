extends "res://scripts/world_landmarks.gd"

# v0.165: preserve the full proven gameplay inheritance chain while making the
# existing validated diesel_generator atlas asset a deployable campus source.
# This head also owns dynamic energy collision cleanup and restores NPC visual
# identity without changing the approved player sprite-sheet path.
const V165_DIESEL_ASSET_ID := "diesel_generator"
const V165_DIESEL_REVISION := 2
const APPROVED_DIESEL_ART := preload("res://art/energy/diesel_generator.png")
const APPROVED_HYDROGEN_ART := preload("res://art/energy/hydrogen_fuel_cell.png")
const HYDROGEN_ASSET_ID := "hydrogen_fuel_cell"
const OilPumpjack = preload("res://scripts/oil_pumpjack.gd")
const GeothermalPlant = preload("res://scripts/geothermal_plant.gd")
const LpgGeneratorArt = preload("res://scripts/lpg_generator_art.gd")
const MethaneGeneratorArt = preload("res://scripts/methane_generator_art.gd")
const CoalPlantArt = preload("res://scripts/coal_plant_art.gd")
const DryCoolerArt = preload("res://scripts/dry_cooler_art.gd")
const AiRackArt = preload("res://scripts/ai_operations_rack_art.gd")
const HydroLoopArt = preload("res://scripts/hydro_loop_art.gd")
const SubstationArt = preload("res://scripts/electrical_substation_art.gd")
const BackupArt = preload("res://scripts/backup_generator_art.gd")
const TransformerArt = preload("res://scripts/kva_transformer_art.gd")
const FEEDER_LOSS_SAVING := 0.02
const FEEDER_LIMIT_MW := 2.0
const FuelTankArt = preload("res://scripts/fuel_tank_art.gd")
# Fictional campaign price per MWh delivered by an existing diesel module.
const RESERVED_FUEL_PRICE_PER_MWH := 110.0
const DEDICATED_POWER_ART := {
    OilPumpjack.ITEM_ID: OilPumpjack,
    GeothermalPlant.ITEM_ID: GeothermalPlant,
    LpgGeneratorArt.ITEM_ID: LpgGeneratorArt,
    MethaneGeneratorArt.ITEM_ID: MethaneGeneratorArt,
    CoalPlantArt.ITEM_ID: CoalPlantArt,
    DryCoolerArt.ITEM_ID: DryCoolerArt,
    AiRackArt.ITEM_ID: AiRackArt,
    HydroLoopArt.ITEM_ID: HydroLoopArt,
    SubstationArt.ITEM_ID: SubstationArt,
    BackupArt.ITEM_ID: BackupArt,
    FuelTankArt.ITEM_ID: FuelTankArt,
    TransformerArt.ITEM_ID: TransformerArt,
}
var ai_rack_facing := 0
var ai_rack_pad := Vector2.ZERO
var ai_rack_rect := Rect2()
var ai_rack_owned_cells: Array[Vector2i] = []

var hydro_loop_facing := 2
var hydro_loop_pad := Vector2.ZERO
var hydro_loop_rect := Rect2()
var hydro_loop_owned_cells: Array[Vector2i] = []

var substation_facing := 2
var substation_pad := Vector2.ZERO
var substation_rect := Rect2()
var substation_owned_cells: Array[Vector2i] = []
var backup_facing := 2
var backup_pad := Vector2.ZERO
var backup_rect := Rect2()
var backup_owned_cells: Array[Vector2i] = []

var kva_transformer_facing := 2
var kva_transformer_pad := Vector2.ZERO
var kva_transformer_rect := Rect2()
var kva_transformer_owned_cells: Array[Vector2i] = []

var fuel_tank_facing := 2
var fuel_tank_pad := Vector2.ZERO
var fuel_tank_rect := Rect2()
var fuel_tank_owned_cells: Array[Vector2i] = []

var cooler_facing := 2
var cooler_pad := Vector2.ZERO
var cooler_rect := Rect2()
var cooler_owned_cells: Array[Vector2i] = []

var coal_facing := 0
var coal_pad := Vector2.ZERO
var coal_rect := Rect2()
var coal_owned_cells: Array[Vector2i] = []

var methane_facing := 0
var methane_pad := Vector2.ZERO
var methane_rect := Rect2()
var methane_owned_cells: Array[Vector2i] = []

var lpg_facing := 0
var lpg_pad := Vector2.ZERO
var lpg_rect := Rect2()
var lpg_owned_cells: Array[Vector2i] = []

var geothermal_facing := 0
var geothermal_pad := Vector2.ZERO
var geothermal_rect := Rect2()
var geothermal_owned_cells: Array[Vector2i] = []
var pumpjack_facing := 0
var pumpjack_pad := Vector2.ZERO
var pumpjack_rect := Rect2()
var pumpjack_owned_cells: Array[Vector2i] = []
const APPROVED_POWER_CLEARANCE := Vector2(0, -64)
const HYDROGEN_BACKUP_OFFSET := Vector2(-144, 0)
var hydrogen_rect := Rect2()
var hydrogen_foot := Rect2()
var hydrogen_owned_cells: Array[Vector2i] = []
var approved_energy_late: Array[Dictionary] = []
const V165_CLEANUP_REVISION := 1
const V165_NPC_LABEL_DISTANCE := 300.0
const V165_NPC_CONTRACT_REVISION := 1
const V165_RIVAL_RELATIONSHIP_REVISION := 1
const V165_RIVAL_CONTRACT_REVISION := 1

# Whole-map proof needs camera-aware terrain culling, and this is the first
# authored NPC sheet used by the live campaign rather than a procedural stand-in.
const V165_WHOLE_MAP_RENDER_REVISION := 1
const V165_FIELD_OPERATOR_SHEET: Texture2D = preload("res://art/sprites/hashrace_field_operator_16frame.png")
const V165_FIELD_OPERATOR_COLUMNS := 4
const V165_FIELD_OPERATOR_ROWS := 4
const V165_FIELD_OPERATOR_ROWS_BY_FACING := {"down": 0, "left": 1, "right": 2, "up": 3}
var field_operator_motion := CampusNpcMotion.new()
var field_operator_frame_drawn := Vector2i(-1, -1)
var imani_motion := CampusNpcMotion.new()
var imani_frame_drawn := Vector2i(-1, -1)
var rook_motion := CampusNpcMotion.new()
var rook_frame_drawn := Vector2i(-1, -1)
var juno_motion := CampusNpcMotion.new()
var juno_frame_drawn := Vector2i(-1, -1)

const CampusNpcArt = preload("res://scripts/campus_npc_art.gd")
const ImaniArt = preload("res://scripts/imani_vale_art.gd")
const RookArt = preload("res://scripts/rook_calder_art.gd")
const JunoArt = preload("res://scripts/juno_kade_art.gd")
const CampusTerrainLayer = preload("res://scripts/campus_terrain_layer.gd")
const CityGrounds = preload("res://scripts/city_grounds.gd")
const NightLights = preload("res://scripts/night_lights.gd")
const FacilityNight = preload("res://scripts/facility_night.gd")
const TutorialBot = preload("res://scripts/tutorial_bot.gd")
const NeonStyle = preload("res://autoloads/neon_ui.gd")
const CampusScenery = preload("res://scripts/campus_scenery.gd")
const CharacterVariants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
var v165_player_look_key := ""
var v165_player_display: Texture2D
const CampusAtmosphere = preload("res://scripts/campus_atmosphere.gd")
var campus_atmosphere: CanvasLayer
const SCENERY_CAMPUS_CLEARANCE := 700.0
var campus_terrain_layer: Node2D
var city_grounds: Node2D
var campus_scenery_built := false
# Each item: {"kind": int, "base": Vector2, "texture": Texture2D}
var campus_trees: Array[Dictionary] = []
var campus_ground_scenery: Array[Dictionary] = []
var campus_tree_blocked_cells: Array[Vector2i] = []
const CampusNpcMotion = preload("res://scripts/campus_npc_motion.gd")
const CampusNpcPlacement = preload("res://scripts/campus_npc_placement.gd")
var relocated_npc_anchors: Dictionary = {}
var npc_visual_seed_anchor := Vector2.INF
# Stable identities, not screen position or an array offset. The utility field
# operator keeps its authored sheet; NPC appearance cannot change contract data.
const CAMPUS_ROLES_BY_PARTNER := {
    "energy": 0, "infra": 1, "treasury": 2,
    "land": 3, "finance": 4, "semi": 5,
    "food": 6, "sports": 7
}
var campus_role_textures: Dictionary = {}
var campus_roles_drawn: Dictionary = {}
var campus_walk_textures: Dictionary = {}
var campus_role_motion: Dictionary = {}

var v165_diesel_drawn := false
var v165_diesel_rect := Rect2()
var v165_diesel_footprint := Rect2()
# Track only cells that were open before diesel occupied them so undeployment
# can remove this layer's collision without carving through inherited buildings.
var v165_diesel_owned_blocked_cells: Array[Vector2i] = []
var v165_diesel_collision_rect := Rect2()

# v0.161 solar and v0.164 wind historically used raw block_rect() calls. The
# live head now wraps them with the same ownership-safe behavior as diesel so a
# source swap or capacity move cannot leave invisible blocked cells behind.
var v165_legacy_energy_owned_blocked_cells: Array[Vector2i] = []
var v165_legacy_energy_collision_rect := Rect2()
var v165_legacy_energy_asset_id := ""

func _ready() -> void:
    super._ready()
    call_deferred("_settle_blocked_npcs")
    call_deferred("_v196_install_close_buttons")
    for role in range(CampusNpcArt.ROLE_COUNT):
        var directions := {}
        var walk_directions := {}
        var person := CharacterVariants.cast_index_for_key("role%d" % role)
        for facing in CampusNpcMotion.DIRECTIONS:
            directions[facing] = _cast_frame_texture(person, facing, 0) if person >= 0 else CampusNpcArt.make_texture(role, facing)
            var poses: Array[Texture2D] = []
            for pose in range(4):
                poses.append(_cast_frame_texture(person, facing, CharacterVariants.walk_pose(facing, pose + 1)) if person >= 0 else directions[facing])
            walk_directions[facing] = poses
        campus_role_textures[role] = directions
        campus_walk_textures[role] = walk_directions
        campus_role_motion[role] = CampusNpcMotion.new()
    if infrastructure_inventory != null \
        and not infrastructure_inventory.deployment_changed.is_connected(_v165_on_deployment_changed):
        infrastructure_inventory.deployment_changed.connect(_v165_on_deployment_changed)
    infrastructure_inventory.campus_pad_available = _dedicated_power_pad_available
    _v165_sync_diesel_state()
    set_meta("hashrace_v165_cleanup_revision", V165_CLEANUP_REVISION)
    set_meta("hashrace_v165_distinct_npc_renderer", true)
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    set_meta("hashrace_v165_whole_map_camera_aware", true)
    set_meta("hashrace_v165_field_operator_sheet", V165_FIELD_OPERATOR_SHEET != null)
    _build_campus_terrain_layer()
    call_deferred("_build_campus_terrain_layer")
    _run_setup()

# The shader terrain reads the same logical tile map as navigation. It is built
# after every inherited layer has finished authoring art_cells.
func _build_campus_terrain_layer() -> void:
    if not gbc_map_ready or art_columns <= 0 or art_rows <= 0:
        return
    if campus_terrain_layer == null or not is_instance_valid(campus_terrain_layer):
        campus_terrain_layer = CampusTerrainLayer.new()
        campus_terrain_layer.name = "CampusTerrain"
        add_child(campus_terrain_layer)
        move_child(campus_terrain_layer, 0)
    campus_terrain_layer.call("setup", art_cells, art_columns, art_rows, ART_TILE_SIZE)
    if city_grounds == null or not is_instance_valid(city_grounds):
        city_grounds = CityGrounds.new()
        add_child(city_grounds)
    move_child(city_grounds, campus_terrain_layer.get_index() + 1)
    city_grounds.call("setup", entities)
    if (campus_atmosphere == null or not is_instance_valid(campus_atmosphere)) and is_instance_valid(camera):
        campus_atmosphere = CampusAtmosphere.new()
        campus_atmosphere.name = "CampusAtmosphere"
        add_child(campus_atmosphere)
        move_child(campus_atmosphere, 0)
        campus_atmosphere.call("setup", camera)
    set_meta("hashrace_campus_terrain_shader", true)
    queue_redraw()

# Trees, shrubs and rocks fill the open lawn between facilities. Placement is
# deterministic, keeps clear of roads, water, facilities, representatives,
# equipment and the player's energy campus (where deployable pads are searched),
# and only blocks the trunk cell of each tree.
func _build_campus_scenery() -> void:
    if campus_scenery_built or grid_nav == null or not gbc_map_ready:
        return
    campus_scenery_built = true
    var textures := {}
    for kind in [CampusScenery.KIND_OAK, CampusScenery.KIND_PINE, CampusScenery.KIND_BIRCH, CampusScenery.KIND_SHRUB, CampusScenery.KIND_ROCK]:
        var variants: Array[Texture2D] = []
        for v in range(3):
            variants.append(CampusScenery.make_texture(kind, 7919 * (kind + 1) + v * 104729))
        textures[kind] = variants
    var groves := FastNoiseLite.new()
    groves.seed = 1337
    groves.frequency = 0.0022
    var avoid: Array[Vector3] = []  # x, y, radius
    for raw in entities:
        var entity: Dictionary = raw
        var kind := String(entity.get("kind", ""))
        var epos := Vector2(entity.get("pos", Vector2.ZERO))
        if kind == "partner_rep" or kind == "rival_rep":
            avoid.append(Vector3(epos.x, epos.y + 30.0, 90.0))
        else:
            avoid.append(Vector3(epos.x, epos.y - 30.0, 175.0))
            avoid.append(Vector3(epos.x, epos.y + 70.0, 120.0))
    var origin := _energy_campus_origin()
    avoid.append(Vector3(origin.x, origin.y, SCENERY_CAMPUS_CLEARANCE))
    var hq := _player_hq_center()
    avoid.append(Vector3(hq.x, hq.y, 420.0))
    avoid.append(Vector3(rep_pos.x, rep_pos.y, 160.0))
    var props := get_node_or_null("ArchiveSpriteProps")
    if props != null:
        for raw_sprite in Array(props.get("live_sprites")):
            var sprite := raw_sprite as Sprite2D
            if sprite != null:
                var sp := to_local(sprite.global_position)
                avoid.append(Vector3(sp.x, sp.y - 20.0, 110.0))
    var cell_size: float = float(grid_nav.cell_size)
    for cy in range(art_rows):
        for cx in range(art_columns):
            var cell := Vector2i(cx, cy)
            var clear_ground := true
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    var tile := int(art_cells.get(cell + Vector2i(dx, dy), TILE_GRASS))
                    if tile != TILE_GRASS and tile != TILE_GRASS_DARK:
                        clear_ground = false
            if not clear_ground:
                continue
            var center := Vector2((float(cx) + 0.5) * ART_TILE_SIZE, (float(cy) + 0.5) * ART_TILE_SIZE)
            if not grid_nav.world_is_walkable(center):
                continue
            var blocked := false
            for a in avoid:
                if center.distance_to(Vector2(a.x, a.y)) < a.z:
                    blocked = true
                    break
            if blocked:
                continue
            var h := absi(cx * 73856093 ^ cy * 19349663) % 1000
            var grove := groves.get_noise_2d(center.x, center.y)
            var edge := minf(minf(center.x, WORLD_SIZE.x - center.x), minf(center.y, WORLD_SIZE.y - center.y))
            var tree_chance := 0.10 + maxf(grove, 0.0) * 0.9
            if edge < 140.0:
                tree_chance += 0.35
            var jitter := Vector2(float(h % 17) - 8.0, float((h / 17) % 13) - 6.0)
            var base := (center + jitter + Vector2(0.0, cell_size * 0.25)).round()
            if float(h) / 1000.0 < tree_chance * 0.55:
                var tree_kind := CampusScenery.KIND_OAK
                if grove > 0.35 or edge < 140.0:
                    tree_kind = CampusScenery.KIND_PINE if h % 3 != 0 else CampusScenery.KIND_OAK
                elif h % 5 == 0:
                    tree_kind = CampusScenery.KIND_BIRCH
                var tex_list: Array = textures[tree_kind]
                campus_trees.append({"kind": tree_kind, "base": base, "texture": tex_list[h % tex_list.size()]})
                var trunk: Vector2i = grid_nav.world_to_cell(base - Vector2(0.0, 6.0))
                if grid_nav.is_walkable(trunk):
                    grid_nav.set_blocked(trunk, true)
                    campus_tree_blocked_cells.append(trunk)
            elif float(h % 97) / 97.0 < 0.16:
                var small_kind := CampusScenery.KIND_SHRUB if h % 4 != 0 else CampusScenery.KIND_ROCK
                var small_list: Array = textures[small_kind]
                campus_ground_scenery.append({"kind": small_kind, "base": base, "texture": small_list[h % small_list.size()]})
    _place_campus_street_lights(avoid)
    campus_trees.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a["base"]).y < Vector2(b["base"]).y)
    set_meta("hashrace_campus_scenery_trees", campus_trees.size())
    queue_redraw()

# Street lights stand on the sidewalk every few tiles along straight road
# runs, alternating sides. They are thin, so they do not block navigation.
func _place_campus_street_lights(avoid: Array[Vector3]) -> void:
    var lamp_tex := CampusScenery.make_texture(CampusScenery.KIND_LAMP, 1)
    var spacing := 5
    var lamps := 0
    for cy in range(art_rows):
        for cx in range(art_columns):
            var cell := Vector2i(cx, cy)
            if int(art_cells.get(cell, TILE_GRASS)) != TILE_ROAD:
                continue
            var l := int(art_cells.get(cell + Vector2i(-1, 0), TILE_GRASS)) == TILE_ROAD
            var r := int(art_cells.get(cell + Vector2i(1, 0), TILE_GRASS)) == TILE_ROAD
            var u := int(art_cells.get(cell + Vector2i(0, -1), TILE_GRASS)) == TILE_ROAD
            var d := int(art_cells.get(cell + Vector2i(0, 1), TILE_GRASS)) == TILE_ROAD
            var base := Vector2.ZERO
            if l and r and not u and not d and posmod(cx, spacing) == 2:
                var north := posmod(cx / spacing, 2) == 0
                base = Vector2((float(cx) + 0.5) * ART_TILE_SIZE, float(cy) * ART_TILE_SIZE - 4.0 if north else float(cy + 1) * ART_TILE_SIZE + 10.0)
            elif u and d and not l and not r and posmod(cy, spacing) == 2:
                var west := posmod(cy / spacing, 2) == 0
                base = Vector2(float(cx) * ART_TILE_SIZE - 6.0 if west else float(cx + 1) * ART_TILE_SIZE + 6.0, (float(cy) + 0.5) * ART_TILE_SIZE)
            else:
                continue
            var blocked := false
            for a in avoid:
                # Representatives and equipment need clear sidewalks; facility
                # rings are large, so only use a tight radius for those here.
                var radius := minf(a.z, 70.0)
                if base.distance_to(Vector2(a.x, a.y)) < radius:
                    blocked = true
                    break
            if blocked:
                continue
            campus_trees.append({"kind": CampusScenery.KIND_LAMP, "base": base, "texture": lamp_tex})
            lamps += 1
    set_meta("hashrace_campus_street_lights", lamps)

func _campus_player_foot_y() -> float:
    return rep_pos.y + 43.0

func _campus_scenery_visible(base: Vector2) -> bool:
    var focus := rep_pos
    var half := get_viewport_rect().size * 0.5
    if is_instance_valid(camera):
        focus = to_local(camera.get_screen_center_position())
        half /= Vector2(maxf(camera.zoom.x, 0.01), maxf(camera.zoom.y, 0.01))
    return absf(base.x - focus.x) < half.x + 80.0 and absf(base.y - focus.y) < half.y + 120.0

func _campus_rect_visible(rect: Rect2) -> bool:
    var focus := rep_pos
    var half := get_viewport_rect().size * 0.5
    if is_instance_valid(camera):
        focus = to_local(camera.get_screen_center_position())
        half /= Vector2(maxf(camera.zoom.x, 0.01), maxf(camera.zoom.y, 0.01))
    return Rect2(focus - half, half * 2.0).grow(80.0).intersects(rect)

func _draw_campus_ground_scenery() -> void:
    # Fenced gravel yards under each cluster of promoted equipment.
    var props := get_node_or_null("ArchiveSpriteProps")
    if props != null:
        var rects: Array[Rect2] = []
        for raw_sprite in Array(props.get("live_sprites")):
            var sprite := raw_sprite as Sprite2D
            if sprite == null or sprite.texture == null:
                continue
            var size := sprite.texture.get_size() * sprite.scale
            var foot := to_local(sprite.global_position)
            rects.append(Rect2(foot - Vector2(size.x * 0.5, 22.0), Vector2(size.x, 30.0)))
        rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y or (is_equal_approx(a.position.y, b.position.y) and a.position.x < b.position.x))
        var yards: Array[Rect2] = []
        for r in rects:
            if not yards.is_empty():
                var last: Rect2 = yards[yards.size() - 1]
                if absf(last.position.y - r.position.y) < 24.0 and r.position.x - last.end.x < 40.0:
                    yards[yards.size() - 1] = last.merge(r)
                    continue
            yards.append(r)
        for i in range(yards.size()):
            var yard: Rect2 = yards[i].grow_individual(12.0, 6.0, 12.0, 6.0)
            if _campus_rect_visible(yard):
                CampusScenery.draw_equipment_yard(self, yard, 4099 + i)
    # Docks under representatives whose post is out over the water.
    for raw in entities:
        var entity: Dictionary = raw
        var kind := String(entity.get("kind", ""))
        if kind != "partner_rep" and kind != "rival_rep":
            continue
        var foot := Vector2(entity.get("pos", Vector2.ZERO)) + Vector2(0.0, 43.0)
        var cell := Vector2i(int(foot.x / ART_TILE_SIZE), int(foot.y / ART_TILE_SIZE))
        if int(art_cells.get(cell, TILE_GRASS)) != TILE_WATER:
            continue
        var shore_y := float(cell.y) * ART_TILE_SIZE
        while shore_y > 0.0 and int(art_cells.get(Vector2i(cell.x, int(shore_y / ART_TILE_SIZE) - 1), TILE_GRASS)) == TILE_WATER:
            shore_y -= ART_TILE_SIZE
        CampusScenery.draw_dock(self, Vector2(foot.x, shore_y - 6.0), foot.y - shore_y + 22.0)
    for item in campus_ground_scenery:
        var base: Vector2 = item["base"]
        if _campus_scenery_visible(base):
            CampusScenery.draw_tree(self, item["texture"], base)
    var foot_y := _campus_player_foot_y()
    for item in campus_trees:
        var base: Vector2 = item["base"]
        if int(item["kind"]) != CampusScenery.KIND_LAMP and _campus_scenery_visible(base):
            CampusScenery.draw_tree_shadow(self, item["texture"], base)
    for item in campus_trees:
        var base: Vector2 = item["base"]
        if base.y <= foot_y and _campus_scenery_visible(base):
            CampusScenery.draw_tree(self, item["texture"], base)

func _draw_campus_front_trees() -> void:
    var foot_y := _campus_player_foot_y()
    for item in campus_trees:
        var base: Vector2 = item["base"]
        if base.y > foot_y and _campus_scenery_visible(base):
            CampusScenery.draw_tree(self, item["texture"], base)

# The starter container slot can land on top of a neighbouring facility when
# the energy campus is squeezed between partner lots. Slide it sideways off the
# facility's footprint (never onto a road or water); otherwise keep the slot.
func _v168_container_position(origin: Vector2) -> Vector2:
    var base := super._v168_container_position(origin)
    var size_value := _v128_container_size(_v114_capacity_mw_for_site(_player_hq_center()))
    var candidate := base
    for _attempt in range(3):
        var box := Rect2(candidate - size_value * Vector2(0.5, 0.55), size_value).grow(10.0)
        var moved := false
        for raw in entities:
            var entity: Dictionary = raw
            var kind := String(entity.get("kind", ""))
            if not WorldScale.is_building_kind(kind) or kind == "hq":
                continue
            var epos := Vector2(entity.get("pos", Vector2.ZERO))
            var footprint := WorldScale.size_for_kind(kind)
            var ground_y := epos.y + footprint.y * 0.38
            var width := footprint.x * 0.92
            var building := Rect2(Vector2(epos.x - width * 0.5, ground_y - width * 0.8), Vector2(width, width * 0.8 + 18.0))
            if not box.intersects(building):
                continue
            if epos.x >= candidate.x:
                candidate.x -= box.end.x - building.position.x + 4.0
            else:
                candidate.x += building.end.x - box.position.x + 4.0
            moved = true
            break
        if not moved:
            break
    if candidate == base:
        return base
    var final_box := Rect2(candidate - size_value * Vector2(0.5, 0.55), size_value)
    for sample in [final_box.position, final_box.end, Vector2(final_box.position.x, final_box.end.y), Vector2(final_box.end.x, final_box.position.y), final_box.get_center()]:
        var tile := int(art_cells.get(_world_to_art_cell(sample), TILE_WATER))
        if tile == TILE_WATER or tile == TILE_ROAD or sample.x < 48.0 or sample.x > WORLD_SIZE.x - 48.0:
            return base
    return VisualStack.snap_to_pixel(candidate)

# The player sprite is built from the approved sheet plus a per-hair-style part
# mask, so skin tone, hair style/colour, suit, scouter and the equipped outfit's
# armour colour all show on the real in-game character.
func _refresh_v144_player_texture() -> void:
    if player.is_empty():
        return
    var key := CharacterCustomization.look_key(player)
    if v144_player_texture != null and key == v165_player_look_key:
        return
    var compact := CharacterVariants.build_compact_image(CharacterCustomization.look_for(player))
    if compact == null:
        super._refresh_v144_player_texture()
        return
    v144_player_texture = ImageTexture.create_from_image(compact)
    v165_player_display = ImageTexture.create_from_image(CharacterVariants.display_image(compact))
    v165_player_look_key = key
    v144_palette_key = Vector3i(
        int(player.get("skin_tone_idx", CharacterCustomization.DEFAULT_SKIN_TONE)),
        int(player.get("suit_color_idx", CharacterCustomization.DEFAULT_SUIT_COLOR)),
        int(player.get("scouter_color_idx", CharacterCustomization.DEFAULT_SCOUTER_COLOR))
    )
    set_meta("hashrace_player_custom_palette_live", true)
    set_meta("hashrace_player_variant_look", key)

# Battery Storage: the atlas cell for "battery" is nearly empty, so the starter
# site drew as a faint dashed line. Use the generated BESS sprite instead, at
# the same anchor and capacity-driven scale the atlas renderer used.
const CAMPUS_BATTERY_PATH := "res://art/energy/battery_storage.png"
var _campus_battery_tex: Texture2D

func _campus_battery_texture() -> Texture2D:
    if _campus_battery_tex == null and ResourceLoader.exists(CAMPUS_BATTERY_PATH):
        _campus_battery_tex = load(CAMPUS_BATTERY_PATH) as Texture2D
    return _campus_battery_tex

func _draw_campus_battery_storage(pos: Vector2, capacity_mw: float) -> void:
    var tex := _campus_battery_texture()
    var base := _v114_sprite_size(capacity_mw, 300.0)
    var w := clampf(base.x * 1.5, 144.0, 240.0)
    var size_value := Vector2(w, w * tex.get_height() / float(tex.get_width()))
    var ground := pos.y + base.y * 0.38
    var dest := Rect2(VisualStack.snap_to_pixel(Vector2(pos.x - size_value.x * 0.5, ground - size_value.y)), size_value)
    draw_ellipse_shadow(Vector2(pos.x + 8.0, ground - 4.0), size_value.x * 0.50, 9.0)
    draw_texture_rect(tex, dest, false)
    _draw_campus_night("battery", dest, Rect2(), Color.WHITE)
    set_meta("hashrace_campus_battery_sprite", true)

# The v0.157 campus anchor drew a short orphan road strip that led nowhere.
# Facilities already sit on aprons and the terrain shader draws real roads.
func _v157_draw_campus_ground(_origin: Vector2) -> void:
    pass

func _command_hut_dest(pos: Vector2) -> Rect2:
    var size_value := Vector2(130.0, 104.0)
    return Rect2(VisualStack.snap_to_pixel(Vector2(pos.x - size_value.x * 0.5, pos.y + 34.0 - size_value.y)), size_value)

# Command Center: the authored ops-center frame at kiosk scale instead of a
# dark rectangle with a text label.
func _v128_draw_command_hut(pos: Vector2, accent: Color) -> void:
    var source := FacilityBuildingSheet.frame_rect(FacilityBuildingSheet.FRAME_COMMAND_CENTER)
    var dest := _command_hut_dest(pos)
    var size_value := dest.size
    var ground := pos.y + 34.0
    draw_ellipse_shadow(Vector2(pos.x + 6.0, ground), 54.0, 7.0)
    draw_rect(Rect2(Vector2(dest.position.x + 8.0, ground - 6.0), Vector2(size_value.x - 16.0, 9.0)), Color("8d918a"), true)
    draw_rect(Rect2(Vector2(dest.position.x + 8.0, ground - 6.0), Vector2(size_value.x - 16.0, 2.0)), Color("b4b8ae"), true)
    draw_texture_rect_region(V166_FACILITY_SHEET, dest, source)
    if night_level > 0.0:
        facility_night.draw(self, NIGHT_HUT, dest, night_bright(Color(1.0, 1.0, 1.0, night_level)))
    draw_rect(Rect2(Vector2(dest.position.x + 20.0, ground + 3.0), Vector2(size_value.x - 40.0, 3.0)), night_bright(accent), true)

func _campus_terrain_live() -> bool:
    return campus_terrain_layer != null and is_instance_valid(campus_terrain_layer) \
        and bool(campus_terrain_layer.call("ready_for_render"))

func _settle_blocked_npcs() -> void:
    # Inherited terrain and deferred campus collisions must be registered first.
    relocated_npc_anchors = CampusNpcPlacement.settle(self)
    queue_redraw()

# The active World v0.065 inventory override is an overview, not the old
# per-item purchase panel. Expose both systems through the real navigation UI.
func _open_infrastructure_inventory() -> void:
    super._open_infrastructure_inventory()
    _append_dialog_action("DIESEL / HYDROGEN", Callable(self, "_open_campus_power_shop"), 190.0)
    _append_dialog_action("POWER CONTAINER", Callable(self, "_open_campus_power_item").bind(BackupArt.ITEM_ID), 190.0)

func _open_facilities_market() -> void:
    super._open_facilities_market()
    _append_dialog_action("C-01 DRY COOLER", Callable(self, "_open_dry_cooler"), 186.0)
    _append_dialog_action("AI OPERATIONS RACK", Callable(self, "_open_ai_rack"), 180.0)
    _append_dialog_action("HYDRO COOLING LOOP", Callable(self, "_open_hydro_loop"), 190.0)
    _append_dialog_action("ELECTRICAL SUBSTATION", Callable(self, "_open_substation"), 190.0)

func _open_dry_cooler(note: String = "") -> void:
    var item = infrastructure_inventory.item_resource(DryCoolerArt.ITEM_ID)
    var deployed := infrastructure_inventory.deployed_quantity(DryCoolerArt.ITEM_ID)
    var stored := infrastructure_inventory.stored_quantity(DryCoolerArt.ITEM_ID)
    dialog_title.text = "C-01 // INDUSTRIAL DRY COOLER"
    dialog_text.text = "$%d per unit  |  %.0f kW heat removal\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %s  |  Facing %s\n" % [
        int(item.price), item.cooling_capacity_mw * 1000.0, int(player["cash"]), deployed, stored,
        UNITS.temperature(_facility_temperature_c(), 1), DryCoolerArt.FACINGS[cooler_facing]
    ]
    dialog_text.text += "The cooler reduces excess heat while deployed. It does not generate electricity.\n" + note
    var actions: Array = []
    if deployed > 0:
        actions.append({"label":"TURN " + DryCoolerArt.FACINGS[(cooler_facing + 1) % 4], "call":Callable(self, "_turn_dry_cooler")})
        actions.append({"label":"STORE 1", "call":Callable(self, "_manage_dry_cooler").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_manage_dry_cooler").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_manage_dry_cooler").bind("buy")})
    actions.append({"label":"BACK", "call":Callable(self, "_open_facilities_market")})
    _set_actions(actions)

func _turn_dry_cooler() -> void:
    cooler_facing = (cooler_facing + 1) % 4
    queue_redraw()
    _open_dry_cooler()

func _manage_dry_cooler(action: String) -> void:
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(DryCoolerArt.ITEM_ID, player)
        "deploy": ok = infrastructure_inventory.deploy(DryCoolerArt.ITEM_ID, player)
        "store": ok = infrastructure_inventory.undeploy(DryCoolerArt.ITEM_ID, player)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_dry_cooler("Updated the cooling system." if ok else "Need enough cash and a clear equipment pad. No charge.")

func _open_hydro_loop(note: String = "") -> void:
    var item = infrastructure_inventory.item_resource(HydroLoopArt.ITEM_ID)
    var deployed := infrastructure_inventory.deployed_quantity(HydroLoopArt.ITEM_ID)
    var stored := infrastructure_inventory.stored_quantity(HydroLoopArt.ITEM_ID)
    dialog_title.text = "HYDRO COOLING LOOP // HEAT REJECTION"
    dialog_text.text = "$%d per unit  |  %.0f kW heat removal\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %s  |  Facing %s\n" % [
        int(item.price), item.cooling_capacity_mw * 1000.0, int(player["cash"]), deployed, stored,
        UNITS.temperature(_facility_temperature_c(), 1), HydroLoopArt.FACINGS[hydro_loop_facing]
    ]
    dialog_text.text += "The loop reduces excess heat while deployed. It does not generate electricity or replace the miner cooling upgrade.\n" + note
    var actions: Array = []
    if deployed > 0:
        actions.append({"label":"TURN " + HydroLoopArt.FACINGS[(hydro_loop_facing + 1) % 4], "call":Callable(self, "_turn_hydro_loop")})
        actions.append({"label":"STORE 1", "call":Callable(self, "_manage_hydro_loop").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_manage_hydro_loop").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_manage_hydro_loop").bind("buy")})
    actions.append({"label":"BACK", "call":Callable(self, "_open_facilities_market")})
    _set_actions(actions)

func _turn_hydro_loop() -> void:
    hydro_loop_facing = (hydro_loop_facing + 1) % 4
    queue_redraw()
    _open_hydro_loop()

func _manage_hydro_loop(action: String) -> void:
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(HydroLoopArt.ITEM_ID, player)
        "deploy": ok = infrastructure_inventory.deploy(HydroLoopArt.ITEM_ID, player)
        "store": ok = infrastructure_inventory.undeploy(HydroLoopArt.ITEM_ID, player)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_hydro_loop("Updated the hydro cooling loop." if ok else "Need enough cash and a clear equipment pad. No charge.")

func _open_substation(note: String = "") -> void:
    var item = infrastructure_inventory.item_resource(SubstationArt.ITEM_ID)
    var deployed := infrastructure_inventory.deployed_quantity(SubstationArt.ITEM_ID)
    var stored := infrastructure_inventory.stored_quantity(SubstationArt.ITEM_ID)
    dialog_title.text = "ELECTRICAL SUBSTATION // DISTRIBUTION"
    dialog_text.text = "$%d per unit  |  up to +%.1f percentage points uptime\nCash $%d  |  Deployed %d  |  Stored %d\nModeled uptime %.1f%%  |  Facing %s\n" % [
        int(item.price), item.uptime_bonus * 100.0, int(player["cash"]), deployed, stored,
        _uptime() * 100.0, SubstationArt.FACINGS[substation_facing]
    ]
    dialog_text.text += "The switchgear improves modeled reliability while deployed. It does not create electricity or increase available MW.\n" + note
    var actions: Array = []
    if deployed > 0:
        actions.append({"label":"TURN " + SubstationArt.FACINGS[(substation_facing + 1) % 4], "call":Callable(self, "_turn_substation")})
        actions.append({"label":"STORE 1", "call":Callable(self, "_manage_substation").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_manage_substation").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_manage_substation").bind("buy")})
    actions.append({"label":"KVA TRANSFORMER", "call":Callable(self, "_open_kva_transformer")})
    actions.append({"label":"BACK", "call":Callable(self, "_open_facilities_market")})
    _set_actions(actions)

func _turn_substation() -> void:
    substation_facing = (substation_facing + 1) % 4
    queue_redraw()
    _open_substation()

func _manage_substation(action: String) -> void:
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(SubstationArt.ITEM_ID, player)
        "deploy": ok = infrastructure_inventory.deploy(SubstationArt.ITEM_ID, player)
        "store": ok = infrastructure_inventory.undeploy(SubstationArt.ITEM_ID, player)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_substation("Updated the electrical substation." if ok else "Need enough cash and a clear equipment pad. No charge.")

func _open_ai_rack(note: String = "") -> void:
    var item = infrastructure_inventory.item_resource(AiRackArt.ITEM_ID)
    var deployed := infrastructure_inventory.deployed_quantity(AiRackArt.ITEM_ID)
    var stored := infrastructure_inventory.stored_quantity(AiRackArt.ITEM_ID)
    dialog_title.text = "AI OPERATIONS RACK // AUTOMATION AND TELEMETRY"
    dialog_text.text = "$%d per unit  |  %.0f kW load / %.0f kW heat\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %s  |  Facing %s\n" % [
        int(item.price), item.power_draw_mw * 1000.0, item.heat_generated_mw * 1000.0, int(player["cash"]), deployed, stored,
        UNITS.temperature(_facility_temperature_c(), 1), AiRackArt.FACINGS[ai_rack_facing]
    ]
    dialog_text.text += "Adds a small uptime bonus when deployed. The rack draws power and adds heat; it does not add miners or generate electricity.\n" + note
    var actions: Array = []
    if deployed > 0:
        actions.append({"label":"TURN " + AiRackArt.FACINGS[(ai_rack_facing + 1) % 4], "call":Callable(self, "_turn_ai_rack")})
        actions.append({"label":"STORE 1", "call":Callable(self, "_manage_ai_rack").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_manage_ai_rack").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_manage_ai_rack").bind("buy")})
    actions.append({"label":"BACK", "call":Callable(self, "_open_facilities_market")})
    _set_actions(actions)

func _turn_ai_rack() -> void:
    ai_rack_facing = (ai_rack_facing + 1) % 4
    queue_redraw()
    _open_ai_rack()

func _manage_ai_rack(action: String) -> void:
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(AiRackArt.ITEM_ID, player)
        "deploy": ok = infrastructure_inventory.deploy(AiRackArt.ITEM_ID, player)
        "store": ok = infrastructure_inventory.undeploy(AiRackArt.ITEM_ID, player)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_ai_rack("Updated the AI operations rack." if ok else "Need enough cash and a clear equipment pad. No charge.")

func _open_kva_transformer(note: String = "") -> void:
    var item = infrastructure_inventory.item_resource(TransformerArt.ITEM_ID)
    var deployed := infrastructure_inventory.deployed_quantity(TransformerArt.ITEM_ID)
    var stored := infrastructure_inventory.stored_quantity(TransformerArt.ITEM_ID)
    dialog_title.text = "KVA TRANSFORMER // FEEDER LOSSES"
    dialog_text.text = "$%d per unit  |  up to %.1f%% modeled loss savings\nCash $%d  |  Deployed %d  |  Stored %d\nSavings preview / day: $%.2f  |  Facing %s\n" % [
        int(item.price), FEEDER_LOSS_SAVING * 100.0, int(player["cash"]), deployed, stored,
        float(_scaled_financial_preview(1.0)["feeder_saving"]), TransformerArt.FACINGS[kva_transformer_facing]
    ]
    dialog_text.text += "Only the first 2 MW of identifiable contracted load qualify. No generation, uptime, or tariff increase.\n" + note
    var actions: Array = []
    if deployed > 0:
        actions.append({"label":"TURN " + TransformerArt.FACINGS[(kva_transformer_facing + 1) % 4], "call":Callable(self, "_turn_kva_transformer")})
        actions.append({"label":"STORE 1", "call":Callable(self, "_manage_kva_transformer").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_manage_kva_transformer").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_manage_kva_transformer").bind("buy")})
    actions.append({"label":"BACK", "call":Callable(self, "_open_substation")})
    _set_actions(actions)

func _turn_kva_transformer() -> void:
    kva_transformer_facing = (kva_transformer_facing + 1) % 4
    queue_redraw()
    _open_kva_transformer()

func _manage_kva_transformer(action: String) -> void:
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(TransformerArt.ITEM_ID, player)
        "deploy": ok = infrastructure_inventory.deploy(TransformerArt.ITEM_ID, player)
        "store": ok = infrastructure_inventory.undeploy(TransformerArt.ITEM_ID, player)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_kva_transformer("Updated the kVA transformer." if ok else "Need enough cash and a clear equipment pad. No charge.")

func _open_campus_power_shop() -> void:
    dialog_title.text = "CAMPUS POWER // BUY, DEPLOY, STORE"
    dialog_text.text = "Buy a system from the site budget, or deploy stored equipment. Only deployed units add power or occupy space on the map."
    _set_actions([
        {"label":"DIESEL GENERATOR", "call":Callable(self, "_open_campus_power_item").bind(V165_DIESEL_ASSET_ID)},
        {"label":"HYDROGEN FUEL CELL", "call":Callable(self, "_open_campus_power_item").bind(HYDROGEN_ASSET_ID)},
        {"label":"OIL FIELD + GENERATOR", "call":Callable(self, "_open_campus_power_item").bind(OilPumpjack.ITEM_ID)},
        {"label":"GEOTHERMAL POWER BLOCK", "call":Callable(self, "_open_campus_power_item").bind(GeothermalPlant.ITEM_ID)},
        {"label":"METHANE 8 MW", "call":Callable(self, "_open_campus_power_item").bind(MethaneGeneratorArt.ITEM_ID)},
        {"label":"BACK", "call":Callable(self, "_open_infrastructure_inventory")}
    ])
    _fit_energy_action_row()

func _open_energy_market() -> void:
    _open_energy_page(["solar_array", "wind_farm", "gas_turbine", LpgGeneratorArt.ITEM_ID], true)
    _fit_energy_action_row()

func _open_energy_market_more() -> void:
    _open_energy_page(["hydro_turbine", "oil_field", CoalPlantArt.ITEM_ID, "nuclear_smr", GeothermalPlant.ITEM_ID], false)
    _fit_energy_action_row()

func _fit_energy_action_row() -> void:
    # Six controls must fit inside the 970 px market action row.
    for child in action_row.get_children():
        if child is Button and not child.is_queued_for_deletion():
            child.custom_minimum_size.x = 152.0

func _energy_action_label(item_id: String, mw: float) -> String:
    if item_id == GeothermalPlant.ITEM_ID:
        return "GEOTHERMAL %.0f MW" % mw
    if item_id == LpgGeneratorArt.ITEM_ID:
        return "LPG %.0f MW" % mw
    return super._energy_action_label(item_id, mw)

func _buy_and_deploy_energy(item_id: String) -> void:
    if item_id == FuelTankArt.ITEM_ID:
        _open_fuel_tank()
        return
    if item_id in DEDICATED_POWER_ART:
        _open_campus_power_item(item_id)
        return
    super._buy_and_deploy_energy(item_id)

func _open_campus_power_item(item_id: String, note: String = "") -> void:
    var prototype: Dictionary = infrastructure_inventory.item(item_id)
    if prototype.is_empty():
        return
    var stored := infrastructure_inventory.stored_quantity(item_id)
    var deployed := infrastructure_inventory.deployed_quantity(item_id)
    dialog_title.text = String(prototype["name"]).to_upper()
    dialog_text.text = "$%d per unit  |  %.1f MW nameplate\nCash $%d  |  Deployed %d  |  Stored %d" % [
        int(prototype["price"]), float(prototype["energy_output_mw"]), int(player["cash"]), deployed, stored
    ]
    if not note.is_empty():
        dialog_text.text += "\n" + note
    var actions: Array = []
    if item_id in DEDICATED_POWER_ART:
        var facings: Array = DEDICATED_POWER_ART[item_id].FACINGS
        var facing := _dedicated_power_facing(item_id)
        if item_id != OilPumpjack.ITEM_ID:
            var item_resource = infrastructure_inventory.item_resource(item_id)
            dialog_text.text += "\n%.2f MW average at %.0f%% capacity factor" % [item_resource.effective_power_output_mw(), item_resource.capacity_factor * 100.0]
        dialog_text.text += "\nCampus pad limit: 1  |  Facing " + facings[facing]
        if deployed == 0:
            if stored == 0:
                actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_campus_power_action").bind(item_id, "buy")})
            else:
                actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_campus_power_action").bind(item_id, "deploy")})
        else:
            actions.append({"label":"TURN " + facings[(facing + 1) % 4], "call":Callable(self, "_turn_dedicated_power").bind(item_id)})
            actions.append({"label":"STORE 1", "call":Callable(self, "_campus_power_action").bind(item_id, "store")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self, "_campus_power_action").bind(item_id, "buy")})
        if stored > 0:
            actions.append({"label":"DEPLOY STORED", "call":Callable(self, "_campus_power_action").bind(item_id, "deploy")})
        if deployed > 0:
            actions.append({"label":"STORE 1", "call":Callable(self, "_campus_power_action").bind(item_id, "store")})
    var previous_menu := "_open_campus_power_shop"
    if item_id == LpgGeneratorArt.ITEM_ID:
        previous_menu = "_open_energy_market"
    elif item_id == CoalPlantArt.ITEM_ID:
        previous_menu = "_open_energy_market_more"
    elif item_id == BackupArt.ITEM_ID:
        previous_menu = "_open_infrastructure_inventory"
    if item_id == V165_DIESEL_ASSET_ID:
        actions.append({"label":"FUEL RESERVE", "call":Callable(self, "_open_fuel_tank")})
    actions.append({"label":"BACK", "call":Callable(self, previous_menu)})
    _set_actions(actions)
    if item_id == V165_DIESEL_ASSET_ID:
        _fit_energy_action_row()

func _dedicated_power_facing(item_id: String) -> int:
    match item_id:
        GeothermalPlant.ITEM_ID: return geothermal_facing
        LpgGeneratorArt.ITEM_ID: return lpg_facing
        MethaneGeneratorArt.ITEM_ID: return methane_facing
        CoalPlantArt.ITEM_ID: return coal_facing
        BackupArt.ITEM_ID: return backup_facing
        _: return pumpjack_facing

func _turn_dedicated_power(item_id: String) -> void:
    var facing := (_dedicated_power_facing(item_id) + 1) % 4
    match item_id:
        GeothermalPlant.ITEM_ID: geothermal_facing = facing
        LpgGeneratorArt.ITEM_ID: lpg_facing = facing
        MethaneGeneratorArt.ITEM_ID: methane_facing = facing
        CoalPlantArt.ITEM_ID: coal_facing = facing
        BackupArt.ITEM_ID: backup_facing = facing
        OilPumpjack.ITEM_ID: pumpjack_facing = facing
    queue_redraw()
    _open_campus_power_item(item_id)

func _dedicated_power_pad_available(item_id: String) -> bool:
    var art: GDScript = DEDICATED_POWER_ART.get(item_id)
    return art != null and art.texture(0) != null and _find_dedicated_power_pad(item_id) != Vector2.ZERO

func _campus_power_action(item_id: String, action: String) -> void:
    if item_id in DEDICATED_POWER_ART and action in ["buy", "deploy"] \
        and not _dedicated_power_pad_available(item_id):
        _open_campus_power_item(item_id, "No clear campus pad is available. No cash was charged.")
        return
    var ok := false
    match action:
        "buy": ok = infrastructure_inventory.purchase_and_deploy(item_id, player, 1)
        "deploy": ok = infrastructure_inventory.deploy(item_id, player, 1)
        "store": ok = infrastructure_inventory.undeploy(item_id, player, 1)
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    var note := ("Returned one unit to storage." if action == "store" else "Deployed one unit on the campus.") if ok else "Action not completed. Check cash and available equipment."
    _open_campus_power_item(item_id, note)

func _v165_on_deployment_changed() -> void:
    _v165_sync_diesel_state()
    # A diesel/hydrogen slot change must release hydrogen before another source
    # acquires the old slot. Never clear anyone else's existing blocked cells.
    _clear_hydrogen_footprint()
    _sync_pumpjack_pad()
    _sync_geothermal_pad()
    _sync_lpg_pad()
    _sync_methane_pad()
    _sync_coal_pad()
    _sync_cooler_pad()
    _sync_ai_rack_pad()
    _sync_hydro_loop_pad()
    _sync_substation_pad()
    _sync_backup_pad()
    _sync_fuel_tank_pad()
    _sync_kva_transformer_pad()
    _build_apply_saved()
    queue_redraw()

func _v165_sync_diesel_state() -> void:
    var deployed := infrastructure_inventory != null \
        and infrastructure_inventory.deployed_quantity(V165_DIESEL_ASSET_ID) > 0
    if not deployed:
        _v165_clear_diesel_collision()
        v165_diesel_drawn = false
        v165_diesel_rect = Rect2()
        v165_diesel_footprint = Rect2()

func _v114_primary_energy_id(center: Vector2) -> String:
    if center.distance_to(_player_hq_center()) <= 8.0 \
        and infrastructure_inventory != null \
        and infrastructure_inventory.deployed_quantity(V165_DIESEL_ASSET_ID) > 0:
        return V165_DIESEL_ASSET_ID
    if center.distance_to(_player_hq_center()) <= 8.0 \
        and infrastructure_inventory != null \
        and infrastructure_inventory.deployed_quantity(HYDROGEN_ASSET_ID) > 0:
        return HYDROGEN_ASSET_ID
    var primary := super._v114_primary_energy_id(center)
    if center.distance_to(_player_hq_center()) <= 8.0 and primary == CoalPlantArt.ITEM_ID:
        # The Coal Power Block already has its own pad; do not draw it twice.
        for id in ["solar_array", "wind_farm", OilPumpjack.ITEM_ID, "battery"]:
            if infrastructure_inventory.deployed_quantity(id) > 0:
                return id
        var contract := String(ENERGIES[int(player.get("energy_idx", 0))]["name"])
        return {"Natural Gas":"gas_turbine", "Hydro":"hydro_turbine", "Solar + Storage":"solar_array", "Nuclear PPA":"nuclear_smr"}.get(contract, "battery")
    return primary

func _v117_deployed_energy_ids() -> Array[String]:
    var ids := super._v117_deployed_energy_ids()
    ids.erase(CoalPlantArt.ITEM_ID)
    if ids.is_empty():
        ids.append(_v114_primary_energy_id(_player_hq_center()))
    return ids

func _v114_draw_energy_source(asset_id: String, pos: Vector2, capacity_mw: float, orientation: String = "up") -> void:
    # Oil uses its own pad so it never hides the main contracted power visual.
    if asset_id == OilPumpjack.ITEM_ID and not player.is_empty():
        var contract := String(ENERGIES[int(player.get("energy_idx", 0))]["name"])
        asset_id = {"Natural Gas":"gas_turbine", "Hydro":"hydro_turbine", "Solar + Storage":"solar_array", "Nuclear PPA":"nuclear_smr"}.get(contract, "battery")
    if asset_id == V165_DIESEL_ASSET_ID:
        _v165_clear_legacy_energy_collision()
        _v165_draw_diesel(pos + APPROVED_POWER_CLEARANCE, capacity_mw, orientation)
        if infrastructure_inventory != null and infrastructure_inventory.deployed_quantity(HYDROGEN_ASSET_ID) > 0:
            _draw_approved_hydrogen(pos + APPROVED_POWER_CLEARANCE + HYDROGEN_BACKUP_OFFSET, capacity_mw)
        return
    if asset_id == HYDROGEN_ASSET_ID:
        _v165_clear_legacy_energy_collision()
        _draw_approved_hydrogen(pos + APPROVED_POWER_CLEARANCE, capacity_mw)
        return

    var legacy_foot := _v165_legacy_energy_footprint(asset_id, pos, capacity_mw)
    var changed := legacy_foot.size != Vector2.ZERO and (
        asset_id != v165_legacy_energy_asset_id or legacy_foot != v165_legacy_energy_collision_rect
    )
    var pending_owned: Array[Vector2i] = []

    if legacy_foot.size == Vector2.ZERO:
        _v165_clear_legacy_energy_collision()
    elif changed:
        _v165_clear_legacy_energy_collision()
        if grid_nav != null:
            for cell in _v165_cells_for_rect(legacy_foot):
                if grid_nav.is_walkable(cell):
                    pending_owned.append(cell)

    # Preserve the proven v0.161/v0.164 renderers. Their first raw block_rect()
    # call is harmless because the live head records which cells were free first
    # and becomes the owner responsible for every later clear/rebind.
    if asset_id == "battery" and _campus_battery_texture() != null:
        _draw_campus_battery_storage(pos, capacity_mw)
    else:
        super._v114_draw_energy_source(asset_id, pos, capacity_mw, orientation)

    if changed and grid_nav != null:
        v165_legacy_energy_asset_id = asset_id
        v165_legacy_energy_collision_rect = legacy_foot
        v165_legacy_energy_owned_blocked_cells = pending_owned
        for cell in v165_legacy_energy_owned_blocked_cells:
            grid_nav.set_blocked(cell, true)

func _v165_draw_diesel(pos: Vector2, capacity_mw: float, _orientation: String) -> void:
    var side := clampf(86.0 + float(_v114_footprint_tiles(capacity_mw)) * 10.0, 106.0, 150.0)
    var dest := _approved_energy_destination(APPROVED_DIESEL_ART, pos, side)
    var foot := _approved_energy_ground(dest)
    v165_diesel_drawn = true
    v165_diesel_rect = dest
    v165_diesel_footprint = foot
    _v165_block_diesel_collision(foot)
    _draw_grounded_approved_energy(APPROVED_DIESEL_ART, dest, foot)

func _draw_approved_hydrogen(pos: Vector2, capacity_mw: float) -> void:
    var side := clampf(82.0 + float(_v114_footprint_tiles(capacity_mw)) * 10.0, 102.0, 132.0)
    var dest := _approved_energy_destination(APPROVED_HYDROGEN_ART, pos, side)
    var foot := _approved_energy_ground(dest)
    if foot != hydrogen_foot:
        _clear_hydrogen_footprint()
        if grid_nav != null:
            for cell in _v165_cells_for_rect(foot):
                if grid_nav.is_walkable(cell):
                    hydrogen_owned_cells.append(cell)
                    grid_nav.set_blocked(cell, true)
        hydrogen_foot = foot
    hydrogen_rect = dest
    _draw_grounded_approved_energy(APPROVED_HYDROGEN_ART, dest, foot)

func _clear_hydrogen_footprint() -> void:
    if grid_nav != null:
        for cell in hydrogen_owned_cells:
            grid_nav.set_blocked(cell, false)
    hydrogen_owned_cells.clear()
    hydrogen_foot = Rect2()
    hydrogen_rect = Rect2()

func _approved_energy_destination(texture: Texture2D, pos: Vector2, width: float) -> Rect2:
    var size_value := Vector2(width, width * float(texture.get_height()) / float(texture.get_width()))
    return Rect2(VisualStack.snap_to_pixel(pos - size_value * Vector2(0.5, 0.58)), size_value)

func _approved_energy_ground(dest: Rect2) -> Rect2:
    # Approved transparent cells retain their original padding. Only the lower
    # equipment base is solid; the upper silhouette stays depth-sorted.
    return Rect2(dest.position + dest.size * Vector2(0.22, 0.73), dest.size * Vector2(0.56, 0.15))

func _draw_grounded_approved_energy(texture: Texture2D, dest: Rect2, foot: Rect2) -> void:
    var player_foot_y := rep_pos.y + 43.0
    if rep_pos.x >= dest.position.x - 24.0 and rep_pos.x <= dest.end.x + 24.0 \
        and player_foot_y >= dest.position.y and player_foot_y < foot.end.y:
        approved_energy_late.append({"texture": texture, "dest": dest})
    else:
        draw_texture_rect(texture, dest, false)

func _find_pumpjack_pad() -> Vector2:
    return _find_dedicated_power_pad(OilPumpjack.ITEM_ID)

func _find_dedicated_power_pad(item_id: String) -> Vector2:
    if grid_nav == null:
        return Vector2.ZERO
    var origin := _energy_campus_origin()
    var art: GDScript = DEDICATED_POWER_ART[item_id]
    var offsets: Array[Vector2] = art.PAD_OFFSETS.duplicate()
    # Building positions and 48 px roads vary by starting company. Expand
    # locally, rather than forcing a single coordinate or placing on a road.
    var service_radii := [144, 192, 240, 288, 336, 384, 432, 480, 528, 576, 624]
    if item_id in [HydroLoopArt.ITEM_ID, SubstationArt.ITEM_ID, BackupArt.ITEM_ID, FuelTankArt.ITEM_ID]:
        service_radii.append_array([672, 720, 768, 816, 864])
    if item_id == TransformerArt.ITEM_ID:
        # A full campus can exhaust the compact inner pads; reserve a reachable
        # outer pad without moving equipment already purchased.
        service_radii.append_array([672, 720, 768, 816, 864, 912, 960, 1008, 1056])
    for radius in service_radii:
        for shift in range(-radius, radius + 1, 48):
            offsets.append_array([Vector2(shift, radius), Vector2(shift, -radius), Vector2(radius, shift), Vector2(-radius, shift)])
    var campus_exclusions: Array[Rect2] = [
        Rect2(origin + Vector2(-384, -332), Vector2(316, 272)),
        Rect2(origin + Vector2(5, -326), Vector2(300, 235)),
        Rect2(origin + Vector2(110, 107), Vector2(195, 171)),
        Rect2(origin + Vector2(-300, 115), Vector2(190, 166)),
    ]
    if item_id != OilPumpjack.ITEM_ID and pumpjack_pad != Vector2.ZERO:
        campus_exclusions.append(OilPumpjack.destination(pumpjack_pad).grow(10.0))
    if item_id != GeothermalPlant.ITEM_ID and geothermal_pad != Vector2.ZERO:
        campus_exclusions.append(GeothermalPlant.destination(geothermal_pad).grow(10.0))
    if item_id != LpgGeneratorArt.ITEM_ID and lpg_pad != Vector2.ZERO:
        campus_exclusions.append(LpgGeneratorArt.destination(lpg_pad).grow(10.0))
    if item_id != MethaneGeneratorArt.ITEM_ID and methane_pad != Vector2.ZERO:
        campus_exclusions.append(MethaneGeneratorArt.destination(methane_pad).grow(10.0))
    if item_id != CoalPlantArt.ITEM_ID and coal_pad != Vector2.ZERO:
        campus_exclusions.append(CoalPlantArt.destination(coal_pad).grow(10.0))
    if item_id != DryCoolerArt.ITEM_ID and cooler_pad != Vector2.ZERO:
        campus_exclusions.append(DryCoolerArt.destination(cooler_pad).grow(10.0))
    if item_id != AiRackArt.ITEM_ID and ai_rack_pad != Vector2.ZERO:
        campus_exclusions.append(AiRackArt.destination(ai_rack_pad).grow(10.0))
    if item_id != HydroLoopArt.ITEM_ID and hydro_loop_pad != Vector2.ZERO:
        campus_exclusions.append(HydroLoopArt.destination(hydro_loop_pad).grow(10.0))
    if item_id != SubstationArt.ITEM_ID and substation_pad != Vector2.ZERO:
        campus_exclusions.append(SubstationArt.destination(substation_pad).grow(10.0))
    if item_id != BackupArt.ITEM_ID and backup_pad != Vector2.ZERO:
        campus_exclusions.append(BackupArt.destination(backup_pad).grow(10.0))
    if item_id != TransformerArt.ITEM_ID and kva_transformer_pad != Vector2.ZERO:
        campus_exclusions.append(TransformerArt.destination(kva_transformer_pad).grow(10.0))
    if item_id != FuelTankArt.ITEM_ID and fuel_tank_pad != Vector2.ZERO:
        campus_exclusions.append(FuelTankArt.destination(fuel_tank_pad).grow(10.0))
    # Archive equipment is depth-sorted separately from ordinary entities.
    # Reserve its visible pixels too, including small non-blocking equipment.
    campus_exclusions.append_array(_archive_prop_visual_bounds())
    for offset in offsets:
        var base: Vector2 = grid_nav.cell_to_world(grid_nav.world_to_cell(origin + offset)) + Vector2(0.0, 8.0)
        var dest: Rect2 = art.destination(base).grow(8.0)
        if not Rect2(Vector2(42.0, 42.0), WORLD_SIZE - Vector2(84.0, 84.0)).encloses(dest):
            continue
        var clear := true
        for existing in campus_exclusions:
            if dest.intersects(existing):
                clear = false
                break
        if not clear:
            continue
        var foot: Rect2 = art.ground(base)
        if foot.grow(12.0).has_point(rep_pos + Vector2(0, 43)):
            continue
        for cell in _v165_cells_for_rect(dest):
            var sample: Vector2 = grid_nav.cell_to_world(cell)
            var tile := int(art_cells.get(_world_to_art_cell(sample), TILE_WATER))
            if tile == TILE_WATER:
                clear = false
                break
        if not clear:
            continue
        for cell in _v165_cells_for_rect(foot):
            var sample: Vector2 = grid_nav.cell_to_world(cell)
            var tile := int(art_cells.get(_world_to_art_cell(sample), TILE_WATER))
            if not grid_nav.is_walkable(cell) or tile in [TILE_WATER, TILE_ROAD]:
                clear = false
                break
        if not clear:
            continue
        for raw_entity in entities:
            var entity: Dictionary = raw_entity
            var kind := String(entity.get("kind", ""))
            var at := Vector2(entity.get("pos", Vector2.ZERO))
            var half := Vector2(70.0, 65.0)
            if WorldScale.is_building_kind(kind):
                half = WorldScale.size_for_kind(kind) * 0.5 + Vector2(24.0, 26.0)
            if dest.intersects(Rect2(at - half, half * 2.0)):
                clear = false
                break
        if clear and (item_id not in [HydroLoopArt.ITEM_ID, SubstationArt.ITEM_ID, BackupArt.ITEM_ID, FuelTankArt.ITEM_ID, TransformerArt.ITEM_ID] or _dedicated_equipment_approach(art.destination(base), base, campus_exclusions) != Vector2.INF):
            return base
    return Vector2.ZERO

func _hydro_loop_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(HydroLoopArt.destination(base), base, existing)

func _substation_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(SubstationArt.destination(base), base, existing)

func _dedicated_equipment_approach(destination: Rect2, base: Vector2, existing: Array[Rect2]) -> Vector2:
    var bounds: Array[Rect2] = existing.duplicate()
    bounds.append(destination)
    for nearby in entities:
        if WorldScale.is_building_kind(nearby["kind"]):
            bounds.append(WorldScale.visual_rect(nearby["kind"], nearby["pos"]))
    for offset in [Vector2(105, 60), Vector2(-105, 60), Vector2(56, 105), Vector2(-56, 105), Vector2(0, 115), Vector2(135, 10), Vector2(-135, 10), Vector2(115, -45), Vector2(-115, -45), Vector2(155, 55), Vector2(-155, 55), Vector2(95, 125), Vector2(-95, 125), Vector2(142, -78), Vector2(-142, -78)]:
        var at: Vector2 = base + offset
        var figure := Rect2(at - Vector2(24, 28), Vector2(48, 72))
        var clear := true
        for b in bounds:
            if figure.intersects(b):
                clear = false
                break
        if clear and CampusNpcPlacement.on_land(self, at) and not grid_nav.find_path(rep_pos, at).is_empty():
            return at
    return Vector2.INF

func _archive_prop_visual_bounds() -> Array[Rect2]:
    var bounds: Array[Rect2] = []
    var archive_props := get_node_or_null("ArchiveSpriteProps")
    if archive_props == null:
        return bounds
    for raw_sprite in archive_props.get("live_sprites"):
        var sprite := raw_sprite as Sprite2D
        if not is_instance_valid(sprite) or sprite.texture == null:
            continue
        var size := sprite.texture.get_size() * sprite.scale
        var origin := to_local(sprite.global_position) + sprite.offset * sprite.scale
        if sprite.centered:
            origin -= size * 0.5
        bounds.append(Rect2(origin.round(), size))
    return bounds

func _sync_pumpjack_pad() -> void:
    if infrastructure_inventory.deployed_quantity(OilPumpjack.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in pumpjack_owned_cells:
                grid_nav.set_blocked(cell, false)
        pumpjack_owned_cells.clear()
        pumpjack_pad = Vector2.ZERO
        pumpjack_rect = Rect2()
        return
    if pumpjack_pad == Vector2.ZERO and OilPumpjack.texture(pumpjack_facing) != null:
        pumpjack_pad = _find_pumpjack_pad()
        if pumpjack_pad == Vector2.ZERO:
            return
        for cell in _v165_cells_for_rect(OilPumpjack.ground(pumpjack_pad)):
            if grid_nav.is_walkable(cell):
                pumpjack_owned_cells.append(cell)
                grid_nav.set_blocked(cell, true)

func _sync_geothermal_pad() -> void:
    if infrastructure_inventory.deployed_quantity(GeothermalPlant.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in geothermal_owned_cells:
                grid_nav.set_blocked(cell, false)
        geothermal_owned_cells.clear()
        geothermal_pad = Vector2.ZERO
        geothermal_rect = Rect2()
        return
    if geothermal_pad != Vector2.ZERO:
        return
    geothermal_pad = _find_dedicated_power_pad(GeothermalPlant.ITEM_ID)
    if geothermal_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(GeothermalPlant.ground(geothermal_pad)):
        if grid_nav.is_walkable(cell):
            geothermal_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_geothermal_plant() -> void:
    geothermal_rect = Rect2()
    if geothermal_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(geothermal_pad) > 560.0:
        return
    var frame := GeothermalPlant.texture(geothermal_facing)
    if frame == null:
        return
    geothermal_rect = GeothermalPlant.destination(geothermal_pad)
    draw_ellipse_shadow(geothermal_pad, 60.0, 9.0)
    _draw_grounded_approved_energy(frame, geothermal_rect, GeothermalPlant.ground(geothermal_pad))

func _sync_lpg_pad() -> void:
    if infrastructure_inventory.deployed_quantity(LpgGeneratorArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in lpg_owned_cells:
                grid_nav.set_blocked(cell, false)
        lpg_owned_cells.clear()
        lpg_pad = Vector2.ZERO
        lpg_rect = Rect2()
        return
    if lpg_pad != Vector2.ZERO:
        return
    lpg_pad = _find_dedicated_power_pad(LpgGeneratorArt.ITEM_ID)
    if lpg_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(LpgGeneratorArt.ground(lpg_pad)):
        if grid_nav.is_walkable(cell):
            lpg_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_lpg_plant() -> void:
    lpg_rect = Rect2()
    if lpg_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(lpg_pad) > 560.0:
        return
    var frame := LpgGeneratorArt.texture(lpg_facing)
    if frame == null:
        return
    lpg_rect = LpgGeneratorArt.destination(lpg_pad)
    draw_ellipse_shadow(lpg_pad, 39.0, 7.0)
    _draw_grounded_approved_energy(frame, lpg_rect, LpgGeneratorArt.ground(lpg_pad))

func _sync_methane_pad() -> void:
    if infrastructure_inventory.deployed_quantity(MethaneGeneratorArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in methane_owned_cells:
                grid_nav.set_blocked(cell, false)
        methane_owned_cells.clear()
        methane_pad = Vector2.ZERO
        methane_rect = Rect2()
        return
    if methane_pad != Vector2.ZERO:
        return
    methane_pad = _find_dedicated_power_pad(MethaneGeneratorArt.ITEM_ID)
    if methane_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(MethaneGeneratorArt.ground(methane_pad)):
        if grid_nav.is_walkable(cell):
            methane_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_methane_plant() -> void:
    methane_rect = Rect2()
    if methane_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(methane_pad) > 560.0:
        return
    var frame := MethaneGeneratorArt.texture(methane_facing)
    if frame == null:
        return
    methane_rect = MethaneGeneratorArt.destination(methane_pad)
    draw_ellipse_shadow(methane_pad, 41.0, 7.0)
    _draw_grounded_approved_energy(frame, methane_rect, MethaneGeneratorArt.ground(methane_pad))

func _sync_coal_pad() -> void:
    if infrastructure_inventory.deployed_quantity(CoalPlantArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in coal_owned_cells:
                grid_nav.set_blocked(cell, false)
        coal_owned_cells.clear()
        coal_pad = Vector2.ZERO
        coal_rect = Rect2()
        return
    if coal_pad != Vector2.ZERO:
        return
    coal_pad = _find_dedicated_power_pad(CoalPlantArt.ITEM_ID)
    if coal_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(CoalPlantArt.ground(coal_pad)):
        if grid_nav.is_walkable(cell):
            coal_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_coal_plant() -> void:
    coal_rect = Rect2()
    if coal_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(coal_pad) > 560.0:
        return
    var frame := CoalPlantArt.texture(coal_facing)
    if frame == null:
        return
    coal_rect = CoalPlantArt.destination(coal_pad)
    draw_ellipse_shadow(coal_pad, 46.0, 8.0)
    _draw_grounded_approved_energy(frame, coal_rect, CoalPlantArt.ground(coal_pad))

func _sync_cooler_pad() -> void:
    if infrastructure_inventory.deployed_quantity(DryCoolerArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in cooler_owned_cells:
                grid_nav.set_blocked(cell, false)
        cooler_owned_cells.clear()
        cooler_pad = Vector2.ZERO
        cooler_rect = Rect2()
        return
    if cooler_pad != Vector2.ZERO:
        return
    cooler_pad = _find_dedicated_power_pad(DryCoolerArt.ITEM_ID)
    if cooler_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(DryCoolerArt.ground(cooler_pad)):
        if grid_nav.is_walkable(cell):
            cooler_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_cooler_plant() -> void:
    cooler_rect = Rect2()
    if cooler_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(cooler_pad) > 560.0:
        return
    var foot := DryCoolerArt.ground(cooler_pad)
    var frame := DryCoolerArt.texture(cooler_facing)
    if frame == null:
        return
    cooler_rect = DryCoolerArt.destination(cooler_pad)
    draw_ellipse_shadow(cooler_pad, 62.0, 9.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, cooler_rect, DryCoolerArt.ground(cooler_pad))

func _sync_hydro_loop_pad() -> void:
    if infrastructure_inventory.deployed_quantity(HydroLoopArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in hydro_loop_owned_cells:
                grid_nav.set_blocked(cell, false)
        hydro_loop_owned_cells.clear()
        hydro_loop_pad = Vector2.ZERO
        hydro_loop_rect = Rect2()
        return
    if hydro_loop_pad != Vector2.ZERO:
        return
    hydro_loop_pad = _find_dedicated_power_pad(HydroLoopArt.ITEM_ID)
    if hydro_loop_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(HydroLoopArt.ground(hydro_loop_pad)):
        if grid_nav.is_walkable(cell):
            hydro_loop_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_hydro_loop_plant() -> void:
    hydro_loop_rect = Rect2()
    if hydro_loop_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(hydro_loop_pad) > 560.0:
        return
    var foot := HydroLoopArt.ground(hydro_loop_pad)
    var frame := HydroLoopArt.texture(hydro_loop_facing)
    if frame == null:
        return
    hydro_loop_rect = HydroLoopArt.destination(hydro_loop_pad)
    draw_ellipse_shadow(hydro_loop_pad, 74.0, 9.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, hydro_loop_rect, HydroLoopArt.ground(hydro_loop_pad))

func _sync_substation_pad() -> void:
    if infrastructure_inventory.deployed_quantity(SubstationArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in substation_owned_cells:
                grid_nav.set_blocked(cell, false)
        substation_owned_cells.clear()
        substation_pad = Vector2.ZERO
        substation_rect = Rect2()
        return
    if substation_pad != Vector2.ZERO:
        return
    substation_pad = _find_dedicated_power_pad(SubstationArt.ITEM_ID)
    if substation_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(SubstationArt.ground(substation_pad)):
        if grid_nav.is_walkable(cell):
            substation_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_substation_equipment() -> void:
    substation_rect = Rect2()
    if substation_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(substation_pad) > 560.0:
        return
    var foot := SubstationArt.ground(substation_pad)
    var frame := SubstationArt.texture(substation_facing)
    if frame == null:
        return
    substation_rect = SubstationArt.destination(substation_pad)
    draw_ellipse_shadow(substation_pad, 74.0, 9.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, substation_rect, SubstationArt.ground(substation_pad))

func _sync_backup_pad() -> void:
    if infrastructure_inventory.deployed_quantity(BackupArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in backup_owned_cells:
                grid_nav.set_blocked(cell, false)
        backup_owned_cells.clear()
        backup_pad = Vector2.ZERO
        backup_rect = Rect2()
        return
    if backup_pad != Vector2.ZERO:
        return
    backup_pad = _find_dedicated_power_pad(BackupArt.ITEM_ID)
    if backup_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(BackupArt.ground(backup_pad)):
        if grid_nav.is_walkable(cell):
            backup_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_backup_equipment() -> void:
    backup_rect = Rect2()
    if backup_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(backup_pad) > 560.0:
        return
    var foot := BackupArt.ground(backup_pad)
    var frame := BackupArt.texture(backup_facing)
    if frame == null:
        return
    backup_rect = BackupArt.destination(backup_pad)
    draw_ellipse_shadow(backup_pad, 74.0, 9.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, backup_rect, BackupArt.ground(backup_pad))

func _sync_fuel_tank_pad() -> void:
    if infrastructure_inventory.deployed_quantity(FuelTankArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in fuel_tank_owned_cells:
                grid_nav.set_blocked(cell, false)
        fuel_tank_owned_cells.clear()
        fuel_tank_pad = Vector2.ZERO
        fuel_tank_rect = Rect2()
        return
    if fuel_tank_pad != Vector2.ZERO:
        return
    fuel_tank_pad = _find_dedicated_power_pad(FuelTankArt.ITEM_ID)
    if fuel_tank_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(FuelTankArt.ground(fuel_tank_pad)):
        if grid_nav.is_walkable(cell):
            fuel_tank_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_fuel_tank_equipment() -> void:
    fuel_tank_rect = Rect2()
    if fuel_tank_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(fuel_tank_pad) > 560.0:
        return
    var foot := FuelTankArt.ground(fuel_tank_pad)
    var frame := FuelTankArt.texture(fuel_tank_facing)
    if frame == null:
        return
    fuel_tank_rect = FuelTankArt.destination(fuel_tank_pad)
    draw_ellipse_shadow(fuel_tank_pad, 53.0, 8.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, fuel_tank_rect, FuelTankArt.ground(fuel_tank_pad))

func _sync_kva_transformer_pad() -> void:
    if infrastructure_inventory.deployed_quantity(TransformerArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in kva_transformer_owned_cells:
                grid_nav.set_blocked(cell, false)
        kva_transformer_owned_cells.clear()
        kva_transformer_pad = Vector2.ZERO
        kva_transformer_rect = Rect2()
        return
    if kva_transformer_pad != Vector2.ZERO:
        return
    kva_transformer_pad = _find_dedicated_power_pad(TransformerArt.ITEM_ID)
    if kva_transformer_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(TransformerArt.ground(kva_transformer_pad)):
        if grid_nav.is_walkable(cell):
            kva_transformer_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_kva_transformer_equipment() -> void:
    kva_transformer_rect = Rect2()
    if kva_transformer_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(kva_transformer_pad) > 560.0:
        return
    var foot := TransformerArt.ground(kva_transformer_pad)
    var frame := TransformerArt.texture(kva_transformer_facing)
    if frame == null:
        return
    kva_transformer_rect = TransformerArt.destination(kva_transformer_pad)
    draw_ellipse_shadow(kva_transformer_pad, 53.0, 8.0)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, kva_transformer_rect, TransformerArt.ground(kva_transformer_pad))

func _sync_ai_rack_pad() -> void:
    if infrastructure_inventory.deployed_quantity(AiRackArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in ai_rack_owned_cells:
                grid_nav.set_blocked(cell, false)
        ai_rack_owned_cells.clear()
        ai_rack_pad = Vector2.ZERO
        ai_rack_rect = Rect2()
        return
    if ai_rack_pad != Vector2.ZERO:
        return
    ai_rack_pad = _find_dedicated_power_pad(AiRackArt.ITEM_ID)
    if ai_rack_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(AiRackArt.ground(ai_rack_pad)):
        if grid_nav.is_walkable(cell):
            ai_rack_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_ai_rack_plant() -> void:
    ai_rack_rect = Rect2()
    if ai_rack_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(ai_rack_pad) > 560.0:
        return
    var foot := AiRackArt.ground(ai_rack_pad)
    var frame := AiRackArt.texture(ai_rack_facing)
    if frame == null:
        return
    ai_rack_rect = AiRackArt.destination(ai_rack_pad)
    draw_ellipse_shadow(ai_rack_pad, 28.0, 5.5)
    draw_rect(foot, Color("6a7776"), true)
    draw_rect(Rect2(foot.position, Vector2(foot.size.x, 3)), Color("b1b8b3"), true)
    _draw_grounded_approved_energy(frame, ai_rack_rect, AiRackArt.ground(ai_rack_pad))

func _draw_site_container(_center: Vector2, _accent: Color) -> void:
    # The legacy implementation rendered only a generic rack. The approved
    # live artwork now has an independent pad and must not appear twice.
    pass

func _draw_world_props_pixel() -> void:
    approved_energy_late.clear()
    _draw_campus_ground_scenery()
    super._draw_world_props_pixel()
    _draw_geothermal_plant()
    _draw_lpg_plant()
    _draw_methane_plant()
    _draw_coal_plant()
    _draw_cooler_plant()
    _draw_ai_rack_plant()
    _draw_hydro_loop_plant()
    _draw_substation_equipment()
    _draw_backup_equipment()
    _draw_fuel_tank_equipment()
    _draw_kva_transformer_equipment()
    pumpjack_rect = Rect2()
    if pumpjack_pad == Vector2.ZERO or (rep_pos + build_pan).distance_to(pumpjack_pad) > 560.0:
        return
    var frame := OilPumpjack.texture(pumpjack_facing)
    if frame == null:
        return
    pumpjack_rect = OilPumpjack.destination(pumpjack_pad)
    var foot := OilPumpjack.ground(pumpjack_pad)
    draw_ellipse_shadow(pumpjack_pad, 54.0, 8.0)
    _draw_grounded_approved_energy(frame, pumpjack_rect, foot)

func _draw_rep() -> void:
    super._draw_rep()
    for part in approved_energy_late:
        draw_texture_rect(part["texture"], part["dest"], false)
    _draw_campus_front_trees()

func _v165_legacy_energy_footprint(asset_id: String, pos: Vector2, capacity_mw: float) -> Rect2:
    if asset_id == "solar_array" and V161Solar.valid_texture(v161_solar_texture):
        var solar_dest := V161Solar.destination(pos, _v114_footprint_tiles(capacity_mw))
        return V161Solar.ground_contact(solar_dest)
    if asset_id == "wind_farm" and v164_wind_texture != null:
        var footprint_tiles := _v114_footprint_tiles(capacity_mw)
        var side := clampf(72.0 + float(footprint_tiles) * 14.0, 100.0, 184.0)
        var wind_dest := Rect2(VisualStack.snap_to_pixel(pos - Vector2(side, side) * 0.5), Vector2(side, side))
        return Rect2(
            Vector2(wind_dest.position.x + wind_dest.size.x * 0.27, wind_dest.position.y + wind_dest.size.y * 0.72),
            Vector2(wind_dest.size.x * 0.46, wind_dest.size.y * 0.20)
        )
    return Rect2()

func _v165_clear_legacy_energy_collision() -> void:
    if grid_nav != null:
        for cell in v165_legacy_energy_owned_blocked_cells:
            grid_nav.set_blocked(cell, false)
    v165_legacy_energy_owned_blocked_cells.clear()
    v165_legacy_energy_collision_rect = Rect2()
    v165_legacy_energy_asset_id = ""

func _v165_block_diesel_collision(foot: Rect2) -> void:
    if grid_nav == null or foot.size == Vector2.ZERO:
        return
    # If capacity/placement moves the generator, release only cells previously
    # owned by this layer before registering the new footprint.
    if not v165_diesel_owned_blocked_cells.is_empty() and v165_diesel_collision_rect != foot:
        _v165_clear_diesel_collision()
    if not v165_diesel_owned_blocked_cells.is_empty():
        return
    v165_diesel_collision_rect = foot
    for cell in _v165_cells_for_rect(foot):
        if grid_nav.is_walkable(cell):
            v165_diesel_owned_blocked_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _v165_clear_diesel_collision() -> void:
    if grid_nav != null:
        for cell in v165_diesel_owned_blocked_cells:
            grid_nav.set_blocked(cell, false)
    v165_diesel_owned_blocked_cells.clear()
    v165_diesel_collision_rect = Rect2()

func _v165_cells_for_rect(rect: Rect2) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    if grid_nav == null or rect.size == Vector2.ZERO:
        return result
    var min_cell: Vector2i = grid_nav.world_to_cell(rect.position)
    var max_cell: Vector2i = grid_nav.world_to_cell(rect.end - Vector2.ONE)
    for y in range(min_cell.y, max_cell.y + 1):
        for x in range(min_cell.x, max_cell.x + 1):
            result.append(Vector2i(x, y))
    return result

# v0.157 intentionally reused the approved player sheet for every stationary
# representative. Keep that sheet exclusively for the player; NPCs use a small
# deterministic field-tech renderer keyed by their existing accent/scanner data.
func _draw_tech_rep(pos: Vector2, accent: Color, scanner: String, is_player: bool) -> void:
    if is_player:
        _draw_player_figure(pos)
        return
    _v165_draw_npc_rep(pos, accent, scanner)

# Player presentation: the approved sheet recoloured for the chosen look and
# drawn from on-screen-size frames (the same build, size and torso-centred
# anchoring as every cast member), grounded by a shadow under the feet.
const PLAYER_DRAW_SCALE := 0.44

## v0.205 On a vehicle the figure rides it (or sits inside the car).
func _draw_player_figure(pos: Vector2) -> void:
    if is_instance_valid(fishing) and fishing.active():
        _refresh_v144_player_texture()
        fishing.draw_figure(self)
        return
    var riding := vehicle_riding()
    if riding == "":
        _draw_player_body(pos)
        return
    _refresh_v144_player_texture()
    var foot := _screen_grid(pos + Vector2(0.0, 43.0))
    var moving := not rep_animation_state.ends_with("_idle")
    VEHICLE_ART.draw_ride(self, foot, riding, rep_facing, vehicle_color(riding), float(Time.get_ticks_msec()) / 1000.0, moving, v165_player_display, vehicle_driver_look())

func _draw_player_body(pos: Vector2, seated: bool = false) -> void:
    _refresh_v144_player_texture()
    var moving := not rep_animation_state.ends_with("_idle") and not seated
    # v0.234 eight-pose walk (CharacterVariants.WALK_POSES): sheet column for
    # this walk phase, from the walker's distance-synced phase.
    var walk_frame := CharacterVariants.walk_frame(moving, rep_step_phase)
    var frame := CharacterVariants.walk_pose(rep_facing, walk_frame)
    var foot := _screen_grid(pos + Vector2(0.0, 43.0))
    if not seated:
        _v234_footfall(foot, walk_frame)
        _v234_draw_dust()
    # draw_ellipse_shadow() adds the campus sun offset meant for buildings;
    # a standing figure's shadow belongs under its feet.
    if not seated:
        draw_ellipse_shadow(foot - V157_SHADOW_OFFSET + Vector2(1.0, -2.0), 21.0, 6.0)
    if v165_player_display != null:
        var rect := _walker_rect(foot, frame)
        set_meta("hashrace_player_draw_rect", rect)
        draw_texture_rect_region(v165_player_display, rect, CharacterVariants.display_region(rep_facing, frame))
        set_meta("hashrace_player_display_atlas", true)
        set_meta("hashrace_player_torso_anchored", true)
        return
    if v144_player_texture == null:
        return
    var region := DefaultPlayerSheetV144.frame_region(rep_facing, DefaultPlayerSheetV144.walk_frame(moving, rep_step_phase))
    var anchor := Vector2(DefaultPlayerSheetV144.body_anchor_x(region), float(region.size.y))
    var dest := Rect2(VisualStack.snap_to_pixel(foot - anchor * PLAYER_DRAW_SCALE), Vector2(region.size) * PLAYER_DRAW_SCALE)
    draw_texture_rect_region(v144_player_texture, dest, Rect2(region))
    set_meta("hashrace_player_torso_anchored", true)

# v0.234 Footstep dust: each heel strike (contact poses 1 and 5) kicks up a
# small puff of dust at the landing foot that spreads, rises and fades in
# DUST_SECONDS. It is drawn under the figure and never blocks anything.
const DUST_SECONDS := 0.38
const DUST_MAX := 6
var v234_dust: Array = []
var v234_last_walk_frame := 0
## Game time for the dust (follows the frame clock, so puffs age with play).
var v234_clock := 0.0

func _v234_footfall(foot: Vector2, walk_frame: int) -> void:
    var landed := walk_frame != v234_last_walk_frame and walk_frame in CharacterVariants.WALK_CONTACT_FRAMES
    v234_last_walk_frame = walk_frame
    if not landed:
        return
    var ahead: Vector2 = PlayerWalker.FACINGS.get(rep_facing, Vector2.DOWN)
    # Side on, the heel lands ahead of the body; front and back, under the
    # left or right leg (frame 1 and 5 lead with different feet).
    var side := -1.0 if walk_frame == 1 else 1.0
    var at := foot + (Vector2(ahead.x * 9.0, -1.0) if absf(ahead.x) > 0.5 else Vector2(side * 7.0, ahead.y * 2.0 - 1.0))
    v234_dust.append({"pos": at, "born": v234_clock, "drift": -ahead.x * 6.0 if absf(ahead.x) > 0.5 else side * 4.0})
    while v234_dust.size() > DUST_MAX:
        v234_dust.pop_front()

func _v234_draw_dust() -> void:
    var alive: Array = []
    for raw in v234_dust:
        var puff: Dictionary = raw
        var t := (v234_clock - float(puff["born"])) / DUST_SECONDS
        if t >= 1.0 or t < 0.0:
            continue
        alive.append(puff)
        var ease := 1.0 - pow(1.0 - t, 2.0)
        var base: Vector2 = puff["pos"]
        var drift := float(puff["drift"])
        var alpha := 0.42 * (1.0 - t)
        for k in range(3):
            var spread := (float(k) - 1.0) * (3.0 + 5.0 * ease)
            var c := _screen_grid(base + Vector2(spread + drift * ease, -2.0 - (5.0 - absf(float(k) - 1.0) * 1.5) * ease))
            draw_circle(c, 1.6 + 2.6 * ease - absf(float(k) - 1.0) * 0.6, Color(0.86, 0.80, 0.68, alpha))
    v234_dust = alive

# The RPG layer's debug facing arrow (a green line and dot) was still drawn
# through the player's face, chest or hair. The sprite already shows facing.
func _draw_direction_state() -> void:
    pass

# Every non-player character uses the player's chibi build: named rivals,
# campus staff, the utility field operator and street representatives are all
# members of the generated cast (art/characters/npc_cast_atlas.png), drawn at
# the same size as the player from on-screen-size frames.
var npc_cast_current: Dictionary = {}
var npc_cast_assignment: Dictionary = {}

func _npc_cast_index(entity: Dictionary) -> int:
    if npc_cast_assignment.is_empty():
        var generic := CharacterVariants.generic_cast_indices()
        var next := 0
        for raw in entities:
            var e: Dictionary = raw
            var kind := String(e.get("kind", ""))
            if (kind == "partner_rep" or kind == "rival_rep") and _cast_key_for(e) == "":
                npc_cast_assignment[String(e.get("name", ""))] = generic[next % generic.size()]
                next += 1
    var key := _cast_key_for(entity)
    if key != "":
        var named := CharacterVariants.cast_index_for_key(key)
        if named >= 0:
            return named
    var name_key := String(entity.get("name", ""))
    if not npc_cast_assignment.has(name_key):
        var pool := CharacterVariants.generic_cast_indices()
        npc_cast_assignment[name_key] = pool[absi(name_key.hash()) % pool.size()]
    return int(npc_cast_assignment[name_key])

func _cast_key_for(entity: Dictionary) -> String:
    if JunoArt.matches(entity):
        return "juno"
    if ImaniArt.matches(entity):
        return "imani"
    if RookArt.matches(entity):
        return "rook"
    if _is_utility_field_operator(entity):
        return "field_operator"
    var role := _campus_role_for(entity)
    if role >= 0:
        return "role%d" % role
    return ""

func _v191_money(value: float) -> String:
    var whole := int(roundf(value))
    var text := str(absi(whole))
    var grouped := ""
    while text.length() > 3:
        grouped = "," + text.substr(text.length() - 3) + grouped
        text = text.substr(0, text.length() - 3)
    return ("-" if whole < 0 else "") + "$" + text + grouped

## Looks for the battle-style negotiation screen: the player as customised, and
## the counterparty as the same cast member the world draws for them.
func negotiation_character_looks(context: Dictionary) -> Dictionary:
    var looks := {"player_look": CharacterCustomization.look_for(player), "hour": GameClock.hour_of(elapsed_campaign_days)}
    var pos_info := _v193_context_position(context)
    looks["position_score"] = float(pos_info["score"])
    looks["position_band"] = String(pos_info["band"])
    looks["position_reason"] = String(pos_info["reason"])
    looks.merge(_release_deal_terms(context, pos_info), true)
    var rival_for_sale := int(context.get("rival_idx", -1))
    if rival_for_sale >= 0 and rival_for_sale < rivals.size() and not merger_used and String(pos_info["band"]) == "DISTRESSED":
        looks["fire_sale_price"] = _v193_rival_sale_price(rivals[rival_for_sale])
    var name_key := String(context.get("opponent_name", ""))
    var person := -1
    var partner_idx := int(context.get("partner_idx", -1))
    var rival := int(context.get("rival_idx", -1))
    for raw in entities:
        var e: Dictionary = raw
        var kind := String(e.get("kind", ""))
        var same := (kind == "partner_rep" and partner_idx >= 0 and int(e.get("partner_idx", -2)) == partner_idx) \
            or (kind == "rival_rep" and rival >= 0 and int(e.get("rival_idx", -2)) == rival) \
            or (name_key != "" and String(e.get("name", "")) == name_key)
        if same:
            person = _npc_cast_index(e)
            break
    if person < 0:
        var pool := CharacterVariants.generic_cast_indices()
        person = pool[absi(name_key.hash()) % pool.size()]
    var cast: Dictionary = Palettes.NPC_CAST[person]
    looks["opponent_look"] = {"skin": cast["skin"], "hair_style": cast["hair_style"], "hair_color": cast["hair_color"],
        "armor": cast["armor"], "accent": cast["accent"], "lens": cast["lens"], "hat": cast["hat"]}
    return looks

func _npc_cast_facing(pos: Vector2) -> String:
    var to_player := rep_pos - pos
    if to_player.length() > 240.0:
        return "down"
    if absf(to_player.x) > absf(to_player.y) * 1.2:
        return "right" if to_player.x > 0.0 else "left"
    return "down" if to_player.y > 0.0 else "up"

## Draw one cast frame standing at foot. pose 0 = idle, 1..4 = walk.
func _draw_cast_frame(person: int, foot: Vector2, facing: String, pose: int) -> void:
    var tex := CharacterVariants.cast_texture()
    if tex == null:
        return
    draw_ellipse_shadow(foot - V157_SHADOW_OFFSET + Vector2(1.0, -2.0), 20.0, 6.0)
    draw_texture_rect_region(tex, _walker_rect(foot, pose), CharacterVariants.cast_region(person, facing, pose))
    set_meta("hashrace_npc_cast_drawn", true)

# v0.195 walk feel. The display frames are drawn 1:1 with screen pixels
# (WORLD_SCALE x camera zoom = 1), but figures were rounded to whole *world*
# pixels while the camera followed the unrounded position, so a walking figure
# shimmered +/-1 screen pixel against the ground. Camera and walkers now share
# one screen-pixel grid, and the passing and up poses (3, 4, 7 and 8 of the
# v0.234 eight-pose cycle) lift the figure one screen pixel; with the body dip
# baked into the down poses the walk bobs low-mid-high like a real gait.
const WALK_BOB_SCREEN_PX := 1.0

func _screen_zoom() -> Vector2:
    return camera.zoom if is_instance_valid(camera) and camera.zoom.x > 0.0 and camera.zoom.y > 0.0 else Vector2.ONE

func _screen_grid(world_pos: Vector2) -> Vector2:
    var z := _screen_zoom()
    return (world_pos * z).round() / z

func _walker_rect(foot: Vector2, pose: int) -> Rect2:
    var s := CharacterVariants.WORLD_SCALE
    var top_left := _screen_grid(foot - Vector2(Palettes.CAST_FOOT) * s)
    if CharacterVariants.is_lifted_pose(pose):
        top_left.y -= WALK_BOB_SCREEN_PX / _screen_zoom().y
    return Rect2(top_left, Vector2(Palettes.CAST_CELL) * s)

func _cast_pose(motion: CampusNpcMotion) -> int:
    return CharacterVariants.walk_pose(motion.draw_facing, motion.cast_walk_frame()) if motion.walking else 0

func _draw_npc_cast_member(pos: Vector2, entity: Dictionary) -> void:
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0))
    _draw_cast_frame(_npc_cast_index(entity), foot, _npc_cast_facing(pos), 0)

func _v165_draw_npc_rep(pos: Vector2, accent: Color, scanner: String) -> void:
    if not npc_cast_current.is_empty() and CharacterVariants.cast_texture() != null:
        _draw_npc_cast_member(pos, npc_cast_current)
        return
    _v165_draw_blocky_rep(pos, accent, scanner)

func _v165_draw_blocky_rep(pos: Vector2, accent: Color, scanner: String) -> void:
    # Compact pixel-art field rep: readable at gameplay zoom without competing
    # with the approved player sprite. Feet remain anchored to the entity pos.
    var seed_pos := npc_visual_seed_anchor if npc_visual_seed_anchor != Vector2.INF else pos
    var seed := absi(int(seed_pos.x) * 17 + int(seed_pos.y) * 31)
    var skins: Array[Color] = [Color("6f432d"), Color("9b6547"), Color("c48a65"), Color("e2b18a")]
    var skin := skins[seed % skins.size()]
    var skin_shadow := skin.darkened(0.22)
    var jacket := accent.darkened(0.52)
    var jacket_mid := accent.darkened(0.24)
    var safety := accent.lightened(0.16)
    var pants := Color("18232c")
    var boot := Color("090d11")
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0))

    draw_ellipse_shadow(foot + Vector2(0.0, 2.0), 17.0, 5.0)

    # Boots/legs: separated silhouettes make the NPC read as a character.
    draw_rect(Rect2(foot + Vector2(-11.0, -20.0), Vector2(8.0, 18.0)), pants, true)
    draw_rect(Rect2(foot + Vector2(3.0, -20.0), Vector2(8.0, 18.0)), pants.lightened(0.05), true)
    draw_rect(Rect2(foot + Vector2(-13.0, -4.0), Vector2(11.0, 6.0)), boot, true)
    draw_rect(Rect2(foot + Vector2(2.0, -4.0), Vector2(12.0, 6.0)), boot, true)

    # Jacket, safety vest and arms.
    draw_rect(Rect2(foot + Vector2(-16.0, -53.0), Vector2(32.0, 34.0)), Color("0a0f13"), true)
    draw_rect(Rect2(foot + Vector2(-14.0, -51.0), Vector2(28.0, 30.0)), jacket, true)
    draw_rect(Rect2(foot + Vector2(-9.0, -49.0), Vector2(18.0, 25.0)), jacket_mid, true)
    draw_rect(Rect2(foot + Vector2(-9.0, -47.0), Vector2(4.0, 22.0)), safety, true)
    draw_rect(Rect2(foot + Vector2(5.0, -47.0), Vector2(4.0, 22.0)), safety, true)
    draw_rect(Rect2(foot + Vector2(-9.0, -37.0), Vector2(18.0, 3.0)), safety, true)
    draw_rect(Rect2(foot + Vector2(-21.0, -48.0), Vector2(7.0, 23.0)), jacket_mid, true)
    draw_rect(Rect2(foot + Vector2(14.0, -48.0), Vector2(7.0, 23.0)), jacket_mid, true)
    draw_rect(Rect2(foot + Vector2(-22.0, -27.0), Vector2(8.0, 7.0)), skin, true)
    draw_rect(Rect2(foot + Vector2(14.0, -27.0), Vector2(8.0, 7.0)), skin, true)

    # Neck/head/hair with face pixels; deliberately more character-like than
    # the previous block mannequin while remaining deterministic and logo-free.
    draw_rect(Rect2(foot + Vector2(-5.0, -58.0), Vector2(10.0, 8.0)), skin_shadow, true)
    draw_rect(Rect2(foot + Vector2(-11.0, -76.0), Vector2(22.0, 20.0)), Color("080b0e"), true)
    draw_rect(Rect2(foot + Vector2(-9.0, -74.0), Vector2(18.0, 17.0)), skin, true)
    draw_rect(Rect2(foot + Vector2(-9.0, -74.0), Vector2(18.0, 5.0)), Color("111317"), true)
    draw_rect(Rect2(foot + Vector2(-7.0, -66.0), Vector2(3.0, 3.0)), Color("101317"), true)
    draw_rect(Rect2(foot + Vector2(4.0, -66.0), Vector2(3.0, 3.0)), Color("101317"), true)
    draw_rect(Rect2(foot + Vector2(-2.0, -59.0), Vector2(5.0, 2.0)), skin_shadow, true)

    # Scanner/tablet gives every rep a clear gameplay role.
    var lens_x := -10.0 if scanner == "left" else 2.0
    var temple_x := -13.0 if scanner == "left" else 10.0
    draw_rect(Rect2(foot + Vector2(lens_x, -68.0), Vector2(8.0, 6.0)), Color(accent.r, accent.g, accent.b, 0.95), true)
    draw_rect(Rect2(foot + Vector2(temple_x, -69.0), Vector2(3.0, 9.0)), accent, true)
    draw_rect(Rect2(foot + Vector2(15.0, -42.0), Vector2(9.0, 12.0)), Color("0d171c"), true)
    draw_rect(Rect2(foot + Vector2(17.0, -40.0), Vector2(5.0, 7.0)), safety, true)

func _draw_neon_character_name(pos: Vector2, character_name: String) -> void:
    # The player already has a dedicated HUD identity. Show NPC names only when
    # the player is close enough to interact, or when that representative is selected.
    if pos.distance_to(rep_pos) <= 2.0:
        return
    var entity_idx := -1
    var accent := Color("39ff75")
    for i in range(entities.size()):
        var entity: Dictionary = entities[i]
        var kind := String(entity.get("kind", ""))
        if kind != "partner_rep" and kind != "rival_rep":
            continue
        if Vector2(entity.get("pos", Vector2.ZERO)).distance_to(pos) <= 2.0:
            entity_idx = i
            accent = entity.get("accent", accent)
            break
    if entity_idx < 0:
        return
    if entity_idx != selected_entity_idx and rep_pos.distance_to(pos) > V165_NPC_LABEL_DISTANCE:
        return
    _draw_world_nameplate(VisualStack.snap_to_pixel(pos + Vector2(0.0, -90.0)), character_name, accent, 15, 240.0)

# Partner representatives now use the same live negotiation economy as rival and
# computer-company deals. Relationship persists on the player company and feeds
# leverage, so repeated NPC encounters create progression rather than one-click buys.
func _v165_partner_relationship(partner_id: String) -> int:
    var relationships: Dictionary = player.get("partner_relationships", {})
    return clampi(int(relationships.get(partner_id, 50)), 0, 100)

func _v165_set_partner_relationship(partner_id: String, value: int) -> void:
    var relationships: Dictionary = player.get("partner_relationships", {}).duplicate(true)
    relationships[partner_id] = clampi(value, 0, 100)
    player["partner_relationships"] = relationships

func _open_partner_rep(entity: Dictionary) -> void:
    var partner_idx := int(entity.get("partner_idx", -1))
    if partner_idx < 0 or partner_idx >= PARTNERS.size():
        super._open_partner_rep(entity)
        return
    var partner: Dictionary = PARTNERS[partner_idx]
    var rep: Dictionary = PARTNER_REPS[partner_idx]
    var partner_id := String(partner["id"])
    var signed := signed_partners.has(partner_id)
    var relationship := _v165_partner_relationship(partner_id)
    dialog_title.text = "%s // %s" % [String(rep["name"]), String(partner["name"])]
    dialog_text.text = "%s represents %s. Contract: %s. Listed value %s. Relationship %d/100. Status: %s." % [
        String(rep["name"]), String(partner["sector"]), String(partner["boost"]), _v191_money(float(partner["cost"])),
        relationship, "SIGNED" if signed else "AVAILABLE"
    ]
    if signed:
        dialog_text.text += "\n\nThis representative is now an active operating partner. The contract bonus is already feeding your company simulation."
        _set_actions([])
    else:
        dialog_text.text += "\n\nNegotiate price and terms. Reputation plus this representative relationship improve your leverage."
        _set_actions([{"label":"NEGOTIATE CONTRACT", "call":Callable(self, "_v165_start_partner_negotiation").bind(partner_idx)}])

func _v165_start_partner_negotiation(partner_idx: int) -> Node:
    if partner_idx < 0 or partner_idx >= PARTNERS.size():
        return null
    if not is_instance_valid(negotiation_manager):
        _install_negotiation_manager()
    if not is_instance_valid(negotiation_manager) or _negotiation_is_active():
        return null
    var partner: Dictionary = PARTNERS[partner_idx]
    var rep: Dictionary = PARTNER_REPS[partner_idx]
    var partner_id := String(partner["id"])
    if signed_partners.has(partner_id):
        _feedback("That partnership is already active.")
        return null
    var profile := _player_offer_profile()
    var relationship := _v165_partner_relationship(partner_id)
    var relationship_leverage := clampi(int(roundf((float(relationship) - 50.0) * 0.45)), -22, 22)
    var effective_cost := float(partner["cost"]) * _partner_cost_multiplier()
    var context := {
        "deal_type":"partner_contract",
        "source_kind":"partner_rep",
        "partner_idx":partner_idx,
        "partner_id":partner_id,
        "opponent_name":String(rep["name"]),
        "counterparty_role":"PARTNER REPRESENTATIVE",
        "opponent_company":String(partner["name"]),
        "player_company":String(player.get("name", "Player Mining Co.")),
        "opponent_power":clampi(42 + partner_idx * 5, 35, 82),
        "opponent_greed":clampi(36 + partner_idx * 4, 30, 78),
        "player_reputation":int(profile["reputation"]),
        "player_leverage":clampi(int(profile["leverage"]) + relationship_leverage, 0, 100),
        "deal_value_usd":maxf(1.0, effective_cost),
        "player_cash_usd":maxf(0.0, float(player.get("cash", 0.0))),
        "reward_mw":0.0,
        "deal_label":"STRATEGIC PARTNER CONTRACT",
        "target_asset_label":String(partner["boost"])
    }
    company_news = "%s opened contract talks with your company." % String(rep["name"])
    _feedback(company_news)
    return negotiation_manager.call("launch", self, context) as Node

func _v165_resolve_partner_contract(result: Dictionary) -> void:
    negotiation_last_result = result.duplicate(true)
    var partner_idx := int(result.get("partner_idx", -1))
    # NegotiationScene preserves generic reward fields, so recover the partner
    # identity from the active manager context for this contract type.
    if partner_idx < 0 and is_instance_valid(negotiation_manager):
        var active_context: Dictionary = negotiation_manager.get("active_context")
        partner_idx = int(active_context.get("partner_idx", -1))
    if partner_idx < 0 or partner_idx >= PARTNERS.size():
        _feedback("Partner contract result could not be resolved.")
        return
    var partner: Dictionary = PARTNERS[partner_idx]
    var partner_id := String(partner["id"])
    var relationship := _v165_partner_relationship(partner_id)
    if not bool(result.get("success", false)):
        if String(result.get("outcome", "")) != "walked_away":
            _v165_set_partner_relationship(partner_id, relationship - 2)
        company_news = "Contract talks with %s ended without a deal." % String(partner["name"])
        _feedback(company_news)
        _refresh_ui()
        return
    var final_cost := maxf(0.0, float(result.get("final_cost_usd", 0.0)))
    if float(player.get("cash", 0.0)) < final_cost:
        _feedback("Terms were accepted, but available cash is no longer sufficient.")
        return
    # Reuse the inherited partner activation path so every established sector
    # bonus remains intact; neutralize its normal price and apply negotiated cost.
    var activation_cost := float(partner["cost"]) * _partner_cost_multiplier()
    player["cash"] = float(player.get("cash", 0.0)) + activation_cost
    var before := signed_partners.size()
    _sign_partner(partner_idx)
    if signed_partners.size() <= before:
        player["cash"] = float(player.get("cash", 0.0)) - activation_cost
        return
    player["cash"] = float(player.get("cash", 0.0)) - final_cost
    _v165_set_partner_relationship(partner_id, relationship + 8)
    company_news = "CONTRACT CLOSED with %s for %s • relationship %d/100 • %s" % [
        String(partner["name"]), _v191_money(final_cost), _v165_partner_relationship(partner_id), String(partner["boost"])
    ]
    _feedback(company_news)
    _refresh_ui()

func debug_v165_npc_contract_ready() -> bool:
    return V165_NPC_CONTRACT_REVISION == 1 \
        and has_method("_v165_start_partner_negotiation") \
        and has_method("_v165_partner_relationship") \
        and is_instance_valid(negotiation_manager)

# Rival representatives now maintain campaign relationship history and expose
# economically distinct negotiations instead of routing every meeting to MW access.
func _v165_rival_relationship(rival_idx: int) -> int:
    var relationships: Dictionary = player.get("rival_relationships", {})
    return clampi(int(relationships.get(str(rival_idx), 50)), 0, 100)

func _v165_set_rival_relationship(rival_idx: int, value: int) -> void:
    var relationships: Dictionary = player.get("rival_relationships", {}).duplicate(true)
    relationships[str(rival_idx)] = clampi(value, 0, 100)
    player["rival_relationships"] = relationships

func _open_rival_rep(entity: Dictionary) -> void:
    var rival_idx := int(entity.get("rival_idx", -1))
    if rival_idx < 0 or rival_idx >= rivals.size():
        super._open_rival_rep(entity)
        return
    var rival: Dictionary = rivals[rival_idx]
    if bool(rival.get("merged", false)):
        super._open_rival_rep(entity)
        var owner := int(rival.get("acquired_by", -1))
        if owner >= 0 and owner < rivals.size():
            dialog_text.text = "%s now works for %s, which took over %s in a hostile deal. Its founder, %s, cashed out." % [
                _v193_rival_rep_name(rival), String(rivals[owner]["name"]), String(rival["name"]), String(_founder(rival)["name"])]
        return
    var relationship := _v165_rival_relationship(rival_idx)
    super._open_rival_rep(entity)
    var contract_count := _v165_rival_contract_count(rival_idx)
    dialog_text.text += "\nRELATIONSHIP %d/100 • ACTIVE CONTRACTS %d (better history, better deal leverage)" % [relationship, contract_count]
    # The four deal types sit behind MAKE A DEAL so the row fits the box.
    var actions: Array = [
        {"label":"MAKE A DEAL", "call":Callable(self, "_founder_deal_menu").bind(rival_idx)},
        {"label":"VIEW COMPANY", "call":Callable(self, "_open_rival").bind(entity)}
    ]
    if not merger_used:
        actions.append({"label":"PROPOSE MERGER", "call":Callable(self, "_merge_rival").bind(rival_idx)})
    _v193_decorate_rival_rep(rival_idx, actions)
    _founder_decorate_rep(rival_idx, actions)
    founder_rep_actions = actions
    _set_actions(actions)
    _fit_energy_action_row()

func _v165_rival_contract_count(rival_idx: int) -> int:
    var count := 0
    var contracts: Array = player.get("rival_contracts", [])
    for raw_contract in contracts:
        var contract: Dictionary = raw_contract
        if int(contract.get("rival_idx", -1)) == rival_idx:
            count += 1
    return count

func _v165_record_rival_contract(result: Dictionary) -> void:
    if String(result.get("deal_type", "")) == "rival_asics":
        return
    var contracts: Array = player.get("rival_contracts", []).duplicate(true)
    contracts.append({
        "rival_idx": int(result.get("rival_idx", -1)),
        "deal_type": String(result.get("deal_type", "")),
        "label": String(result.get("deal_label", "RIVAL CONTRACT")),
        "term_months": 24 if String(result.get("deal_type", "")) == "rival_power" else 12
    })
    player["rival_contracts"] = contracts

func _v165_start_rival_deal(rival_idx: int, deal_type: String) -> Node:
    if rival_idx < 0 or rival_idx >= rivals.size():
        return null
    if not is_instance_valid(negotiation_manager):
        _install_negotiation_manager()
    if not is_instance_valid(negotiation_manager) or _negotiation_is_active():
        return null
    var rival: Dictionary = rivals[rival_idx]
    if bool(rival.get("merged", false)):
        return null
    var personality: Dictionary = rival.get("personality", {}) if rival.get("personality", {}) is Dictionary else {}
    var profile := _player_offer_profile()
    var relationship := _v165_rival_relationship(rival_idx)
    var leverage := clampi(int(profile["leverage"]) + int(roundf((relationship - 50) * 0.40)), 0, 100)
    var tech := maxi(0, int(rival.get("tech_level", 0)))
    var rival_cash := maxf(0.0, float(rival.get("cash", 0.0)))
    var context := {
        "deal_type":"rival_" + deal_type,
        "source_kind":"rival_rep",
        "rival_idx":rival_idx,
        "opponent_name":_v193_rival_rep_name(rival),
        "opponent_company":String(rival.get("name", "Rival Mining Co.")),
        "player_company":String(player.get("name", "Player Mining Co.")),
        "opponent_power":clampi(int(personality.get("operations", 50)), 0, 100),
        "opponent_greed":clampi(int(personality.get("aggression", 50)), 0, 100),
        "player_reputation":int(profile["reputation"]),
        "player_leverage":leverage,
        "player_cash_usd":maxf(0.0, float(player.get("cash", 0.0))),
        "reward_mw":0.0,
        "reward_machines":0,
        "deal_label":"RIVAL CONTRACT",
        "target_asset_label":"RESOURCE ACCESS"
    }
    match deal_type:
        "hosting":
            var machines := clampi(6 + tech * 2, 6, 16)
            context["deal_value_usd"] = clampf(7000.0 + rival_cash * 0.008, 7000.0, 18000.0)
            context["reward_machines"] = machines
            context["deal_label"] = "HOSTING CONTRACT"
            context["target_asset_label"] = "%d HOSTED ASIC SLOTS" % machines
        "power":
            var mw := clampf(0.04 + tech * 0.01, 0.04, 0.09)
            context["deal_value_usd"] = clampf(5500.0 + rival_cash * 0.006, 5500.0, 15000.0)
            context["reward_mw"] = mw
            context["deal_label"] = "POWER PURCHASE AGREEMENT"
            context["target_asset_label"] = "%.2f MW CONTRACT POWER" % mw
        "asics":
            var machines := clampi(4 + tech * 2, 4, 12)
            context["deal_value_usd"] = clampf(float(machines) * 1150.0, 4600.0, 13800.0)
            context["reward_machines"] = machines
            context["deal_label"] = "ASIC LOT PURCHASE"
            context["target_asset_label"] = "%d RIVAL ASICs" % machines
        _:
            var mw := clampf(0.03 + tech * 0.008, 0.03, 0.07)
            context["deal_value_usd"] = clampf(4000.0 + rival_cash * 0.004, 4000.0, 11000.0)
            context["reward_mw"] = mw
            context["deal_label"] = "CAPACITY SWAP"
            context["target_asset_label"] = "%.2f MW FLEX CAPACITY" % mw
    if deal_type == "asics":
        var lot := _asic_rival_main_lot(rival)
        var available := int(lot.get("count", 0))
        if available <= 0:
            _feedback("This rival has no ASICs available.")
            return null
        var qty := mini(available, int(context["reward_machines"]))
        var unit := float(context["deal_value_usd"]) / maxf(1.0, float(context["reward_machines"]))
        context["reward_machines"] = qty
        context["deal_value_usd"] = unit * qty
        context["target_asset_label"] = "%d %s ASICs" % [qty, String(lot["name"])]
        context["sheet_lot_id"] = String(lot["id"])
    var founder_note := _founder_adjust_deal(rival_idx, deal_type, context)
    company_news = "%s opened %s talks. Relationship %d/100.%s" % [String(rival.get("name", "Rival")), String(context["deal_label"]), relationship, founder_note]
    _feedback(company_news)
    return negotiation_manager.call("launch", self, context) as Node

func _on_negotiation_resolved(result: Dictionary) -> void:
    if String(result.get("deal_type", "")) == "franchise_contract":
        _fr_resolve_contract(result)
        return
    _v193_post_player_deal(result)
    var deal_type := String(result.get("deal_type", ""))
    if deal_type == "partner_contract":
        _v165_resolve_partner_contract(result)
        return
    if not deal_type.begins_with("rival_"):
        super._on_negotiation_resolved(result)
        return
    negotiation_last_result = result.duplicate(true)
    var rival_idx := int(result.get("rival_idx", -1))
    if rival_idx < 0 or rival_idx >= rivals.size():
        return
    var relationship := _v165_rival_relationship(rival_idx)
    if not bool(result.get("success", false)):
        if String(result.get("outcome", "")) != "walked_away":
            _v165_set_rival_relationship(rival_idx, relationship - 3)
        company_news = "Talks with %s ended without a deal. Relationship %d/100." % [String(rivals[rival_idx].get("name", "rival")), _v165_rival_relationship(rival_idx)]
        _feedback(company_news)
        _refresh_ui()
        return
    var cost := maxf(0.0, float(result.get("final_cost_usd", 0.0)))
    if float(player.get("cash", 0.0)) < cost:
        _feedback("Agreed rival terms exceed available cash.")
        return
    var reward_mw := maxf(0.0, float(result.get("reward_mw", 0.0)))
    var reward_machines := maxi(0, int(result.get("reward_machines", 0)))
    var rival: Dictionary = rivals[rival_idx]
    if bool(rival.get("merged", false)):
        _feedback("The counterparty is no longer available.")
        return
    if deal_type == "rival_asics" and reward_machines > 0:
        _asic_rival_sync(rival)
        var selected_id := String(result.get("sheet_lot_id", ""))
        var chosen: Dictionary = {}
        if selected_id == "":
            chosen = _asic_rival_main_lot(rival)
        else:
            for raw in rival.get("asic_lots", []):
                var lot: Dictionary = raw
                if String(lot["id"]) == selected_id:
                    chosen = lot
                    break
        if chosen.is_empty() or int(chosen.get("count", 0)) < reward_machines or int(rival.get("machines", 0)) < reward_machines:
            _feedback("The quoted ASIC lot is no longer available. No cash moved.")
            return
        _asic_sync()
        _asic_add(player["asic_lots"], chosen, reward_machines)
        chosen["count"] = int(chosen["count"]) - reward_machines
        rival["machines"] = int(rival["machines"]) - reward_machines
        rival["asic_lots"] = (rival["asic_lots"] as Array).filter(func(l: Dictionary) -> bool: return int(l["count"]) > 0)
    player["cash"] = float(player.get("cash", 0.0)) - cost
    player["mw"] = float(player.get("mw", 0.0)) + reward_mw
    player["machines"] = int(player.get("machines", 0)) + reward_machines
    rival["cash"] = float(rival.get("cash", 0.0)) + cost
    rivals[rival_idx] = rival
    _v165_set_rival_relationship(rival_idx, relationship + 7)
    _v165_record_rival_contract(result)
    company_news = "DEAL CLOSED with %s: %s for %s • relationship %d/100." % [String(rival.get("name", "rival")), String(result.get("target_asset_label", "contract")), _v191_money(cost), _v165_rival_relationship(rival_idx)]
    _feedback(company_news)
    _refresh_ui()

func _merger_acceptance_chance(rival: Dictionary, offer_price: float) -> float:
    var base := super._merger_acceptance_chance(rival, offer_price)
    var rival_idx := rivals.find(rival)
    if rival_idx < 0:
        return base
    var relationship := _v165_rival_relationship(rival_idx)
    var distress := maxf(0.0, -float(_v193_rival_position(rival)["score"]))
    return clampf(base + (float(relationship) - 50.0) * 0.20 + distress * 40.0, 1.0, 99.0)

func debug_v165_rival_relationship_ready() -> bool:
    return V165_RIVAL_RELATIONSHIP_REVISION == 1 \
        and has_method("_v165_start_rival_deal") \
        and has_method("_v165_rival_relationship") \
        and is_instance_valid(negotiation_manager)

# Equipment reliability is authored by the live ArchiveSpriteProps interaction
# layer through player["equipment_uptime_penalty"]. Applying it here means the
# existing v0.090 turn/dispatch economics automatically reduce mined BTC and
# revenue while a physical campus fault remains unresolved.
func _equipment_uptime_penalty() -> float:
    if player.is_empty():
        return 0.0
    return clampf(float(player.get("equipment_uptime_penalty", 0.0)), 0.0, 0.12)

func _uptime_without_grid_penalty() -> float:
    var base := super._uptime_without_grid_penalty()
    return clampf(base - _equipment_uptime_penalty(), 0.60, 0.999)

func debug_v165_npc_identity_ready() -> bool:
    var names: Dictionary = {}
    var accents: Dictionary = {}
    for raw_entity in entities:
        var entity: Dictionary = raw_entity
        var kind := String(entity.get("kind", ""))
        if kind != "partner_rep" and kind != "rival_rep":
            continue
        names[str(entity.get("name", ""))] = true
        accents[str(entity.get("accent", Color.WHITE))] = true
    return bool(get_meta("hashrace_v165_distinct_npc_renderer", false)) \
        and names.size() >= 2 \
        and accents.size() >= 2

# Current-world readiness is semantic rather than a chain of historical visual
# proof functions. Dedicated v0.163/v0.164 workflows still validate their exact
# render contracts; this state answers whether the actual live v0.165 gameplay
# world is initialized and safe to exercise.
func debug_v165_runtime_state() -> Dictionary:
    return {
        "revision": V165_DIESEL_REVISION == 2 and V165_CLEANUP_REVISION == 1,
        "inventory": infrastructure_inventory != null,
        "catalog": infrastructure_inventory != null and infrastructure_inventory.debug_resource_catalog_ready(),
        "navigation": grid_nav != null and grid_nav.debug_native_astar_ready(),
        "player": not player.is_empty(),
        "camera": camera != null and camera.is_inside_tree(),
        "entities": not entities.is_empty(),
        "energy_atlas": v114_energy_texture != null,
        "wind_asset": V164Wind.debug_ready(),
        "v164_cleanup": bool(get_meta("hashrace_v164_player_underfoot_decor_removed", false)),
        "npc_identity": debug_v165_npc_identity_ready(),
        "rival_relationships": debug_v165_rival_relationship_ready(),
        "npc_contracts": debug_v165_npc_contract_ready(),
        "clean_equipment_uptime": _equipment_uptime_penalty() == 0.0,
        "field_operator": debug_v165_field_operator_ready(),
    }

func debug_v165_runtime_ready() -> bool:
    var state := debug_v165_runtime_state()
    for ready in state.values():
        if not bool(ready):
            return false
    return true

func debug_v165_diesel_ready() -> bool:
    if infrastructure_inventory == null or infrastructure_inventory.deployed_quantity(V165_DIESEL_ASSET_ID) <= 0:
        return false
    return V165_DIESEL_REVISION == 2 \
        and v165_diesel_drawn \
        and v165_diesel_rect.size.x >= 106.0 \
        and v165_diesel_footprint.size.x > 0.0 \
        and v114_energy_texture != null \
        and grid_nav != null \
        and not v165_diesel_owned_blocked_cells.is_empty() \
        and not grid_nav.world_is_walkable(v165_diesel_footprint.get_center()) \
        and V164Wind.debug_ready() \
        and bool(get_meta("hashrace_v164_player_underfoot_decor_removed", false))


# Whole-map proof must render the terrain that the zoomed-out camera can actually
# see. The old cull was sized from screen pixels alone, so the map proof was a
# small local patch surrounded by default canvas gray.
func _process(delta: float) -> void:
    v234_clock += delta
    super._process(delta)
    if run_ready and tutorial_bot == null:
        _tutorial_setup()
    _om_process(delta)
    if run_ready and not franchise_ui_ready:
        franchise_ensure()
        _fr_install_ui()
    if run_ready and bool(franchise.get("ceremony_pending", false)) and not live_quarter_confirmation_pending \
            and not _negotiation_is_active() and not tutorial_talking():
        franchise["ceremony_pending"] = false
        var cer: Dictionary = franchise.get("last_ceremony", {})
        _open_message("%d HASH RACE AWARDS" % int(cer.get("year", 0)), "\n".join(cer.get("lines", [])) + "\n\nTrophies go in your HQ trophy case. F7 opens the franchise hub.")
    if run_ready and not franchise.is_empty():
        _fr_process_front_office()
    _clock_process(delta)
    if run_ready:
        _runs_hud_process(delta)
    _build_process(delta)
    _fishing_process(delta)
    if is_instance_valid(camera) and not bool(get_meta("hashrace_whole_map_capture_camera", false)) \
            and camera.position.distance_to(rep_pos) < 2.0:
        # Follow on the same screen-pixel grid the walkers are drawn on.
        camera.position = _screen_grid(rep_pos)
    if not campus_scenery_built:
        _build_campus_scenery()
    _update_campus_role_motion(delta)
    _v192_update_hails(delta)
    _v193_update_ticker(delta)
    v191_label_scan -= delta
    if v191_label_scan <= 0.0:
        v191_label_scan = 0.2
        _v191_group_money_labels(self)
    if is_instance_valid(v191_portrait_frame) and is_instance_valid(dialog_panel) and not dialog_panel.visible:
        v191_portrait_person = -1
    if not bool(get_meta("hashrace_whole_map_capture_camera", false)):
        return
    if not is_instance_valid(camera):
        return
    var target_value: Variant = get_meta("hashrace_whole_map_camera_target", Vector2.ZERO)
    var zoom_value: Variant = get_meta("hashrace_whole_map_camera_zoom", Vector2.ONE)
    if target_value is Vector2:
        camera.position = VisualStack.snap_to_pixel(target_value)
    if zoom_value is Vector2:
        camera.zoom = zoom_value
    camera.force_update_scroll()

func _update_campus_role_motion(delta: float) -> void:
    for raw_entity in entities:
        var entity: Dictionary = raw_entity
        var role := _campus_role_for(entity)
        var motion: CampusNpcMotion
        if campus_role_motion.has(role):
            motion = campus_role_motion[role]
        elif _is_utility_field_operator(entity):
            motion = field_operator_motion
        elif JunoArt.matches(entity):
            motion = juno_motion
        elif ImaniArt.matches(entity):
            motion = imani_motion
        elif RookArt.matches(entity):
            motion = rook_motion
        else:
            continue
        var position_on_map: Vector2 = entity["pos"]
        var toward_player := rep_pos - position_on_map
        # Do not shift the silhouette through new equipment, buildings, or water
        # when the intended front of its interaction anchor is obstructed.
        var facing := CampusNpcMotion.face(toward_player, String(entity.get("scanner", "left")))
        var foot := position_on_map + Vector2(0, 43)
        var step_direction := motion.direction if motion.greeted else facing
        var can_step: bool = grid_nav != null and grid_nav.world_is_walkable(foot + CampusNpcMotion.unit(step_direction) * CampusNpcMotion.REACH)
        motion.step(delta, toward_player, String(entity.get("scanner", "left")), can_step)

func _draw_pixel_tile_world() -> void:
    if _campus_terrain_live():
        return
    if not gbc_map_ready:
        draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), GBC_GRASS_1, true)
        return

    var focus: Vector2 = rep_pos
    var zoom_value: Vector2 = Vector2.ONE
    if is_instance_valid(camera):
        # The camera node can be outside its actual screen center when limits
        # clamp the view near a world edge. Cull against the rendered center.
        focus = to_local(camera.get_screen_center_position())
        zoom_value = camera.zoom

    var safe_zoom := Vector2(maxf(zoom_value.x, 0.01), maxf(zoom_value.y, 0.01))
    var viewport_size := get_viewport_rect().size
    var visible_world := Vector2(
        viewport_size.x / safe_zoom.x,
        viewport_size.y / safe_zoom.y
    )
    var padded_half_extent := visible_world * 0.5 + Vector2(ART_TILE_SIZE * 2.0, ART_TILE_SIZE * 2.0)
    var left := clampi(int(floor((focus.x - padded_half_extent.x) / ART_TILE_SIZE)), 0, art_columns - 1)
    var right := clampi(int(ceil((focus.x + padded_half_extent.x) / ART_TILE_SIZE)), 0, art_columns - 1)
    var top := clampi(int(floor((focus.y - padded_half_extent.y) / ART_TILE_SIZE)), 0, art_rows - 1)
    var bottom := clampi(int(ceil((focus.y + padded_half_extent.y) / ART_TILE_SIZE)), 0, art_rows - 1)

    for y in range(top, bottom + 1):
        for x in range(left, right + 1):
            _draw_art_tile(Vector2i(x, y), int(art_cells.get(Vector2i(x, y), TILE_GRASS)))

func _campus_role_for(entity: Dictionary) -> int:
    if String(entity.get("kind", "")) != "partner_rep":
        return -1
    var index := int(entity.get("partner_idx", -1))
    if index < 0 or index >= PARTNERS.size():
        return -1
    return int(CAMPUS_ROLES_BY_PARTNER.get(String(PARTNERS[index]["id"]), -1))

func _draw_stationary_rep(entity: Dictionary) -> void:
    var cast_ready := CharacterVariants.cast_texture() != null
    if JunoArt.matches(entity) and cast_ready:
        juno_frame_drawn = _draw_named_cast(entity, juno_motion, JunoArt.frame(juno_motion.draw_facing, juno_motion.walking, juno_motion.walk_pose()))
        return
    if ImaniArt.matches(entity) and cast_ready:
        imani_frame_drawn = _draw_named_cast(entity, imani_motion, ImaniArt.frame(imani_motion.draw_facing, imani_motion.walking, imani_motion.walk_pose()))
        return
    if RookArt.matches(entity) and cast_ready:
        rook_frame_drawn = _draw_named_cast(entity, rook_motion, RookArt.frame(rook_motion.draw_facing, rook_motion.walking, rook_motion.walk_pose()))
        return
    var role := _campus_role_for(entity)
    if campus_role_textures.has(role) and cast_ready:
        var motion: CampusNpcMotion = campus_role_motion[role]
        _draw_named_cast(entity, motion, Vector2i.ZERO)
        campus_roles_drawn[role] = motion.draw_facing
        return
    # The utility operator keeps its obstacle-aware greeting movement.
    if _is_utility_field_operator(entity) and cast_ready:
        field_operator_frame_drawn = _draw_named_cast(entity, field_operator_motion, _field_operator_frame(field_operator_motion))
        return
    npc_visual_seed_anchor = entity.get("npc_visual_seed_anchor", Vector2.INF)
    npc_cast_current = entity
    super._draw_stationary_rep(entity)
    npc_cast_current = {}
    npc_visual_seed_anchor = Vector2.INF

## Named characters walk with their own motion controller. Returns the legacy
## frame cell so existing proofs that track animation phases keep working.
func _draw_named_cast(entity: Dictionary, motion: CampusNpcMotion, legacy_cell: Vector2i) -> Vector2i:
    var anchor: Vector2 = entity["pos"]
    var foot := _screen_grid(anchor + Vector2(0.0, 43.0) + motion.offset)
    _draw_cast_frame(_npc_cast_index(entity), foot, motion.draw_facing, _cast_pose(motion))
    _draw_neon_character_name(anchor, String(entity["name"]))
    _v192_draw_hail(entity, foot)
    return legacy_cell

func _cast_frame_texture(person: int, facing: String, pose: int) -> Texture2D:
    var atlas := AtlasTexture.new()
    atlas.atlas = CharacterVariants.cast_texture()
    atlas.region = CharacterVariants.cast_region(person, facing, pose)
    return atlas

func _is_utility_field_operator(entity: Dictionary) -> bool:
    if String(entity.get("kind", "")) != "partner_rep":
        return false
    var index := int(entity.get("partner_idx", -1))
    return index >= 0 and index < PARTNERS.size() and String(PARTNERS[index]["id"]) == "utility"

func _field_operator_frame(motion: CampusNpcMotion) -> Vector2i:
    var row: int = V165_FIELD_OPERATOR_ROWS_BY_FACING.get(motion.draw_facing, 0)
    # In this sheet columns 1–3 are walking poses; column 0 is a true idle.
    var column: int = [2, 1, 2, 3][motion.walk_pose()] if motion.walking else 0
    return Vector2i(column, row)

func _v165_draw_field_operator(pos: Vector2, motion: CampusNpcMotion) -> void:
    var frame_size := Vector2(
        float(V165_FIELD_OPERATOR_SHEET.get_width()) / V165_FIELD_OPERATOR_COLUMNS,
        float(V165_FIELD_OPERATOR_SHEET.get_height()) / V165_FIELD_OPERATOR_ROWS
    )
    var frame := _field_operator_frame(motion)
    var source := Rect2(Vector2(frame) * frame_size, frame_size)
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0) + motion.offset)
    var destination := Rect2(foot - Vector2(40.0, 80.0), Vector2(80.0, 80.0))
    draw_ellipse_shadow(foot + Vector2(0.0, 1.0), 18.0, 5.0)
    draw_texture_rect_region(V165_FIELD_OPERATOR_SHEET, destination, source, Color.WHITE, false, true)
    field_operator_frame_drawn = frame

func debug_v165_field_operator_ready() -> bool:
    return V165_WHOLE_MAP_RENDER_REVISION == 1         and V165_FIELD_OPERATOR_SHEET != null         and V165_FIELD_OPERATOR_SHEET.get_width() == 256         and V165_FIELD_OPERATOR_SHEET.get_height() == 256         and bool(get_meta("hashrace_v165_whole_map_camera_aware", false))         and bool(get_meta("hashrace_v165_field_operator_sheet", false))

# Existing generators can briefly use their idle nameplate headroom. The tank
# stores prepaid fuel, expressed as its deliverable electricity equivalent,
# and adds neither a generator nor passive MW. Previewing is side-effect free.
func _fuel_tank_capacity() -> float:
    return float(infrastructure_inventory.item_resource(FuelTankArt.ITEM_ID).effect_amount)

func _reserved_fuel_mwh() -> float:
    return clampf(float(player.get("reserved_diesel_mwh", 0.0)), 0.0, _fuel_tank_capacity())

func _fuel_delivery_quote() -> float:
    return ceilf(maxf(0.0, _fuel_tank_capacity() - _reserved_fuel_mwh()) * RESERVED_FUEL_PRICE_PER_MWH)

func _diesel_reserve_headroom_mw() -> float:
    var fuel_source = infrastructure_inventory.item_resource(V165_DIESEL_ASSET_ID)
    return maxf(0.0, float(fuel_source.power_output_mw) - float(fuel_source.effective_power_output_mw())) * infrastructure_inventory.deployed_quantity(V165_DIESEL_ASSET_ID)

func _open_fuel_tank(note: String = "") -> void:
    var id := FuelTankArt.ITEM_ID
    var installed := infrastructure_inventory.deployed_quantity(id) > 0
    var stored := infrastructure_inventory.stored_quantity(id)
    var item = infrastructure_inventory.item_resource(id)
    dialog_title.text = "FUEL RESERVE TANK"
    dialog_text.text = "$%d per tank • %.1f / %.1f MWh fuel reserve • %s\n" % [int(item.price), _reserved_fuel_mwh(), _fuel_tank_capacity(), "Installed" if installed else ("Stored" if stored else "Not owned")]
    dialog_text.text += "Prepay fuel for a power shortfall. No new MW; requires deployed diesel.\nExisting diesel reserve limit: %.0f kW • Fill cost: $%d" % [_diesel_reserve_headroom_mw() * 1000.0, int(_fuel_delivery_quote())]
    if not note.is_empty():
        dialog_text.text += "\n" + note
    var actions: Array = []
    if installed:
        if _fuel_delivery_quote() > 0.0:
            actions.append({"label":"FILL RESERVE", "call":Callable(self,"_manage_fuel_tank").bind("fill")})
        actions.append({"label":"TURN " + FuelTankArt.FACINGS[(fuel_tank_facing + 1) % 4], "call":Callable(self,"_manage_fuel_tank").bind("turn")})
        actions.append({"label":"STORE 1", "call":Callable(self,"_manage_fuel_tank").bind("store")})
    elif stored > 0:
        actions.append({"label":"DEPLOY STORED", "call":Callable(self,"_manage_fuel_tank").bind("deploy")})
    else:
        actions.append({"label":"BUY + DEPLOY", "call":Callable(self,"_manage_fuel_tank").bind("buy")})
    actions.append({"label":"BACK", "call":Callable(self,"_open_campus_power_item").bind(V165_DIESEL_ASSET_ID)})
    _set_actions(actions)
    _fit_energy_action_row()

func _manage_fuel_tank(action: String) -> void:
    var id := FuelTankArt.ITEM_ID
    var installed := infrastructure_inventory.deployed_quantity(id) > 0
    var ok := false
    match action:
        "buy":
            if infrastructure_inventory.quantity(id) == 0:
                ok = infrastructure_inventory.purchase_and_deploy(id, player)
        "deploy":
            ok = infrastructure_inventory.deploy(id, player)
        "store":
            ok = infrastructure_inventory.undeploy(id, player)
        "turn":
            if installed:
                fuel_tank_facing = (fuel_tank_facing + 1) % 4
                ok = true
        "fill":
            var quote := _fuel_delivery_quote()
            if installed and quote > 0.0 and float(player["cash"]) >= quote:
                player["cash"] = float(player["cash"]) - quote
                player["reserved_diesel_mwh"] = _fuel_tank_capacity()
                ok = true
    _refresh_ui()
    _refresh_energy_status()
    queue_redraw()
    _open_fuel_tank("Updated fuel reserve." if ok else "No change. Check cash or available campus space.")

func _period_dispatch(days: float) -> Dictionary:
    var normal := super._period_dispatch(days)
    normal["fuel_draw_mwh"] = 0.0
    if days <= 0.0 or infrastructure_inventory.deployed_quantity(FuelTankArt.ITEM_ID) == 0 or _reserved_fuel_mwh() <= 0.0:
        return normal
    var hours := days * 24.0
    var total_load := maxf(0.0, _machine_load_kw() / 1000.0)
    var critical_load := total_load * CRITICAL_LOAD_SHARE
    var unmet := float(normal["curtailed_mining_mwh"]) + critical_load * hours * (1.0 - float(normal["critical_service_ratio"]))
    var fuel_draw := minf(minf(unmet, _diesel_reserve_headroom_mw() * hours), _reserved_fuel_mwh())
    if fuel_draw <= 0.00001:
        return normal
    var supplemental := PowerDispatch.simulate_period(_generation_without_storage_mw() + fuel_draw / hours, total_load - critical_load, critical_load, _battery_count(), _battery_soc_mwh(), _battery_reserve_pct(), hours)
    supplemental["fuel_draw_mwh"] = fuel_draw
    return supplemental

func _scaled_financial_preview(days: float) -> Dictionary:
    var preview := super._scaled_financial_preview(days)
    _asic_apply_power_placement(preview)
    _intraday_apply(preview, days)
    var tank_active := infrastructure_inventory.deployed_quantity(FuelTankArt.ITEM_ID) > 0 and _reserved_fuel_mwh() > 0.0
    var feeder_active := infrastructure_inventory.deployed_quantity(TransformerArt.ITEM_ID) > 0
    var dispatch := _period_dispatch(days) if tank_active or feeder_active else {}
    var fuel_draw := float(dispatch.get("fuel_draw_mwh", 0.0))
    # The dispatch model sums contracted and on-site supply. Subtract all
    # plausible on-site contribution before assigning any loss saving to grid
    # imports. Prepaid reserve energy is never eligible for a second credit.
    var hours := maxf(days, 0.0) * 24.0
    var grid_mw := maxf(0.0, float(player.get("mw", 0.0)) - infrastructure_inventory.nominal_energy_capacity_mw())
    var verified_grid_mwh := clampf(float(dispatch.get("source_energy_mwh", 0.0)) - infrastructure_inventory.current_energy_output_mw() * hours - fuel_draw, 0.0, minf(grid_mw, FEEDER_LIMIT_MW) * hours)
    var feeder_saving := verified_grid_mwh * 1000.0 * _effective_power_cost() * FEEDER_LOSS_SAVING if feeder_active else 0.0
    # A refill was already paid for; do not bill the reserve as ordinary power.
    var credit := minf(float(preview["power_cost"]), fuel_draw * 1000.0 * _effective_power_cost())
    feeder_saving = minf(feeder_saving, float(preview["power_cost"]) - credit)
    credit += feeder_saving
    preview["feeder_saving"] = feeder_saving
    preview["power_cost"] = float(preview["power_cost"]) - credit
    preview["profit"] = float(preview["profit"]) + credit
    preview["fuel_draw_mwh"] = fuel_draw
    _franchise_apply_preview(preview, days)
    om_apply_preview(preview, days)
    return preview

func _end_quarter() -> void:
    var previous_days := elapsed_campaign_days
    var previous_epoch := rgn_halving_number(rgn_block_height())
    var cash_before := float(player.get("cash", 0.0))
    var days := minf(turn_length_days(), maxf(0.0, float(campaign_years) * DAYS_PER_YEAR - elapsed_campaign_days))
    var spent := float(_period_dispatch(days)["fuel_draw_mwh"]) if live_quarter_confirmation_pending and not campaign_complete else 0.0
    super._end_quarter()
    if elapsed_campaign_days > previous_days and spent > 0.0:
        player["reserved_diesel_mwh"] = maxf(0.0, _reserved_fuel_mwh() - spent)
        _refresh_ui()
        if not campaign_complete:
            dialog_text.text += "\nDiesel reserve used %.2f MWh • %.2f MWh remaining." % [spent, _reserved_fuel_mwh()]
    if elapsed_campaign_days > previous_days:
        player["standing_last_cash"] = cash_before
        var advanced := elapsed_campaign_days - previous_days
        # The operator's day-to-day (energy, focus, routines) lives in a layer
        # below the one that settles turns, so it never ran: apply it here.
        if has_method("_apply_elapsed_life"):
            call("_apply_elapsed_life", advanced)
        _econ_after_settle(advanced)
        _clock_after_settle()
        _franchise_after_settle(advanced)
        _vehicle_after_settle(advanced)
        _hp_after_settle(advanced)
        _runs_after_settle(advanced)
        _shop_after_settle(advanced)
        val_sample()
        _stock_after_settle(advanced)
        _v225_after_settle(advanced)
        _v226_after_settle(advanced)
        _om_after_settle(advanced)
    if run_ready and run_active and elapsed_campaign_days > previous_days:
        var cuts := rgn_halving_number(rgn_block_height()) - previous_epoch
        if cuts > 0:
            _clock_alert("HALVING at block %s: the subsidy is now %s BTC. Check your margin (F6)." % [_rgn_group(rgn_block_height()), _rgn_btc_text(block_subsidy_btc)], "pause")
            run_halvings += cuts
            run_last_halving = elapsed_campaign_days
            _legacy_on_halving()
            _rgn_news("HALVING: subsidy cut; liquidation pricing now active.")
            for model in AsicCatalog.generation(run_halvings):
                _rgn_news("NEW GENERATION: %s ships: %.0f TH/s at %.1f J/TH, %s." % [String(model["name"]), float(model["th"]), float(model["jth"]), _rgn_money(_asic_list_price(model))])
            if is_instance_valid(dialog_text):
                dialog_text.text += "\nHALVING: cheaper ASICs and land; check your post-cut margin (F6)."
        _run_check_goal()
        _story_tick()
        # Under the clock a day settles every second: save monthly, not daily.
        if not clock_quiet or elapsed_campaign_days - clock_last_save_day >= 30.0:
            if _run_save():
                clock_last_save_day = elapsed_campaign_days

# ---------------------------------------------------------------------------
# v0.191 polish: speaker portraits in the dialog box, and readable amounts.
# ---------------------------------------------------------------------------

var v191_portrait_frame: Panel
var v191_portrait: TextureRect
const PortraitFrame = preload("res://scripts/portrait_frame.gd")
var v191_portrait_backdrop: Control
var v191_portrait_cache: Dictionary = {}
var v191_portrait_person: int = -1
var v191_label_scan: float = 0.0
var v191_money_re: RegEx

func _open_entity(idx: int) -> void:
    super._open_entity(idx)
    var person := -1
    if idx >= 0 and idx < entities.size():
        var e: Dictionary = entities[idx]
        var kind := String(e.get("kind", ""))
        if kind == "rival_rep" or kind == "partner_rep":
            person = _npc_cast_index(e)
    _v191_set_portrait(person)
    if person >= 0 and String((entities[idx] as Dictionary).get("kind", "")) == "rival_rep":
        _founder_tall_dialog()
    if person >= 0:
        var e3: Dictionary = entities[idx]
        _append_dialog_action("SCOUT REPORT", Callable(self, "open_impact_desk").bind("people",
            "rep:%d" % int(e3["rival_idx"]) if String(e3["kind"]) == "rival_rep" else "partner:%d" % int(e3["partner_idx"])), 140.0)
    if person >= 0 and is_instance_valid(dialog_text):
        var e2: Dictionary = entities[idx]
        var pitch := _v192_pitch_for(e2)
        v192_hails.erase(String(e2.get("name", "")))
        dialog_text.text = "\u201c%s\u201d\n\n%s" % [pitch, dialog_text.text]

func _open_message(title_text: String, body_text: String) -> void:
    if clock_quiet and title_text != "CAMPAIGN COMPLETE":
        # Clock settlements report through news and the HUD, not a popup.
        return
    if clock_quiet:
        clock_speed = GameClock.PAUSE
    super._open_message(title_text, body_text)
    _v191_set_portrait(-1)

## The speaker's close-up sits at the left of the dialog box, cut from the
## same character build the world and the negotiation screen use.
func _v191_set_portrait(person: int) -> void:
    if not is_instance_valid(dialog_panel):
        return
    if v191_portrait_frame == null:
        v191_portrait_frame = Panel.new()
        v191_portrait_frame.position = Vector2(14.0, 14.0)
        v191_portrait_frame.size = Vector2(128.0, 152.0)
        var style := StyleBoxFlat.new()
        style.bg_color = Color("f6f2e4")
        style.border_color = Color("6ff0a8")
        style.set_border_width_all(2)
        style.set_corner_radius_all(6)
        v191_portrait_frame.add_theme_stylebox_override("panel", style)
        v191_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
        v191_portrait = TextureRect.new()
        v191_portrait.position = Vector2(4.0, 4.0)
        v191_portrait.size = Vector2(120.0, 144.0)
        v191_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        v191_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        v191_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        v191_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # The speaker stands in front of a skyline in their own colour.
        v191_portrait_backdrop = PortraitFrame.new()
        v191_portrait_backdrop.set("backdrop_only", true)
        v191_portrait_backdrop.position = Vector2(2.0, 2.0)
        v191_portrait_backdrop.size = Vector2(124.0, 148.0)
        v191_portrait_frame.add_child(v191_portrait_backdrop)
        v191_portrait_frame.add_child(v191_portrait)
        dialog_panel.add_child(v191_portrait_frame)
    v191_portrait_person = person
    var texture := _v191_portrait_texture(person) if person >= 0 else null
    var shown := texture != null
    v191_portrait_frame.visible = shown
    if shown:
        v191_portrait.texture = texture
        v191_portrait_backdrop.call("show_person", null, Color(Palettes.NPC_CAST[person]["accent"]))
    var left := 160.0 if shown else 18.0
    var width := 828.0 if shown else 970.0
    # Speakers get a taller box so their pitch fits above the details.
    dialog_panel.position.y = 664.0 if shown else 708.0
    dialog_panel.size.y = 224.0 if shown else 180.0
    if is_instance_valid(dialog_text):
        dialog_text.size.y = 116.0 if shown else 72.0
    if is_instance_valid(action_row):
        action_row.position.y = 168.0 if shown else 124.0
    v191_portrait_frame.position.y = 36.0
    for node in [dialog_title, dialog_text, action_row]:
        var c := node as Control
        if is_instance_valid(c):
            c.position.x = left
            c.size.x = width

## Head and shoulders of one cast member's front-facing standing frame.
func _v191_portrait_texture(person: int) -> Texture2D:
    if v191_portrait_cache.has(person):
        return v191_portrait_cache[person]
    if person < 0 or person >= Palettes.NPC_CAST.size():
        return null
    var cast: Dictionary = Palettes.NPC_CAST[person]
    var look := {"skin": cast["skin"], "hair_style": cast["hair_style"], "hair_color": cast["hair_color"],
        "armor": cast["armor"], "accent": cast["accent"], "lens": cast["lens"], "hat": cast["hat"]}
    var image := CharacterVariants.build_portrait_image(look)
    if image == null:
        return null
    var texture := ImageTexture.create_from_image(image)
    v191_portrait_cache[person] = texture
    return texture

## Amounts are written as "$27500" in many older dialog strings; every label
## on screen gets thousands separators so cash always reads the same way.
func _v191_group_money_labels(node: Node) -> void:
    if node is HashRaceNegotiationScene:
        return
    if node is Label or node is Button:
        var current := String(node.get("text"))
        if current.contains("$"):
            var grouped := _v191_group_money_text(current)
            if grouped != current:
                node.set("text", grouped)
    elif node is RichTextLabel:
        var rich := node as RichTextLabel
        if rich.text.contains("$"):
            var grouped_rich := _v191_group_money_text(rich.text)
            if grouped_rich != rich.text:
                rich.text = grouped_rich
    for child in node.get_children():
        _v191_group_money_labels(child)

func _v191_group_money_text(text: String) -> String:
    if v191_money_re == null:
        v191_money_re = RegEx.new()
        v191_money_re.compile("\\$(\\d{4,})(?![\\d,])")
    var matches := v191_money_re.search_all(text)
    if matches.is_empty():
        return text
    var out := ""
    var cursor := 0
    for m in matches:
        out += text.substr(cursor, m.get_start() - cursor)
        out += _v191_money(float(m.get_string(1)))
        cursor = m.get_end()
    return out + text.substr(cursor)


# ---------------------------------------------------------------------------
# v0.192: reps hail you as you pass. A short corporate pitch pops over their
# head; walk up and press E and they open with it.
# ---------------------------------------------------------------------------

const V192_HAIL_LINES := [
    "Hey, {you}! We want to do a partnership. Got five minutes?",
    "Let's sync on a strategic alliance. My door's open.",
    "{you}! We have capacity to deploy. Let's talk synergies.",
    "Love what you're building. Let's explore a win-win.",
    "Ping me when you're ready to unlock some value together.",
    "Quick sync? I think we can move the needle for both of us.",
    "We should take this offline. Big partnership energy here.",
    "Our {sector} team is bullish on you. Let's align on terms.",
]
const V192_RIVAL_LINES := [
    "{you}, right? We should talk shared capacity before someone else does.",
    "Competitors today, partners tomorrow? Let's discuss a deal.",
    "We've got megawatts sitting idle. Let's monetize them together.",
    "Heard you're scaling. Let's find a structure that works for both shops.",
]
const V192_HAIL_RANGE := 300.0
const V192_HAIL_SECONDS := 4.5

var v192_hails: Dictionary = {}
var v192_hail_cooldown: float = 3.0
var v192_rng := RandomNumberGenerator.new()

func _v192_pitch_for(entity: Dictionary) -> String:
    var key := String(entity.get("name", ""))
    if v192_hails.has(key):
        return String(Dictionary(v192_hails[key])["text"])
    var bank: Array = _v193_hail_bank(entity)
    var line := String(bank[absi((key + str(turn)).hash()) % bank.size()])
    return _v192_fill(line, entity)

func _v192_fill(line: String, entity: Dictionary) -> String:
    var sector := String(entity.get("subtitle", "")).replace(" REP", "").to_lower()
    return line.format({"you": String(player.get("name", "partner")), "sector": sector if sector != "" else "partnerships"})

func _v192_update_hails(delta: float) -> void:
    for key in v192_hails.keys():
        var h: Dictionary = v192_hails[key]
        h["left"] = float(h["left"]) - delta
        if float(h["left"]) <= 0.0:
            v192_hails.erase(key)
    v192_hail_cooldown -= delta
    if v192_hail_cooldown > 0.0:
        return
    v192_hail_cooldown = v192_rng.randf_range(5.0, 11.0)
    if is_instance_valid(dialog_panel) and dialog_panel.visible:
        return
    if has_method("_negotiation_is_active") and bool(call("_negotiation_is_active")):
        return
    var nearby: Array = []
    for raw in entities:
        var e: Dictionary = raw
        var kind := String(e.get("kind", ""))
        if (kind == "partner_rep" or kind == "rival_rep") and Vector2(e["pos"]).distance_to(rep_pos) <= V192_HAIL_RANGE:
            if not v192_hails.has(String(e.get("name", ""))):
                nearby.append(e)
    if nearby.is_empty():
        return
    var pick: Dictionary = nearby[v192_rng.randi_range(0, nearby.size() - 1)]
    var bank: Array = _v193_hail_bank(pick)
    var text := _v192_fill(String(bank[v192_rng.randi_range(0, bank.size() - 1)]), pick)
    v192_hails[String(pick.get("name", ""))] = {"text": text, "left": V192_HAIL_SECONDS}

func _v192_draw_hail(entity: Dictionary, foot: Vector2) -> void:
    var key := String(entity.get("name", ""))
    if not v192_hails.has(key):
        return
    var h: Dictionary = v192_hails[key]
    var alpha := clampf(float(h["left"]) * 2.0, 0.0, 1.0) * clampf((V192_HAIL_SECONDS - float(h["left"])) * 5.0, 0.0, 1.0)
    var font := ThemeDB.fallback_font
    var size := 19
    var width := 270.0
    var text := String(h["text"])
    var text_size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size)
    var box := Rect2(foot + Vector2(-width * 0.5 - 10.0, -178.0 - text_size.y - 14.0), Vector2(width + 20.0, text_size.y + 14.0))
    var paper := Color(0.965, 0.949, 0.894, 0.96 * alpha)
    var ink := Color(0.12, 0.165, 0.2, alpha)
    draw_rect(box.grow(2.0), ink, true)
    draw_rect(box, paper, true)
    var tail := PackedVector2Array([box.position + Vector2(box.size.x * 0.5 - 9.0, box.size.y), box.position + Vector2(box.size.x * 0.5 + 9.0, box.size.y), box.position + Vector2(box.size.x * 0.5, box.size.y + 12.0)])
    draw_colored_polygon(tail, paper)
    draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), ink, 2.0)
    draw_multiline_string(font, box.position + Vector2(10.0, 7.0 + font.get_ascent(size)), text, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, ink)

## Test hook: make a nearby rep hail right now.
func debug_v192_force_hail() -> String:
    v192_hail_cooldown = 0.0
    v192_hails.clear()
    _v192_update_hails(0.0)
    return "" if v192_hails.is_empty() else String(v192_hails.keys()[0])

# ---------------------------------------------------------------------------
# v0.192 living market: every company has a position that moves with its real
# books, companies trade with each other every month, and the HASHWIRE news
# reel reports each deal as it happens. A company's position changes how it
# negotiates with you; a distressed rival will sell itself cheap.
# ---------------------------------------------------------------------------

const V193_NEWS_LIMIT := 40
const V193_TICKER_SPEED := 78.0
const V193_HAIL_DISTRESSED := [
    "Between us, we're open to creative structures. Let's talk.",
    "Cash is tight this quarter. We could make you a very good deal.",
    "Our board wants liquidity. Come find me before someone else does.",
    "We're exploring strategic alternatives. All options are on the table.",
]
const V193_HAIL_STRONG := [
    "We're expanding. Partner with us or get out of the way.",
    "Our order book is full, but I'll make time for the right deal.",
    "We have three bidders already. Bring a real number.",
    "{you}, right? We're buying. Are you selling?",
]

var v193_news: Array = []
var v193_market: Dictionary = {}
var v193_days: float = 0.0
var v193_merge_target: int = -1
var v193_ticker_layer: CanvasLayer
var v193_ticker_clip: Control
var v193_ticker_label: Label
var v193_ticker_tag: Label
var v193_ticker_x: float = 0.0
var v193_ticker_flash: float = 0.0
var v193_ticker_dirty: bool = true
var v193_rng := RandomNumberGenerator.new()

# -- names -------------------------------------------------------------------

func _v193_rival_rep_name(rival: Dictionary) -> String:
    var idx := int(rival.get("profile_idx", -1))
    if idx >= 0 and idx < COMPANY_REPS.size():
        return String(COMPANY_REPS[idx]["name"])
    return String(rival.get("name", "Rival Miner"))

func _v193_short(value: float) -> String:
    var v := absf(value)
    var neg := "-" if value < 0.0 else ""
    if v >= 1000000000.0:
        return "%s$%.1fB" % [neg, v / 1000000000.0]
    if v >= 1000000.0:
        return "%s$%.1fM" % [neg, v / 1000000.0]
    if v >= 10000.0:
        return "%s$%dK" % [neg, int(roundf(v / 1000.0))]
    return neg + _v191_money(v)

# -- positions -----------------------------------------------------------------

## score runs from -1 (distressed) to +1 (dominant), from the rival's real books:
## cash against where it started, last month's trend, and size against you.
func _v193_rival_position(rival: Dictionary) -> Dictionary:
    if bool(rival.get("receivership", false)):
        return {"score": -1.0, "band": "DISTRESSED", "reason": "In receivership: liquidation sale"}
    var cash := float(rival.get("cash", 0.0))
    if not rival.has("v193_start_cash"):
        rival["v193_start_cash"] = maxf(cash, 50000.0)
    # Standing comes from the rival's own books (systems/company_standing.gd),
    # not from comparing it with the player.
    _asic_rival_sync(rival)
    var lots: Array = rival.get("asic_lots", [])
    var power := _asic_rival_power()
    var debt := float(rival.get("debt", 0.0))
    var margin := RunEconomy.lots_margin(lots, float(rival.get("mw", 0.0)) * 1000.0, debt, btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, power)
    var opex := 0.0
    var fleet_value := 0.0
    var frontier := _asic_frontier()
    for raw in lots:
        var lot: Dictionary = raw
        opex += float(lot["count"]) * (0.38 + float(lot["kw"]) * 1.06 * 24.0 * power)
        fleet_value += float(lot["count"]) * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), frontier)
    var assets := maxf(0.0, cash) + fleet_value + float(rival.get("mw", 0.0)) * 90000.0
    var personality: Dictionary = rival.get("personality", {}) if rival.get("personality", {}) is Dictionary else {}
    var last := float(personality.get("last_cash", cash))
    return CompanyStanding.evaluate(cash, debt, margin, opex, assets, CompanyStanding.fleet_jth(lots), frontier, last)

## The player's standing, on the same books-only rule as every rival.
func rgn_company_standing() -> Dictionary:
    if player.is_empty():
        return {"score": 0.0, "band": "STABLE", "reason": ""}
    _asic_sync()
    var daily := float(_scaled_financial_preview(1.0).get("profit", 0.0))
    var opex := float(player.get("machines", 0)) * 0.38 + _machine_load_kw() * 24.0 * _effective_power_cost()
    var last := float(player.get("standing_last_cash", player.get("cash", 0.0)))
    return CompanyStanding.evaluate(float(player.get("cash", 0.0)), float(player.get("debt", 0.0)), daily, opex,
        _asset_value(), CompanyStanding.fleet_jth(player.get("asic_lots", [])), _asic_frontier(), last)

func _v193_band(score: float) -> String:
    if score <= -0.45:
        return "DISTRESSED"
    if score < -0.15:
        return "STRETCHED"
    if score < 0.2:
        return "STABLE"
    if score < 0.5:
        return "STRONG"
    return "DOMINANT"

func _v193_market_entry(key: String, co: String) -> Dictionary:
    if not v193_market.has(key):
        v193_market[key] = {"name": co, "score": v193_rng.randf_range(-0.3, 0.4), "band": ""}
    return v193_market[key]

func _v193_market_position(key: String, co: String) -> Dictionary:
    var entry := _v193_market_entry(key, co)
    var score := float(entry["score"])
    var reason := "order book sold out" if score >= 0.5 else ("missed quarterly targets" if score <= -0.45 else ("soft quarter" if score < -0.15 else ("busy quarter" if score >= 0.2 else "steady quarter")))
    return {"score": score, "band": _v193_band(score), "reason": reason}

## Position of whoever sits across the table in a negotiation context.
func _v193_context_position(context: Dictionary) -> Dictionary:
    var rival_idx := int(context.get("rival_idx", -1))
    if rival_idx >= 0 and rival_idx < rivals.size():
        return _v193_rival_position(rivals[rival_idx])
    var supplier := String(context.get("computer_company_id", ""))
    if supplier != "":
        return _v193_market_position("supplier:" + supplier, String(context.get("opponent_company", supplier)))
    var partner_idx := int(context.get("partner_idx", -1))
    if partner_idx >= 0 and partner_idx < PARTNERS.size():
        return _v193_market_position("partner:" + String(PARTNERS[partner_idx]["id"]), String(PARTNERS[partner_idx]["name"]))
    return {"score": 0.0, "band": "STABLE", "reason": "steady books"}

func _v193_fire_sale_factor(rival: Dictionary) -> float:
    var score := float(_v193_rival_position(rival)["score"])
    if score > -0.45:
        return 1.0
    return clampf(0.75 + (score + 0.45) * 0.45, 0.5, 0.75)

func _v193_rival_sale_price(rival: Dictionary) -> float:
    var rival_assets: float = float(rival["cash"]) + float(rival["sats"]) / SATS_PER_BTC * btc_price + float(rival["mw"]) * 90000.0 + float(rival["acres"]) * land_price_per_acre + float(rival["machines"]) * 700.0
    return maxf(100000.0, rival_assets * 0.70) * super._merger_cost_multiplier() * _v193_fire_sale_factor(rival)

func _merger_cost_multiplier() -> float:
    var multiplier := super._merger_cost_multiplier()
    if v193_merge_target >= 0 and v193_merge_target < rivals.size():
        multiplier *= _v193_fire_sale_factor(rivals[v193_merge_target])
    return multiplier

func _merge_rival(rival_idx: int) -> void:
    var was_merged := rival_idx >= 0 and rival_idx < rivals.size() and bool(rivals[rival_idx].get("merged", false))
    var factor := _v193_fire_sale_factor(rivals[rival_idx]) if rival_idx >= 0 and rival_idx < rivals.size() else 1.0
    var cash_before := float(player.get("cash", 0.0))
    v193_merge_target = rival_idx
    _asic_begin_intake(_asic_rival_main_lot(rivals[rival_idx]) if rival_idx >= 0 and rival_idx < rivals.size() else {})
    super._merge_rival(rival_idx)
    _asic_end_intake()
    v193_merge_target = -1
    if not was_merged and rival_idx >= 0 and rival_idx < rivals.size() and bool(rivals[rival_idx].get("merged", false)):
        var paid := maxf(0.0, cash_before - float(player.get("cash", 0.0)))
        var how := "in a fire sale" if factor < 1.0 else "in a blockbuster merger"
        _v193_post("%s ACQUIRES %s %s for %s" % [String(player.get("name", "You")).to_upper(), String(rivals[rival_idx]["name"]), how, _v193_short(paid)])
        _founder_on_buyout(rival_idx, paid)
        _run_check_goal()

func _v193_decorate_rival_rep(rival_idx: int, actions: Array) -> void:
    var rival: Dictionary = rivals[rival_idx]
    var pos := _v193_rival_position(rival)
    dialog_text.text += "\nPOSITION %s • %s" % [String(pos["band"]), String(pos["reason"])]
    if merger_used or String(pos["band"]) != "DISTRESSED":
        return
    var price := _v193_rival_sale_price(rival)
    dialog_text.text += "\nFIRE SALE: their board will sell the whole company for about %s." % _v191_money(price)
    for i in range(actions.size()):
        var action: Dictionary = actions[i]
        if String(action.get("label", "")) == "PROPOSE MERGER":
            action["label"] = "BUY COMPANY ~%s" % _v193_short(price)
            actions[i] = action

func _v193_hail_bank(entity: Dictionary) -> Array:
    return _dialogue_bank_for(entity, _v193_hail_base(entity))

func _v193_hail_base(entity: Dictionary) -> Array:
    if String(entity.get("kind", "")) != "rival_rep":
        return V192_HAIL_LINES
    var idx := int(entity.get("rival_idx", -1))
    if idx < 0 or idx >= rivals.size():
        return V192_RIVAL_LINES
    var band := String(_v193_rival_position(rivals[idx])["band"])
    if band == "DISTRESSED" or band == "STRETCHED":
        return V193_HAIL_DISTRESSED
    if band == "STRONG" or band == "DOMINANT":
        return V193_HAIL_STRONG
    return V192_RIVAL_LINES

# -- the market moves ----------------------------------------------------------

func _simulate_rivals_scaled(days: float) -> void:
    super._simulate_rivals_scaled(days)
    v193_days += days
    while v193_days >= 30.0:
        v193_days -= 30.0
        _v193_market_month()
        _founders_month()

func _run_rival_month(rival: Dictionary) -> void:
    if bool(rival.get("receivership", false)):
        return
    if run_ready and run_top_rival >= 0 and not bool(rival.get("merged", false)):
        _asic_rival_sync(rival)
        var margin := RunEconomy.lots_margin(rival["asic_lots"], float(rival.get("mw", 0.0)) * 1000.0, float(rival.get("debt", 0.0)), btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, _econ_rival_power(rival))
        # v0.217 Rival strength: strong rivals earn more in good months and
        # lose less in bad ones.
        var strength := _diff_mult("rivals")
        rival["cash"] = float(rival["cash"]) + margin * 30.0 * (strength if margin > 0.0 else 1.0 / strength)
        if _run_phase() == "BUILDUP" and float(rival["cash"]) > 10000.0 and float(rival.get("debt", 0.0)) < float(rival["cash"]):
            # How much a founder borrows into the boom is their temper.
            var loan := float(rival["cash"]) * float(RivalFounders.archetype(_founder_kind(rival))["leverage"])
            rival["debt"] = float(rival.get("debt", 0.0)) + loan
            rival["cash"] = float(rival["cash"]) + loan
        if float(rival["cash"]) <= 0.0:
            rival["receivership"] = true
            rival["cash"] = 0.0
            _rgn_news("%s enters receivership; assets available through fire-sale acquisition." % String(rival["name"]))
            _clock_alert("RECEIVERSHIP: %s has run out of cash. Rescue it or buy it at its rep." % String(rival["name"]), "pause")
            return
        _asic_rival_operate(rival)
    var before := {
        "cash": float(rival.get("cash", 0.0)), "machines": int(rival.get("machines", 0)),
        "mw": float(rival.get("mw", 0.0)), "acres": float(rival.get("acres", 0.0)),
        "tech": int(rival.get("tech_level", 0)), "partner": String(rival.get("partner", "None")),
        "news": company_news,
    }
    super._run_rival_month(rival)
    if bool(rival.get("merged", false)):
        return
    _asic_rival_sync(rival)
    _v193_report_rival_month(rival, before)
    _v193_ai_deal(rival)
    var band := String(_v193_rival_position(rival)["band"])
    if band == "DISTRESSED" and String(rival.get("v193_band", "")) != "DISTRESSED":
        _v193_post("%s explores strategic alternatives amid cash crunch" % String(rival["name"]))
    elif band == "DOMINANT" and String(rival.get("v193_band", "")) != "DOMINANT":
        _v193_post("%s now the one to beat; analysts call it the hashrate leader" % String(rival["name"]))
        _rgn_news(_founder_says(rival, "dominant"))
    rival["v193_band"] = band

func _v193_report_rival_month(rival: Dictionary, before: Dictionary) -> void:
    var co := String(rival["name"])
    var spent := float(before["cash"]) - float(rival.get("cash", 0.0))
    var partner := String(rival.get("partner", "None"))
    if partner != String(before["partner"]) and partner != "None":
        _v193_post("%s inks %s partnership with %s" % [co, partner.to_lower(), _v193_partner_for_sector(partner)])
    var bought := int(rival.get("machines", 0)) - int(before["machines"])
    if bought > 0:
        var supplier: Dictionary = COMPUTER_DEAL_COMPANIES[v193_rng.randi_range(0, COMPUTER_DEAL_COMPANIES.size() - 1)]
        var entry := _v193_market_entry("supplier:" + String(supplier["id"]), String(supplier["name"]))
        entry["score"] = clampf(float(entry["score"]) + 0.06, -1.0, 1.0)
        _v193_post("%s orders %d ASIC miners from %s in %s deal" % [co, bought, String(supplier["name"]), _v193_short(maxf(spent, float(bought) * 900.0))])
    elif int(rival.get("tech_level", 0)) > int(before["tech"]) and partner == String(before["partner"]) and v193_rng.randf() < 0.5:
        _v193_post("%s pours %s into next-gen ASIC efficiency R&D" % [co, _v193_short(maxf(spent, 1000.0))])
    elif float(rival.get("mw", 0.0)) > float(before["mw"]) + 0.01 and partner == String(before["partner"]):
        _v193_post("%s energizes +%.2f MW of new capacity for %s" % [co, float(rival["mw"]) - float(before["mw"]), _v193_short(maxf(spent, 1000.0))])
    elif float(rival.get("acres", 0.0)) > float(before["acres"]) + 0.1 and partner == String(before["partner"]):
        _v193_post("%s buys %.0f acres for a new mining campus" % [co, float(rival["acres"]) - float(before["acres"])])
    if company_news != String(before["news"]) and company_news.contains(co):
        _v193_post(company_news.replace(" controversy:", " under fire:"))

func _v193_partner_for_sector(sector: String) -> String:
    var wanted := sector.to_upper()
    for raw in PARTNERS:
        var partner: Dictionary = raw
        if String(partner["sector"]).contains(wanted) or wanted.contains(String(partner["sector"])):
            return String(partner["name"])
    return String(PARTNERS[v193_rng.randi_range(0, PARTNERS.size() - 1)]["name"])

## Companies deal with each other too: fire sales, spare-capacity sales and
## service contracts, all moving real cash, miners and megawatts.
func _v193_ai_deal(rival: Dictionary) -> void:
    if v193_rng.randf() > 0.24:
        return
    var others: Array = []
    for raw in rivals:
        var other: Dictionary = raw
        if other != rival and not bool(other.get("merged", false)):
            others.append(other)
    if others.is_empty():
        return
    var buyer: Dictionary = others[v193_rng.randi_range(0, others.size() - 1)]
    var score := float(_v193_rival_position(rival)["score"])
    var machines := int(rival.get("machines", 0))
    if score <= -0.3 and machines > 30:
        var lot := clampi(int(machines * 0.12), 4, 40)
        var price := roundf(float(lot) * 700.0 * v193_rng.randf_range(0.5, 0.65) / 100.0) * 100.0
        if float(buyer.get("cash", 0.0)) > price * 2.0:
            rival["machines"] = machines - lot
            rival["cash"] = float(rival["cash"]) + price
            buyer["machines"] = int(buyer.get("machines", 0)) + lot
            buyer["cash"] = float(buyer["cash"]) - price
            _v193_post("%s scoops up %d miners from cash-strapped %s for %s" % [String(buyer["name"]), lot, String(rival["name"]), _v193_short(price)])
            return
    var spare := float(rival.get("mw", 0.0)) - float(machines) * 0.006
    if spare >= 0.3:
        var lease_price := roundf(0.25 * v193_rng.randf_range(52000.0, 70000.0) / 100.0) * 100.0
        if float(buyer.get("cash", 0.0)) > lease_price * 2.0:
            rival["mw"] = float(rival["mw"]) - 0.25
            rival["cash"] = float(rival["cash"]) + lease_price
            buyer["mw"] = float(buyer.get("mw", 0.0)) + 0.25
            buyer["cash"] = float(buyer["cash"]) - lease_price
            _v193_post("%s sells 0.25 MW of spare power to %s for %s" % [String(rival["name"]), String(buyer["name"]), _v193_short(lease_price)])
            return
    if float(rival.get("cash", 0.0)) > 40000.0:
        var partner: Dictionary = PARTNERS[v193_rng.randi_range(0, PARTNERS.size() - 1)]
        var fee := roundf(v193_rng.randf_range(4000.0, 18000.0) / 100.0) * 100.0
        rival["cash"] = float(rival["cash"]) - fee
        var personality: Dictionary = rival.get("personality", {})
        if not personality.is_empty():
            personality["operations"] = _clamp_rating(int(personality["operations"]) + 1)
        var entry := _v193_market_entry("partner:" + String(partner["id"]), String(partner["name"]))
        entry["score"] = clampf(float(entry["score"]) + 0.05, -1.0, 1.0)
        _v193_post("%s signs %s %s services contract with %s" % [String(partner["name"]), _v193_short(fee), String(partner["sector"]).to_lower(), String(rival["name"])])

## Suppliers and partners have good and bad quarters too; it changes how they
## treat you at the table.
func _v193_market_month() -> void:
    for raw in COMPUTER_DEAL_COMPANIES:
        var supplier: Dictionary = raw
        _v193_market_entry("supplier:" + String(supplier["id"]), String(supplier["name"]))
    for raw in PARTNERS:
        var partner: Dictionary = raw
        _v193_market_entry("partner:" + String(partner["id"]), String(partner["name"]))
    for key in v193_market.keys():
        var entry: Dictionary = v193_market[key]
        var score := float(entry["score"])
        score = clampf(score * 0.85 + v193_rng.randf_range(-0.28, 0.28), -1.0, 1.0)
        entry["score"] = score
        var band := _v193_band(score)
        var co := String(entry["name"])
        var supplier_side := String(key).begins_with("supplier:")
        if band != String(entry["band"]) and String(entry["band"]) != "":
            if band == "DISTRESSED":
                _v193_post(("%s misses quarterly targets; sales teams told to move inventory" if supplier_side else "%s misses targets and goes hunting for new clients") % co)
            elif band == "DOMINANT":
                _v193_post(("%s order book sold out through next quarter" if supplier_side else "%s turns clients away as demand surges") % co)
            elif band == "STRETCHED" and String(entry["band"]) != "DISTRESSED":
                _v193_post("%s guides lower on soft demand" % co)
            elif band == "STRONG" and String(entry["band"]) != "DOMINANT":
                _v193_post("%s beats estimates; raises prices" % co)
        entry["band"] = band

func _v193_post_player_deal(result: Dictionary) -> void:
    var you := String(player.get("name", "You"))
    var them := String(result.get("opponent_company", "a counterparty"))
    var outcome := String(result.get("outcome", ""))
    if bool(result.get("success", false)):
        _v193_post("%s closes %s with %s for %s" % [you, String(result.get("target_asset_label", "a deal")).to_lower(), them, _v193_short(float(result.get("final_cost_usd", 0.0)))])
    elif outcome == "they_walked":
        _v193_post("Talks between %s and %s collapse; %s walks out" % [you, them, String(result.get("opponent_name", them))])
    elif outcome == "walked_away":
        _v193_post("%s walks away from %s talks" % [you, them])

func _v193_post(text: String, cat: String = "") -> void:
    var c := cat if cat != "" else BRAND.categorize(text)
    var entry := {"text": text, "turn": turn, "day": elapsed_campaign_days, "cat": c}
    v193_news.push_front(entry)
    _wire_add(entry)
    while v193_news.size() > V193_NEWS_LIMIT:
        v193_news.pop_back()
    v193_ticker_dirty = true
    v193_ticker_flash = 1.0

# -- HASHWIRE ticker -------------------------------------------------------------

func _v193_build_ticker() -> void:
    v193_ticker_layer = CanvasLayer.new()
    v193_ticker_layer.layer = 30
    v193_ticker_layer.name = "HashwireTicker"
    add_child(v193_ticker_layer)
    var bar := Panel.new()
    bar.position = Vector2(150.0, 12.0)
    bar.size = Vector2(1276.0, 32.0)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.05, 0.08, 0.1, 0.86)
    style.border_color = Color("2f8a52")
    style.set_border_width_all(1)
    style.set_corner_radius_all(6)
    bar.add_theme_stylebox_override("panel", style)
    bar.set_meta("wide_layout", "stretch")
    v193_ticker_layer.add_child(bar)
    v193_ticker_tag = Label.new()
    v193_ticker_tag.text = " HASHWIRE "
    v193_ticker_tag.position = Vector2(4.0, 4.0)
    v193_ticker_tag.size = Vector2(110.0, 24.0)
    v193_ticker_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v193_ticker_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    v193_ticker_tag.add_theme_font_size_override("font_size", 14)
    v193_ticker_tag.add_theme_color_override("font_color", Color("0b1016"))
    var tag_style := StyleBoxFlat.new()
    tag_style.bg_color = Color("6ff0a8")
    tag_style.set_corner_radius_all(4)
    v193_ticker_tag.add_theme_stylebox_override("normal", tag_style)
    bar.add_child(v193_ticker_tag)
    v193_ticker_clip = Control.new()
    v193_ticker_clip.position = Vector2(122.0, 0.0)
    v193_ticker_clip.size = Vector2(1148.0, 32.0)
    v193_ticker_clip.clip_contents = true
    v193_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_child(v193_ticker_clip)
    v193_ticker_clip.anchor_right = 1.0
    v193_ticker_clip.offset_right = -6.0
    v193_ticker_label = Label.new()
    v193_ticker_label.position = Vector2(1148.0, 5.0)
    v193_ticker_label.add_theme_font_size_override("font_size", 16)
    v193_ticker_label.add_theme_color_override("font_color", Color("e8f2ea"))
    v193_ticker_clip.add_child(v193_ticker_label)
    v193_ticker_x = 1148.0
    if v193_news.is_empty():
        _v193_post("Markets open: every company on the map is now dealing live", "MARKETS")

func _v193_ticker_text() -> String:
    var parts: Array[String] = []
    for i in range(mini(8, v193_news.size())):
        var e: Dictionary = v193_news[i]
        parts.append(("[%s] " % String(e["cat"]) if e.has("cat") else "") + String(e["text"]))
    return "     ◆     ".join(parts)

func _v193_update_ticker(delta: float) -> void:
    if v193_ticker_layer == null:
        _v193_build_ticker()
    if bool(get_meta("hashrace_whole_map_capture_camera", false)):
        v193_ticker_layer.visible = false
        return
    v193_ticker_layer.visible = true
    v193_ticker_x -= V193_TICKER_SPEED * delta
    var width := v193_ticker_label.get_minimum_size().x
    if v193_ticker_x < -width:
        v193_ticker_x = v193_ticker_clip.size.x
        if v193_ticker_dirty:
            v193_ticker_label.text = _v193_ticker_text()
            v193_ticker_dirty = false
    if v193_ticker_label.text == "":
        v193_ticker_label.text = _v193_ticker_text()
        v193_ticker_dirty = false
    v193_ticker_label.position.x = roundf(v193_ticker_x)
    v193_ticker_flash = maxf(0.0, v193_ticker_flash - delta * 1.5)
    v193_ticker_tag.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.6, 1.2), v193_ticker_flash)

func debug_v193_news() -> Array:
    return v193_news.duplicate(true)

func debug_v193_run_market_months(months: int) -> void:
    for _m in range(months):
        for i in range(rivals.size()):
            var rival: Dictionary = rivals[i]
            if not bool(rival.get("merged", false)) and rival.has("personality"):
                _run_rival_month(rival)
        _v193_market_month()


# --- v0.196: every screen can be closed -------------------------------------
# Each pop-up screen gets a top-right X button, and Esc closes the screen on
# top (character and building dialogs first). The negotiation screen and the
# end-of-turn confirmation keep their own Esc handling.
const V196_CLOSABLE_PANELS: Array[String] = [
    "dialog_panel", "market_panel", "company_panel",
    "objective_panel", "drawer_panel", "navigation_panel",
]
const V196_CLOSABLE_LAYERS: Array[String] = [
    "WardrobeLayer", "LifeOpsLayer", "LiveTreasuryLayer", "LeagueStandingsLayer", "TurnScaleLayer",
]

func _v196_targets() -> Array:
    var out: Array = []
    if is_instance_valid(dialog_panel):
        out.append(dialog_panel)
    for layer_name in V196_CLOSABLE_LAYERS:
        var layer := get_node_or_null(layer_name) as CanvasLayer
        if layer != null:
            out.append(layer)
    for prop in V196_CLOSABLE_PANELS:
        var panel = get(prop)
        if panel is Control and is_instance_valid(panel) and not out.has(panel):
            out.append(panel)
    return out

func _v196_is_open(target: Node) -> bool:
    var node: Node = target
    while node != null and node != self:
        if (node is CanvasLayer and not (node as CanvasLayer).visible) or (node is CanvasItem and not (node as CanvasItem).visible):
            return false
        node = node.get_parent()
    return true

func _v196_install_close_buttons() -> void:
    for target in _v196_targets():
        var host: Control = target if target is Control else _v196_first_panel(target)
        if host == null or host.has_node("V196CloseButton"):
            continue
        var close := Button.new()
        close.name = "V196CloseButton"
        close.text = "X"
        close.tooltip_text = "Close (Esc)"
        close.focus_mode = Control.FOCUS_NONE
        close.add_theme_font_size_override("font_size", 16)
        close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        close.offset_left = -36.0
        close.offset_right = -6.0
        close.offset_top = 6.0
        close.offset_bottom = 36.0
        close.z_index = 10
        close.pressed.connect(_v196_close.bind(target))
        host.add_child(close)
    set_meta("hashrace_v196_close_buttons", true)

func _v196_first_panel(layer: Node) -> Control:
    for child in layer.get_children():
        if child is Panel or child is PanelContainer:
            return child as Control
    return null

func _v196_close(target: Node) -> void:
    if not is_instance_valid(target):
        return
    var workspace_panel: bool = target != dialog_panel and target != navigation_panel and target != drawer_panel
    if target is CanvasLayer:
        (target as CanvasLayer).visible = false
    else:
        (target as Control).visible = false
    if workspace_panel and navigation_installed and active_workspace != "world":
        _activate_workspace("world")
    if target == dialog_panel:
        _v191_set_portrait(-1)
    queue_redraw()

## Closes the screen on top. Returns false when nothing was open.
func close_top_screen() -> bool:
    if franchise_open():
        franchise_panel.call("close")
        return true
    for target in _v196_targets():
        if _v196_is_open(target):
            _v196_close(target)
            return true
    return false

func _input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    var key := event as InputEventKey
    if not key.pressed or key.echo:
        return
    if key.keycode in [KEY_P, KEY_COMMA, KEY_PERIOD] and run_ready and not _negotiation_is_active() and get_viewport().gui_get_focus_owner() == null:
        if key.keycode == KEY_P:
            clock_set_speed(clock_resume_speed if clock_speed == GameClock.PAUSE else GameClock.PAUSE)
        else:
            clock_set_speed(clampi(clock_speed + (1 if key.keycode == KEY_PERIOD else -1), GameClock.PAUSE, GameClock.WEEK))
        get_viewport().set_input_as_handled()
        return
    if key.keycode == KEY_F5:
        _rgn_toast("Campaign saved." if _run_save() else "Save unavailable: finish the current action or check disk access.")
        get_viewport().set_input_as_handled()
        return
    if key.keycode == KEY_F7 and run_ready and not live_quarter_confirmation_pending and not _negotiation_is_active() and not tutorial_talking():
        if franchise_open():
            franchise_panel.call("close")
        else:
            franchise_request_open("leaders")
        get_viewport().set_input_as_handled()
        return
    # Merged from main: the HASHWIRE campaign story journal (main put it on F7, which is the franchise hub here).
    if key.keycode == KEY_Y and run_ready and run_active and not live_quarter_confirmation_pending and not _negotiation_is_active() \
            and not tutorial_talking() and get_viewport().gui_get_focus_owner() == null:
        _story_open()
        get_viewport().set_input_as_handled()
        return
    if key.keycode == KEY_F6 and run_ready and not live_quarter_confirmation_pending and not _negotiation_is_active():
        _run_report()
        get_viewport().set_input_as_handled()
        return
    if key.keycode != KEY_ESCAPE:
        return
    if build_active and not (is_instance_valid(shop_catalog) and shop_catalog.visible):
        _build_input(event)
        get_viewport().set_input_as_handled()
        return
    if _negotiation_is_active() or live_quarter_confirmation_pending or pending_interaction_idx >= 0:
        return
    if close_top_screen():
        get_viewport().set_input_as_handled()


# v0.199: campaign systems are composed here, not another inherited world.
const RunEconomy = preload("res://systems/halving_economy.gd")
const RunSave = preload("res://systems/campaign_save.gd")
const RUN_FIELDS := ["company_idx", "campaign_years", "campaign_complete", "turn", "elapsed_campaign_days",
    "player", "rivals", "signed_partners", "merger_used", "btc_price", "network_hashrate_th",
    "average_fees_btc", "federal_rate", "land_price_per_acre", "energy_market_index",
    "halvings_since_crash", "last_market_event", "turn_length_idx", "custom_days",
    "player_personality", "player_culture_days", "company_news", "rgn_sites", "rgn_orders",
    "rgn_dr_enrolled", "rgn_fixed_price", "rgn_fixed_until_day", "rgn_event_mode", "rgn_news",
    "rgn_deals", "rgn_tech", "rgn_leased_miners", "rgn_lots", "rgn_landmarks", "rgn_order_seq",
    "v193_news", "v193_market", "v193_days", "rep_pos", "franchise"]
var run_goal := "survive"
var run_market := "bull"
var run_region := "center"
var run_power := "market"
var run_halvings := 0
var run_last_halving := -1.0
var run_top_rival := -1
var run_won := false
var run_ready := false
var run_active := false

func _run_phase() -> String:
    return RunEconomy.phase(elapsed_campaign_days, next_halving_day, run_halvings, run_last_halving)

func _run_setup() -> void:
    var tree := get_tree()
    var saved: Dictionary = tree.get_meta("hashrace_resume_state", {})
    run_active = not saved.is_empty() or tree.has_meta("hashrace_run_goal")
    if tree.has_meta("hashrace_resume_state"):
        tree.remove_meta("hashrace_resume_state")
    if not saved.is_empty():
        for key in RUN_FIELDS:
            if saved.has(key):
                set(key, saved[key])
        # A save from before the Westlands has fewer sites: the new
        # parcels start unclaimed.
        while rgn_sites.size() < RGN_REGIONS.site_count():
            rgn_sites.append(_rgn_blank_site(rgn_sites.size()))
        run_goal = String(saved.get("run_goal", "survive"))
        run_market = String(saved.get("run_market", "bull"))
        run_region = String(saved.get("run_region", "center"))
        run_power = String(saved.get("run_power", "market"))
        run_halvings = int(saved.get("run_halvings", 0))
        run_last_halving = float(saved.get("run_last_halving", -1.0))
        run_top_rival = int(saved.get("run_top_rival", -1))
        run_won = bool(saved.get("run_won", false))
        infrastructure_inventory.owned = saved.get("inventory_owned", {})
        infrastructure_inventory.deployed = saved.get("inventory_deployed", {})
        v193_rng.state = int(saved.get("market_rng", v193_rng.state))
        _v165_on_deployment_changed()
        _rgn_sync_chain()
        _recalculate_campaign_turns()
        campaign_story.initialize(elapsed_campaign_days, int(player.get("machines", 0)), saved.get("campaign_story", {}))
        run_ready = true
        _refresh_turn_scale_button()
        camera.position = rep_pos
        camera.reset_smoothing()
        quarter_button.disabled = campaign_complete
        _refresh_ui()
        _rgn_toast("Campaign restored. F5 saves; F6 shows goals and economics.")
    else:
        run_goal = String(tree.get_meta("hashrace_run_goal", "survive"))
        run_market = String(tree.get_meta("hashrace_run_market", "bull"))
        run_region = String(tree.get_meta("hashrace_run_region", "center"))
        run_power = String(tree.get_meta("hashrace_run_power", "market"))
        if tree.has_meta("hashrace_run_difficulty"):
            _diff_start(tree.get_meta("hashrace_run_difficulty"))
            tree.remove_meta("hashrace_run_difficulty")
        if tree.has_meta("hashrace_run_goal"):
            if run_market == "bear":
                btc_price *= 0.75
            elif run_market == "crash":
                btc_price *= 0.50
            if run_power == "fixed":
                rgn_fixed_price = 0.045
                rgn_fixed_until_day = 365.0 * 4.0
            elif run_power == "premium":
                rgn_fixed_price = 0.065
                rgn_fixed_until_day = 365.0 * 2.0
            for i in range(rivals.size()):
                var rival: Dictionary = rivals[i]
                rival["debt"] = float(rival["cash"]) * (0.35 + float(i % 3) * 0.65)
                if run_top_rival < 0 or int(rival["machines"]) > int(rivals[run_top_rival]["machines"]):
                    run_top_rival = i
            if run_region != "center":
                call_deferred("rgn_travel_to", run_region)
            call_deferred("legacy_apply_charter", String(tree.get_meta("hashrace_run_charter", "standard")))
            _refresh_ui()
        campaign_story.initialize(elapsed_campaign_days, int(player.get("machines", 0)))
        if run_active:
            _rgn_toast("F7: HASHWIRE story journal and optional ASIC tutorial.")
    run_ready = true

func _run_save() -> bool:
    if not run_ready or live_quarter_confirmation_pending or _negotiation_is_active():
        return false
    # The equipment child normally updates on the next process frame. Flush it
    # now so a turn autosave never captures yesterday's maintenance clock.
    var survey := get_node_or_null("ArchiveSpriteProps/EquipmentSurvey")
    if is_instance_valid(survey) and survey.has_method("flush_campaign_state"):
        survey.call("flush_campaign_state")
    var state := {}
    for key in RUN_FIELDS:
        state[key] = get(key)
    state.merge({"run_goal": run_goal, "run_market": run_market, "run_region": run_region,
        "run_power": run_power, "run_halvings": run_halvings, "run_last_halving": run_last_halving,
        "run_top_rival": run_top_rival, "run_won": run_won, "inventory_owned": infrastructure_inventory.owned,
        "inventory_deployed": infrastructure_inventory.deployed, "market_rng": v193_rng.state})
    for key in ["hashrace_character_skin_tone", "hashrace_character_suit_color", "hashrace_character_gender",
        "hashrace_character_outfit", "hashrace_character_scouter_color", "hashrace_character_scouter_eye",
        "hashrace_character_hair_style", "hashrace_character_hair_color", "hashrace_character_suit_secondary", "hashrace_character_origin"]:
        if get_tree().has_meta(key):
            state[key] = get_tree().get_meta(key)
    state["campaign_story"] = campaign_story.state.duplicate(true)
    return RunSave.write(state, RunSave.slot(get_tree()))

func _run_share() -> float:
    return _hashrate_th() / maxf(network_hashrate_th, 1.0)

func _run_check_goal() -> void:
    if run_won or float(player["cash"]) < 0.0:
        return
    var bought := run_top_rival >= 0 and run_top_rival < rivals.size() and bool(rivals[run_top_rival]["merged"])
    if RunEconomy.goal_met(run_goal, _run_share(), run_halvings, bought):
        run_won = true
        _rgn_news("VICTORY: campaign objective achieved.")
        _rgn_toast("VICTORY! Objective achieved. You may continue playing.")

func _run_report() -> void:
    var m: Dictionary = _asic_buy_model()
    var fleet := maxf(1.0, float(player["machines"]))
    var th := _hashrate_th() / fleet if int(player["machines"]) > 0 else float(m["th"])
    var kw := _machine_load_kw() / fleet if int(player["machines"]) > 0 else float(m["kw"]) * 1.06
    var q := RunEconomy.machine_quote(th, kw, _rgn_unit_price(), _effective_power_cost(), btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, _uptime())
    var after := RunEconomy.machine_quote(th, kw, _rgn_unit_price(), _effective_power_cost(), btc_price, network_hashrate_th, block_subsidy_btc * 0.5 + average_fees_btc, _uptime())
    var goal := {"survive": "Survive 3 halvings", "share": "Reach 0.01% of global hashrate", "acquire": "Acquire the starting hashrate leader"}
    _open_message("HALVING CAMPAIGN", "%s | %s market | %s\n%s (%s)\nHalvings: %d/3 | Global share: %.5f%%\n%s | %.2f J/TH | $%.2f/day operating margin\nBreak-even power $%.4f/kWh | payback %s\nNext subsidy cut: $%.2f/day margin; break-even $%.4f/kWh.\nF5 save • F7 story journal and tutorial • load from campaign setup." % [
        _run_phase(), run_market.to_upper(), "COMPLETE" if run_won else "IN PROGRESS",
        String(goal.get(run_goal, run_goal)), run_region, run_halvings, _run_share() * 100.0,
        "Fleet average" if int(player["machines"]) > 0 else String(m["name"]), float(q["jth"]), float(q["profit"]), float(q["breakeven"]),
        "%.0f days" % float(q["payback_days"]) if float(q["payback_days"]) >= 0.0 else "unprofitable",
        float(after["profit"]), float(after["breakeven"])] + "\nYOUR STANDING: %s (%+.2f): %s" % [String(rgn_company_standing()["band"]), float(rgn_company_standing()["score"]), String(rgn_company_standing()["reason"])] + "\n\nFLEET BY MODEL ($/day per machine now → after next cut)\n" + "\n".join(rgn_asic_fleet_lines()) + "\n\nRIVAL FOUNDERS\n" + "\n".join(rgn_founder_lines()))

func _rgn_unit_price() -> float:
    if player.is_empty() or not player.has("machine_tier"):
        return super._rgn_unit_price()
    var legacy: Dictionary = MACHINES[int(player["machine_tier"])]
    var model_ratio := _asic_list_price(_asic_buy_model()) / maxf(1.0, float(legacy["price"]))
    return super._rgn_unit_price() * model_ratio * (RunEconomy.purchase_factor(_run_phase()) if run_ready and run_active else 1.0)

func rgn_claim_cost(i: int) -> float:
    return super.rgn_claim_cost(i) * (RunEconomy.purchase_factor(_run_phase()) if run_ready and run_active else 1.0)

func _advance_market_scaled(days: float, halving_happened: bool) -> String:
    var btc_before := btc_price
    var note: String = super._advance_market_scaled(days, halving_happened)
    if run_ready and run_active:
        btc_price = maxf(8000.0, btc_price * RunEconomy.market_factor(run_market, _run_phase(), days, elapsed_campaign_days - days))
    # v0.217 Market swings: the move this chunk, in log terms, scaled.
    var vol := _diff_mult("volatility")
    if absf(vol - 1.0) > 0.001 and btc_before > 0.0 and btc_price > 0.0:
        btc_price = maxf(6000.0, btc_before * pow(btc_price / btc_before, vol))
    if run_ready and run_active:
        var ratio := RunEconomy.network_margin_ratio(btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, 0.055 * energy_market_index, elapsed_campaign_days)
        var shrink := RunEconomy.capitulation_factor(ratio, days)
        network_hashrate_th *= RunEconomy.expansion_factor(ratio, days)
        if shrink < 1.0:
            network_hashrate_th *= shrink
            if shrink < 0.97:
                _rgn_news("Miner capitulation: unprofitable machines switch off; network hashrate falls %.1f%%." % ((1.0 - shrink) * 100.0))
    return note + " | %s • adjusted BTC $%d" % [_run_phase(), int(btc_price)]


# ---------------------------------------------------------------------------
# ASIC catalog and mixed fleet. Real machines plus a projected generation at
# each halving (systems/asic_catalog.gd). The fleet is a list of lots, each
# with its own model, so old machines stay old after a better one ships.
# Legacy code still changes player["machines"]; _asic_sync() reconciles:
# new machines join as the model being bought, and machines that leave are
# the least efficient first. Legacy MACHINES tiers no longer decide specs.
# ---------------------------------------------------------------------------
const AsicCatalog = preload("res://systems/asic_catalog.gd")
const CompanyStanding = preload("res://systems/company_standing.gd")
const ASIC_DEFAULT_MODEL := "s21"
var asic_intake: Dictionary = {}

func _asic_models() -> Array:
    return AsicCatalog.released(run_halvings)

func _asic_frontier() -> float:
    return AsicCatalog.best_jth(_asic_models())

func _asic_list_price(model: Dictionary) -> float:
    return AsicCatalog.unit_price(model, _asic_frontier()) * _econ_effect("asic_price") * _diff_mult("hardware")

func _asic_on_sale() -> Array:
    return AsicCatalog.on_sale(_asic_models(), int(player.get("cooling_level", 0)))

func _asic_buy_model() -> Dictionary:
    var sale := _asic_on_sale()
    var chosen := AsicCatalog.find(sale, String(player.get("asic_model", ASIC_DEFAULT_MODEL)))
    if chosen.is_empty():
        chosen = AsicCatalog.find(sale, ASIC_DEFAULT_MODEL)
    if chosen.is_empty() and not sale.is_empty():
        chosen = sale[-1]
    return chosen

func _asic_hashprice() -> float:
    return 144.0 * (block_subsidy_btc + average_fees_btc) * btc_price / maxf(1.0, network_hashrate_th)

func _asic_rival_power() -> float:
    return 0.055 * energy_market_index * _econ_effect("power_market") * _econ_effect("power_all")

## What a rival buys now follows its band: weak companies buy cheap air
## machines that still earn, stable ones the fastest payback, strong ones
## efficient air, dominant ones the frontier. Cash caps the price.
func _asic_rival_model(rival: Dictionary) -> Dictionary:
    var band := String(_v193_rival_position(rival).get("band", "STABLE"))
    var m := AsicCatalog.strategy_model(_asic_models(), band, float(rival.get("cash", 0.0)), _asic_hashprice(), _asic_rival_power())
    if m.is_empty():
        m = AsicCatalog.rival_model(_asic_models(), int(rival.get("tech_level", 0)))
        m["price"] = _asic_list_price(m)
    return m

func _asic_rival_main_lot(rival: Dictionary) -> Dictionary:
    _asic_rival_sync(rival)
    var best: Dictionary = {}
    for raw in rival.get("asic_lots", []):
        var lot: Dictionary = raw
        if best.is_empty() or int(lot["count"]) > int(best["count"]):
            best = lot
    return best

## Rival fleets are lots too. A fleet starts on the machine its research
## reached; machines added later are what its strategy buys; machines it
## loses are its least efficient.
var asic_rival_syncing := false

func _asic_rival_sync(rival: Dictionary) -> void:
    # Choosing a model reads the rival's standing, which reads its fleet:
    # never re-enter while a sync is choosing.
    if asic_rival_syncing:
        return
    var total := maxi(0, int(rival.get("machines", 0)))
    if not rival.has("asic_lots"):
        var lots: Array = []
        if total > 0:
            _asic_add(lots, AsicCatalog.rival_model(_asic_models(), int(rival.get("tech_level", 0))), total)
        rival["asic_lots"] = lots
        return
    asic_rival_syncing = true
    _asic_reconcile(rival["asic_lots"], total, func() -> Dictionary: return _asic_rival_model(rival))
    asic_rival_syncing = false
    rival["asic_lots"] = (rival["asic_lots"] as Array).filter(func(lot: Dictionary) -> bool: return int(lot["count"]) > 0)

func _asic_lot_for(model: Dictionary, count: int) -> Dictionary:
    return {"id": String(model["id"]), "name": String(model["name"]), "th": float(model["th"]),
        "kw": float(model["kw"]), "jth": float(model["kw"]) * 1000.0 / maxf(1.0, float(model["th"])),
        "cooling": String(model.get("cooling", "air")), "count": count}

func _asic_add(lots: Array, model: Dictionary, count: int) -> void:
    for lot in lots:
        if String((lot as Dictionary)["id"]) == String(model["id"]):
            lot["count"] = int(lot["count"]) + count
            return
    lots.append(_asic_lot_for(model, count))

## Keep the lots in step with player["machines"], whoever changed it.
func _asic_sync() -> void:
    if player.is_empty():
        return
    var total := maxi(0, int(player.get("machines", 0)))
    var lots: Array = player.get("asic_lots", [])
    if not player.has("asic_lots"):
        # Older saves and fresh companies: the fleet so far is the legacy tier.
        var legacy: Dictionary = MACHINES[int(player["machine_tier"])]
        lots = []
        if total > 0:
            _asic_add(lots, {"id": "legacy_%d" % int(player["machine_tier"]), "name": String(legacy["name"]),
                "th": float(legacy["th"]), "kw": float(legacy["kw"]), "cooling": "air"}, total)
        player["asic_lots"] = lots
        return
    if _asic_reconcile(lots, total, func() -> Dictionary: return asic_intake if not asic_intake.is_empty() else _asic_buy_model()):
        player["asic_lots"] = lots.filter(func(lot: Dictionary) -> bool: return int(lot["count"]) > 0)

## Grow or shrink lots to `total` machines. New machines are `next_model`;
## removed machines are the least efficient. True when anything changed.
func _asic_reconcile(lots: Array, total: int, next_model: Callable) -> bool:
    var have := 0
    for lot in lots:
        have += int((lot as Dictionary)["count"])
    if total > have:
        var model: Dictionary = next_model.call()
        if model.is_empty():
            return false
        _asic_add(lots, model, total - have)
        return true
    if total < have:
        var drop := have - total
        var order := lots.duplicate()
        order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["jth"]) > float(b["jth"]))
        for lot in order:
            var take := mini(drop, int(lot["count"]))
            lot["count"] = int(lot["count"]) - take
            drop -= take
            if drop <= 0:
                break
        return true
    return false

## Installed totals (capacity, book value) and running totals (hashrate,
## power bill) after placement and switch-off.
func _asic_totals() -> Dictionary:
    _asic_sync()
    var kw := 0.0
    var value := 0.0
    var frontier := _asic_frontier()
    for raw in player.get("asic_lots", []):
        var lot: Dictionary = raw
        var n := float(lot["count"])
        kw += n * float(lot["kw"])
        value += n * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), frontier)
    var running_th := 0.0
    var running_kw := 0.0
    var weighted_kw := 0.0
    for raw in _asic_placement():
        var chunk: Dictionary = raw
        if bool(chunk["running"]):
            running_th += float(chunk["count"]) * float(chunk["th"])
            running_kw += float(chunk["count"]) * float(chunk["kw"])
            weighted_kw += float(chunk["count"]) * float(chunk["kw"]) * float(chunk["mult"])
    return {"kw": kw, "value": value, "th": running_th, "running_kw": running_kw, "weighted_kw": weighted_kw}

## Machines arriving from somewhere specific (a merger, a tagged order).
func _asic_begin_intake(model: Dictionary) -> void:
    _asic_sync()
    asic_intake = model

func _asic_end_intake() -> void:
    _asic_sync()
    asic_intake = {}

## Legacy layers compute hashrate and load from the tier spec and then apply
## perks, cooling and efficiency bonuses; swap the tier spec for the fleet's.
func _hashrate_th() -> float:
    if player.is_empty() or not player.has("machine_tier"):
        return super._hashrate_th()
    var legacy := float(player.get("machines", 0)) * float(MACHINES[int(player["machine_tier"])]["th"])
    if legacy <= 0.0:
        return super._hashrate_th()
    # Machines switched off for losing money on their site's power add nothing.
    var auxiliary := infrastructure_inventory.total_deployed_hashrate_ph() * 1000.0
    return maxf(0.0, super._hashrate_th() - auxiliary) * float(_asic_totals()["th"]) / legacy + auxiliary

func _machine_load_kw() -> float:
    if player.is_empty() or not player.has("machine_tier"):
        return super._machine_load_kw()
    var legacy := float(player.get("machines", 0)) * float(MACHINES[int(player["machine_tier"])]["kw"])
    if legacy <= 0.0:
        return super._machine_load_kw()
    # Rescale only the legacy ASIC component; deployed equipment has independent load.
    var multiplier := clampf(float(player.get("inventory_efficiency_multiplier", 1.0)), 0.70, 1.0)
    var auxiliary := infrastructure_inventory.total_deployed_miner_load_mw() * 1000.0 * multiplier
    return maxf(0.0, super._machine_load_kw() - auxiliary) * float(_asic_totals()["kw"]) / legacy + auxiliary

func _rgn_unit_kw() -> float:
    if player.is_empty() or not player.has("machine_tier"):
        return super._rgn_unit_kw()
    var legacy: Dictionary = MACHINES[int(player["machine_tier"])]
    var model := _asic_buy_model()
    return super._rgn_unit_kw() * float(model.get("kw", legacy["kw"])) / maxf(0.001, float(legacy["kw"]))

## Machines are worth what the used market pays for their efficiency today.
func _asset_value() -> float:
    if player.is_empty() or not player.has("machine_tier"):
        return super._asset_value()
    var legacy: Dictionary = MACHINES[int(player["machine_tier"])]
    var legacy_book := float(player.get("machines", 0)) * float(legacy["price"]) * 0.70
    return super._asset_value() - legacy_book + float(_asic_totals()["value"]) * 0.70 + stock_stakes_value()

func rgn_asic_cycle(step: int) -> String:
    _asic_sync()
    var sale := _asic_on_sale()
    if sale.is_empty():
        return "No machines on sale."
    var idx := maxi(0, sale.find(_asic_buy_model()))
    var model: Dictionary = sale[posmod(idx + step, sale.size())]
    player["asic_model"] = String(model["id"])
    _refresh_ui()
    return "Buying %s: %.0f TH/s, %.1f J/TH, %s each." % [String(model["name"]), float(model["th"]), float(model["jth"]), _rgn_money(_rgn_unit_price())]

func rgn_asic_quote(model: Dictionary) -> Dictionary:
    var reward := block_subsidy_btc + average_fees_btc
    var kw := float(model["kw"]) * 1.06
    var now := RunEconomy.machine_quote(float(model["th"]), kw, _rgn_unit_price(), _effective_power_cost(), btc_price, network_hashrate_th, reward, _uptime())
    var cut := RunEconomy.machine_quote(float(model["th"]), kw, _rgn_unit_price(), _effective_power_cost(), btc_price, network_hashrate_th, block_subsidy_btc * 0.5 + average_fees_btc, _uptime())
    return {"now": now, "after_cut": cut}

func rgn_asic_fleet_lines() -> Array:
    _asic_sync()
    var lines: Array = []
    var reward := block_subsidy_btc + average_fees_btc
    for raw in player.get("asic_lots", []):
        var lot: Dictionary = raw
        var kw := float(lot["kw"]) * 1.06
        var now := RunEconomy.machine_quote(float(lot["th"]), kw, 0.0, _effective_power_cost(), btc_price, network_hashrate_th, reward, _uptime())
        var cut := RunEconomy.machine_quote(float(lot["th"]), kw, 0.0, _effective_power_cost(), btc_price, network_hashrate_th, block_subsidy_btc * 0.5 + average_fees_btc, _uptime())
        var info := {}
        for row in rgn_asic_lots_info():
            if String(row["id"]) == String(lot["id"]):
                info = row
        lines.append("%s × %s • %.1f J/TH • $%.2f → $%.2f • %s running at %s" % [_rgn_group(int(lot["count"])), String(lot["name"]), float(lot["jth"]), float(now["profit"]), float(cut["profit"]), _rgn_group(int(info.get("running", 0))), String(info.get("site_name", "?"))])
    if lines.is_empty():
        lines.append("No machines yet.")
    return lines

func rgn_machine_info() -> Dictionary:
    var m := super.rgn_machine_info()
    var model := _asic_buy_model()
    if model.is_empty():
        return m
    var sale := _asic_on_sale()
    var q := rgn_asic_quote(model)
    m.merge({"name": String(model["name"]), "th": float(model["th"]), "kw": float(model["kw"]),
        "jth": float(model["jth"]), "cooling": String(model["cooling"]), "projected": bool(model["projected"]),
        "maker": String(model["maker"]), "top": true, "model_idx": sale.find(model), "model_count": sale.size(),
        "frontier_jth": _asic_frontier(), "profit_day": float(q["now"]["profit"]),
        "profit_after_cut": float(q["after_cut"]["profit"]), "payback_days": float(q["now"]["payback_days"]),
        "fleet_lines": rgn_asic_fleet_lines()}, true)
    return m

func _asic_named(msg: String) -> String:
    var legacy := String(MACHINES[int(player["machine_tier"])]["name"])
    var model := _asic_buy_model()
    return msg.replace(legacy, String(model.get("name", legacy)))

func rgn_buy_miners(count: int) -> String:
    _asic_sync()
    var msg := _asic_named(super.rgn_buy_miners(count))
    _asic_sync()
    return msg

func rgn_lease_miners(count: int) -> String:
    _asic_sync()
    var msg := _asic_named(super.rgn_lease_miners(count))
    _asic_sync()
    return msg

## Orders remember the model bought, so a later model change does not alter
## what arrives.
func _asic_tag_new_orders(before: int) -> void:
    var model := _asic_buy_model()
    var legacy := String(MACHINES[int(player["machine_tier"])]["name"])
    for i in range(before, rgn_orders.size()):
        var order: Dictionary = rgn_orders[i]
        if String(order.get("kind", "")) in ["used_miners", "sea_miners"]:
            order["asic_model"] = model.duplicate()
            order["label"] = String(order.get("label", "")).replace(legacy, String(model["name"]))

func rgn_order_sea_miners(count: int) -> String:
    var before := rgn_orders.size()
    var msg := _asic_named(super.rgn_order_sea_miners(count))
    _asic_tag_new_orders(before)
    return msg

func _rgn_complete_order(order: Dictionary) -> String:
    var model: Dictionary = order.get("asic_model", {})
    if model.is_empty():
        return super._rgn_complete_order(order)
    _asic_begin_intake(model)
    var msg := super._rgn_complete_order(order)
    _asic_end_intake()
    return msg

## Scrap the least efficient machines first, at their used-market value.
func rgn_scrap_miners(count: int) -> String:
    _asic_sync()
    var before: Array = (player.get("asic_lots", []) as Array).duplicate(true)
    var machines_before := int(player["machines"])
    var cash_before := float(player["cash"])
    var msg := super.rgn_scrap_miners(count)
    var removed := machines_before - int(player["machines"])
    if removed <= 0:
        return msg
    _asic_sync()
    var after := {}
    for lot in player["asic_lots"]:
        after[String(lot["id"])] = int(lot["count"])
    var value := 0.0
    var frontier := _asic_frontier()
    for raw in before:
        var lot: Dictionary = raw
        var gone := int(lot["count"]) - int(after.get(String(lot["id"]), 0))
        value += float(gone) * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), frontier) * RGN_SCRAP_SHARE
    player["cash"] = cash_before + value
    _refresh_ui()
    return "Scrapped %s of your least efficient miners for %s." % [_rgn_group(removed), _rgn_money(value)]

## Platforms are no longer unlocked: each model is bought at the Supply Port.
func _upgrade_machine_tier() -> void:
    _feedback("Machines are bought by model now: pick one at the Supply Port. Hydro and immersion models need top-level cooling.")


# ---------------------------------------------------------------------------
# Placing models at sites. Every site with mining modules, HQ City's grid and
# rented capacity is a power pool with its own price. A lot is pinned to a
# pool or left on AUTO, which fills the cheapest power with the least
# efficient machines first (they need it most). A machine whose pool's power
# costs more than it earns is switched off: it adds no hashrate and no power
# bill but still pays its operating cost.
# ---------------------------------------------------------------------------
func rgn_power_pools() -> Array:
    var base := _rgn_market_power()
    var pools: Array = []
    var site_mw := 0.0
    for i in range(rgn_sites.size()):
        var mw := 0.0
        var weighted := 0.0
        for m in (rgn_sites[i] as Dictionary).get("modules", []):
            var module: Dictionary = m
            if not _rgn_module_mining(module):
                continue
            mw += float(module["mw"])
            weighted += float(module["mw"]) * _rgn_site_power(i) * float(RGN_SITES.STYLE_POWER_FACTOR[String(module["style"])])
        if mw > 0.0:
            site_mw += mw
            pools.append({"id": "site_%d" % i, "name": _rgn_site_name(i), "mw": mw, "mult": weighted / mw})
    var deals := _rgn_deal_power_terms(base)
    if float(deals[0]) > 0.0:
        site_mw += float(deals[0])
        pools.append({"id": "rented", "name": "Rented capacity", "mw": float(deals[0]), "mult": float(deals[1]) / float(deals[0])})
    var hq := maxf(0.0, float(player.get("mw", 0.0)) - site_mw)
    if hq > 0.0 or pools.is_empty():
        pools.append({"id": "hq", "name": "HQ City grid", "mw": hq, "mult": 1.0})
    pools.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["mult"]) < float(b["mult"]))
    for pool in pools:
        pool["price"] = _asic_pool_price(float(pool["mult"]))
    return pools

## $/kWh of a pool: the blended price the rest of the game charges, scaled
## from the fleet-wide blend to this pool's multiplier.
func _asic_pool_price(mult: float) -> float:
    var base := _rgn_market_power()
    return _effective_power_cost() * mult / maxf(0.001, _rgn_power_blend(base))

func _asic_placement() -> Array:
    var pools := rgn_power_pools()
    var room: Array = []
    for pool in pools:
        room.append(float(pool["mw"]) * 1000.0)
    var hashprice := _asic_hashprice()
    var chunks: Array = []
    var waiting: Array = []
    var lots: Array = player.get("asic_lots", [])
    # Pinned lots first, into their own pool.
    for raw in lots:
        var lot: Dictionary = raw
        var want := String(lot.get("site", "auto"))
        var idx := -1
        for p in range(pools.size()):
            if String(pools[p]["id"]) == want:
                idx = p
        if idx < 0:
            waiting.append([lot, int(lot["count"])])
            continue
        var fit := mini(int(lot["count"]), int(floor(float(room[idx]) / maxf(0.001, float(lot["kw"]) * 1.06))))
        if fit > 0:
            room[idx] = float(room[idx]) - float(fit) * float(lot["kw"]) * 1.06
            chunks.append(_asic_chunk(lot, fit, pools[idx], hashprice))
        if int(lot["count"]) > fit:
            waiting.append([lot, int(lot["count"]) - fit])
    # AUTO: least efficient machines take the cheapest power.
    waiting.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]["jth"]) > float(b[0]["jth"]))
    for entry in waiting:
        var lot: Dictionary = entry[0]
        var left := int(entry[1])
        for p in range(pools.size()):
            if left <= 0:
                break
            var fit := mini(left, int(floor(float(room[p]) / maxf(0.001, float(lot["kw"]) * 1.06))))
            if fit <= 0:
                continue
            room[p] = float(room[p]) - float(fit) * float(lot["kw"]) * 1.06
            chunks.append(_asic_chunk(lot, fit, pools[p], hashprice))
            left -= fit
        if left > 0 and not pools.is_empty():
            # Rounding overflow lands on the dearest pool.
            chunks.append(_asic_chunk(lot, left, pools[-1], hashprice))
    return chunks

func _asic_chunk(lot: Dictionary, count: int, pool: Dictionary, hashprice: float) -> Dictionary:
    return {"id": String(lot["id"]), "name": String(lot["name"]), "count": count, "th": float(lot["th"]),
        "kw": float(lot["kw"]), "pool": String(pool["id"]), "pool_name": String(pool["name"]),
        "mult": float(pool["mult"]), "price": float(pool["price"]),
        "running": AsicCatalog.power_margin(lot, hashprice, float(pool["price"])) > 0.0}

## The base game bills installed load at the blended price; bill only what
## runs, at its pool's price.
func _asic_apply_power_placement(preview: Dictionary) -> void:
    if player.is_empty() or not player.has("asic_lots"):
        return
    var totals := _asic_totals()
    var billed := float(totals["kw"]) * _rgn_power_blend(_rgn_market_power())
    if billed <= 0.0:
        return
    var factor := float(totals["weighted_kw"]) / billed
    var before := float(preview.get("power_cost", 0.0))
    preview["power_cost"] = before * factor
    preview["profit"] = float(preview["profit"]) + before - before * factor

func rgn_asic_place_cycle(lot_id: String) -> String:
    _asic_sync()
    var ids: Array = ["auto"]
    var names: Dictionary = {"auto": "AUTO (cheapest power to the least efficient)"}
    for pool in rgn_power_pools():
        ids.append(String(pool["id"]))
        names[String(pool["id"])] = "%s ($%.3f/kWh)" % [String(pool["name"]), float(pool["price"])]
    for raw in player.get("asic_lots", []):
        var lot: Dictionary = raw
        if String(lot["id"]) == lot_id:
            var next: String = ids[(maxi(0, ids.find(String(lot.get("site", "auto")))) + 1) % ids.size()]
            lot["site"] = next
            _refresh_ui()
            return "%s placed at %s." % [String(lot["name"]), String(names[next])]
    return "No such machines in the fleet."

## One row per lot for screens and the F6 report.
func rgn_asic_lots_info() -> Array:
    _asic_sync()
    var out: Array = []
    var chunks := _asic_placement()
    for raw in player.get("asic_lots", []):
        var lot: Dictionary = raw
        var running := 0
        var where: Array = []
        for c in chunks:
            var chunk: Dictionary = c
            if String(chunk["id"]) != String(lot["id"]):
                continue
            if bool(chunk["running"]):
                running += int(chunk["count"])
            if not where.has(String(chunk["pool_name"])):
                where.append(String(chunk["pool_name"]))
        var site := String(lot.get("site", "auto"))
        out.append({"id": String(lot["id"]), "name": String(lot["name"]), "count": int(lot["count"]),
            "jth": float(lot["jth"]), "running": running, "site": site,
            "site_name": ("AUTO: " if site == "auto" else "") + ", ".join(where),
            "sale": rgn_asic_sale_quote(String(lot["id"]), int(lot["count"]))})
    return out

# ---------------------------------------------------------------------------
# Selling used machines. Buyers are rivals whose own strategy would buy a
# machine this good: weak companies take cheap, older air machines; strong
# ones only want efficient machines. Prices follow the used market (lower
# after every new generation), +20% in the year before a halving and -30% in
# the months after. With no rival buyer a broker pays half.
# ---------------------------------------------------------------------------
const ASIC_BROKER_SHARE := 0.5

func _asic_used_value(lot: Dictionary) -> float:
    var phase := RunEconomy.purchase_factor(_run_phase()) if run_ready and run_active else 1.0
    return float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), _asic_frontier()) * phase

func _asic_owned_machines() -> int:
    return maxi(0, int(player.get("machines", 0)) - int(get("rgn_leased_miners") if get("rgn_leased_miners") != null else 0))

func rgn_asic_sale_quote(lot_id: String, count: int) -> Dictionary:
    var lot: Dictionary = {}
    for raw in player.get("asic_lots", []):
        if String((raw as Dictionary)["id"]) == lot_id:
            lot = raw
    if lot.is_empty():
        return {}
    var n := mini(count, mini(int(lot["count"]), _asic_owned_machines()))
    var unit := _asic_used_value(lot)
    var best := {"buyer": "Used-equipment broker", "rival": -1, "unit": unit * ASIC_BROKER_SHARE, "count": n}
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if bool(rival.get("merged", false)) or bool(rival.get("receivership", false)):
            continue
        var wants := _asic_rival_model(rival)
        if wants.is_empty() or float(lot["jth"]) > float(wants["jth"]) * 1.15:
            continue
        if AsicCatalog.power_margin(lot, _asic_hashprice(), _asic_rival_power()) <= 0.0:
            continue
        var score := float(_v193_rival_position(rival).get("score", 0.0))
        var offer := unit * (0.85 + 0.075 * (score + 1.0))
        if offer * float(n) > float(rival.get("cash", 0.0)) * 0.5:
            continue
        if offer > float(best["unit"]):
            best = {"buyer": String(rival["name"]), "rival": i, "unit": offer, "count": n,
                "strategy": String(wants.get("strategy", ""))}
    best["total"] = float(best["unit"]) * float(n)
    return best

func rgn_asic_sell(lot_id: String, count: int) -> String:
    _asic_sync()
    var q := rgn_asic_sale_quote(lot_id, count)
    if q.is_empty() or int(q["count"]) <= 0:
        return "Nothing to sell: those machines are gone or leased."
    var n := int(q["count"])
    var lot: Dictionary = {}
    for raw in player["asic_lots"]:
        if String((raw as Dictionary)["id"]) == lot_id:
            lot = raw
    lot["count"] = int(lot["count"]) - n
    player["asic_lots"] = (player["asic_lots"] as Array).filter(func(l: Dictionary) -> bool: return int(l["count"]) > 0)
    player["machines"] = int(player["machines"]) - n
    player["cash"] = float(player["cash"]) + float(q["total"])
    var idx := int(q["rival"])
    if idx >= 0:
        var rival: Dictionary = rivals[idx]
        _asic_rival_sync(rival)
        rival["cash"] = float(rival["cash"]) - float(q["total"])
        rival["machines"] = int(rival["machines"]) + n
        _asic_add(rival["asic_lots"], lot, n)
        _rgn_news("%s buys %s used %s from %s." % [String(rival["name"]), _rgn_group(n), String(lot["name"]), String(player.get("name", "you"))])
    _refresh_ui()
    return "Sold %s × %s to %s for %s (%s each)." % [_rgn_group(n), String(lot["name"]), String(q["buyer"]), _rgn_money(float(q["total"])), _rgn_money(float(q["unit"]))]


# ---------------------------------------------------------------------------
# Rivals run their businesses each month, by standing:
#   retire: machines that cannot cover their power and are over twice the
#           frontier's J/TH are scrapped for 10% of their used value;
#   repay:  outside the halving build-up, any rival not stretched pays down
#           5% of its cash against debt;
#   grow:   cash beyond 180 days of running costs is a surplus. Stable and
#           better rivals spend a fifth of it a month: machines into free
#           power first, and strong ones also build new MW for more.
# ---------------------------------------------------------------------------
const RIVAL_MW_COST := 350000.0

func _asic_rival_operate(rival: Dictionary) -> void:
    _asic_rival_sync(rival)
    var lots: Array = rival["asic_lots"]
    var power := _asic_rival_power()
    var hashprice := _asic_hashprice() * 0.955
    var frontier := _asic_frontier()
    var retired := 0
    for raw in lots:
        var lot: Dictionary = raw
        if float(lot["jth"]) > frontier * 2.0 and AsicCatalog.power_margin(lot, hashprice, power) <= 0.0:
            var n := int(lot["count"])
            rival["cash"] = float(rival["cash"]) + float(n) * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), frontier) * 0.10
            lot["count"] = 0
            retired += n
    if retired > 0:
        rival["asic_lots"] = lots.filter(func(l: Dictionary) -> bool: return int(l["count"]) > 0)
        rival["machines"] = maxi(0, int(rival["machines"]) - retired)
        _rgn_news("%s retires %s obsolete miners." % [String(rival["name"]), _rgn_group(retired)])
    var band := String(_v193_rival_position(rival)["band"])
    var debt := float(rival.get("debt", 0.0))
    if debt > 0.0 and band in ["STABLE", "STRONG", "DOMINANT"] and _run_phase() != "BUILDUP":
        var pay := minf(debt, float(rival["cash"]) * 0.05)
        rival["debt"] = debt - pay
        rival["cash"] = float(rival["cash"]) - pay
    if not band in ["STABLE", "STRONG", "DOMINANT"]:
        return
    var opex := 0.0
    var installed_kw := 0.0
    for raw in rival["asic_lots"]:
        var lot: Dictionary = raw
        opex += float(lot["count"]) * (0.38 + float(lot["kw"]) * 1.06 * 24.0 * power)
        installed_kw += float(lot["count"]) * float(lot["kw"]) * 1.06
    var surplus := float(rival["cash"]) - opex * 180.0
    if surplus <= 0.0:
        return
    var budget := surplus * 0.2
    var model := _asic_rival_model(rival)
    if model.is_empty():
        return
    var unit_kw := float(model["kw"]) * 1.06
    var unit_price := float(model["price"])
    var free_kw := maxf(0.0, float(rival.get("mw", 0.0)) * 1000.0 - installed_kw)
    if free_kw < unit_kw * 10.0 and band in ["STRONG", "DOMINANT"]:
        # Build power: a MW plus the machines to fill it.
        var per_mw := RIVAL_MW_COST + 1000.0 / unit_kw * unit_price
        var mw := floorf(budget / per_mw * 4.0) / 4.0
        if mw >= 0.25:
            rival["mw"] = float(rival.get("mw", 0.0)) + mw
            rival["cash"] = float(rival["cash"]) - mw * RIVAL_MW_COST
            budget -= mw * RIVAL_MW_COST
            free_kw += mw * 1000.0
    var n := mini(int(floor(free_kw / unit_kw)), int(floor(budget / maxf(1.0, unit_price))))
    if n > 0:
        rival["cash"] = float(rival["cash"]) - float(n) * unit_price
        rival["machines"] = int(rival["machines"]) + n
        _asic_add(rival["asic_lots"], model, n)

# ---------------------------------------------------------------------------
# Rival founders who remember you (systems/rival_founders.gd). Outbid one at a
# used auction and they undercut your next power deal; rescue one from
# receivership and they become an ally who sends you deals; buy one out and
# the founder comes back with a new company and a grudge.
# ---------------------------------------------------------------------------
const RivalFounders = preload("res://systems/rival_founders.gd")
## Days from a buyout until the founder comes back with a new company.
const FOUNDER_RETURN_DAYS := 365.0
## Test hooks: a value >= 0 replaces the random roll.
var founder_auction_roll := -1.0
var founder_ally_roll := -1.0

func _founder(rival: Dictionary) -> Dictionary:
    if not rival.has("founder"):
        rival["founder"] = RivalFounders.founder_for(int(rival.get("profile_idx", 0)))
    if not rival.has("founder_memory"):
        rival["founder_memory"] = RivalFounders.new_memory()
    return rival["founder"]

func _founder_memory(rival: Dictionary) -> Dictionary:
    _founder(rival)
    return rival["founder_memory"]

func _founder_kind(rival: Dictionary) -> String:
    return String(_founder(rival)["archetype"])

func _founder_tag(rival: Dictionary) -> String:
    return "%s (%s)" % [String(_founder(rival)["name"]), String(rival.get("name", "Rival"))]

func _founder_says(rival: Dictionary, mood: String) -> String:
    return "%s: \"%s\"" % [String(_founder(rival)["name"]), RivalFounders.line(_founder_kind(rival), mood)]

func _founder_active(rival: Dictionary) -> bool:
    return not bool(rival.get("merged", false)) and not bool(rival.get("receivership", false))

func _founder_note(rival: Dictionary, entry: String) -> void:
    RivalFounders.remember(_founder_memory(rival), "%s  %s" % [rgn_date_text(elapsed_campaign_days), entry])

func _founder_shift(rival_idx: int, delta: int) -> void:
    _v165_set_rival_relationship(rival_idx, _v165_rival_relationship(rival_idx) + delta)

## A rival's monthly running cost: power for its fleet plus operations.
func _founder_monthly_opex(rival: Dictionary) -> float:
    _asic_rival_sync(rival)
    var kw := 0.0
    var n := 0
    for raw in rival.get("asic_lots", []):
        kw += float((raw as Dictionary)["kw"]) * float((raw as Dictionary)["count"])
        n += int((raw as Dictionary)["count"])
    return kw * 1.06 * 24.0 * 30.0 * _asic_rival_power() + float(n) * 0.38 * 30.0

func rgn_founder_rescue_cost(rival_idx: int) -> float:
    var rival: Dictionary = rivals[rival_idx]
    return RivalFounders.rescue_cost(_founder_monthly_opex(rival), float(rival.get("debt", 0.0)))

func _founder_needs_rescue(rival: Dictionary) -> bool:
    if bool(rival.get("merged", false)) or bool(_founder_memory(rival).get("ally", false)):
        return false
    return bool(rival.get("receivership", false)) or String(_v193_rival_position(rival)["band"]) == "DISTRESSED"

# -- used auctions -------------------------------------------------------------

## The rival founder who bids against you for a used lot costing need, if any.
func _founder_auction_contest(need: float) -> Dictionary:
    var candidates: Array = []
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if not _founder_active(rival):
            continue
        var mem := _founder_memory(rival)
        candidates.append({"idx": i, "archetype": _founder_kind(rival), "cash": float(rival.get("cash", 0.0)),
            "score": float(_v193_rival_position(rival)["score"]), "ally": bool(mem.get("ally", false)),
            "grudge": float(mem.get("grudge", 0.0))})
    var best := RivalFounders.auction_bidder(candidates, need)
    if int(best["idx"]) < 0:
        return {}
    var roll := founder_auction_roll if founder_auction_roll >= 0.0 else randf()
    if roll >= clampf(float(best["appetite"]) * 0.6, 0.0, 0.75):
        return {}
    return {"idx": int(best["idx"]), "premium": RivalFounders.auction_premium(float(best["appetite"]))}

func rgn_order_used_miners(count: int) -> String:
    var n := mini(count, rgn_miner_room() - _rgn_queued_miners())
    var cost := _rgn_unit_price() * (1.0 - RGN_USED_DISCOUNT) * float(n)
    var contest := {}
    if n > 0 and float(player["cash"]) >= cost:
        contest = _founder_auction_contest(cost)
    if not contest.is_empty():
        var winner: Dictionary = rivals[int(contest["idx"])]
        var premium := cost * float(contest["premium"])
        if float(player["cash"]) < cost + premium:
            # They win: the lot goes to their fleet.
            winner["cash"] = float(winner["cash"]) - cost - premium * 0.5
            winner["machines"] = int(winner.get("machines", 0)) + n
            _asic_rival_sync(winner)
            _founder_note(winner, "Beat you to a used lot of %s" % _rgn_group(n))
            _v193_post("%s outbids %s for used lot of %s miners" % [String(winner["name"]), String(player.get("name", "you")), _rgn_group(n)])
            _refresh_ui()
            return "OUTBID: %s bid %s over reserve and took the lot of %s used miners.\n%s" % [
                _founder_tag(winner), _rgn_money(premium), _rgn_group(n), _founder_says(winner, "won")]
    var before := rgn_orders.size()
    var msg := super.rgn_order_used_miners(count)
    _asic_tag_new_orders(before)
    if contest.is_empty() or rgn_orders.size() <= before:
        return msg
    var rival: Dictionary = rivals[int(contest["idx"])]
    var paid := cost * float(contest["premium"])
    player["cash"] = float(player["cash"]) - paid
    var mem := _founder_memory(rival)
    RivalFounders.wrong(mem, _founder_kind(rival), 35.0, "power")
    _founder_note(rival, "You outbid them for a used lot")
    _founder_shift(int(contest["idx"]), -10)
    _v193_post("%s outbids %s for used miners; %s vows payback" % [String(player.get("name", "You")), String(rival["name"]), String(_founder(rival)["name"])])
    _rgn_news("Outbid %s at the used auction (+%s)" % [_founder_tag(rival), _rgn_money(paid)])
    _refresh_ui()
    return msg + "\nCONTESTED: %s bid you up %d%% (+%s). %s\nExpect them to come after your next power deal." % [
        _founder_tag(rival), int(round(float(contest["premium"]) * 100.0)), _rgn_money(paid), _founder_says(rival, "outbid")]

# -- power deals: grudges undercut, allies tip ---------------------------------

## The rival founder waiting to undercut your next power deal, or -1.
func _founder_avenger(except_idx: int = -1) -> int:
    var best := -1
    var grudge := 0.0
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if i == except_idx or not _founder_active(rival):
            continue
        var mem := _founder_memory(rival)
        if String(mem.get("revenge", "")) == "power" and float(mem.get("grudge", 0.0)) > grudge:
            best = i
            grudge = float(mem["grudge"])
    return best

func _founder_take_revenge(idx: int) -> float:
    var rival: Dictionary = rivals[idx]
    var mem := _founder_memory(rival)
    var pct := RivalFounders.revenge_pct(mem, _founder_kind(rival))
    mem["revenge"] = ""
    mem["grudge"] = float(mem.get("grudge", 0.0)) * 0.5
    _founder_note(rival, "Undercut your power deal")
    _v193_post("%s undercuts %s on power deal" % [String(rival["name"]), String(player.get("name", "rival"))])
    _rgn_news("%s undercut your power deal (+%d%%)" % [_founder_tag(rival), int(round(pct * 100.0))])
    return pct

func rgn_sign_fixed(years: int) -> String:
    var had := rgn_fixed_price > 0.0
    var msg := super.rgn_sign_fixed(years)
    if had or rgn_fixed_price <= 0.0:
        return msg
    var who := _founder_avenger()
    if who >= 0:
        var pct := _founder_take_revenge(who)
        rgn_fixed_price *= 1.0 + pct
        msg += "\nUNDERCUT: %s got to the utility first. Your rate is %d%% higher: $%.4f/kWh.\n%s" % [
            _founder_tag(rivals[who]), int(round(pct * 100.0)), rgn_fixed_price, _founder_says(rivals[who], "revenge")]
    else:
        var tip: Dictionary = player.get("founder_power_tip", {})
        if not tip.is_empty():
            var cut := float(tip.get("pct", 0.0))
            rgn_fixed_price = maxf(0.012, rgn_fixed_price * (1.0 - cut))
            player["founder_power_tip"] = {}
            msg += "\nALLY TIP from %s: %d%% off, now $%.4f/kWh." % [String(tip.get("from", "an ally")), int(round(cut * 100.0)), rgn_fixed_price]
    _refresh_ui()
    return msg

## Rival negotiations: a grudge makes the founder greedy, an ally generous;
## a power deal is where a grudge-holder (any founder) strikes.
func _founder_adjust_deal(rival_idx: int, deal_type: String, context: Dictionary) -> String:
    var rival: Dictionary = rivals[rival_idx]
    var mood := RivalFounders.mood(_founder_memory(rival))
    var note := ""
    if mood == "grudge":
        context["opponent_greed"] = mini(100, int(context["opponent_greed"]) + 25)
        context["player_leverage"] = maxi(0, int(context["player_leverage"]) - 15)
        note = " %s" % _founder_says(rival, "grudge")
    elif mood == "ally":
        context["opponent_greed"] = maxi(0, int(context["opponent_greed"]) - 25)
        context["player_leverage"] = mini(100, int(context["player_leverage"]) + 15)
        note = " %s" % _founder_says(rival, "ally")
    if deal_type == "power":
        var who := _founder_avenger()
        if who >= 0:
            var pct := _founder_take_revenge(who)
            context["deal_value_usd"] = float(context["deal_value_usd"]) * (1.0 + pct)
            context["opponent_greed"] = mini(100, int(context["opponent_greed"]) + 15)
            note += " UNDERCUT: %s bid for the same power; the price is %d%% higher." % [_founder_tag(rivals[who]), int(round(pct * 100.0))]
    return note

# -- rescues and allies --------------------------------------------------------

func rgn_founder_rescue(rival_idx: int) -> String:
    if rival_idx < 0 or rival_idx >= rivals.size():
        return "No such company."
    var rival: Dictionary = rivals[rival_idx]
    if not _founder_needs_rescue(rival):
        return "%s does not need rescuing." % String(rival.get("name", "That company"))
    var cost := rgn_founder_rescue_cost(rival_idx)
    if float(player["cash"]) < cost:
        return "A rescue of %s needs %s." % [String(rival["name"]), _rgn_money(cost)]
    player["cash"] = float(player["cash"]) - cost
    rival["cash"] = float(rival.get("cash", 0.0)) + cost
    rival["receivership"] = false
    rival.erase("v193_band")
    var mem := _founder_memory(rival)
    mem["ally"] = true
    mem["grudge"] = 0.0
    mem["revenge"] = ""
    mem["rescue_owed"] = cost * 1.1
    _founder_note(rival, "You rescued them from collapse")
    _v165_set_rival_relationship(rival_idx, 95)
    _v193_post("%s RESCUES %s: %s bailout keeps the lights on" % [String(player.get("name", "You")).to_upper(), String(rival["name"]), _v193_short(cost)])
    _rgn_news("Rescued %s for %s" % [_founder_tag(rival), _rgn_money(cost)])
    _refresh_ui()
    return "RESCUE: %s injected into %s. They repay 110%% as they recover, never bid against you, and send you deals.\n%s" % [
        _rgn_money(cost), String(rival["name"]), _founder_says(rival, "rescued")]

func _founder_rescue_action(rival_idx: int) -> void:
    _feedback(rgn_founder_rescue(rival_idx))

## An ally's lot for sale: count, the lot, and the total price.
func _founder_make_offer(rival: Dictionary) -> Dictionary:
    _asic_rival_sync(rival)
    var level := int(player.get("cooling_level", 0))
    var best: Dictionary = {}
    for raw in rival.get("asic_lots", []):
        var lot: Dictionary = raw
        if not AsicCatalog.cooling_ok(lot, level):
            continue
        if best.is_empty() or int(lot["count"]) > int(best["count"]):
            best = lot
    if best.is_empty() or int(best["count"]) < 10:
        return {}
    var n := clampi(int(best["count"]) / 10, 5, 400)
    var price := _asic_used_value(best) * 0.75 * float(n)
    return {"lot": best.duplicate(true), "count": n, "price": price, "expires": elapsed_campaign_days + 90.0}

func rgn_founder_take_offer(rival_idx: int) -> String:
    var rival: Dictionary = rivals[rival_idx]
    var mem := _founder_memory(rival)
    var offer: Dictionary = mem.get("offer", {})
    if offer.is_empty():
        return "No deal on the table."
    var room := rgn_miner_room() - _rgn_queued_miners()
    var n := mini(int(offer["count"]), room)
    if n <= 0:
        return "No free room for %s's machines." % String(_founder(rival)["name"])
    var price := float(offer["price"]) * float(n) / float(offer["count"])
    if float(player["cash"]) < price:
        return "Need %s for the deal." % _rgn_money(price)
    player["cash"] = float(player["cash"]) - price
    _asic_begin_intake(offer["lot"])
    player["machines"] = int(player["machines"]) + n
    _asic_end_intake()
    rival["cash"] = float(rival.get("cash", 0.0)) + price
    rival["machines"] = maxi(0, int(rival.get("machines", 0)) - n)
    _asic_rival_sync(rival)
    mem["offer"] = {}
    _founder_note(rival, "Sold you %s machines at a friend's price" % _rgn_group(n))
    _founder_shift(rival_idx, 3)
    _refresh_ui()
    return "ALLY DEAL: %s %s from %s for %s, 25%% under the used market." % [_rgn_group(n), String(offer["lot"]["name"]), _founder_tag(rival), _rgn_money(price)]

func _founder_take_offer_action(rival_idx: int) -> void:
    _feedback(rgn_founder_take_offer(rival_idx))

# -- buyouts: the founder comes back -------------------------------------------

func _founder_on_buyout(rival_idx: int, paid: float) -> void:
    var rival: Dictionary = rivals[rival_idx]
    _founder_note(rival, "You bought their company")
    var returns: Array = player.get("founder_returns", [])
    returns.append({"idx": rival_idx, "day": elapsed_campaign_days + FOUNDER_RETURN_DAYS, "cash": maxf(250000.0, paid * 0.3)})
    player["founder_returns"] = returns
    _v193_post("%s cashes out of %s; \"this isn't over\"" % [String(_founder(rival)["name"]), String(rival["name"])])

func _founder_comeback(entry: Dictionary) -> void:
    var idx := int(entry["idx"])
    var rival: Dictionary = rivals[idx]
    var founder := _founder(rival)
    var old := String(rival["name"])
    var cash := float(entry["cash"])
    rival["name"] = String(founder["comeback"])
    rival.erase("orig_name")
    _name_log_add(old, String(rival["name"]), "r%d" % idx, "founder comeback")
    rival["merged"] = false
    rival["receivership"] = false
    rival["debt"] = 0.0
    rival["sats"] = 0.0
    rival.erase("asic_lots")
    rival.erase("v193_band")
    var model := _asic_rival_model(rival)
    var unit := maxf(500.0, float(model.get("price", _asic_list_price(model))))
    var n := clampi(int(cash * 0.5 / unit), 20, 5000)
    rival["machines"] = n
    rival["cash"] = cash - float(n) * unit
    rival["mw"] = maxf(0.5, float(n) * float(model["kw"]) / 1000.0 * 1.25)
    rival["acres"] = 10.0 + rival["mw"] * 2.0
    rival["asic_lots"] = [_asic_lot_for(model, n)]
    rival["last_cash"] = rival["cash"]
    var mem := _founder_memory(rival)
    mem["ally"] = false
    mem["offer"] = {}
    mem["grudge"] = 0.0
    rival.erase("acquired_by")
    # Bought out by you: they come back for you. Taken over by a rival: they
    # just come back.
    if bool(entry.get("grudge", true)):
        RivalFounders.wrong(mem, _founder_kind(rival), 70.0, "power")
    _founder_note(rival, "Came back as %s" % rival["name"])
    _v165_set_rival_relationship(idx, 10)
    var zones = get("town_zones")
    if zones is Array:
        for z in zones:
            if (z as Dictionary).get("company", "") == old:
                z["company"] = rival["name"]
    _v193_post("%s RETURNS: founder of %s launches %s" % [String(founder["name"]).to_upper(), old, String(rival["name"])])
    _rgn_news("%s is back as %s, and remembers the buyout. %s" % [String(founder["name"]), String(rival["name"]), _founder_says(rival, "return")])

# -- the founders' month ---------------------------------------------------------

func _founders_month() -> void:
    _econ_rivals_month()
    var returns: Array = player.get("founder_returns", [])
    var waiting: Array = []
    for raw in returns:
        var entry: Dictionary = raw
        var idx := int(entry["idx"])
        if idx < 0 or idx >= rivals.size() or not bool(rivals[idx].get("merged", false)):
            continue
        if elapsed_campaign_days >= float(entry["day"]):
            _founder_comeback(entry)
        else:
            waiting.append(entry)
    player["founder_returns"] = waiting
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if not _founder_active(rival):
            continue
        var mem := _founder_memory(rival)
        if RivalFounders.cool(mem, _founder_kind(rival)):
            _founder_note(rival, "Let the grudge go")
        if not bool(mem.get("ally", false)):
            continue
        # Allies repay a rescue once they can afford to.
        var owed := float(mem.get("rescue_owed", 0.0))
        if owed > 0.0 and float(rival.get("cash", 0.0)) > _founder_monthly_opex(rival) * 6.0:
            var pay := minf(owed, maxf(5000.0, float(rival["cash"]) * 0.03))
            rival["cash"] = float(rival["cash"]) - pay
            player["cash"] = float(player["cash"]) + pay
            mem["rescue_owed"] = owed - pay
            if mem["rescue_owed"] <= 0.0:
                _rgn_news("%s repaid your rescue in full" % _founder_tag(rival))
        var offer: Dictionary = mem.get("offer", {})
        if not offer.is_empty() and elapsed_campaign_days > float(offer.get("expires", 0.0)):
            mem["offer"] = {}
        var roll := founder_ally_roll if founder_ally_roll >= 0.0 else randf()
        if roll >= float(RivalFounders.archetype(_founder_kind(rival))["deal_rate"]):
            continue
        if (mem["offer"] as Dictionary).is_empty():
            var made := _founder_make_offer(rival)
            if not made.is_empty():
                mem["offer"] = made
                _rgn_news("ALLY DEAL: %s offers %s %s for %s; see their rep. %s" % [_founder_tag(rival), _rgn_group(int(made["count"])), String(made["lot"]["name"]), _rgn_money(float(made["price"])), _founder_says(rival, "deal")])
                _clock_alert("ALLY DEAL from %s: %s %s, 25%% under market. Visit their rep." % [_founder_tag(rival), _rgn_group(int(made["count"])), String(made["lot"]["name"])], "pause")
                continue
        if (player.get("founder_power_tip", {}) as Dictionary).is_empty():
            var cut := 0.04 + 0.02 * float(RivalFounders.archetype(_founder_kind(rival))["deal_rate"]) * 4.0
            player["founder_power_tip"] = {"pct": cut, "from": _founder_tag(rival)}
            _rgn_news("ALLY TIP: %s knows a utility with spare supply: %d%% off your next fixed power contract" % [_founder_tag(rival), int(round(cut * 100.0))])

# -- the rep's dialogue and the report ------------------------------------------

var founder_rep_actions: Array = []

## A rival rep says more than most (position, founder, memory, offers): give
## the box room upward. Any other dialogue resets the layout when it opens.
func _founder_tall_dialog() -> void:
    if not is_instance_valid(dialog_panel):
        return
    dialog_panel.position.y = 500.0
    dialog_panel.size.y = 388.0
    if is_instance_valid(dialog_text):
        dialog_text.size.y = 280.0
    if is_instance_valid(action_row):
        action_row.position.y = 332.0

func _founder_deal_menu(rival_idx: int) -> void:
    _set_actions([
        {"label":"HOSTING CONTRACT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "hosting")},
        {"label":"POWER CONTRACT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "power")},
        {"label":"BUY ASIC LOT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "asics")},
        {"label":"CAPACITY SWAP", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "capacity")},
        {"label":"BACK", "call":Callable(self, "_founder_deal_back")},
    ])
    _fit_energy_action_row()

func _founder_deal_back() -> void:
    _set_actions(founder_rep_actions)
    _fit_energy_action_row()

func _founder_decorate_rep(rival_idx: int, actions: Array) -> void:
    var rival: Dictionary = rivals[rival_idx]
    var founder := _founder(rival)
    var mem := _founder_memory(rival)
    var mood := RivalFounders.mood(mem)
    var attitude: String = {"ally": "ALLY", "grudge": "GRUDGE %d" % int(mem.get("grudge", 0.0)), "neutral": "NEUTRAL"}[mood]
    dialog_text.text += "\nFOUNDER %s • %s • %s: \"%s\"" % [String(founder["name"]), String(RivalFounders.archetype(String(founder["archetype"]))["label"]), attitude, RivalFounders.line(String(founder["archetype"]), mood)]
    var memories: Array = mem.get("log", [])
    if not memories.is_empty():
        dialog_text.text += "\nREMEMBERS: %s" % String(memories[0])
    var offer: Dictionary = mem.get("offer", {})
    if not offer.is_empty():
        dialog_text.text += "\nDEAL: %s %s for %s (25%% under market)." % [_rgn_group(int(offer["count"])), String(offer["lot"]["name"]), _rgn_money(float(offer["price"]))]
        actions.push_front({"label": "TAKE ALLY DEAL", "call": Callable(self, "_founder_take_offer_action").bind(rival_idx)})
    if _founder_needs_rescue(rival):
        var cost := rgn_founder_rescue_cost(rival_idx)
        dialog_text.text += "\nRESCUE: %s keeps them alive and makes %s your ally." % [_rgn_money(cost), String(founder["name"])]
        actions.push_front({"label": "RESCUE ~%s" % _v193_short(cost), "call": Callable(self, "_founder_rescue_action").bind(rival_idx)})

func rgn_founder_lines() -> Array:
    var lines: Array = []
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if bool(rival.get("merged", false)):
            continue
        var mem := _founder_memory(rival)
        var mood := RivalFounders.mood(mem)
        var state := "ALLY" if mood == "ally" else ("GRUDGE %d%s" % [int(mem["grudge"]), ", after your power deals" if String(mem.get("revenge", "")) == "power" else ""] if mood == "grudge" else "neutral")
        lines.append("%s, %s: %s" % [_founder_tag(rival), String(RivalFounders.archetype(_founder_kind(rival))["label"]).to_lower(), state])
    for raw in player.get("founder_returns", []):
        var entry: Dictionary = raw
        lines.append("%s: cashed out, plotting a comeback" % String(_founder(rivals[int(entry["idx"])])["name"]))
    return lines

# ---------------------------------------------------------------------------
# Real time. One clock (systems/game_clock.gd) turns real seconds into game
# minutes at the chosen speed. All time passes through one path: the clock's
# settle_days() drives the same settlement END TURN runs (_end_quarter),
# quietly, in chunks that end at each midnight or at the next scheduled event
# (a delivery, a build going live, the halving, a contract expiry). The hours
# inside a day (systems/intraday.gd) shape each chunk's settlement, and the
# living economy (systems/world_events.gd) rolls shocks as time settles.
# Clock state lives in `player` so it is saved with the campaign.
# ---------------------------------------------------------------------------
const GameClock = preload("res://systems/game_clock.gd")
const Intraday = preload("res://systems/intraday.gd")
const WorldEvents = preload("res://systems/world_events.gd")

## A new campaign starts paused; P plays, < and > change speed.
var clock_speed := 0
var clock_resume_speed := 2
var clock_settle_days := -1.0
var clock_quiet := false
var clock_last_save_day := 0.0
var clock_day_rate := 0.0
var clock_day_costs := 0.0
var clock_rate_day := -1.0
var clock_ui_timer := 0.0
var clock_low_cash_warned := false
var clock_layer: CanvasLayer
var clock_panel: Panel
var clock_time_label: Label
var clock_info_label: Label
var clock_speed_buttons: Array = []
var clock_policy_button: Button
var clock_modulate: CanvasModulate
## Test hook: when >= 0, every living-economy roll returns this value.
var econ_roll_override := -1.0

## The clock's time in campaign days; never behind settled time.
func clock_now() -> float:
    var t := float(player.get("clock_day", -1.0))
    if t < 0.0:
        t = elapsed_campaign_days + (GameClock.START_HOUR / 24.0 if elapsed_campaign_days <= 0.0 else 0.0)
    if t < elapsed_campaign_days:
        t = elapsed_campaign_days
    player["clock_day"] = t
    return t

func turn_length_days() -> float:
    if clock_settle_days > 0.0:
        return clock_settle_days
    return super.turn_length_days()

## Settle `days` of time now: the same settlement as a confirmed END TURN,
## without its preview or popup.
func settle_days(days: float) -> void:
    if days <= 1e-6 or campaign_complete:
        return
    if live_quarter_confirmation_pending:
        _cancel_live_quarter_confirmation()
    clock_settle_days = days
    clock_quiet = true
    live_quarter_confirmation_pending = true
    _end_quarter()
    live_quarter_confirmation_pending = false
    clock_quiet = false
    clock_settle_days = -1.0

func clock_set_speed(idx: int) -> void:
    clock_speed = clampi(idx, GameClock.PAUSE, GameClock.WEEK)
    if clock_speed != GameClock.PAUSE:
        clock_resume_speed = clock_speed
        if live_quarter_confirmation_pending:
            _cancel_live_quarter_confirmation()
    _clock_refresh_hud()

## The clock waits while you talk, negotiate or confirm a skip.
func _clock_can_run() -> bool:
    if is_instance_valid(story_window) and story_window.visible:
        return false
    if campaign_complete or live_quarter_confirmation_pending or _negotiation_is_active():
        return false
    if tutorial_talking() or franchise_open():
        return false
    if is_instance_valid(dialog_panel) and dialog_panel.visible:
        return false
    return true

## The next settlement boundary after settled time.
func _clock_next_boundary() -> float:
    var b := GameClock.next_midnight(elapsed_campaign_days)
    var nxt := _rgn_days_to_next_event()
    if nxt > 0.0:
        b = minf(b, elapsed_campaign_days + maxf(nxt, 1.0 / 1440.0))
    return minf(b, float(campaign_years) * DAYS_PER_YEAR)

## Advance the clock by real seconds; settle every boundary crossed.
func clock_advance(real_seconds: float) -> void:
    if clock_speed == GameClock.PAUSE or not _clock_can_run():
        return
    var target := clock_now() + GameClock.advance(clock_speed, real_seconds)
    target = _clock_halving_guard(target)
    var guard := 0
    while guard < 16 and not campaign_complete:
        guard += 1
        var b := _clock_next_boundary()
        if target < b - 1e-9:
            break
        player["clock_day"] = b
        settle_days(b - elapsed_campaign_days)
        if clock_speed == GameClock.PAUSE:
            target = clock_now()
            break
    # Never build a backlog: a slow frame loses time instead of catching up.
    player["clock_day"] = maxf(elapsed_campaign_days, minf(target, _clock_next_boundary()))

## Halving night: slow to an hour a second the day before, then to LIVE for
## the last 12 blocks so the countdown plays out block by block.
func _clock_halving_guard(target: float) -> float:
    var nh := rgn_next_halving_day()
    if nh < 0.0:
        return target
    var stage := int(player.get("clock_halving_stage", 0))
    if int(player.get("clock_halving_for", -1)) != int(nh):
        player["clock_halving_for"] = int(nh)
        stage = 0
    if stage < 1 and clock_speed > GameClock.HOUR and target >= nh - 1.0:
        stage = 1
        clock_speed = GameClock.HOUR
        _clock_alert("HALVING TOMORROW: slowing to an hour a second.", "notify")
        target = minf(target, nh - 1.0)
    if stage < 2 and clock_speed > GameClock.LIVE and target >= nh - 2.0 / 24.0:
        stage = 2
        clock_speed = GameClock.LIVE
        _clock_alert("HALVING IN 12 BLOCKS: live speed, a block every 10 seconds.", "notify")
        target = minf(target, nh - 2.0 / 24.0)
    player["clock_halving_stage"] = stage
    return target

## Pause (or just notify) on events that need a decision.
func _clock_alert(text: String, mode: String) -> void:
    _rgn_toast(text)
    if mode == "pause" and clock_speed != GameClock.PAUSE:
        clock_speed = GameClock.PAUSE
        _clock_refresh_hud()

func _clock_after_settle() -> void:
    # Keep the saved clock in step with settled time (a skip moves it).
    clock_now()
    # Today's running total and the runway watch use one day's projection.
    var p := _scaled_financial_preview(1.0)
    clock_day_rate = float(p["profit"])
    clock_day_costs = float(p["power_cost"]) + float(p["ops_cost"]) + float(p["debt_cost"])
    clock_rate_day = elapsed_campaign_days
    var cash := float(player.get("cash", 0.0))
    if clock_day_costs > 0.0 and cash < clock_day_costs * 30.0 and clock_day_rate < 0.0:
        if not clock_low_cash_warned:
            clock_low_cash_warned = true
            _clock_alert("LOW RUNWAY: under 30 days of costs in cash and losing %s a day." % _rgn_money(-clock_day_rate), "pause")
    elif cash > clock_day_costs * 60.0:
        clock_low_cash_warned = false

func _clock_process(delta: float) -> void:
    if not run_ready:
        return
    clock_advance(delta)
    clock_ui_timer -= delta
    if clock_ui_timer <= 0.0:
        clock_ui_timer = 0.1
        _clock_refresh_hud()

# -- hours inside a day ----------------------------------------------------------

func clock_policy() -> String:
    return String(player.get("run_policy", "always"))

func clock_cycle_policy() -> void:
    var i := Intraday.POLICIES.find(clock_policy())
    player["run_policy"] = Intraday.POLICIES[(i + 1) % Intraday.POLICIES.size()]
    _rgn_toast("Fleet runs: %s" % Intraday.POLICY_NAMES[clock_policy()])
    _clock_refresh_hud()

func _intraday_air_share() -> float:
    var air := 0
    var total := 0
    for raw in player.get("asic_lots", []):
        var lot: Dictionary = raw
        total += int(lot["count"])
        if String(lot.get("cooling", "air")) == "air":
            air += int(lot["count"])
    return 1.0 if total == 0 else float(air) / float(total)

func _intraday_ctx(breakeven: float) -> Dictionary:
    return {"policy": clock_policy(), "breakeven": breakeven, "cooling_level": int(player.get("cooling_level", 0)),
        "air_share": _intraday_air_share(), "heat_bonus": _econ_effect("heat", 0.0),
        "windows": player.get("econ_curtail", []), "dr_enrolled": rgn_dr_enrolled, "flat": rgn_fixed_price > 0.0}

## Shape a settlement chunk by its hours: run policy, the price curve,
## curtailment calls and afternoon heat.
func _intraday_apply(p: Dictionary, days: float) -> void:
    if days <= 0.0 or not p.has("mined_btc"):
        return
    var power := float(p["power_cost"])
    var revenue_value := float(p["mined_btc"]) * btc_price
    var breakeven := revenue_value / power if power > 0.0 else 99.0
    night_breakeven = breakeven
    var f := Intraday.window(elapsed_campaign_days, days, _intraday_ctx(breakeven))
    var h := float(f["hash"])
    var rev_before := float(p["mining_revenue"])
    for key in ["mined_btc", "held_btc", "sold_btc", "mining_revenue"]:
        if p.has(key):
            p[key] = float(p[key]) * h
    var power_after := power * float(f["power"])
    p["power_cost"] = power_after
    p["profit"] = float(p["profit"]) + (float(p["mining_revenue"]) - rev_before) - (power_after - power)
    p["intraday"] = f

# -- the living economy ----------------------------------------------------------

func _econ_active() -> Array:
    return player.get("econ_events", [])

func _econ_effect(key: String, neutral: float = 1.0) -> float:
    return WorldEvents.effect(_econ_active(), key, neutral)

func _econ_roll() -> float:
    return econ_roll_override if econ_roll_override >= 0.0 else randf()

## Energy crises lift market power; a fixed contract shields you from them.
## A carbon fee is a tax on every bill.
func _effective_power_cost() -> float:
    var base: float = super._effective_power_cost()
    var m := _econ_effect("power_all")
    if rgn_fixed_price <= 0.0:
        m *= _econ_effect("power_market")
    return base * m

func _econ_rival_power(rival: Dictionary) -> float:
    var fixed: Dictionary = rival.get("power_fixed", {})
    if not fixed.is_empty() and elapsed_campaign_days < float(fixed.get("until", 0.0)):
        return float(fixed["price"]) * _econ_effect("power_all")
    return _asic_rival_power()

func _econ_region_name(region_id: String) -> String:
    return String(RGN_REGIONS.region(region_id).get("name", region_id.to_upper()))

## Events end and start as time settles; curtailment calls are announced
## for the coming day.
func _econ_after_settle(days: float) -> void:
    var active: Array = _econ_active().duplicate(true)
    var still: Array = []
    for raw in active:
        var e: Dictionary = raw
        if elapsed_campaign_days >= float(e["end"]):
            var fx: Dictionary = WorldEvents.find(String(e["id"])).get("effects", {})
            if fx.has("fees"):
                average_fees_btc = average_fees_btc / float(e.get("fee_mult", fx["fees"]))
            _rgn_news("%s is over." % String(WorldEvents.find(String(e["id"]))["name"]))
        else:
            still.append(e)
    var started := WorldEvents.roll_starts(elapsed_campaign_days, days * _diff_mult("events"), still, _econ_roll)
    for raw in started:
        var e: Dictionary = raw
        var def := WorldEvents.find(String(e["id"]))
        var fx: Dictionary = def["effects"]
        var text := String(def["news"])
        if fx.has("fees"):
            # A frenzy lifts fees to at most 0.85 BTC a block (the ceiling
            # ordinary fees already have); remember the
            # multiplier actually applied so the end undoes it exactly.
            var mult := clampf(0.85 / maxf(average_fees_btc, 0.001), 1.0, float(fx["fees"]))
            e["fee_mult"] = mult
            average_fees_btc *= mult
        if fx.has("rate"):
            federal_rate = clampf(federal_rate + float(fx["rate"]), 0.005, 0.12)
        if fx.has("moratorium"):
            var regions: Array = []
            for i in range(RGN_REGIONS.site_count()):
                var r := String(RGN_REGIONS.site_def(i).get("region", ""))
                if r != "" and not regions.has(r):
                    regions.append(r)
            e["region"] = regions[int(_econ_roll() * regions.size()) % regions.size()] if not regions.is_empty() else "west"
            text = text % _econ_region_name(String(e["region"]))
        e["until_text"] = rgn_date_text(float(e["end"]))
        still.append(e)
        _v193_post(text)
        _rgn_news("%s (until %s)" % [text, String(e["until_text"])])
        _clock_alert("%s, until %s." % [text, String(e["until_text"])], String(def["alert"]))
    player["econ_events"] = still
    # Curtailment calls: drop finished windows, announce the next day's.
    var windows: Array = []
    for raw in player.get("econ_curtail", []):
        if float((raw as Dictionary)["end"]) > elapsed_campaign_days:
            windows.append(raw)
    var rolled := float(player.get("econ_curtail_rolled", -1.0))
    if days <= 3.0 and floorf(elapsed_campaign_days) > rolled:
        player["econ_curtail_rolled"] = floorf(elapsed_campaign_days)
        for w in WorldEvents.roll_curtailment(floorf(elapsed_campaign_days), 1.0, _econ_effect("curtail"), _econ_roll):
            windows.append(w)
            var off := "your fleet switches off (demand response)" if rgn_dr_enrolled else "power costs 3x unless your fleet stops"
            _clock_alert("GRID CALL: curtailment %s 17:00-20:00; %s." % [rgn_date_text(float(w["start"])), off], "notify")
    player["econ_curtail"] = windows
    # Rival builds fill the interconnection queue; it clears over months.
    player["grid_queue_mw"] = float(player.get("grid_queue_mw", 0.0)) * pow(0.9, days / 30.0)

func _econ_moratorium_on(site_idx: int) -> Dictionary:
    var region := String(RGN_REGIONS.site_def(site_idx).get("region", ""))
    for raw in _econ_active():
        var e: Dictionary = raw
        if String(e["id"]) == "moratorium" and String(e.get("region", "")) == region:
            return e
    return {}

func rgn_build_module(i: int, tier: int, style: String) -> String:
    var m := _econ_moratorium_on(i)
    if not m.is_empty():
        return "Moratorium: %s allows no new mining loads until %s." % [_econ_region_name(String(m["region"])), String(m.get("until_text", ""))]
    return super.rgn_build_module(i, tier, style)

## Rivals' new megawatts queue ahead of yours at the utility: substations
## cost more and take longer while the queue is long.
func rgn_grid_queue_factor() -> float:
    return clampf(1.0 + float(player.get("grid_queue_mw", 0.0)) / 200.0, 1.0, 1.5)

func rgn_order_grid(i: int) -> String:
    var cash_before := float(player["cash"])
    var orders_before := rgn_orders.size()
    var msg := super.rgn_order_grid(i)
    if rgn_orders.size() <= orders_before:
        return msg
    var f := rgn_grid_queue_factor()
    if f <= 1.001:
        return msg
    var paid := cash_before - float(player["cash"])
    var extra := paid * (f - 1.0)
    player["cash"] = float(player["cash"]) - extra
    var order: Dictionary = rgn_orders.back()
    var delay := roundf((f - 1.0) * 120.0)
    order["days_left"] = float(order["days_left"]) + delay
    _refresh_ui()
    return msg + "\nGRID QUEUE: rivals added %s this year; +%s and %d more days." % [RGN_SITES.format_mw(float(player.get("grid_queue_mw", 0.0))), _rgn_money(extra), int(delay)]

## Rival-owned land: claiming or leasing it means buying it from them first.
## The first press quotes, the second pays.
func _econ_site_owner(i: int) -> int:
    var owner := int((rgn_sites[i] as Dictionary).get("rival_owner", -1))
    if owner < 0 or owner >= rivals.size() or bool(rivals[owner].get("merged", false)):
        return -1
    return owner

func rgn_site_buyout_price(i: int) -> float:
    var owner := _econ_site_owner(i)
    if owner < 0:
        return 0.0
    var mem := _founder_memory(rivals[owner])
    var premium := 0.0 if bool(mem.get("ally", false)) else 0.6 * (1.0 + float(mem.get("grudge", 0.0)) / 100.0)
    return rgn_claim_cost(i) * premium

func _econ_buy_site_from_rival(i: int) -> String:
    var owner := _econ_site_owner(i)
    if owner < 0:
        return ""
    var rival: Dictionary = rivals[owner]
    var price := rgn_site_buyout_price(i)
    if int(player.get("econ_site_quote", -1)) != i:
        player["econ_site_quote"] = i
        return "%s owns %s. %s will sell for %s on top of the usual cost. Press again to buy." % [
            String(rival["name"]), _rgn_site_name(i), String(_founder(rival)["name"]), _rgn_money(price)]
    if float(player["cash"]) < price + rgn_claim_cost(i):
        return "Need %s to buy %s from %s." % [_rgn_money(price + rgn_claim_cost(i)), _rgn_site_name(i), String(rival["name"])]
    player["cash"] = float(player["cash"]) - price
    rival["cash"] = float(rival.get("cash", 0.0)) + price + rgn_claim_cost(i) * 0.5
    (rgn_sites[i] as Dictionary).erase("rival_owner")
    player["econ_site_quote"] = -1
    _founder_note(rival, "Sold you %s" % _rgn_site_name(i))
    _v193_post("%s sells %s to %s" % [String(rival["name"]), _rgn_site_name(i), String(player.get("name", "a rival"))])
    return ""

func rgn_claim_site(i: int) -> String:
    var blocked := _econ_buy_site_from_rival(i)
    if blocked != "":
        return blocked
    return super.rgn_claim_site(i)

func rgn_lease_site(i: int) -> String:
    var blocked := _econ_buy_site_from_rival(i)
    if blocked != "":
        return blocked
    return super.rgn_lease_site(i)

## Each month rivals compete for land, lock power contracts, and strong ones
## take over weak ones.
func _econ_rivals_month() -> void:
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if not _founder_active(rival):
            continue
        var band := String(_v193_rival_position(rival)["band"])
        var kind := _founder_kind(rival)
        # Power contracts: cautious founders hedge more often.
        var fixed: Dictionary = rival.get("power_fixed", {})
        if fixed.is_empty() or elapsed_campaign_days >= float(fixed.get("until", 0.0)):
            var hedge := 0.15 if kind in ["engineer", "old_money"] else 0.05
            if _econ_roll() < hedge:
                var price := _asic_rival_power() / maxf(0.01, _econ_effect("power_all")) * 0.92
                var years := 2 + int(_econ_roll() * 2.0)
                rival["power_fixed"] = {"price": price, "until": elapsed_campaign_days + float(years) * DAYS_PER_YEAR}
                _v193_post("%s locks %d-year power at $%.3f/kWh" % [String(rival["name"]), years, price])
        # Land: strong companies claim open sites before you do.
        if band in ["STABLE", "STRONG", "DOMINANT"] and _econ_roll() < 0.04:
            var open: Array = []
            for s in range(rgn_sites.size()):
                var site: Dictionary = rgn_sites[s]
                if not bool(site.get("claimed", false)) and int(site.get("rival_owner", -1)) < 0:
                    open.append(s)
            if not open.is_empty():
                var pick: int = open[int(_econ_roll() * open.size()) % open.size()]
                var cost := rgn_claim_cost(pick)
                if float(rival.get("cash", 0.0)) > cost * 2.0:
                    rival["cash"] = float(rival["cash"]) - cost
                    (rgn_sites[pick] as Dictionary)["rival_owner"] = i
                    _v193_post("%s claims %s" % [String(rival["name"]), _rgn_site_name(pick)])
                    _rgn_news("%s claimed %s; buying it now goes through them." % [String(rival["name"]), _rgn_site_name(pick)])
        # Hostile takeovers.
        if band in ["STRONG", "DOMINANT"]:
            _econ_try_takeover(i)

func _econ_try_takeover(buyer_idx: int) -> void:
    var buyer: Dictionary = rivals[buyer_idx]
    for t in range(rivals.size()):
        if t == buyer_idx:
            continue
        var target: Dictionary = rivals[t]
        if bool(target.get("merged", false)):
            continue
        if not bool(target.get("receivership", false)) and String(_v193_rival_position(target)["band"]) != "DISTRESSED":
            continue
        var price := _v193_rival_sale_price(target)
        if float(buyer.get("cash", 0.0)) < price * 1.2 or _econ_roll() >= 0.25:
            continue
        rgn_rival_takeover(buyer_idx, t)
        return

## One rival swallows another: fleet, power, land and cash, at the fire-sale
## price. The target's founder cashes out and comes back later.
func rgn_rival_takeover(buyer_idx: int, target_idx: int) -> void:
    var buyer: Dictionary = rivals[buyer_idx]
    var target: Dictionary = rivals[target_idx]
    var price := _v193_rival_sale_price(target)
    _stock_cash_out(target_idx, price, String(buyer["name"]))
    _asic_rival_sync(buyer)
    _asic_rival_sync(target)
    buyer["cash"] = float(buyer["cash"]) - price + float(target.get("cash", 0.0))
    buyer["debt"] = float(buyer.get("debt", 0.0)) + float(target.get("debt", 0.0))
    buyer["sats"] = float(buyer.get("sats", 0.0)) + float(target.get("sats", 0.0))
    buyer["mw"] = float(buyer.get("mw", 0.0)) + float(target.get("mw", 0.0))
    buyer["acres"] = float(buyer.get("acres", 0.0)) + float(target.get("acres", 0.0))
    for raw in target.get("asic_lots", []):
        var lot: Dictionary = raw
        _asic_add(buyer["asic_lots"], lot, int(lot["count"]))
    buyer["machines"] = int(buyer.get("machines", 0)) + int(target.get("machines", 0))
    for s in range(rgn_sites.size()):
        if int((rgn_sites[s] as Dictionary).get("rival_owner", -1)) == target_idx:
            (rgn_sites[s] as Dictionary)["rival_owner"] = buyer_idx
    var was_ally := bool(_founder_memory(target).get("ally", false))
    target["merged"] = true
    target["receivership"] = false
    target["acquired_by"] = buyer_idx
    _founder_note(target, "Taken over by %s" % String(buyer["name"]))
    var returns: Array = player.get("founder_returns", [])
    returns.append({"idx": target_idx, "day": elapsed_campaign_days + FOUNDER_RETURN_DAYS, "cash": maxf(250000.0, price * 0.3), "grudge": false})
    player["founder_returns"] = returns
    var text := "HOSTILE TAKEOVER: %s swallows %s for %s" % [String(buyer["name"]), String(target["name"]), _v193_short(price)]
    _v193_post(text)
    _rgn_news("%s. %s" % [text, _founder_says(buyer, "dominant")])
    if was_ally:
        _rgn_news("You lost an ally: %s is gone." % _founder_tag(target))
    _clock_alert(text + ("; you lost an ally." if was_ally else "."), "pause")
    _brand_after_takeover(buyer_idx, target_idx)

# -- the clock on screen ------------------------------------------------------------

func _clock_build_hud() -> void:
    clock_layer = CanvasLayer.new()
    clock_layer.layer = 26
    clock_layer.name = "CampaignClock"
    add_child(clock_layer)
    clock_panel = Panel.new()
    clock_panel.position = Vector2(1040.0, 48.0)
    clock_panel.size = Vector2(370.0, 128.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.03, 0.07, 0.09, 0.9)
    style.border_color = Color("3ad6ff")
    style.set_border_width_all(1)
    style.set_corner_radius_all(8)
    clock_panel.add_theme_stylebox_override("panel", style)
    clock_layer.add_child(clock_panel)
    clock_time_label = Label.new()
    clock_time_label.position = Vector2(10.0, 3.0)
    clock_time_label.size = Vector2(350.0, 20.0)
    clock_time_label.add_theme_font_size_override("font_size", 14)
    clock_time_label.add_theme_color_override("font_color", Color("ffffff"))
    clock_panel.add_child(clock_time_label)
    for i in range(GameClock.SPEEDS.size()):
        var b := Button.new()
        b.text = String(GameClock.speed(i)["label"])
        b.position = Vector2(10.0 + 50.0 * i, 25.0)
        b.size = Vector2(46.0, 24.0)
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_size_override("font_size", 11)
        b.tooltip_text = "%s  (P pause/play, < slower, > faster)" % String(GameClock.speed(i)["name"])
        b.pressed.connect(clock_set_speed.bind(i))
        clock_panel.add_child(b)
        clock_speed_buttons.append(b)
    clock_policy_button = Button.new()
    clock_policy_button.position = Vector2(262.0, 25.0)
    clock_policy_button.size = Vector2(98.0, 24.0)
    clock_policy_button.focus_mode = Control.FOCUS_NONE
    clock_policy_button.add_theme_font_size_override("font_size", 10)
    clock_policy_button.tooltip_text = "Which hours the fleet mines: always, skip the 4-9 pm price peak, or only hours that pay."
    clock_policy_button.pressed.connect(clock_cycle_policy)
    clock_panel.add_child(clock_policy_button)
    clock_info_label = Label.new()
    clock_info_label.position = Vector2(10.0, 60.0)
    clock_info_label.size = Vector2(350.0, 65.0)
    clock_info_label.add_theme_font_size_override("font_size", 11)
    clock_info_label.add_theme_color_override("font_color", Color("dffaff"))
    clock_panel.add_child(clock_info_label)
    clock_modulate = CanvasModulate.new()
    clock_modulate.name = "DayNight"
    add_child(clock_modulate)
    night_lights = NightLights.new()
    add_child(night_lights)

func _clock_refresh_hud() -> void:
    if not is_inside_tree() or not run_ready:
        return
    if clock_layer == null:
        _clock_build_hud()
    # The whole-map overview proof frames the map only.
    clock_layer.visible = not bool(get_meta("hashrace_whole_map_capture_camera", false))
    var t := clock_now()
    var hour := int(GameClock.hour_of(t))
    clock_time_label.text = "%s %s  •  %s  •  %s" % [GameClock.weekday(t), GameClock.clock_text(t), rgn_date_text(t), String(GameClock.speed(clock_speed)["name"])]
    for i in range(clock_speed_buttons.size()):
        (clock_speed_buttons[i] as Button).modulate = Color("64ff8c") if i == clock_speed else Color(1, 1, 1)
    var short := {"always": "RUN: ALWAYS", "skip_peak": "RUN: SKIP PEAK", "smart": "RUN: SMART"}
    clock_policy_button.text = String(short.get(clock_policy(), "RUN"))
    var share := 0.0
    if network_hashrate_th > 0.0:
        share = _hashrate_th() / network_hashrate_th * (block_subsidy_btc + average_fees_btc)
    var next_block := GameClock.seconds_to_block(t, clock_speed)
    var block_line := "BLOCK %s  •  %s  •  you +%s BTC/block" % [_rgn_group(rgn_block_height(t)),
        ("next in %ds" % int(ceil(next_block))) if next_block < 3600.0 else "paused", _rgn_btc_text(share)]
    var cm := Intraday.curtail_mult(t, player.get("econ_curtail", []))
    var price_now := Intraday.price(hour) * cm
    var tag := "GRID CALL" if cm > 1.0 else ("PEAK" if Intraday.is_peak(hour) else "")
    var temp := Intraday.temperature(t, GameClock.hour_of(t), _econ_effect("heat", 0.0))
    var power_line := "POWER $%.3f/kWh %s  •  %s  •  SUN %d%%  WIND %d%%" % [
        _effective_power_cost() * (1.0 if rgn_fixed_price > 0.0 else price_now), tag, UNITS.temperature(temp),
        int(round(Intraday.solar(GameClock.hour_of(t)) * 100.0)), int(round(Intraday.wind(GameClock.hour_of(t)) / 1.25 * 100.0))]
    var today := clock_day_rate * maxf(0.0, t - elapsed_campaign_days)
    var names: Array = []
    for raw in _econ_active():
        names.append(String(WorldEvents.find(String((raw as Dictionary)["id"]))["name"]))
    var nh := rgn_next_halving_day()
    var halving := ""
    if nh >= 0.0 and nh - t < 1.0:
        halving = "  •  HALVING IN %d BLOCKS" % GameClock.blocks_between(t, nh)
    clock_info_label.text = "%s\n%s\nTODAY %s%s%s" % [block_line, power_line, ("+" if today >= 0.0 else "-") + _rgn_money(absf(today)),
        halving, ("  •  " + ", ".join(PackedStringArray(names))) if not names.is_empty() else ""]
    if is_instance_valid(rgn_calendar_label) and t > elapsed_campaign_days:
        var lines := rgn_calendar_label.text.split("\n")
        if lines.size() > 0:
            lines[0] = "%s  •  BLOCK %s" % [rgn_date_text(t), _rgn_group(rgn_block_height(t))]
            rgn_calendar_label.text = "\n".join(lines)
    if is_instance_valid(clock_modulate):
        var tint := GameClock.light(t, clock_speed if clock_speed != GameClock.PAUSE else clock_resume_speed)
        clock_modulate.color = tint
        # The terrain shader is unshaded, so it takes the tint as modulate.
        if is_instance_valid(campus_terrain_layer):
            campus_terrain_layer.modulate = tint
    _night_refresh(t)

## Deliveries, builds and contracts settle at their own moment under the
## clock; announce each with the time it happened.
func _rgn_advance(days: float) -> Array:
    var notes: Array = super._rgn_advance(days)
    if not franchise.is_empty():
        _fr_sync_facility()
    if clock_quiet:
        for n in notes:
            _rgn_toast("%s  %s" % [GameClock.clock_text(elapsed_campaign_days), String(n)])
    return notes

# -- electric light after dark -------------------------------------------------
# Street lamps, lit windows, signs, neon, equipment status lights and the
# mining racks shine at night. The lit rooms and signs are painted pictures
# laid over each building (scripts/facility_night.gd), with the night tint
# undone; the haze around them is additive and unshaded
# (scripts/night_lights.gd), so it stays bright while the CanvasModulate
# darkens everything else. Only things with power light up: a rival in
# receivership or taken over goes dark, and the racks behind the HQ's ground
# floor windows switch off when the run policy or a grid call stops the fleet.

const NIGHT_LAMP_HEAD := Vector2(7.0, -55.0)
const NIGHT_LAMP := Color(1.0, 0.86, 0.55, 1.0)
const NIGHT_RACK := Color(0.30, 1.0, 0.55, 0.85)
const NIGHT_BUILDINGS := ["hq", "rival", "partner", "machines", "power", "bank", "land"]
## The command hut on the player's campus is not an entity; it is lit under
## this number.
const NIGHT_HUT := -2
const NIGHT_CAMPUS := {
    "container": preload("res://art/buildings/c01_mining_container_night.png"),
    "hall": preload("res://art/buildings/modular_mining_hall_night.png"),
    "battery": preload("res://art/energy/battery_storage_night.png"),
    "solar": preload("res://art/energy/solar_array_overview_night.png"),
}
const NIGHT_POWERED_PROPS := {
    "ats": Color(0.35, 1.0, 0.5), "cooling_unit": Color(0.4, 0.85, 1.0), "electrical_unit": Color(1.0, 0.75, 0.3),
    "energy_unit": Color(0.35, 1.0, 0.5), "harmonic_filter": Color(0.4, 0.85, 1.0), "load_bank": Color(1.0, 0.45, 0.3),
    "mv_equipment": Color(1.0, 0.75, 0.3), "mv_termination": Color(1.0, 0.75, 0.3), "diagnostic_station": Color(0.4, 0.85, 1.0),
    "weather_station": Color(1.0, 0.35, 0.3), "power_service": Color(0.35, 1.0, 0.5), "cooling_service": Color(0.4, 0.85, 1.0),
    "security_firewall": Color(1.0, 0.35, 0.3), "cctv": Color(1.0, 0.3, 0.3), "statcom": Color(0.35, 1.0, 0.5),
    "fiber_pedestal": Color(0.4, 0.85, 1.0), "gate_control": Color(1.0, 0.9, 0.7), "telecom": Color(1.0, 0.35, 0.3),
    "compressed_air": Color(0.35, 1.0, 0.5),
}

var night_lights: Node2D
var night_breakeven := 99.0
var night_level := -1.0
var night_hour := -1
var night_racks_on := true
var night_campus_at := Vector2.ZERO
var night_tint := Color.WHITE
var facility_night := FacilityNight.new()

func _night_level(t: float) -> float:
    return GameClock.night(t, clock_speed if clock_speed != GameClock.PAUSE else clock_resume_speed)

## Is the fleet hashing at this moment? Follows the run policy and grid calls.
func night_fleet_running(t: float) -> bool:
    if _hashrate_th() <= 0.0:
        return false
    var hour := int(GameClock.hour_of(t))
    var cm := Intraday.curtail_mult(t, player.get("econ_curtail", []))
    return Intraday.runs(clock_policy(), hour, Intraday.price(hour) * cm, night_breakeven, cm > 1.0, rgn_dr_enrolled)

func _night_refresh(t: float) -> void:
    if not is_instance_valid(night_lights):
        return
    var level := _night_level(t)
    var hour := int(GameClock.hour_of(t))
    var racks := night_fleet_running(t)
    # Dusk goes on after the lights are up. What is drawn with the tint undone
    # has to follow it.
    var tint := clock_modulate.color
    if absf(tint.r - night_tint.r) + absf(tint.g - night_tint.g) + absf(tint.b - night_tint.b) > 0.01:
        night_tint = tint
        queue_redraw()
        if is_instance_valid(franchise_hq):
            franchise_hq.queue_redraw()
    # A mining hall stands in a different place than the container it replaces.
    var campus: Vector2 = get_meta("hashrace_v157_container_pos", Vector2.ZERO)
    if absf(level - night_level) < 0.01 and hour == night_hour and racks == night_racks_on and campus == night_campus_at:
        return
    night_campus_at = campus
    night_level = level
    night_hour = hour
    night_racks_on = racks
    if is_instance_valid(franchise_hq):
        franchise_hq.queue_redraw()
    queue_redraw()
    if is_instance_valid(city_grounds):
        city_grounds.call("set_lamps", night_bright(Color(1.0, 1.0, 1.0, level)))
    night_lights.call("set_lights", night_light_points(t) if level > 0.0 else [], level)
    set_meta("hashrace_night_level", level)
    set_meta("hashrace_night_light_count", (night_lights.get("lights") as Array).size())

func night_light_points(t: float) -> Array:
    var out: Array = []
    var hour := int(GameClock.hour_of(t))
    # Street lamps: a bright head and a pool of light on the pavement.
    for tree in campus_trees:
        if int(tree["kind"]) != CampusScenery.KIND_LAMP:
            continue
        var base: Vector2 = tree["base"]
        out.append({"shape": "glow", "pos": base + NIGHT_LAMP_HEAD, "radius": 46.0, "color": NIGHT_LAMP, "kind": "lamp"})
        out.append({"shape": "glow", "pos": base + NIGHT_LAMP_HEAD, "radius": 10.0, "color": Color(1.0, 0.97, 0.85, 1.0), "kind": "lamp_core"})
        out.append({"shape": "pool", "pos": base + Vector2(6.0, 4.0), "size": Vector2(230.0, 112.0), "color": Color(1.0, 0.80, 0.48, 0.92), "kind": "lamp_pool"})
    _night_light_rooms(hour)
    for i in range(entities.size()):
        _night_building(i, out)
    _night_campus(out)
    _night_equipment(out)
    _night_props(out)
    return out

func _night_building_dark(e: Dictionary) -> bool:
    if String(e.get("kind", "")) != "rival":
        return false
    var r: Dictionary = rivals[int(e.get("rival_idx", 0))]
    return bool(r.get("merged", false)) or int(r.get("acquired_by", -1)) >= 0

## The power company is drawn as a solar tracker (world_v163.gd), not a house.
func _night_is_solar(kind: String) -> bool:
    return kind == "power" and V161Solar.valid_texture(v163_solar_texture)

## The lamp on a solar tracker's mast and its light on the ground.
func _night_solar(dest: Rect2, out: Array) -> void:
    out.append({"shape": "glow", "pos": dest.position + dest.size * Vector2(0.465, 0.27), "radius": 26.0, "color": Color(1.0, 0.62, 0.22, 0.85), "kind": "mast"})
    out.append({"shape": "pool", "pos": dest.position + dest.size * Vector2(0.48, 0.86), "size": Vector2(dest.size.x * 1.5, 80.0), "color": Color(1.0, 0.72, 0.38, 0.50), "kind": "campus_pool"})

## Which rooms are lit in every building at this hour.
func _night_light_rooms(hour: int) -> void:
    var buildings: Array = []
    for i in range(entities.size()):
        var e: Dictionary = entities[i]
        var kind := String(e.get("kind", ""))
        if not kind in NIGHT_BUILDINGS or _night_building_dark(e) or _night_is_solar(kind):
            continue
        # Mining companies run all night; shops and offices thin out after 22:00.
        var share := 0.85
        if not kind in ["hq", "rival"]:
            share = 0.7 if hour >= 18 and hour < 22 else 0.25
        var pos := Vector2(e.get("pos", Vector2.ZERO))
        buildings.append({"idx": i, "frame": FacilityNight.frame_of(e), "share": share, "seed": int(pos.x * 7.0 + pos.y * 13.0),
            "racks": kind != "hq" or night_racks_on})
    buildings.append({"idx": NIGHT_HUT, "frame": FacilityBuildingSheet.FRAME_COMMAND_CENTER, "share": 0.85, "seed": 77, "racks": night_racks_on})
    @warning_ignore("integer_division")
    facility_night.rebuild(buildings, hour / 3)

## The night tint, undone: a colour drawn into the world that keeps its full
## strength after dark.
func night_bright(color: Color) -> Color:
    if night_level <= 0.0 or not is_instance_valid(clock_modulate):
        return color
    var tint := clock_modulate.color
    return Color(color.r / tint.r, color.g / tint.g, color.b / tint.b, color.a)

func _draw_facility_night(entity: Dictionary, idx: int, dest: Rect2, accent: Color) -> void:
    if night_level <= 0.0 or not facility_night.has(idx) or _night_building_dark(entity):
        return
    facility_night.draw(self, idx, dest, night_bright(Color(1.0, 1.0, 1.0, night_level)))
    if String(entity.get("kind", "")) != "rival":
        return
    # The rival's band is a neon tube in its own colour: a pale core, and
    # light on the wall above and below.
    var unit := dest.size / Vector2(FacilityBuildingSheet.FRAME_SIZE)
    var tube := night_bright(accent)
    for raw in FacilityNight.rival_bands(FacilityNight.frame_of(entity)):
        var r: Rect2 = raw
        for spread in [2.0, 1.0]:
            _v159_paint_frame_rect(dest, unit, r.grow_individual(0.0, spread, 0.0, spread), Color(tube.r, tube.g, tube.b, 0.22 * night_level))
        _v159_paint_frame_rect(dest, unit, r, Color(tube.r, tube.g, tube.b, night_level))
        var core := night_bright(accent.lerp(Color.WHITE, 0.55))
        _v159_paint_frame_rect(dest, unit, Rect2(r.position, Vector2(r.size.x, 1.0)), Color(core.r, core.g, core.b, night_level))

## The player's machines: lit while the fleet hashes, dark while it stands
## still. Power equipment keeps its lamps on either way.
func _draw_campus_night(id: String, dest: Rect2, source: Rect2, accent: Color) -> void:
    if night_level <= 0.0:
        return
    var full := night_bright(Color(1.0, 1.0, 1.0, night_level))
    if id == "container":
        var strip := night_bright(accent)
        draw_rect(Rect2(Vector2(dest.position.x + 8.0, dest.end.y - 8.0), Vector2(maxf(12.0, dest.size.x - 16.0), 5.0)), Color(strip.r, strip.g, strip.b, night_level), true)
    if id in ["container", "hall"] and not night_racks_on:
        return
    var tex: Texture2D = NIGHT_CAMPUS[id]
    if source.has_area():
        draw_texture_rect_region(tex, dest, source, full)
    else:
        draw_texture_rect(tex, dest, false, full)

## Haze and spill for the player's campus: container or hall, and command hut.
func _night_campus(out: Array) -> void:
    if v161_solar_drawn:
        _night_solar(v161_solar_rect, out)
    if has_meta("hashrace_v157_container_pos"):
        var at: Vector2 = get_meta("hashrace_v157_container_pos")
        var size_value := _v128_container_size(_v114_capacity_mw_for_site(_player_hq_center()))
        var hall := infrastructure_inventory.deployed_quantity(ModularMiningHall.ITEM_ID) > 0 and ModularMiningHall.atlas() != null
        var accent: Color = Color("ff8a2c") if hall else COMPANY_ACCENTS[company_idx]
        out.append({"shape": "pool", "pos": at + Vector2(0.0, size_value.y * 0.45), "size": Vector2(size_value.x * 1.5, 84.0), "color": Color(accent.r, accent.g, accent.b, 0.6), "kind": "campus_pool"})
        if night_racks_on and not hall:
            var dest := Rect2(at - size_value * Vector2(0.5, 0.55), size_value)
            out.append({"shape": "halo", "pos": dest.position + dest.size * Vector2(0.18, 0.51), "size": dest.size * Vector2(0.62, 1.05), "color": Color(0.25, 0.85, 1.0, 0.34), "kind": "rack"})
    if has_meta("hashrace_v157_command_pos"):
        var dest := _command_hut_dest(get_meta("hashrace_v157_command_pos"))
        out.append_array(facility_night.glows(NIGHT_HUT, dest, Color.WHITE))
        out.append({"shape": "pool", "pos": Vector2(dest.get_center().x, dest.end.y + 6.0), "size": Vector2(110.0, 40.0), "color": Color(1.0, 0.82, 0.55, 0.6), "kind": "door_pool"})

func _night_building(idx: int, out: Array) -> void:
    var e: Dictionary = entities[idx]
    var kind := String(e.get("kind", ""))
    if not kind in NIGHT_BUILDINGS or _night_building_dark(e):
        return
    if _night_is_solar(kind):
        _night_solar(v163_solar_rect, out)
        return
    var dest := facility_dest(e)
    var unit := dest.size / Vector2(FacilityBuildingSheet.FRAME_SIZE)
    var frame := FacilityNight.frame_of(e)
    var ground_y := Vector2(e.get("pos", Vector2.ZERO)).y + WorldScale.size_for_kind(kind).y * 0.38
    var accent: Color = COMPANY_ACCENTS[int(e.get("profile_idx", company_idx))] if kind == "rival" else Color.WHITE
    out.append_array(facility_night.glows(idx, dest, accent))
    # Light from the open entrance, on the doorstep and down the walk.
    var door := dest.position.x + FacilityNight.door_x(frame) * unit.x
    out.append({"shape": "glow", "pos": Vector2(door, ground_y - 14.0), "radius": 30.0, "color": Color(1.0, 0.80, 0.46, 0.30), "kind": "door"})
    out.append({"shape": "pool", "pos": Vector2(door, ground_y + 12.0), "size": Vector2(130.0, 62.0), "color": Color(1.0, 0.8, 0.5, 0.80), "kind": "door_pool"})
    # The whole lit front brightens the ground before it: green at the HQ
    # while the fleet hashes.
    var span := FacilityNight.span(frame) * unit.x
    var racks := kind == "hq" and night_racks_on
    out.append({"shape": "pool", "pos": Vector2(dest.position.x + (span.x + span.y) * 0.5, ground_y + 6.0), "size": Vector2((span.y - span.x) * 1.35, 88.0),
        "color": Color(NIGHT_RACK.r, NIGHT_RACK.g, NIGHT_RACK.b, 0.55) if racks else Color(1.0, 0.82, 0.55, 0.42), "kind": "rack" if racks else "front_pool"})

## Deployed campus equipment: amber beacons on top, a status light in front.
func _night_equipment(out: Array) -> void:
    var rects: Array = [ai_rack_rect, hydro_loop_rect, substation_rect, backup_rect, kva_transformer_rect,
        fuel_tank_rect, cooler_rect, coal_rect, methane_rect, lpg_rect, geothermal_rect, pumpjack_rect, hydrogen_rect]
    for raw in rects:
        var r: Rect2 = raw
        if r.size.x <= 1.0:
            continue
        out.append({"shape": "glow", "pos": Vector2(r.get_center().x, r.position.y + 6.0), "radius": 9.0, "color": Color(1.0, 0.45, 0.25, 0.9), "kind": "beacon"})
        out.append({"shape": "glow", "pos": Vector2(r.position.x + r.size.x * 0.25, r.end.y - 10.0), "radius": 6.0, "color": NIGHT_RACK, "kind": "status"})
        out.append({"shape": "pool", "pos": Vector2(r.get_center().x, r.end.y + 4.0), "size": Vector2(r.size.x * 0.9, 28.0), "color": Color(0.9, 0.85, 0.7, 0.55), "kind": "equipment_pool"})

## Powered site props (switchgear, telecom, cameras) show small status lights.
func _night_props(out: Array) -> void:
    var props := get_node_or_null("ArchiveSpriteProps")
    if props == null:
        return
    for child in props.get_children():
        var sprite := child as Sprite2D
        if sprite == null or sprite.texture == null:
            continue
        var id := String(sprite.name).trim_prefix("ArchiveProp_").to_snake_case()
        if not NIGHT_POWERED_PROPS.has(id):
            continue
        var h := sprite.texture.get_size().y
        var top := to_local(sprite.global_position) + Vector2(0.0, -h)
        var c: Color = NIGHT_POWERED_PROPS[id]
        out.append({"shape": "glow", "pos": top + Vector2(0.0, h * 0.35), "radius": 8.0, "color": Color(c.r, c.g, c.b, 0.9), "kind": "prop"})

# -- BOLT, the tutorial robot ---------------------------------------------------
# A new campaign started with "Robot tutorial" ticked has BOLT walk up to the
# player and talk them through the game (scripts/tutorial_bot.gd). While it
# talks the clock and walking hold still. Afterwards it parks by the HQ, where
# E replays the tutorial. player["tutorial_done"] keeps a loaded save from
# starting it again.

var tutorial_bot: Node2D
var tutorial_delay := 0.0

func _tutorial_setup() -> void:
    tutorial_bot = TutorialBot.new()
    tutorial_bot.call("setup", self)
    add_child(tutorial_bot)
    tutorial_bot.call("park", tutorial_park_spot())
    var tree := get_tree()
    var wanted := bool(tree.get_meta("hashrace_tutorial", false))
    if tree.has_meta("hashrace_tutorial"):
        tree.remove_meta("hashrace_tutorial")
    if wanted and not bool(player.get("tutorial_done", false)):
        tutorial_bot.set("state", 0)
        tutorial_bot.visible = false
        clock_set_speed(GameClock.PAUSE)
        get_tree().create_timer(0.9).timeout.connect(func() -> void:
            if is_instance_valid(tutorial_bot):
                tutorial_bot.call("start"))

## Beside the HQ entrance, on open ground.
func tutorial_park_spot() -> Vector2:
    var hq := Vector2(entities[0].get("pos", Vector2.ZERO)) if not entities.is_empty() else rep_pos
    for e in entities:
        if String((e as Dictionary).get("kind", "")) == "hq":
            hq = Vector2((e as Dictionary)["pos"])
            break
    var footprint: Vector2 = WorldScale.size_for_kind("hq")
    var want := hq + Vector2(-footprint.x * 0.5 - 30.0, footprint.y * 0.38 + 22.0)
    if grid_nav != null:
        var cell: Vector2i = grid_nav.nearest_open(grid_nav.world_to_cell(want))
        if cell.x >= 0:
            return grid_nav.cell_to_world(cell)
    return want

func tutorial_talking() -> bool:
    return (is_instance_valid(tutorial_bot) and bool(tutorial_bot.call("is_talking"))) or om_talking()

func tutorial_can_start() -> bool:
    return run_ready and not campaign_complete and not live_quarter_confirmation_pending and not _negotiation_is_active() \
        and not (is_instance_valid(dialog_panel) and dialog_panel.visible)

func tutorial_finished(pages_seen: int) -> void:
    player["tutorial_done"] = true
    set_meta("hashrace_tutorial_pages_seen", pages_seen)
    _rgn_toast("BOLT is parked by your HQ. Walk up and press E to talk: advice, deals negotiated for you, or the tutorial again.")

func _walk_input() -> Vector2:
    if tutorial_talking() or franchise_open() or (is_instance_valid(shop_catalog) and shop_catalog.visible) or build_active \
            or (is_instance_valid(leaderboard) and leaderboard.visible) or (is_instance_valid(stock_desk) and stock_desk.visible) \
            or (is_instance_valid(news_desk) and news_desk.visible) or (is_instance_valid(impact_desk) and impact_desk.visible) or (is_instance_valid(om_desk) and om_desk.visible) \
            or (is_instance_valid(fishing_desk) and fishing_desk.visible):
        return Vector2.ZERO
    var steer: Vector2 = super._walk_input()
    if is_instance_valid(fishing) and fishing.active():
        # Seated: the walk keys only get you up (_fishing_process).
        fishing_steer = steer.length() > 0.2
        return Vector2.ZERO
    return steer

# World name plates (buildings, representatives) match the neon UI: black
# pill, neon orange name, neon green rule. See autoloads/neon_ui.gd.
# After dark they stay lit like the signs they are.
func _draw_world_nameplate(anchor: Vector2, text: String, accent: Color, font_size: int = 12, max_width: float = 240.0) -> void:
    var font := ThemeDB.fallback_font
    var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
    var w := minf(ceilf(text_size.x) + 18.0, max_width)
    var h := float(font_size) + 9.0
    var plate := Rect2((anchor - Vector2(w * 0.5, h - 4.0)).round(), Vector2(w, h))
    var bg := Color(0.0, 0.0, 0.0, 0.92)
    draw_rect(Rect2(plate.position + Vector2(1.0, 0.0), plate.size - Vector2(2.0, 0.0)), bg, true)
    draw_rect(Rect2(plate.position + Vector2(0.0, 1.0), plate.size - Vector2(0.0, 2.0)), bg, true)
    draw_rect(Rect2(plate.position + Vector2(2.0, plate.size.y + 1.0), Vector2(plate.size.x - 2.0, 2.0)), Color(0.0, 0.0, 0.0, 0.25), true)
    draw_rect(Rect2(Vector2(plate.position.x + 3.0, plate.end.y - 3.0), Vector2(plate.size.x - 6.0, 2.0)), night_bright(NeonStyle.GREEN), true)
    var baseline := Vector2(plate.position.x, plate.position.y + float(font_size) + 1.0)
    draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, night_bright(NeonStyle.ORANGE))
    # v0.224 A company's logo hangs beside its name.
    var who := logo_owner(text)
    if who != -99:
        var lg := company_logo(who)
        var r := h * 0.95
        var lc := Vector2(plate.position.x - r - 4.0, plate.position.y + h * 0.5)
        draw_circle(lc, r + 2.0, Color(0.0, 0.0, 0.0, 0.92))
        LOGO.draw(self, lc, r * 0.82, int(lg["id"]), night_bright(lg["p"]), night_bright(lg["q"]), text)

# -- Franchise: league statistics, awards and staff development (v0.201) --------
# One integrated loop: staff ratings drive company results, results drive the
# statistics database, statistics decide the annual awards, and awards bring
# prestige that attracts better prospects. Pure logic lives in
# systems/franchise_league.gd and systems/franchise_staff.gd; the panel is
# scripts/franchise_panel.gd. Every company (you and each rival) has a roster,
# a training facility and a season line. Effects are bounded and physical:
# staff never change machine specs or bypass power limits.
const FStaff = preload("res://systems/franchise_staff.gd")
const FLeague = preload("res://systems/franchise_league.gd")
const FranchisePanel = preload("res://scripts/franchise_panel.gd")
const FranchiseHQ = preload("res://scripts/franchise_hq.gd")
const FRANCHISE_VERSION := 1
const FRANCHISE_PROSPECTS := 6
const FRANCHISE_TRAIN_COOLDOWN_DAYS := 60.0
const FRANCHISE_RIVAL_DEBT_RATE := 0.08
var franchise: Dictionary = {}
var franchise_rng := RandomNumberGenerator.new()
var franchise_panel: Node
var franchise_hq: Node2D
var franchise_fx: Dictionary = {}
var franchise_ui_ready := false

func franchise_year() -> int:
    return int(rgn_date_dict(elapsed_campaign_days).get("year", RGN_START_YEAR))

func _fr_rng() -> RandomNumberGenerator:
    return franchise_rng

func _fr_next_id() -> int:
    var id := int(franchise.get("next_id", 1))
    franchise["next_id"] = id + 1
    return id

func _fr_new_company(name: String) -> Dictionary:
    return {"name": name, "staff": [], "facility": 0, "prestige": 0.0, "research_pts": 0.0, "patents": 0,
        "trophies": [], "acc": FLeague.new_acc(), "career": {}, "active": true, "alumni": [], "rnd_pending": 0.0}

## Build the franchise state on first use (new campaign or an older save).
func franchise_ensure() -> void:
    if player.is_empty():
        return
    if not franchise.is_empty() and int(franchise.get("version", 0)) == FRANCHISE_VERSION:
        if franchise.has("rng_state"):
            franchise_rng.state = int(franchise["rng_state"])
        _fr_contracts_migrate()
        _fr_sync_facility()
        _fr_refresh_fx()
        return
    franchise_rng.seed = hash("hashrace-franchise-%d-%s" % [int(get_tree().get_meta("hashrace_company_idx", 0)), String(player.get("name", ""))])
    var year := franchise_year()
    franchise = {"version": FRANCHISE_VERSION, "year": year, "next_id": 1, "companies": {}, "history": [],
        "records": {}, "hof": [], "prospects": [], "log": [], "last_repairs": int(player.get("equipment_faults_resolved", 0)),
        "last_builds": _fr_build_count(), "scouted": 0}
    var companies: Dictionary = franchise["companies"]
    var me := _fr_new_company(String(player.get("name", "You")))
    # The founding crew: works for equity, covers the essentials.
    for spec in ["mining_ops", "electrical", ["network", "mechanical", "semiconductor"][franchise_rng.randi_range(0, 2)]]:
        var emp := FStaff.generate(franchise_rng, _fr_next_id(), year, spec, -1, 0.45)
        emp["founder"] = true
        (me["staff"] as Array).append(emp)
    companies["player"] = me
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        var c := _fr_new_company(String(rival["name"]))
        var quality := clampf(0.35 + float(rival.get("tech_level", 0)) * 0.05 + float(rival.get("cash", 0.0)) / 4000000.0, 0.3, 0.7)
        # v0.210 Sized to what the company can pay at real salaries.
        var n := clampi(2 + int(float(rival.get("machines", 0)) / 200.0), 2, 9)
        for k in range(n):
            var spec: String = FStaff.SPECIALTY_ORDER[k % FStaff.SPECIALTY_ORDER.size()] if k < 4 else ""
            (c["staff"] as Array).append(FStaff.generate(franchise_rng, _fr_next_id(), year, spec, -1, quality))
        var cash := float(rival.get("cash", 0.0))
        c["facility"] = 2 if cash > 1000000.0 else (1 if cash > 500000.0 else 0)
        companies["r%d" % i] = c
    _fr_refill_market()
    _fr_refresh_fx()
    for key in companies:
        FLeague.sample(companies[key]["acc"], _fr_snapshot(key), 0.0, {})
    _fr_contracts_migrate()
    franchise["rng_state"] = franchise_rng.state

func _fr_company(key: String) -> Dictionary:
    return (franchise.get("companies", {}) as Dictionary).get(key, {})

func _fr_rival_idx(key: String) -> int:
    return int(key.substr(1)) if key.begins_with("r") else -1

func _fr_rival_gone(rival: Dictionary) -> bool:
    return bool(rival.get("merged", false)) or int(rival.get("acquired_by", -1)) >= 0

func _fr_alumni_bonus(c: Dictionary) -> Dictionary:
    var out := {}
    for a in c.get("alumni", []):
        if String((a as Dictionary)["role"]) == "Consultant":
            var spec := String((a as Dictionary)["specialty"])
            out[spec] = minf(6.0, float(out.get(spec, 0.0)) + 3.0)
    return out

func _fr_trainer_mult(c: Dictionary) -> float:
    var n := 0
    for a in c.get("alumni", []):
        if String((a as Dictionary)["role"]) == "Trainer":
            n += 1
    return 1.0 + minf(0.15, 0.05 * float(n))

func _fr_refresh_fx() -> void:
    franchise_fx.clear()
    for key in franchise.get("companies", {}):
        var c: Dictionary = franchise["companies"][key]
        franchise_fx[key] = FStaff.team_effects(c["staff"], int(c.get("patents", 0)), _fr_rating_bonus(String(key), c))

func franchise_effects(key: String = "player") -> Dictionary:
    if franchise_fx.has(key):
        return franchise_fx[key]
    return FStaff.team_effects([], 0)

## XP multiplier: training facility, leadership and alumni trainers.
func franchise_xp_mult(key: String = "player") -> float:
    var c := _fr_company(key)
    if c.is_empty():
        return 1.0
    return float(FStaff.facility(int(c.get("facility", 0)))["mult"]) * float(franchise_effects(key)["xp_mult"]) * _fr_trainer_mult(c) * (training_place_mult() if key == "player" else 1.0)

## Staff learn faster where good teachers are: the region your training
## facility stands in (region_traits.gd "xp").
func training_place_mult() -> float:
    var at := franchise_facility_lot()
    if at == "" or int(_fr_company("player").get("facility", 0)) <= 0:
        return 1.0
    return RGN_TRAITS.value(String(RGN_LOT_CATALOG.lot(at).get("region", "")), "xp")

# -- the simulation hooks ---------------------------------------------------------

func _uptime() -> float:
    var base: float = super._uptime()
    if not franchise.is_empty():
        base = clampf(base + float(franchise_effects("player")["uptime_bonus"]) + om_uptime_bonus(), 0.5, 0.999)
    # v0.217 Open faults switch off part of their site.
    var loss := runs_uptime_loss() + shop_used_uptime_loss()
    return base if loss <= 0.0 else clampf(base - loss, 0.2, 0.999)

## Equipment fault chance multiplier (electrical + mechanical staff).
func franchise_fault_mult() -> float:
    return (float(franchise_effects("player")["fault_mult"]) if not franchise.is_empty() else 1.0) * robots_fault_mult()

func rgn_module_quote(i: int, tier: int, style: String) -> Dictionary:
    var q: Dictionary = super.rgn_module_quote(i, tier, style)
    if not franchise.is_empty():
        var m := float(franchise_effects("player")["build_mult"])
        q["days"] = float(q["days"]) * m
        q["cost"] = float(q["cost"]) * (1.0 - (1.0 - m) * 0.4)
    return q

## Settlement: payroll, firmware power tuning and finance staff, all bounded.
func _franchise_apply_preview(p: Dictionary, days: float) -> void:
    if franchise.is_empty() or days <= 0.0 or not p.has("profit"):
        return
    var fx := franchise_effects("player")
    var power := float(p.get("power_cost", 0.0))
    var saved := power * (1.0 - float(fx["power_mult"]))
    var debt := float(p.get("debt_cost", 0.0))
    var debt_saved := debt * (1.0 - float(fx["debt_mult"]))
    var payroll := FStaff.payroll_per_day(_fr_company("player").get("staff", [])) * days
    var tax := franchise_luxury_tax() / 365.0 * days
    p["lux_tax"] = tax
    payroll += tax
    p["power_cost"] = power - saved
    p["debt_cost"] = debt - debt_saved
    p["payroll"] = payroll
    p["ops_cost"] = float(p.get("ops_cost", 0.0)) + payroll
    p["profit"] = float(p["profit"]) + saved + debt_saved - payroll

func _fr_build_count() -> int:
    var n := 0
    for raw in rgn_sites:
        var site: Dictionary = raw
        if bool(site.get("claimed", false)):
            n += 1
        for m in site.get("modules", []):
            if float((m as Dictionary).get("days_left", 0.0)) <= 0.0:
                n += 1
    return n

# -- snapshots: one row of live statistics per company ----------------------------

func _fr_lot_stats(lots: Array, year: int) -> Dictionary:
    var th := 0.0
    var kw := 0.0
    var count := 0
    var age := 0.0
    var models := _asic_models()
    for raw in lots:
        var lot: Dictionary = raw
        var n := int(lot.get("count", 0))
        th += float(lot["th"]) * n
        kw += float(lot["kw"]) * n
        count += n
        var model := AsicCatalog.find(models, String(lot["id"]))
        var made := int(model.get("year", year)) if not model.is_empty() else year
        age += float(maxi(0, year - made)) * n
    return {"th": th, "kw": kw, "count": count, "age": age / float(count) if count > 0 else 0.0}

func _fr_snapshot(key: String) -> Dictionary:
    var c := _fr_company(key)
    var staff: Array = c.get("staff", [])
    var fx := franchise_effects(key)
    var year := franchise_year()
    var snap := {"employees": staff.size(), "avg_ovr": FStaff.average_ovr(staff),
        "avg_exp": FStaff.average_experience(staff), "patents": int(c.get("patents", 0))}
    var mech := FStaff.skill(float((fx["ratings"] as Dictionary)["mechanical"]))
    if key == "player":
        _asic_sync()
        var lots: Array = player.get("asic_lots", [])
        var ls := _fr_lot_stats(lots, year)
        var up := _uptime()
        snap.merge({"total_hash": float(ls["th"]) / 1000.0, "op_hash": float(ls["th"]) * up / 1000.0,
            "net_share": float(ls["th"]) / maxf(1.0, network_hashrate_th), "fleet_jth": CompanyStanding.fleet_jth(lots),
            "pue": clampf(1.12 - 0.025 * float(player.get("cooling_level", 0)) - 0.02 * maxf(0.0, mech), 1.03, 1.2),
            "uptime": up, "installed_mw": float(player.get("mw", 0.0)),
            "utilized_mw": minf(float(player.get("mw", 0.0)), float(ls["kw"]) / 1000.0 * up),
            "power_cost": _effective_power_cost() * float(fx["power_mult"]), "asic_count": int(player.get("machines", 0)),
            "avg_th": float(ls["th"]) / float(ls["count"]) if int(ls["count"]) > 0 else 0.0, "equip_age": float(ls["age"]),
            "assets": _asset_value(), "debt": float(player.get("debt", 0.0)), "btc_reserve": float(player.get("sats", 0.0)) / SATS_PER_BTC,
            "facilities": 1 + _fr_build_count(), "land": float(player.get("acres", 0.0)),
            "rack_capacity": int(float(player.get("mw", 0.0)) * 1000.0 / 3.5)})
        return snap
    var idx := _fr_rival_idx(key)
    if idx < 0 or idx >= rivals.size():
        return snap
    var rival: Dictionary = rivals[idx]
    _asic_rival_sync(rival)
    var rl := _fr_lot_stats(rival.get("asic_lots", []), year)
    var tech := float(rival.get("tech_level", 0))
    var rup := clampf(0.95 + 0.004 * tech + float(fx["uptime_bonus"]), 0.85, 0.995)
    snap.merge({"total_hash": float(rl["th"]) / 1000.0, "op_hash": float(rl["th"]) * rup / 1000.0,
        "net_share": float(rl["th"]) / maxf(1.0, network_hashrate_th), "fleet_jth": CompanyStanding.fleet_jth(rival.get("asic_lots", [])),
        "pue": clampf(1.11 - 0.01 * tech - 0.02 * maxf(0.0, mech), 1.03, 1.2), "uptime": rup,
        "installed_mw": float(rival.get("mw", 0.0)), "utilized_mw": minf(float(rival.get("mw", 0.0)), float(rl["kw"]) / 1000.0 * rup),
        "power_cost": _asic_rival_power() * float(fx["power_mult"]), "asic_count": int(rival.get("machines", 0)),
        "avg_th": float(rl["th"]) / float(rl["count"]) if int(rl["count"]) > 0 else 0.0, "equip_age": float(rl["age"]),
        "assets": _rival_asset_value(rival), "debt": float(rival.get("debt", 0.0)), "btc_reserve": float(rival.get("sats", 0.0)) / SATS_PER_BTC,
        "facilities": 1 + int(float(rival.get("mw", 0.0)) / 2.5), "land": float(rival.get("acres", 0.0)),
        "rack_capacity": int(float(rival.get("mw", 0.0)) * 1000.0 / 3.5)})
    return snap

## A rival's money for `days`: mining revenue at its uptime, power, opex,
## payroll and interest. Staff results reach the rival's real cash.
const FRANCHISE_RIVAL_CREW_BOOKED := 120000.0

## v0.213 The crew a rival's mining model already pays for grows with its
## fleet: $120K plus $300 a machine.
func _fr_crew_booked(key: String) -> float:
    return FRANCHISE_RIVAL_CREW_BOOKED + float(_fr_machines(key)) * 300.0

func _fr_rival_flows(key: String, snap: Dictionary, days: float) -> Dictionary:
    var rival: Dictionary = rivals[_fr_rival_idx(key)]
    var revenue := float(snap["total_hash"]) * 1000.0 * float(snap["uptime"]) * _asic_hashprice() * days
    var power := float(snap["utilized_mw"]) * 1000.0 * 24.0 * float(snap["power_cost"]) * days
    var payroll := FStaff.payroll_per_day(_fr_company(key)["staff"]) * days
    var interest := float(rival.get("debt", 0.0)) * FRANCHISE_RIVAL_DEBT_RATE * float(franchise_effects(key)["debt_mult"]) / 365.0 * days
    var net := revenue - power - float(snap["asic_count"]) * 0.38 * days - payroll - interest
    # The existing rival model books mining at a flat uptime; staff move it.
    # v0.210 That flat model already books a basic site crew
    # (FRANCHISE_RIVAL_CREW_BOOKED a year), so only pay above it costs extra.
    var extra_pay := maxf(0.0, payroll - _fr_crew_booked(key) / 365.0 * days)
    var staff_edge := revenue * float(franchise_effects(key)["uptime_bonus"]) - extra_pay
    rival["cash"] = float(rival.get("cash", 0.0)) + staff_edge
    return {"revenue": revenue, "net_income": net}

# -- daily tick ---------------------------------------------------------------------

func _franchise_after_settle(days: float) -> void:
    if not run_ready or days <= 0.0:
        return
    franchise_ensure()
    if franchise.is_empty():
        return
    var companies: Dictionary = franchise["companies"]
    _fr_check_mergers()
    var p1 := _scaled_financial_preview(1.0)
    for key in companies:
        var c: Dictionary = companies[key]
        if not bool(c.get("active", true)):
            continue
        var staff: Array = c["staff"]
        var fx := franchise_effects(key)
        var fac := float(FStaff.facility(int(c.get("facility", 0)))["mult"])
        FStaff.daily_xp(staff, days, fac, float(fx["xp_mult"]) * _fr_trainer_mult(c) * (training_place_mult() if key == "player" else 1.0))
        # Research: semiconductor staff push chip development toward patents.
        # v0.232 Your R&D building and its lead multiply them.
        var pts := float(fx["research_per_day"]) * days * fac * (research_points_mult() if key == "player" else 1.0)
        if key == "player":
            _research_advance(pts)
        c["research_pts"] = float(c.get("research_pts", 0.0)) + pts
        for emp in staff:
            if String((emp as Dictionary)["specialty"]) == "semiconductor":
                var st: Dictionary = emp["stats"]
                st["research"] = float(st.get("research", 0.0)) + pts
        var rnd := float(c.get("rnd_pending", 0.0))
        c["rnd_pending"] = 0.0
        for emp in staff:
            if String((emp as Dictionary)["specialty"]) == "semiconductor":
                rnd += FStaff.salary(emp) / 365.0 * days
        while float(c["research_pts"]) >= FLeague.PATENT_POINTS:
            c["research_pts"] = float(c["research_pts"]) - FLeague.PATENT_POINTS
            c["patents"] = int(c.get("patents", 0)) + 1
            if key == "player":
                _fr_log("PATENT GRANTED: your silicon team's firmware work (%d patents)." % int(c["patents"]))
        var snap := _fr_snapshot(key)
        var flows := {}
        if key == "player":
            flows = {"revenue": (float(p1.get("mining_revenue", 0.0)) + float(p1.get("partner_income", 0.0)) + float(p1.get("deal_income", 0.0)) + float(p1.get("biz_revenue", 0.0))) * days,
                "net_income": float(p1.get("profit", 0.0)) * days}
        else:
            flows = _fr_rival_flows(key, snap, days)
            # Rivals develop their people on their own.
            for emp in staff:
                if int((emp as Dictionary)["xp"]) >= 300:
                    FStaff.auto_develop(emp)
        flows["research"] = pts
        flows["rnd_spend"] = rnd
        FLeague.sample(c["acc"], snap, days, flows)
    _fr_player_events(days, p1)
    _impact_day(days)
    _fr_refresh_budgets()
    if franchise_year() == int(franchise["year"]):
        _fr_market_tick(days)
        _fr_draft_tick()
        _fr_poach_tick(days)
        _fr_bid_tick()
        var month := int(Time.get_datetime_dict_from_unix_time(rgn_start_unix + int(elapsed_campaign_days * 86400.0))["month"])
        # Once a year, at mid-season, over-budget rivals cut one deal.
        if month != int(franchise.get("trim_month", -1)):
            franchise["trim_month"] = month
            _fr_morale_tick()
            if month == 7:
                _fr_rival_payroll_trim()
    _fr_refresh_fx()
    if franchise_year() > int(franchise["year"]):
        _franchise_close_season()
    franchise["rng_state"] = franchise_rng.state
    if is_instance_valid(franchise_hq):
        franchise_hq.queue_redraw()
    if is_instance_valid(franchise_panel) and franchise_panel.visible:
        franchise_panel.call("refresh")

func _fr_log(line: String) -> void:
    var log: Array = franchise.get("log", [])
    log.append("%s  %s" % [rgn_date_text(elapsed_campaign_days), line])
    while log.size() > 40:
        log.remove_at(0)
    franchise["log"] = log
    _rgn_news(line)

## Repairs, finished builds and security incidents earn XP for the people
## who handled them.
func _fr_player_events(days: float, p1: Dictionary) -> void:
    var c := _fr_company("player")
    var staff: Array = c["staff"]
    var fac := float(FStaff.facility(int(c.get("facility", 0)))["mult"]) * float(franchise_effects("player")["xp_mult"]) * training_place_mult()
    var repairs := int(player.get("equipment_faults_resolved", 0))
    for i in range(maxi(0, repairs - int(franchise.get("last_repairs", 0)))):
        var who := FStaff.event_xp(staff, ["diagnostics", "electrical", "mechanical"], 40.0, "repairs", fac)
        if who != "":
            _fr_log("%s logged the repair (+XP)." % who)
    franchise["last_repairs"] = repairs
    var builds := _fr_build_count()
    for i in range(maxi(0, builds - int(franchise.get("last_builds", 0)))):
        var who := FStaff.event_xp(staff, ["construction", "electrical"], 80.0, "projects", fac)
        if who != "":
            _fr_log("%s completed a construction project (+XP)." % who)
    franchise["last_builds"] = builds
    # Security incidents: the cyber team makes them rarer; an incident costs
    # a day of mining revenue and gives the responders experience.
    var chance := float(franchise_effects("player")["incident_chance"]) / 30.0 * days
    if int(player.get("machines", 0)) > 0 and franchise_rng.randf() < chance:
        var loss := maxf(0.0, float(p1.get("mining_revenue", 0.0)))
        player["cash"] = float(player.get("cash", 0.0)) - loss
        var who := FStaff.event_xp(staff, ["security", "networking"], 60.0, "outages", fac)
        _fr_log("SECURITY INCIDENT: pool credentials attacked; %s of mining lost.%s" % [_rgn_money(loss), (" %s led the response (+XP)." % who) if who != "" else ""])
        c["incidents"] = int(c.get("incidents", 0)) + 1

## A rival that is merged or bought out stops competing; its best people come
## onto the market.
func _fr_check_mergers() -> void:
    for i in range(rivals.size()):
        var c := _fr_company("r%d" % i)
        if c.is_empty() or not bool(c.get("active", true)) or not _fr_rival_gone(rivals[i]):
            continue
        c["active"] = false
        var staff: Array = c["staff"]
        staff.sort_custom(func(a, b) -> bool: return FStaff.overall(a) > FStaff.overall(b))
        for k in range(mini(4, staff.size())):
            _fr_to_market(staff[k], "company folded", String(c["name"]), "r%d" % i)
        c["staff"] = []
        _fr_log("TALENT MARKET: %s's top engineers are looking for work." % String(c["name"]))

# -- seasons, awards and careers ------------------------------------------------------

func _franchise_close_season() -> void:
    _fr_pay_incentives(int(franchise["year"]))
    # A draft still waiting on your pick at the new year: the scouts finish it.
    if String((franchise.get("draft", {}) as Dictionary).get("state", "")) == "live":
        _fr_draft_run(true)
    var year := int(franchise["year"])
    var companies: Dictionary = franchise["companies"]
    var table := {}
    for key in companies:
        var c: Dictionary = companies[key]
        if not bool(c.get("active", true)):
            continue
        var values := FLeague.season_values(c["acc"], _fr_snapshot(key))
        values["name"] = String(c["name"])
        table[key] = values
        FLeague.add_career(c["career"], values, float((c["acc"] as Dictionary).get("days", 0.0)))
    var awards := FLeague.decide_awards(table)
    var lines: Array = []
    for a in awards:
        var c: Dictionary = companies[String(a["key"])]
        (c["trophies"] as Array).append({"year": year, "id": String(a["id"]), "name": String(a["name"])})
        c["prestige"] = float(c.get("prestige", 0.0)) + FLeague.award_prestige(String(a["id"]))
        lines.append("%s: %s (%s)" % [String(a["name"]), String(a["company"]), FLeague.award_value_text(a)])
        if String(a["key"]) == "player":
            _fr_award_rewards(String(a["id"]))
    var staff_awards := _fr_staff_awards(year)
    for sa in staff_awards:
        lines.append("%s: %s, %s" % [String(sa["award"]), String(sa["name"]), String(sa["company"])])
    var broken := FLeague.update_records(franchise["records"], table, year)
    (franchise["history"] as Array).append({"year": year, "table": table, "awards": awards, "staff_awards": staff_awards})
    # New year: ages, potential, decline, retirements, Hall of Fame.
    var next_year := franchise_year()
    for key in companies:
        var c: Dictionary = companies[key]
        for emp in c["staff"]:
            for attr in FStaff.ATTRIBUTES:
                if int((emp["attrs"] as Dictionary)[attr]) >= 80:
                    var cert := "Certified: %s" % String(FStaff.ATTRIBUTE_NAMES[attr])
                    if not (emp["certs"] as Array).has(cert):
                        (emp["certs"] as Array).append(cert)
        var retired := FStaff.new_year(c["staff"], franchise_rng, next_year, int(c.get("facility", 0)))
        for emp in retired:
            if FStaff.hall_of_fame(emp):
                var role := FStaff.alumni_role(emp)
                (franchise["hof"] as Array).append({"name": String(emp["name"]), "company": String(c["name"]),
                    "specialty": String(emp["specialty"]), "peak": int(emp.get("peak_ovr", 0)), "title": String(emp["title"]),
                    "awards": (emp["awards"] as Array).size(), "year": next_year, "role": role})
                (c["alumni"] as Array).append({"name": String(emp["name"]), "role": role, "specialty": String(emp["specialty"])})
                if role == "Board member":
                    c["prestige"] = float(c.get("prestige", 0.0)) + 1.0
                if key == "player":
                    _fr_log("HALL OF FAME: %s retires (peak %d OVR) and stays on as %s." % [String(emp["name"]), int(emp.get("peak_ovr", 0)), role.to_lower()])
            elif key == "player":
                _fr_log("RETIREMENT: %s retires after %d years." % [String(emp["name"]), int(emp["experience"])])
        _fr_expire_contracts(key, next_year)
        if key != "player" and bool(c.get("active", true)):
            _fr_rival_offseason(key)
        c["acc"] = FLeague.new_acc()
    franchise["year"] = next_year
    _fr_refill_market()
    _fr_contract_year_notice(next_year)
    _fr_refresh_fx()
    for key in companies:
        if bool(companies[key].get("active", true)):
            FLeague.sample(companies[key]["acc"], _fr_snapshot(key), 0.0, {})
    for b in broken:
        lines.append("RECORD: %s, %s %s" % [String(b["name"]), String(FLeague.stat(String(b["stat"]))["name"]), FLeague.fmt(String(b["stat"]), float(b["value"]))])
    franchise["last_ceremony"] = {"year": year, "lines": lines}
    _fr_log("%d HASH RACE AWARDS announced. Open FRANCHISE (F7) for the full results." % year)
    # Settlement closes its own dialogs: hold the ceremony for the next frame.
    franchise["ceremony_pending"] = true

## Winning brings reputation, recruiting pull and investor interest.
func _fr_award_rewards(id: String) -> void:
    if player_personality.has("reputation"):
        player_personality["reputation"] = clampi(int(player_personality["reputation"]) + (3 if id == "coty" else 1), 0, 99)
    player["lender_spread_discount"] = minf(0.01, float(player.get("lender_spread_discount", 0.0)) + 0.0005)

func _fr_staff_awards(year: int) -> Array:
    var out: Array = []
    var best: Dictionary = {}
    var rookie: Dictionary = {}
    var improved: Dictionary = {}
    var best_gain := 0
    var owner := {}
    for key in franchise["companies"]:
        var c: Dictionary = franchise["companies"][key]
        if not bool(c.get("active", true)):
            continue
        for emp in c["staff"]:
            owner[int(emp["id"])] = String(c["name"])
            var o := FStaff.overall(emp)
            if best.is_empty() or o > FStaff.overall(best):
                best = emp
            if int(emp.get("hired_year", 0)) == year and int(emp["age"]) <= 27 and (rookie.is_empty() or o > FStaff.overall(rookie)):
                rookie = emp
            var start := o
            for h in emp.get("history", []):
                if int((h as Dictionary)["year"]) == year:
                    start = int(h["ovr"])
                    break
            if o - start > best_gain:
                best_gain = o - start
                improved = emp
    for pair in [["Engineer of the Year", best], ["Rookie of the Year", rookie], ["Most Improved", improved]]:
        var emp: Dictionary = pair[1]
        if emp.is_empty():
            continue
        (emp["awards"] as Array).append({"year": year, "name": String(pair[0])})
        out.append({"award": String(pair[0]), "name": String(emp["name"]), "company": String(owner.get(int(emp["id"]), "")),
            "ovr": FStaff.overall(emp)})
    return out

## Rival AI between seasons: upgrade the training facility, hire to fill the
## roster from its own scouting.
func _fr_rival_offseason(key: String) -> void:
    var idx := _fr_rival_idx(key)
    if idx < 0 or idx >= rivals.size():
        return
    var rival: Dictionary = rivals[idx]
    var c: Dictionary = _fr_company(key)
    var level := int(c.get("facility", 0))
    if level < 5:
        var cost := float(FStaff.facility(level + 1)["cost"])
        if float(rival.get("cash", 0.0)) > cost * 4.0:
            rival["cash"] = float(rival["cash"]) - cost
            c["facility"] = level + 1
    var cap := FStaff.roster_cap(int(rival.get("machines", 0)))
    var quality := clampf(0.35 + float(c.get("prestige", 0.0)) * 0.03, 0.3, 0.8)
    var guard := 0
    while (c["staff"] as Array).size() < mini(cap, 12) and guard < 4:
        guard += 1
        var emp := FStaff.generate(franchise_rng, _fr_next_id(), franchise_year(), "", franchise_rng.randi_range(21, 30), quality)
        FContracts.ensure_profile(emp, franchise_rng)
        var r := FContracts.term_range(emp)
        var yrs := franchise_rng.randi_range(r.x, r.y)
        var pay := FContracts.market_salary(emp, yrs)
        # v0.210 Only hire what the payroll budget carries (a skeleton crew
        # of three is always kept).
        if (c["staff"] as Array).size() >= 3 and not _fr_can_afford(key, pay):
            break
        emp["contract"] = FContracts.make_contract(pay, yrs, franchise_year(), "signed")
        (c["staff"] as Array).append(emp)

## Keep the free-agent market stocked with people between jobs. Quality
## follows your prestige; potential shows as a range whose width shrinks with
## your training facility and prestige (better evaluators).
func _fr_refill_market(quality_boost: float = 0.0, extra: int = 0) -> void:
    var c := _fr_company("player")
    var prestige := float(c.get("prestige", 0.0)) if not c.is_empty() else 0.0
    var quality := clampf(0.35 + prestige * 0.04 + quality_boost, 0.3, 0.9)
    var pool: Array = franchise.get("prospects", [])
    franchise["prospects"] = pool
    var target := maxi(pool.size() + extra, FContracts.FA_POOL_MIN) if extra > 0 else FContracts.FA_POOL_MIN
    var guard := 0
    while pool.size() < target and guard < 30:
        guard += 1
        var emp := FStaff.generate(franchise_rng, _fr_next_id(), franchise_year(), "", franchise_rng.randi_range(22, 48), quality)
        _fr_to_market(emp, "between jobs", "", "", 10.0, 50.0)
    _metro_new_class()

# -- player actions (the panel calls these) -----------------------------------------

func _fr_find(emp_id: int) -> Dictionary:
    for emp in _fr_company("player").get("staff", []):
        if int((emp as Dictionary)["id"]) == emp_id:
            return emp
    return {}

func franchise_roster_cap() -> int:
    return FStaff.roster_cap(int(player.get("machines", 0)))

## SIGN AT ASK: take a free agent's asking terms for `years` (default: the
## middle of what they want) without sitting down to negotiate.
func franchise_hire(prospect_idx: int, years: int = -1) -> String:
    franchise_ensure()
    var pool: Array = franchise["prospects"]
    if prospect_idx < 0 or prospect_idx >= pool.size():
        return "No such free agent."
    var emp: Dictionary = pool[prospect_idx]
    if years <= 0:
        years = franchise_default_years(emp)
    var why := _fr_sign_blocker(emp)
    if why != "":
        return why
    var ask := franchise_ask(int(emp["id"]), years)
    return _fr_sign_player(emp, float(ask["salary"]), years, "free agent")

func franchise_release(emp_id: int) -> String:
    var staff: Array = _fr_company("player")["staff"]
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return "Not on the roster."
    if staff.size() <= 1:
        return "Keep at least one employee."
    # v0.210 Cutting someone under contract pays a buyout of half what is
    # still owed (dead money); they go to the open market.
    var buyout := FContracts.buyout(emp, franchise_year())
    if float(player.get("cash", 0.0)) < buyout:
        return "Releasing %s costs a %s buyout." % [String(emp["name"]), _rgn_money(buyout)]
    player["cash"] = float(player.get("cash", 0.0)) - buyout
    var me := _fr_company("player")
    me["dead_money"] = float(me.get("dead_money", 0.0)) + buyout
    staff.erase(emp)
    _fr_poach_clear(emp_id)
    _fr_team_morale(-3.0, "%s was cut" % String(emp["name"]))
    _fr_to_market(emp, "released", String(me.get("name", "You")), "player", 10.0, 40.0)
    _fr_refresh_fx()
    _refresh_ui()
    if buyout > 0.0:
        _fr_log("RELEASED: %s, with a %s buyout (dead money). They are on the market." % [String(emp["name"]), _rgn_money(buyout)])
        return "%s released. Buyout paid: %s." % [String(emp["name"]), _rgn_money(buyout)]
    return "%s released." % String(emp["name"])

func franchise_upgrade(emp_id: int, attr: String) -> bool:
    var emp := _fr_find(emp_id)
    if emp.is_empty() or not FStaff.upgrade(emp, attr):
        return false
    FStaff.update_title(emp)
    _fr_refresh_fx()
    return true

func franchise_auto(emp_id: int) -> int:
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return 0
    var n := FStaff.auto_develop(emp)
    FStaff.update_title(emp)
    _fr_refresh_fx()
    return n

func franchise_training_cost() -> float:
    return 6000.0 * float(1 + int(_fr_company("player").get("facility", 0)))

## Formal training: costs cash, earns 100 XP times the XP multiplier, once a month.
func franchise_train(emp_id: int) -> String:
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return "Not on the roster."
    if elapsed_campaign_days < float(emp.get("train_ready_day", 0.0)):
        return "%s is still applying the last course (ready %s)." % [String(emp["name"]), rgn_date_text(float(emp["train_ready_day"]))]
    var cost := franchise_training_cost()
    if float(player.get("cash", 0.0)) < cost:
        return "Training costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var gained := FStaff.add_xp(emp, 100.0 * franchise_xp_mult("player"))
    emp["train_ready_day"] = elapsed_campaign_days + FRANCHISE_TRAIN_COOLDOWN_DAYS
    var st: Dictionary = emp["stats"]
    st["trainings"] = int(st.get("trainings", 0)) + 1
    FStaff.shift_morale(emp, 3.0, "sent on a course")
    if String(emp["specialty"]) == "semiconductor":
        _fr_company("player")["rnd_pending"] = float(_fr_company("player").get("rnd_pending", 0.0)) + cost
    _refresh_ui()
    return "%s completed training: +%d XP for %s." % [String(emp["name"]), gained, _rgn_money(cost)]

## The TRAINING tab's BUILD/UPGRADE button: the next level on the lot that
## already holds your facility, or on the roomiest empty lot you own.
func franchise_upgrade_facility() -> String:
    var at := franchise_facility_lot()
    if at != "":
        return franchise_build_facility(at)
    var best := ""
    var best_level := 0
    for id in rgn_lots.keys():
        var l: Dictionary = rgn_lots[id]
        var lv := RGN_LOT_CATALOG.training_max_level(RGN_LOT_CATALOG.lot(String(id)))
        if String(l.get("biz", "")) == "" and lv > best_level:
            best = String(id)
            best_level = lv
    if best == "":
        return "A training facility needs a lot you own. Press G for the world map, walk onto a lot and press E to buy it."
    return franchise_build_facility(best)

func franchise_scout_cost() -> float:
    return 20000.0 * float(1 + int(_fr_company("player").get("facility", 0)))

## SCOUT THE MARKET: your scouts bring three better-than-usual agents in.
func franchise_scout() -> String:
    var cost := franchise_scout_cost()
    if float(player.get("cash", 0.0)) < cost:
        return "Scouting costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    franchise["scouted"] = int(franchise.get("scouted", 0)) + 1
    _fr_refill_market(0.1, 3)
    _refresh_ui()
    return "Scouts brought in 3 new free agents."

# -- Neon Bay talent: each district's graduates join the free-agent market ----------

const RGN_METRO = preload("res://scripts/metro_catalog.gd")

## What a district's talent center offers right now.
func metro_talent_info(region_id: String) -> Dictionary:
    var t: Dictionary = RGN_METRO.TALENT.get(region_id, {})
    if t.is_empty():
        return {}
    var ids := RGN_METRO.partners(region_id)
    var signed := rgn_tech_signed_in(region_id)
    var local := 0
    for emp in franchise.get("prospects", []):
        if String((emp as Dictionary).get("metro", "")) == region_id:
            local += 1
    var fairs: Dictionary = franchise.get("metro_fairs", {})
    var wait := maxf(0.0, float(fairs.get(region_id, -1000.0)) + RGN_METRO.FAIR_DAYS - elapsed_campaign_days)
    var names: Array = []
    for spec in t["specialties"]:
        names.append(String(FStaff.SPECIALTIES[String(spec)]["name"]))
    return {"school": String(t["school"]), "pitch": String(t["pitch"]), "specialties": t["specialties"], "specialty_names": names,
        "partners": ids.size(), "signed": signed, "local": local, "wait_days": wait,
        "cost": metro_fair_cost(), "quality": _metro_quality(region_id), "size": RGN_METRO.FAIR_SIZE}

func metro_fair_cost() -> float:
    return 50000.0 * float(1 + int(_fr_company("player").get("facility", 0))) if not franchise.is_empty() else 50000.0

## Partners in the district bring better graduates: every signed partner
## is another company training people there.
func _metro_quality(region_id: String) -> float:
    return clampf(0.42 + 0.035 * float(rgn_tech_signed_in(region_id)), 0.3, 0.8)

## One local graduate of the district, onto the free-agent market.
func _metro_graduate(region_id: String, origin: String, quality: float) -> Dictionary:
    var t: Dictionary = RGN_METRO.TALENT[region_id]
    var specs: Array = t["specialties"]
    var spec := String(specs[franchise_rng.randi_range(0, specs.size() - 1)])
    var emp := FStaff.generate(franchise_rng, _fr_next_id(), franchise_year(), spec, franchise_rng.randi_range(22, 30), quality)
    emp["metro"] = region_id
    emp["school"] = String(t["school"])
    emp["degree"] = String(FContracts.DEGREES.get(spec, "B.S."))
    _fr_to_market(emp, origin, "", "", 20.0, 60.0)
    return emp

## HOLD A JOB FAIR: four local graduates in the district's fields join
## free agency. Once a month per district.
func metro_job_fair(region_id: String) -> String:
    franchise_ensure()
    var info := metro_talent_info(region_id)
    if info.is_empty() or franchise.is_empty():
        return "No talent center here."
    if float(info["wait_days"]) > 0.0:
        return "The next job fair here is in %d days." % int(ceil(float(info["wait_days"])))
    var cost := float(info["cost"])
    if float(player.get("cash", 0.0)) < cost:
        return "A job fair costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var fairs: Dictionary = franchise.get("metro_fairs", {})
    fairs[region_id] = elapsed_campaign_days
    franchise["metro_fairs"] = fairs
    var name := String(RGN_REGIONS.region(region_id).get("name", region_id)).capitalize()
    var who: Array = []
    for k in range(RGN_METRO.FAIR_SIZE):
        var emp := _metro_graduate(region_id, "%s job fair" % name, float(info["quality"]) + 0.05)
        who.append("%s (%s)" % [String(emp["name"]), String(FStaff.SPECIALTIES[String(emp["specialty"])]["name"]).to_lower()])
    _refresh_ui()
    return "JOB FAIR in %s: %s joined the free-agent market. Sign them under FREE AGENTS." % [name, ", ".join(who)]

## Every new year each district's class graduates: one free agent per
## district, plus one for every five partners you signed there.
func _metro_new_class() -> void:
    if franchise.is_empty():
        return
    var year := franchise_year()
    if int(franchise.get("metro_year", 0)) >= year:
        return
    var first := not franchise.has("metro_year")
    franchise["metro_year"] = year
    for region_id in RGN_METRO.IDS:
        var n := 1 + int(rgn_tech_signed_in(String(region_id)) / 5)
        if first:
            n = 1
        var name := String(RGN_REGIONS.region(String(region_id)).get("name", region_id)).capitalize()
        for k in range(n):
            _metro_graduate(String(region_id), "%s graduate" % name, _metro_quality(String(region_id)))

# -- league tables for the panel -------------------------------------------------------

## Rows for one stat and scope, best first: {key, name, value, player}.
func franchise_leaders(stat_id: String, scope: String) -> Array:
    franchise_ensure()
    var rows: Array = []
    var companies: Dictionary = franchise.get("companies", {})
    match scope:
        "season":
            for key in companies:
                var c: Dictionary = companies[key]
                if bool(c.get("active", true)):
                    var v := FLeague.season_values(c["acc"], _fr_snapshot(key))
                    rows.append({"key": key, "name": String(c["name"]), "value": float(v.get(stat_id, 0.0))})
        "last":
            var hist: Array = franchise.get("history", [])
            if not hist.is_empty():
                var table: Dictionary = (hist[-1] as Dictionary)["table"]
                for key in table:
                    rows.append({"key": key, "name": String(table[key]["name"]), "value": float(table[key].get(stat_id, 0.0))})
        "career":
            for key in companies:
                var career: Dictionary = companies[key]["career"]
                if career.has(stat_id):
                    rows.append({"key": key, "name": String(companies[key]["name"]), "value": float(career[stat_id])})
        "records":
            for h in franchise.get("history", []):
                var table: Dictionary = (h as Dictionary)["table"]
                for key in table:
                    rows.append({"key": key, "name": "%s (%d)" % [String(table[key]["name"]), int(h["year"])], "value": float(table[key].get(stat_id, 0.0))})
    rows.sort_custom(func(a, b) -> bool: return FLeague.better(stat_id, float(a["value"]), float(b["value"])))
    for r in rows:
        r["player"] = String(r["key"]) == "player"
    return rows.slice(0, 12) if scope == "records" else rows

func _open_league_standings() -> void:
    franchise_request_open("leaders")

func open_franchise(tab: String = "leaders") -> void:
    if not run_ready:
        return
    franchise_ensure()
    _fr_install_ui()
    if is_instance_valid(franchise_panel):
        franchise_panel.call("open", tab)

func _fr_install_ui() -> void:
    if franchise_ui_ready:
        return
    franchise_ui_ready = true
    franchise_panel = FranchisePanel.new()
    add_child(franchise_panel)
    franchise_panel.call("setup", self)
    franchise_hq = FranchiseHQ.new()
    add_child(franchise_hq)
    franchise_hq.call("setup", self)
    for b in find_children("*", "Button", true, false):
        if String((b as Button).text) == "LEAGUE STANDINGS":
            (b as Button).text = "FRANCHISE + LEAGUE  [F7]"

func franchise_hq_anchor() -> Vector2:
    var hq := rep_pos
    for e in entities:
        if String((e as Dictionary).get("kind", "")) == "hq":
            hq = Vector2((e as Dictionary)["pos"])
            break
    var footprint: Vector2 = WorldScale.size_for_kind("hq")
    # Upper-left lawn of the HQ: clear of the road, the reps and BOLT's spot.
    return hq + Vector2(-footprint.x * 0.5 - 62.0, -footprint.y * 0.05)

func franchise_open() -> bool:
    return is_instance_valid(franchise_panel) and bool(franchise_panel.get("visible"))

# ===================================================================# v0.202 Front office: contracts, free agency and the draft.
# Everyone signs a 1-20 year contract shaped by talent and their own story.
# Free agency runs all year (rivals bid; each agent signs where the offer fits
# them best), contract talks use the negotiation screen, and the draft runs
# every 1 June with the class announced on 1 March. Rules live in
# systems/franchise_contracts.gd.
# ==========================================================================

const FContracts = preload("res://systems/franchise_contracts.gd")
const FRANCHISE_CONTRACTS_REV := 1
const FRANCHISE_SCRIPT_INTRO := [
    "Beep! Before you walk into the front office, boss, a quick tour. This is where companies turn into dynasties.",
    "LEAGUE LEADERS ranks every company on 27 stats. When the season closes on 31 December, nine awards go out, and our trophies go in the case by the HQ.",
    "Your people have OVR, POT and a story. They earn XP from real work, and on the ROSTER tab you spend 100 XP per attribute point.",
    "Everyone signs a contract of 1 to 20 years. Stars want long deals; others want a short one to prove themselves. You can extend anyone in their last two years.",
    "FREE AGENCY runs all year. Rivals bid on the same people, and each agent signs the offer that suits them best on their decision day. Read the scouting report: it says what they want.",
    "NEGOTIATE sits you down with them face to face, the same way you deal with companies. SIGN AT ASK takes their number if you just want them now.",
    "Every 1 March a graduating class is announced, and the DRAFT is held on 1 June. The worst record picks first. Scout the class to see past the hype.",
    "That's the front office! Press F7 any time. Now go build a dynasty.",
]

func _fr_day_of(year: int, month: int, day: int) -> float:
    var unix := int(Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0}))
    return float(unix - rgn_start_unix) / 86400.0

## Older saves and new campaigns: profiles and contracts for everybody.
func _fr_contracts_migrate() -> void:
    if int(franchise.get("contracts_rev", 0)) >= FRANCHISE_CONTRACTS_REV:
        return
    var year := franchise_year()
    for key in franchise.get("companies", {}):
        for emp in franchise["companies"][key]["staff"]:
            FContracts.ensure_profile(emp, franchise_rng)
            if not (emp as Dictionary).has("contract"):
                emp["contract"] = FContracts.initial_contract(emp, franchise_rng, year)
    var pool: Array = franchise.get("prospects", [])
    for emp in pool:
        FContracts.ensure_profile(emp, franchise_rng)
        if not (emp as Dictionary).has("fa"):
            emp["fa"] = {"since": elapsed_campaign_days, "decide": elapsed_campaign_days + franchise_rng.randf_range(14.0, 50.0),
                "offers": [], "origin": "between jobs", "desperation": 0.0}
    franchise["prospects"] = pool
    if not franchise.has("draft"):
        franchise["draft"] = {}
    franchise["contracts_rev"] = FRANCHISE_CONTRACTS_REV

## Put someone on the open market.
func _fr_to_market(emp: Dictionary, origin: String, from_name: String, from_key: String, decide_min: float = 14.0, decide_max: float = 60.0) -> void:
    if emp.has("contract"):
        emp["last_contract"] = emp["contract"]
        emp.erase("contract")
    FContracts.ensure_profile(emp, franchise_rng)
    emp["fa"] = {"since": elapsed_campaign_days, "decide": elapsed_campaign_days + franchise_rng.randf_range(decide_min, decide_max),
        "offers": [], "origin": origin, "desperation": 0.0}
    if from_name != "":
        emp["from"] = from_name
        emp["from_key"] = from_key
    if from_key == "player":
        emp["pot_lo"] = int(emp["pot"])
        emp["pot_hi"] = int(emp["pot"])
    elif not emp.has("pot_lo"):
        var c := _fr_company("player")
        var spread := maxi(1, 7 - int(c.get("facility", 0)) - int(float(c.get("prestige", 0.0)) * 0.3))
        FContracts.scout_range(emp, franchise_rng, spread)
    var pool: Array = franchise.get("prospects", [])
    pool.append(emp)
    franchise["prospects"] = pool

func _fr_machines(key: String) -> int:
    if key == "player":
        return int(player.get("machines", 0))
    var idx := _fr_rival_idx(key)
    return int(rivals[idx].get("machines", 0)) if idx >= 0 and idx < rivals.size() else 0

func _fr_cash(key: String) -> float:
    if key == "player":
        return float(player.get("cash", 0.0))
    var idx := _fr_rival_idx(key)
    return float(rivals[idx].get("cash", 0.0)) if idx >= 0 and idx < rivals.size() else 0.0

## What a company looks like to one particular person (see FContracts.appeal).
func _fr_ctx(emp: Dictionary, key: String) -> Dictionary:
    var c := _fr_company(key)
    var recent := 0
    for t in c.get("trophies", []):
        if int((t as Dictionary)["year"]) >= int(franchise.get("year", 0)) - 1:
            recent += 1
    var loyal := String(emp.get("from_key", "")) == key
    if key == "player" and not _fr_find(int(emp["id"])).is_empty():
        loyal = true
    return {"name": String(c.get("name", key)), "prestige": float(c.get("prestige", 0.0)), "trophies_recent": recent,
        "facility": int(c.get("facility", 0)), "staff": c.get("staff", []), "loyal": loyal,
        "small": 1.0 - clampf(float(_fr_machines(key)) / 600.0, 0.0, 1.0)}

func _fr_ctx_all(emp: Dictionary) -> Dictionary:
    var out := {}
    for key in franchise.get("companies", {}):
        if bool(franchise["companies"][key].get("active", true)):
            out[key] = _fr_ctx(emp, key)
    return out

## Room on a rival's roster; the draft allows two rookies over the usual cap.
func _fr_rival_room(key: String, slack: int = 0) -> bool:
    return (_fr_company(key).get("staff", []) as Array).size() < mini(FStaff.roster_cap(_fr_machines(key)), 14) + slack

## v0.210 A rival's yearly payroll budget: a share of its mining margin
## (refreshed once a settlement, _fr_refresh_budgets).
const FRANCHISE_PAYROLL_SHARE := 0.45
const FRANCHISE_PAYROLL_FLOOR := 80000.0
var _fr_budget: Dictionary = {}

func _fr_refresh_budgets() -> void:
    _fr_budget.clear()
    for i in range(rivals.size()):
        var key := "r%d" % i
        if _fr_company(key).is_empty():
            continue
        var snap := _fr_snapshot(key)
        var rival: Dictionary = rivals[i]
        var revenue := float(snap["total_hash"]) * 1000.0 * float(snap["uptime"]) * _asic_hashprice() * 365.0
        var costs := float(snap["utilized_mw"]) * 1000.0 * 24.0 * float(snap["power_cost"]) * 365.0 + float(snap["asic_count"]) * 0.38 * 365.0 \
            + float(rival.get("debt", 0.0)) * FRANCHISE_RIVAL_DEBT_RATE
        # What is left after power, equipment and interest: a share of that
        # (and a little of the cash pile) pays the people.
        var margin := maxf(0.0, revenue - costs)
        _fr_budget[key] = maxf(FRANCHISE_PAYROLL_FLOOR, _fr_crew_booked(key) + margin * FRANCHISE_PAYROLL_SHARE + maxf(0.0, _fr_cash(key)) * 0.03)

func _fr_payroll_budget(key: String) -> float:
    if not _fr_budget.has(key):
        _fr_refresh_budgets()
    return float(_fr_budget.get(key, FRANCHISE_PAYROLL_FLOOR))

## Whether a rival can carry another `salary` a year.
func _fr_can_afford(key: String, salary: float) -> bool:
    if key == "player":
        return true
    var payroll := FStaff.payroll_per_day(_fr_company(key).get("staff", [])) * 365.0
    return payroll + salary <= _fr_payroll_budget(key) and _fr_cash(key) > salary * 1.5

## Rivals over budget let their worst-value deal go, paying its buyout.
func _fr_rival_payroll_trim() -> void:
    for i in range(rivals.size()):
        var key := "r%d" % i
        var c := _fr_company(key)
        if c.is_empty() or not bool(c.get("active", true)):
            continue
        var staff: Array = c["staff"]
        var payroll := FStaff.payroll_per_day(staff) * 365.0
        if staff.size() <= 3 or payroll <= _fr_payroll_budget(key) * 1.6:
            continue
        var worst: Dictionary = {}
        var worst_v := INF
        for raw in staff:
            var e: Dictionary = raw
            if bool(e.get("founder", false)):
                continue
            var v := float(FStaff.overall(e)) * 2000.0 / maxf(1.0, FStaff.salary(e))
            if v < worst_v:
                worst_v = v
                worst = e
        if worst.is_empty():
            continue
        # A company short of cash settles for what it can pay.
        var buyout := minf(FContracts.buyout(worst, franchise_year()), maxf(0.0, _fr_cash(key)) * 0.15)
        rivals[i]["cash"] = float(rivals[i].get("cash", 0.0)) - buyout
        c["dead_money"] = float(c.get("dead_money", 0.0)) + buyout
        staff.erase(worst)
        _fr_to_market(worst, "released", String(c["name"]), key, 10.0, 40.0)
        if FStaff.overall(worst) >= 62:
            _v193_post("%s releases %s to cut payroll (%s buyout)" % [String(c["name"]), String(worst["name"]), _v193_short(buyout)])

## Anyone the front office can talk to: a free agent, a draft prospect or
## someone on your roster. {emp, where: market|draft|roster, idx}.
func franchise_person(emp_id: int) -> Dictionary:
    var pool: Array = franchise.get("prospects", [])
    for i in range(pool.size()):
        if int(pool[i]["id"]) == emp_id:
            return {"emp": pool[i], "where": "market", "idx": i}
    var d: Dictionary = franchise.get("draft", {})
    for e in d.get("class", []):
        if int(e["id"]) == emp_id:
            return {"emp": e, "where": "draft", "idx": -1}
    var me := _fr_find(emp_id)
    if not me.is_empty():
        return {"emp": me, "where": "roster", "idx": -1}
    var theirs := _fr_find_rival(emp_id)
    if not theirs.is_empty():
        return {"emp": theirs["emp"], "where": "rival", "key": String(theirs["key"]), "idx": -1}
    return {}

func franchise_default_years(emp: Dictionary) -> int:
    var r := FContracts.term_range(emp)
    @warning_ignore("integer_division")
    return clampi((r.x + r.y) / 2, 1, FContracts.MAX_YEARS)

## Their best alternative to you, by their own measure.
func _fr_best_alternative(emp: Dictionary, extension: bool) -> Dictionary:
    var poach := franchise_poach_for(int(emp["id"]))
    if extension and not poach.is_empty():
        var offer: Dictionary = poach["offer"]
        return FContracts.best_offer(emp, [offer], _fr_ctx_all(emp))
    if not extension:
        var offers: Array = (emp.get("fa", {}) as Dictionary).get("offers", [])
        return FContracts.best_offer(emp, offers, _fr_ctx_all(emp))
    # An employee weighing an extension knows roughly what the market would pay.
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("ext-%d-%d" % [int(emp["id"]), franchise_year()])
    var offers: Array = []
    for i in range(rivals.size()):
        var key := "r%d" % i
        var c := _fr_company(key)
        if c.is_empty() or not bool(c.get("active", true)):
            continue
        var ctx := _fr_ctx(emp, key)
        if FContracts.rival_interest(emp, ctx, _fr_cash(key)):
            offers.append(FContracts.rival_offer(emp, ctx, key, rng, elapsed_campaign_days))
    return FContracts.best_offer(emp, offers, _fr_ctx_all(emp))

## Asking salary for a deal of `years`, with the bonus and what drives it.
func franchise_ask(emp_id: int, years: int) -> Dictionary:
    var who := franchise_person(emp_id)
    if who.is_empty():
        return {}
    var emp: Dictionary = who["emp"]
    var extension := String(who["where"]) == "roster"
    # v0.209 Any term from 1 to 20 years can be put on the table; terms
    # outside what they want cost more (term_fit).
    years = clampi(years, 1, FContracts.MAX_YEARS)
    var best := _fr_best_alternative(emp, extension)
    var desperation := float((emp.get("fa", {}) as Dictionary).get("desperation", 0.0))
    if String(who["where"]) == "rival":
        # v0.211 Someone under contract elsewhere weighs staying put.
        best = _fr_stay_option(emp, String(who["key"]))
        desperation = 0.0
    var salary := FContracts.asking_salary(emp, years, _fr_ctx(emp, "player"), float(best.get("utility", 0.0)), desperation)
    if String(who["where"]) != "roster" and String(who["where"]) != "draft":
        # v0.224 A well-known brand hires for less.
        salary = roundf(salary * brand_hire_mult() / 100.0) * 100.0
    if String(who["where"]) == "rival":
        salary = maxf(salary, roundf(FStaff.salary(emp) * POACH_MIN_RAISE / 100.0) * 100.0)
    elif extension:
        # v0.212 Unhappy people want more to stay.
        salary = roundf(salary * (1.0 + maxf(0.0, 60.0 - float(FStaff.morale(emp))) / 200.0) / 100.0) * 100.0
    # v0.213 Clauses on the table move the number.
    var clauses := franchise_clause_draft()
    if String(who["where"]) != "draft":
        salary = roundf(salary * FContracts.clause_mult(clauses) / 100.0) * 100.0
    var bonus := FContracts.signing_bonus(salary, years)
    return {"salary": salary, "bonus": bonus, "total": FContracts.contract_total(salary, years, bonus), "years": years, "best": best, "clauses": clauses,
        "fit": FContracts.term_fit(emp, years), "range": FContracts.term_range(emp), "market": FContracts.market_salary(emp, years),
        "max_years": FContracts.market_max_years(emp)}

func _fr_sign_blocker(emp: Dictionary) -> String:
    var staff: Array = _fr_company("player")["staff"]
    if staff.size() >= franchise_roster_cap():
        return "Roster full (%d). Grow the fleet to carry more staff, or release someone." % franchise_roster_cap()
    var fa: Dictionary = emp.get("fa", {})
    if elapsed_campaign_days < float(fa.get("cool_until", 0.0)):
        return "%s isn't taking your calls until %s." % [String(emp["name"]), rgn_date_text(float(fa["cool_until"]))]
    return ""

## Sign a free agent (or extend your own) at `salary` for `years`.
func _fr_sign_player(emp: Dictionary, salary: float, years: int, kind: String) -> String:
    var year := franchise_year()
    years = clampi(years, 1, FContracts.MAX_YEARS)
    var bonus := FContracts.signing_bonus(salary, years)
    if float(player.get("cash", 0.0)) < bonus:
        return "Need %s for the signing bonus." % _rgn_money(bonus)
    player["cash"] = float(player["cash"]) - bonus
    var staff: Array = _fr_company("player")["staff"]
    if kind == "extension":
        FStaff.shift_morale(emp, 12.0, "new deal")
        emp["contract"] = FContracts.make_contract(salary, years, year, "extension", bonus)
        _fr_apply_clauses(emp)
        _fr_log("EXTENDED: %s, %s." % [String(emp["name"]), FContracts.deal_text(salary, years, bonus, _rgn_money)])
        _v193_post("%s extends %s: %s" % [String(player.get("name", "You")), String(emp["name"]), FContracts.deal_text(salary, years, bonus, _v193_short)])
    else:
        (franchise["prospects"] as Array).erase(emp)
        emp.erase("fa")
        emp.erase("pot_lo")
        emp.erase("pot_hi")
        emp["hired_year"] = year
        FStaff.set_morale(emp, 78.0, "just signed")
        emp["contract"] = FContracts.make_contract(salary, years, year, kind, bonus)
        _fr_apply_clauses(emp)
        staff.append(emp)
        _fr_log("SIGNED: %s, %s (%d OVR): %s." % [String(emp["name"]),
            String(FStaff.SPECIALTIES[String(emp["specialty"])]["name"]), FStaff.overall(emp), FContracts.deal_text(salary, years, bonus, _rgn_money)])
        _v193_post("%s signs %s (%d OVR): %s" % [String(player.get("name", "You")), String(emp["name"]), FStaff.overall(emp), FContracts.deal_text(salary, years, bonus, _v193_short)])
    _fr_refresh_fx()
    _refresh_ui()
    return "%s signed: %s." % [String(emp["name"]), FContracts.deal_text(salary, years, bonus, _rgn_money)]

## Sit down face to face on the negotiation screen.
func franchise_negotiate(emp_id: int, years: int) -> String:
    franchise_ensure()
    var who := franchise_person(emp_id)
    if who.is_empty() or String(who["where"]) == "draft":
        return "You can only negotiate with free agents and your own staff."
    var emp: Dictionary = who["emp"]
    var extension := String(who["where"]) == "roster"
    var raid := String(who["where"]) == "rival"
    if raid:
        var block := _fr_bid_blocker(emp, String(who["key"]))
        if block != "":
            return block
    elif extension:
        if bool(emp.get("founder", false)):
            return "Founders work for equity."
        # v0.212 Unhappy people will reopen their deal any time.
        var poached := not franchise_poach_for(emp_id).is_empty() or FStaff.morale(emp) < 52
        if FContracts.years_left(emp, franchise_year()) > 2 and not poached:
            return "%s still has %d years left. Extensions open in the last two." % [String(emp["name"]), FContracts.years_left(emp, franchise_year())]
        if elapsed_campaign_days < float(emp.get("ext_cool_until", 0.0)) and franchise_poach_for(emp_id).is_empty():
            return "%s wants some space before talking again (from %s)." % [String(emp["name"]), rgn_date_text(float(emp["ext_cool_until"]))]
        years = maxi(years, FContracts.years_left(emp, franchise_year()))
    elif not raid:
        var why := _fr_sign_blocker(emp)
        if why != "":
            return why
    if not is_instance_valid(negotiation_manager):
        _install_negotiation_manager()
    if not is_instance_valid(negotiation_manager) or _negotiation_is_active():
        return "Finish the current negotiation first."
    var ask := franchise_ask(emp_id, years)
    years = int(ask["years"])
    var p := FContracts.persona(emp)
    var best: Dictionary = ask["best"]
    var offers: Array = (emp.get("fa", {}) as Dictionary).get("offers", [])
    var notes: Array = []
    if raid:
        notes.append("I've got %d year%s left at %s, %s a year. Make it worth the move." % [FContracts.years_left(emp, franchise_year()),
            "" if FContracts.years_left(emp, franchise_year()) == 1 else "s", String(best["company"]), _rgn_money(FStaff.salary(emp))])
    elif not best.is_empty():
        notes.append("For the record, %s offered %d years, %s in all." % [String(best["company"]), int(best["years"]), _rgn_money(FContracts.contract_total(float(best["salary"]), int(best["years"]), FContracts.signing_bonus(float(best["salary"]), int(best["years"]))))])
    var r: Vector2i = ask["range"]
    if float(ask["fit"]) < 1.0:
        notes.append("And %d years isn't what I had in mind. I'm looking at %d to %d. That costs you." % [years, r.x, r.y])
    var band := "STABLE"
    var reason := "open market"
    if raid:
        band = "STRONG"
        reason = "under contract at %s" % String(best.get("company", "a rival"))
    elif offers.size() >= 2 or (extension and not best.is_empty()):
        band = "STRONG"
        reason = "%d competing offers" % maxi(1, offers.size())
    elif float((emp.get("fa", {}) as Dictionary).get("desperation", 0.0)) >= 0.15:
        band = "STRETCHED"
        reason = "unsigned for a while"
    var lines := FContracts.negotiation_lines(emp, extension)
    var yrs_text := "%d year%s" % [years, "" if years == 1 else "s"]
    for k in lines:
        var bank: Array = []
        for line in lines[k]:
            bank.append(String(line).replace("{years}", yrs_text))
        lines[k] = bank
    var ovr := FStaff.overall(emp)
    var context := {
        "deal_type": "franchise_contract",
        "source_kind": "free_agent",
        "fr_emp_id": emp_id,
        "fr_years": years,
        "fr_mode": "poach" if raid else (("retain" if not franchise_poach_for(emp_id).is_empty() else "extend") if extension else "sign"),
        "opponent_name": String(emp["name"]),
        "opponent_company": ("%s at %s" % [String(emp["title"]), String(best.get("company", "a rival"))]) if raid else (("Your %s" % String(emp["title"])) if extension else ("Free agent • %s" % String(p["name"]))),
        "counterparty_role": "%s  %d OVR" % ["RIVAL EMPLOYEE" if raid else ("YOUR EMPLOYEE" if extension else "FREE AGENT"), ovr],
        "player_company": String(player.get("name", "You")),
        "opponent_power": clampi(30 + offers.size() * 8 + int(float(ovr - 50) * 0.8), 5, 90),
        "opponent_greed": clampi(int(p["greed"]) + offers.size() * 3, 5, 90),
        "player_reputation": int(_player_offer_profile()["reputation"]),
        "player_leverage": clampi(40 + int(float(_fr_company("player").get("prestige", 0.0)) * 3.0) + int(_fr_company("player").get("facility", 0)) * 4, 0, 100),
        "player_cash_usd": maxf(0.0, float(player.get("cash", 0.0))),
        "deal_value_usd": float(ask["salary"]),
        "reward_mw": 0.0,
        "reward_machines": 0,
        "deal_label": ("POACH: LURE THEM FROM %s" % String(best.get("company", "A RIVAL")).to_upper()) if raid else ("KEEP THEM: %s IS BIDDING" % String((franchise_poach_for(emp_id).get("offer", {}) as Dictionary).get("company", "A RIVAL")).to_upper()) if (extension and not franchise_poach_for(emp_id).is_empty()) else ("CONTRACT EXTENSION" if extension else "FREE AGENT CONTRACT"),
        "target_asset_label": "%d-YEAR DEAL, SALARY PER YEAR" % years,
        "contract_years": years,
        "contract_bonus_rate": FContracts.signing_bonus(10000.0, years) / 10000.0,
        "contract_min_years": FContracts.years_left(emp, franchise_year()) if extension else 1,
        "contract_max_years": FContracts.MAX_YEARS,
        "contract_ask": func(y: int) -> Dictionary: return franchise_ask(emp_id, y),
        "position_score": 0.35 if band == "STRONG" else (-0.25 if band == "STRETCHED" else 0.0),
        "position_band": band,
        "position_reason": reason,
        "lines": lines,
        "opening_notes": notes,
    }
    franchise["talks"] = {"id": emp_id, "tab": "rivals" if raid else ("roster" if extension else "free_agency")}
    if is_instance_valid(franchise_panel):
        franchise_panel.call("close")
    negotiation_manager.call("launch", self, context)
    return "Talks with %s started." % String(emp["name"])

func _fr_resolve_contract(result: Dictionary) -> void:
    var who := franchise_person(int((franchise.get("talks", {}) as Dictionary).get("id", -1)))
    var ctx: Dictionary = negotiation_manager.get("active_context") if is_instance_valid(negotiation_manager) else {}
    var years := int(result.get("contract_years", ctx.get("fr_years", 1)))
    if who.is_empty():
        return
    var emp: Dictionary = who["emp"]
    var extension := String(who["where"]) == "roster"
    var poach := franchise_poach_for(int(emp["id"])) if extension else {}
    var message := ""
    if String(who["where"]) == "rival":
        if bool(result.get("success", false)):
            message = _fr_place_bid(emp, String(who["key"]), float(result.get("final_cost_usd", 0.0)), years)
        else:
            var walked_out := String(result.get("outcome", "")) == "they_walked"
            emp["raid_cool_until"] = elapsed_campaign_days + (45.0 if walked_out else 10.0)
            message = ("%s walked out. They won't hear from you until %s." % [String(emp["name"]), rgn_date_text(float(emp["raid_cool_until"]))]) if walked_out else "You left the table."
        franchise["talks"]["message"] = message
        return
    if bool(result.get("success", false)):
        var salary := float(result.get("final_cost_usd", 0.0))
        var before: Variant = emp.get("contract", {})
        message = _fr_sign_player(emp, salary, years, "extension" if extension else "free agent")
        if not poach.is_empty() and not is_same(emp.get("contract", {}), before):
            (emp["contract"] as Dictionary)["kind"] = "retention"
            _fr_poach_clear(int(emp["id"]))
            _fr_log("KEPT: %s turned down %s and stays: %s." % [String(emp["name"]), String((poach["offer"] as Dictionary)["company"]), FContracts.deal_text(salary, years, FContracts.signing_bonus(salary, years), _rgn_money)])
            message = "%s stays. %s" % [String(emp["name"]), message]
    elif not poach.is_empty():
        # Walking out of retention talks: they take the rival's offer now.
        if String(result.get("outcome", "")) == "they_walked":
            message = _fr_poach_leave(emp, poach)
        else:
            message = "No deal yet. %s still decides by %s." % [String(emp["name"]), rgn_date_text(float(poach["decide"]))]
    else:
        var walked := String(result.get("outcome", "")) == "they_walked"
        if extension:
            emp["ext_cool_until"] = elapsed_campaign_days + (45.0 if walked else 14.0)
            message = "%s will test free agency if nothing changes." % String(emp["name"]) if walked else "No extension yet."
        else:
            var fa: Dictionary = emp.get("fa", {})
            fa["cool_until"] = elapsed_campaign_days + (30.0 if walked else 7.0)
            if walked and not (fa.get("offers", []) as Array).is_empty():
                fa["decide"] = minf(float(fa.get("decide", 0.0)), elapsed_campaign_days + 3.0)
            message = ("%s walked out and is weighing other offers." % String(emp["name"])) if walked else "You left the table."
        _v193_post("Talks between %s and %s end without a deal" % [String(player.get("name", "You")), String(emp["name"])])
    franchise["talks"]["message"] = message

## Rivals bid on free agents; agents sign on their decision day.
func _fr_market_tick(days: float) -> void:
    var pool: Array = franchise.get("prospects", [])
    var year := franchise_year()
    for emp in pool.duplicate():
        var fa: Dictionary = emp["fa"]
        var offers: Array = []
        for o in fa.get("offers", []):
            if elapsed_campaign_days - float(o["day"]) <= 45.0 and _fr_rival_room(String(o["key"])):
                offers.append(o)
        if offers.size() < 4:
            for i in range(rivals.size()):
                var key := "r%d" % i
                var c := _fr_company(key)
                if offers.size() >= 4 or c.is_empty() or not bool(c.get("active", true)) or not _fr_rival_room(key):
                    continue
                var has := false
                for o in offers:
                    has = has or String(o["key"]) == key
                if has or franchise_rng.randf() >= minf(0.9, 0.03 * days):
                    continue
                var ctx := _fr_ctx(emp, key)
                if FContracts.rival_interest(emp, ctx, _fr_cash(key)) and _fr_can_afford(key, FContracts.market_salary(emp, 3)):
                    offers.append(FContracts.rival_offer(emp, ctx, key, franchise_rng, elapsed_campaign_days))
        fa["offers"] = offers
        if elapsed_campaign_days < float(fa["decide"]):
            continue
        if offers.is_empty():
            fa["decide"] = elapsed_campaign_days + 30.0
            fa["desperation"] = minf(0.3, float(fa.get("desperation", 0.0)) + 0.08)
            continue
        var best := FContracts.best_offer(emp, offers, _fr_ctx_all(emp))
        _fr_sign_rival(emp, best, year)
    if pool.size() < FContracts.FA_POOL_MIN:
        _fr_refill_market()

func _fr_sign_rival(emp: Dictionary, offer: Dictionary, year: int) -> void:
    var key := String(offer["key"])
    var c := _fr_company(key)
    (franchise["prospects"] as Array).erase(emp)
    var talked := int((franchise.get("talks", {}) as Dictionary).get("id", -1)) == int(emp["id"])
    emp.erase("fa")
    emp.erase("pot_lo")
    emp.erase("pot_hi")
    var years := int(offer["years"])
    var salary := float(offer["salary"])
    var bonus := FContracts.signing_bonus(salary, years)
    emp["contract"] = FContracts.make_contract(salary, years, year, "free agent", bonus)
    emp["hired_year"] = year
    (c["staff"] as Array).append(emp)
    var idx := _fr_rival_idx(key)
    if idx >= 0 and idx < rivals.size():
        rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) - bonus
    var line := "%s signs %d OVR %s (%s): %s" % [String(c["name"]), FStaff.overall(emp), String(emp["name"]),
        String(FStaff.SPECIALTIES[String(emp["specialty"])]["name"]), FContracts.deal_text(salary, years, bonus, _v193_short)]
    _v193_post(line)
    if talked or FStaff.overall(emp) >= 66 or String(emp.get("from_key", "")) == "player":
        _fr_log("SIGNING: " + line + ".")

# -- poaching (v0.210) ------------------------------------------------------------------

## Rivals go after talented people on your roster with a bigger offer. The
## employee weighs it until the decision day; you can always counter first
## (ROSTER: COUNTER face to face, or MATCH at their ask). If you do nothing
## and the offer suits them better than staying, they leave, and the rival
## pays you a transfer fee of a quarter of what was left on the deal.
const POACH_DECIDE_DAYS := 10.0
const POACH_CHANCE_PER_DAY := 0.009
const POACH_FEE_SHARE := 0.25

func franchise_poaches() -> Array:
    return franchise.get("poach", [])

func franchise_poach_for(emp_id: int) -> Dictionary:
    for raw in franchise.get("poach", []):
        if int((raw as Dictionary)["emp_id"]) == emp_id:
            return raw
    return {}

func _fr_poach_clear(emp_id: int) -> void:
    var list: Array = franchise.get("poach", [])
    for raw in list.duplicate():
        if int((raw as Dictionary)["emp_id"]) == emp_id:
            list.erase(raw)
    franchise["poach"] = list

## Who a rival would try to take from you, if anyone.
func _fr_poach_target(key: String) -> Dictionary:
    var year := franchise_year()
    var best: Dictionary = {}
    var best_v := 0.0
    for raw in _fr_company("player").get("staff", []):
        var e: Dictionary = raw
        if bool(e.get("founder", false)) or not franchise_poach_for(int(e["id"])).is_empty() or FContracts.has_clause(e, "no_poach"):
            continue
        var c: Dictionary = e.get("contract", {})
        if c.is_empty() or int(c.get("start", year)) >= year:
            continue
        var ovr := FStaff.overall(e)
        if ovr < 58 and int(e.get("pot", 0)) < 74:
            continue
        var ctx := _fr_ctx(e, key)
        if not FContracts.rival_interest(e, ctx, _fr_cash(key)):
            continue
        var v := float(ovr) + float(int(e.get("pot", 0)) - ovr) * 0.4 + float(FStaff.MORALE_NEUTRAL - FStaff.morale(e)) * 0.15
        if v > best_v:
            best_v = v
            best = e
    return best

func _fr_poach_tick(days: float) -> void:
    var list: Array = franchise.get("poach", [])
    # Decisions due.
    for raw in list.duplicate():
        var pc: Dictionary = raw
        var emp := _fr_find(int(pc["emp_id"]))
        if emp.is_empty():
            list.erase(pc)
            continue
        if elapsed_campaign_days < float(pc["decide"]) or _negotiation_is_active():
            continue
        var offer: Dictionary = pc["offer"]
        var key := String(offer["key"])
        var stay := FContracts.utility(emp, FStaff.salary(emp), maxi(1, FContracts.years_left(emp, franchise_year())), _fr_ctx(emp, "player")) + 0.08 \
            + float(FStaff.morale(emp) - FStaff.MORALE_NEUTRAL) / 250.0
        var go := FContracts.utility(emp, float(offer["salary"]), int(offer["years"]), _fr_ctx(emp, key))
        if go > stay and not _fr_company(key).is_empty() and bool(_fr_company(key).get("active", true)):
            _fr_poach_leave(emp, pc)
        else:
            list.erase(pc)
            FStaff.shift_morale(emp, -10.0, "you didn't fight for them")
            _fr_log("STAYS: %s turned down %s and is staying with you, but noticed you didn't counter." % [String(emp["name"]), String(offer["company"])])
    franchise["poach"] = list
    # New attempts.
    if list.size() >= 2 or franchise_rng.randf() >= minf(0.5, POACH_CHANCE_PER_DAY * days):
        return
    var keys: Array = []
    for i in range(rivals.size()):
        var k := "r%d" % i
        var c := _fr_company(k)
        if not c.is_empty() and bool(c.get("active", true)) and _fr_rival_room(k):
            keys.append(k)
    if keys.is_empty():
        return
    var key2 := String(keys[franchise_rng.randi_range(0, keys.size() - 1)])
    var target := _fr_poach_target(key2)
    if target.is_empty():
        return
    var offer2 := FContracts.poach_offer(target, _fr_ctx(target, key2), key2, franchise_rng, elapsed_campaign_days)
    if not _fr_can_afford(key2, float(offer2["salary"])):
        return
    var decide := elapsed_campaign_days + POACH_DECIDE_DAYS
    list.append({"emp_id": int(target["id"]), "offer": offer2, "day": elapsed_campaign_days, "decide": decide})
    franchise["poach"] = list
    var bonus := FContracts.signing_bonus(float(offer2["salary"]), int(offer2["years"]))
    _fr_log("POACH ATTEMPT: %s offers %s %s. They decide by %s. ROSTER: COUNTER or MATCH to keep them." % [String(offer2["company"]), String(target["name"]),
        FContracts.deal_text(float(offer2["salary"]), int(offer2["years"]), bonus, _rgn_money), rgn_date_text(decide)])
    _v193_post("%s is trying to poach %s from %s" % [String(offer2["company"]), String(target["name"]), String(player.get("name", "You"))])
    _show_toast("%s wants %s! Counter from the ROSTER tab (F7)." % [String(offer2["company"]), String(target["name"])])

## They take the rival's offer: off your roster, onto theirs, with a fee.
func _fr_poach_leave(emp: Dictionary, pc: Dictionary) -> String:
    var offer: Dictionary = pc["offer"]
    var key := String(offer["key"])
    var c := _fr_company(key)
    var year := franchise_year()
    var fee := roundf(FContracts.remaining_value(emp, year) * POACH_FEE_SHARE / 500.0) * 500.0
    _fr_poach_clear(int(emp["id"]))
    (_fr_company("player")["staff"] as Array).erase(emp)
    _fr_team_morale(-8.0, "lost %s to %s" % [String(emp["name"]), String(offer["company"])])
    if c.is_empty():
        return ""
    var years := int(offer["years"])
    var salary := float(offer["salary"])
    var bonus := FContracts.signing_bonus(salary, years)
    emp["from_key"] = "player"
    emp["contract"] = FContracts.make_contract(salary, years, year, "poached", bonus)
    emp["hired_year"] = year
    (c["staff"] as Array).append(emp)
    var idx := _fr_rival_idx(key)
    if idx >= 0 and idx < rivals.size():
        rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) - bonus - fee
    player["cash"] = float(player.get("cash", 0.0)) + fee
    _fr_refresh_fx()
    _refresh_ui()
    var line := "%s poached %s: %s. You receive a %s transfer fee." % [String(c["name"]), String(emp["name"]), FContracts.deal_text(salary, years, bonus, _rgn_money), _rgn_money(fee)]
    _fr_log("POACHED: " + line)
    _v193_post("%s poaches %s from %s: %s" % [String(c["name"]), String(emp["name"]), String(player.get("name", "You")), FContracts.deal_text(salary, years, bonus, _v193_short)])
    return line

## MATCH: keep them at their asking terms for `years`, no table talk.
func franchise_match(emp_id: int, years: int) -> String:
    var emp := _fr_find(emp_id)
    var pc := franchise_poach_for(emp_id)
    if emp.is_empty() or pc.is_empty():
        return "Nobody is trying to poach them."
    var ask := franchise_ask(emp_id, years)
    var before: Variant = emp.get("contract", {})
    var msg := _fr_sign_player(emp, float(ask["salary"]), int(ask["years"]), "extension")
    if not is_same(emp.get("contract", {}), before):
        (emp["contract"] as Dictionary)["kind"] = "retention"
        _fr_poach_clear(emp_id)
        _fr_log("KEPT: %s matched %s's bid and stays: %s." % [String(emp["name"]), String((pc["offer"] as Dictionary)["company"]), FContracts.deal_text(float(ask["salary"]), int(ask["years"]), float(ask["bonus"]), _rgn_money)])
        return "%s stays. %s" % [String(emp["name"]), msg]
    return msg

# -- your bids for rival staff (v0.211) -----------------------------------------------------

## You can lure people away from rivals too. Agree terms (face to face, or
## BID AT ASK); the rival then has BID_MATCH_DAYS to match. If they don't,
## the employee joins you and you pay the rival a transfer fee of a quarter of
## what was left on their deal, plus the signing bonus.
const BID_MATCH_DAYS := 7.0
const BID_MAX_ACTIVE := 2
const POACH_MIN_RAISE := 1.1

func franchise_bids() -> Array:
    return franchise.get("bids", [])

func franchise_bid_for(emp_id: int) -> Dictionary:
    for raw in franchise.get("bids", []):
        if int((raw as Dictionary)["emp_id"]) == emp_id:
            return raw
    return {}

func _fr_find_rival(emp_id: int) -> Dictionary:
    for i in range(rivals.size()):
        var key := "r%d" % i
        var c := _fr_company(key)
        if c.is_empty() or not bool(c.get("active", true)):
            continue
        for raw in c.get("staff", []):
            if int((raw as Dictionary)["id"]) == emp_id:
                return {"emp": raw, "key": key}
    return {}

## Staying where they are, as an offer to beat: today's salary for the
## years left, with a small edge for the devil they know.
func _fr_stay_option(emp: Dictionary, key: String) -> Dictionary:
    var left := maxi(1, FContracts.years_left(emp, franchise_year()))
    var salary := FStaff.salary(emp)
    return {"key": key, "company": String(_fr_company(key).get("name", key)), "salary": salary, "years": left, "stay": true,
        "utility": FContracts.utility(emp, salary, left, _fr_ctx(emp, key)) + 0.08 + float(FStaff.morale(emp) - FStaff.MORALE_NEUTRAL) / 250.0}

## The transfer fee for taking someone mid-contract.
func franchise_transfer_fee(emp: Dictionary) -> float:
    return roundf(FContracts.remaining_value(emp, franchise_year()) * POACH_FEE_SHARE / 500.0) * 500.0

## How likely their company is to match a bid of `salary`.
func franchise_match_chance(emp: Dictionary, key: String, salary: float) -> float:
    var c := _fr_company(key)
    if c.is_empty() or not _fr_can_afford(key, salary - FStaff.salary(emp)) or _fr_cash(key) < salary * 2.0:
        return 0.0
    var avg := FStaff.average_ovr(c.get("staff", []))
    var chance := 0.2 + clampf((float(FStaff.overall(emp)) - avg) / 20.0, -0.15, 0.35)
    # Unhappy people are hard to keep, whatever the money.
    chance -= maxf(0.0, float(FStaff.MORALE_NEUTRAL - FStaff.morale(emp))) / 150.0
    # Every bit over their market value makes matching harder to justify.
    var over := salary / maxf(1.0, FContracts.market_salary(emp, 3)) - 1.0
    return clampf(chance - maxf(0.0, over) * 0.6, 0.0, 0.7)

func _fr_bid_blocker(emp: Dictionary, key: String) -> String:
    if bool(emp.get("founder", false)):
        return "%s is a founder at %s. Founders don't leave." % [String(emp["name"]), String(_fr_company(key).get("name", key))]
    if elapsed_campaign_days < float(emp.get("raid_cool_until", 0.0)):
        return "%s isn't taking your calls until %s." % [String(emp["name"]), rgn_date_text(float(emp["raid_cool_until"]))]
    var c: Dictionary = emp.get("contract", {})
    if int(c.get("start", 0)) >= franchise_year():
        return "%s only just signed with %s. Try again next season." % [String(emp["name"]), String(_fr_company(key).get("name", key))]
    if not franchise_bid_for(int(emp["id"])).is_empty():
        return "Your bid for %s is already on the table." % String(emp["name"])
    if (franchise.get("bids", []) as Array).size() >= BID_MAX_ACTIVE:
        return "You already have %d bids out. Wait for an answer." % BID_MAX_ACTIVE
    var staff: Array = _fr_company("player")["staff"]
    if staff.size() + (franchise.get("bids", []) as Array).size() >= franchise_roster_cap():
        return "No room: roster %d / %d (bids out count too). Grow the fleet or release someone." % [staff.size(), franchise_roster_cap()]
    return ""

## Put a bid in at their ask (BID AT ASK).
func franchise_bid(emp_id: int, years: int) -> String:
    var who := franchise_person(emp_id)
    if who.is_empty() or String(who["where"]) != "rival":
        return "They don't work for a rival."
    var emp: Dictionary = who["emp"]
    var block := _fr_bid_blocker(emp, String(who["key"]))
    if block != "":
        return block
    var ask := franchise_ask(emp_id, years)
    return _fr_place_bid(emp, String(who["key"]), float(ask["salary"]), int(ask["years"]))

func _fr_place_bid(emp: Dictionary, key: String, salary: float, years: int) -> String:
    years = clampi(years, 1, FContracts.MAX_YEARS)
    var bonus := FContracts.signing_bonus(salary, years)
    var fee := franchise_transfer_fee(emp)
    if float(player.get("cash", 0.0)) < bonus + fee:
        return "You need %s on hand (bonus %s + transfer fee %s)." % [_rgn_money(bonus + fee), _rgn_money(bonus), _rgn_money(fee)]
    var decide := elapsed_campaign_days + BID_MATCH_DAYS
    var list: Array = franchise.get("bids", [])
    var company := String(_fr_company(key).get("name", key))
    list.append({"emp_id": int(emp["id"]), "key": key, "company": company, "salary": salary, "years": years, "day": elapsed_campaign_days,
        "decide": decide, "clauses": franchise_clause_draft().duplicate()})
    franchise["clause_draft"] = {}
    franchise["bids"] = list
    var deal := FContracts.deal_text(salary, years, bonus, _rgn_money)
    _fr_log("BID: %s agrees to join you, %s. %s has until %s to match." % [String(emp["name"]), deal, company, rgn_date_text(decide)])
    _v193_post("%s makes a play for %s's %s" % [String(player.get("name", "You")), company, String(emp["name"])])
    _refresh_ui()
    return "%s is in: %s. %s can match until %s." % [String(emp["name"]), deal, company, rgn_date_text(decide)]

func _fr_bid_tick() -> void:
    var list: Array = franchise.get("bids", [])
    if list.is_empty():
        return
    for raw in list.duplicate():
        var bid: Dictionary = raw
        if elapsed_campaign_days < float(bid["decide"]) or _negotiation_is_active():
            continue
        list.erase(bid)
        franchise["bids"] = list
        var found := _fr_find_rival(int(bid["emp_id"]))
        if found.is_empty() or String(found["key"]) != String(bid["key"]):
            continue
        _fr_bid_decide(found["emp"], bid)
    franchise["bids"] = list

## The rival matches or lets them go.
func _fr_bid_decide(emp: Dictionary, bid: Dictionary, force_match: int = -1) -> String:
    var key := String(bid["key"])
    var salary := float(bid["salary"])
    var years := int(bid["years"])
    var year := franchise_year()
    var company := String(bid["company"])
    var matched := franchise_rng.randf() < franchise_match_chance(emp, key, salary)
    if force_match >= 0:
        matched = force_match == 1
    if matched:
        var rbonus := FContracts.signing_bonus(salary, years)
        emp["contract"] = FContracts.make_contract(salary, years, year, "retention", rbonus)
        var idx := _fr_rival_idx(key)
        if idx >= 0 and idx < rivals.size():
            rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) - rbonus
        emp["raid_cool_until"] = elapsed_campaign_days + 60.0
        var mline := "%s matched your bid for %s and keeps them: %s." % [company, String(emp["name"]), FContracts.deal_text(salary, years, rbonus, _rgn_money)]
        _fr_log("MATCHED: " + mline)
        _v193_post("%s matches %s's bid and keeps %s" % [company, String(player.get("name", "You")), String(emp["name"])])
        _show_toast("%s matched. %s stays there." % [company, String(emp["name"])])
        return mline
    var bonus := FContracts.signing_bonus(salary, years)
    var fee := franchise_transfer_fee(emp)
    var staff: Array = _fr_company("player")["staff"]
    if float(player.get("cash", 0.0)) < bonus + fee or staff.size() >= franchise_roster_cap():
        var why := "you couldn't cover %s" % _rgn_money(bonus + fee) if staff.size() < franchise_roster_cap() else "your roster was full"
        var fline := "The move for %s fell through: %s. They stay at %s." % [String(emp["name"]), why, company]
        _fr_log("BID FAILED: " + fline)
        return fline
    var c := _fr_company(key)
    (c["staff"] as Array).erase(emp)
    player["cash"] = float(player["cash"]) - bonus - fee
    var idx2 := _fr_rival_idx(key)
    if idx2 >= 0 and idx2 < rivals.size():
        rivals[idx2]["cash"] = float(rivals[idx2].get("cash", 0.0)) + fee
    emp["from_key"] = key
    emp["hired_year"] = year
    FStaff.set_morale(emp, 80.0, "fresh start")
    emp["contract"] = FContracts.make_contract(salary, years, year, "poached", bonus)
    var bc: Dictionary = bid.get("clauses", {})
    if not bc.is_empty():
        emp["contract"]["clauses"] = bc.duplicate()
    staff.append(emp)
    _fr_refresh_fx()
    _refresh_ui()
    var line := "%s joins you from %s: %s. Transfer fee paid: %s." % [String(emp["name"]), company, FContracts.deal_text(salary, years, bonus, _rgn_money), _rgn_money(fee)]
    _fr_log("POACHED: " + line)
    _v193_post("%s poaches %s from %s: %s" % [String(player.get("name", "You")), String(emp["name"]), company, FContracts.deal_text(salary, years, bonus, _v193_short)])
    _show_toast("%s didn't match. %s is yours!" % [company, String(emp["name"])])
    return line

# -- morale (v0.212) ----------------------------------------------------------------------

## Everyone on your roster takes the same hit (or lift).
func _fr_team_morale(delta: float, why: String) -> void:
    for raw in _fr_company("player").get("staff", []):
        FStaff.shift_morale(raw, delta, why)

## Where someone's mood is heading, and the biggest reason.
func franchise_morale_target(emp: Dictionary) -> Dictionary:
    var c := _fr_company("player")
    var target := float(FStaff.MORALE_NEUTRAL)
    var why := ""
    var biggest := 0.0
    var parts: Array = []
    if not bool(emp.get("founder", false)):
        var ratio := FStaff.salary(emp) / maxf(1.0, FContracts.market_salary(emp, 3))
        parts.append([clampf((ratio - 1.0) * 60.0, -25.0, 10.0), "underpaid" if ratio < 1.0 else "well paid"])
    else:
        parts.append([8.0, "founder"])
    parts.append([clampf(float(c.get("prestige", 0.0)) * 1.5, 0.0, 10.0), "a winning company"])
    parts.append([float(int(c.get("facility", 0))) * 1.0, "the training facility"])
    if float(franchise_salary_cap()) < FStaff.payroll_per_day(c.get("staff", [])) * 365.0:
        parts.append([-4.0, "the luxury tax talk"])
    for part in parts:
        target += float(part[0])
        if absf(float(part[0])) > biggest:
            biggest = absf(float(part[0]))
            why = String(part[1])
    return {"target": clampf(target, 5.0, 100.0), "why": why}

## Once a month moods drift a quarter of the way to where they're heading.
func _fr_morale_tick() -> void:
    for raw in _fr_company("player").get("staff", []):
        var emp: Dictionary = raw
        var t := franchise_morale_target(emp)
        var m := float(FStaff.morale(emp))
        var next := m + (float(t["target"]) - m) * 0.25
        FStaff.set_morale(emp, next, String(t["why"]) if absf(next - m) >= 1.0 else "")
        if int(next) < 35 and int(m) >= 35:
            _fr_log("MORALE: %s is miserable (%s). Rivals will notice." % [String(emp["name"]), String(emp.get("morale_why", "unhappy"))])
    # v0.213 Rival staff have moods too: pay, prestige and a strained budget.
    for i in range(rivals.size()):
        var key := "r%d" % i
        var c := _fr_company(key)
        if c.is_empty() or not bool(c.get("active", true)):
            continue
        var strained := FStaff.payroll_per_day(c.get("staff", [])) * 365.0 > _fr_payroll_budget(key)
        for raw in c.get("staff", []):
            var e: Dictionary = raw
            var target := float(FStaff.MORALE_NEUTRAL) + clampf(float(c.get("prestige", 0.0)) * 1.0, 0.0, 8.0) - (5.0 if strained else 0.0)
            var why := "a winning company" if float(c.get("prestige", 0.0)) >= 4.0 else ""
            if bool(e.get("founder", false)):
                target += 8.0
            else:
                var pay := clampf((FStaff.salary(e) / maxf(1.0, FContracts.market_salary(e, 3)) - 1.0) * 60.0, -25.0, 10.0)
                target += pay
                if pay < -6.0:
                    why = "underpaid"
            if strained and why == "":
                why = "budget cuts"
            var em := float(FStaff.morale(e))
            FStaff.set_morale(e, em + (clampf(target, 5.0, 100.0) - em) * 0.25, why)

# -- lifting morale and clauses (v0.213) ------------------------------------------------------

const BONUS_COOLDOWN_DAYS := 120.0
const TEAM_EVENT_COOLDOWN_DAYS := 90.0

func franchise_bonus_cost(emp: Dictionary) -> float:
    return maxf(5000.0, roundf(FStaff.salary(emp) * 0.08 / 500.0) * 500.0)

## A one-off retention bonus: cash now, +10 morale, once every four months.
func franchise_retention_bonus(emp_id: int) -> String:
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return "Not on the roster."
    if elapsed_campaign_days < float(emp.get("bonus_ready_day", 0.0)):
        return "%s had a bonus recently (again from %s)." % [String(emp["name"]), rgn_date_text(float(emp["bonus_ready_day"]))]
    var cost := franchise_bonus_cost(emp)
    if float(player.get("cash", 0.0)) < cost:
        return "A retention bonus costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    emp["bonus_ready_day"] = elapsed_campaign_days + BONUS_COOLDOWN_DAYS
    FStaff.shift_morale(emp, 10.0, "retention bonus")
    _refresh_ui()
    return "%s got a %s retention bonus: morale %d." % [String(emp["name"]), _rgn_money(cost), FStaff.morale(emp)]

func franchise_team_event_cost() -> float:
    return 3000.0 * float(maxi(1, (_fr_company("player").get("staff", []) as Array).size()))

func franchise_team_event_ready() -> float:
    return float(franchise.get("event_ready_day", 0.0))

## A team offsite: everyone +5 morale, once a quarter.
func franchise_team_event() -> String:
    if elapsed_campaign_days < franchise_team_event_ready():
        return "The last offsite was recent (next from %s)." % rgn_date_text(franchise_team_event_ready())
    var cost := franchise_team_event_cost()
    if float(player.get("cash", 0.0)) < cost:
        return "A team offsite costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    franchise["event_ready_day"] = elapsed_campaign_days + TEAM_EVENT_COOLDOWN_DAYS
    _fr_team_morale(5.0, "team offsite")
    _fr_log("TEAM OFFSITE: %s spent on the team; everyone's morale is up." % _rgn_money(cost))
    _refresh_ui()
    return "Team offsite for %s: everyone +5 morale." % _rgn_money(cost)

## The clauses you're putting on the table (FRONT OFFICE toggles).
func franchise_clause_draft() -> Dictionary:
    return franchise.get("clause_draft", {})

func franchise_toggle_clause(key: String) -> void:
    if not FContracts.CLAUSES.has(key):
        return
    var d: Dictionary = franchise.get("clause_draft", {})
    d[key] = not bool(d.get(key, false))
    if not bool(d[key]):
        d.erase(key)
    franchise["clause_draft"] = d

func _fr_apply_clauses(emp: Dictionary) -> void:
    var d := franchise_clause_draft()
    if d.is_empty():
        return
    (emp["contract"] as Dictionary)["clauses"] = d.duplicate()
    franchise["clause_draft"] = {}

## Exercise a team option: one more year at the same salary.
func franchise_exercise_option(emp_id: int) -> String:
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return "Not on the roster."
    var c: Dictionary = emp.get("contract", {})
    var cl: Dictionary = c.get("clauses", {})
    if not (cl.get("team_option", false) is bool and bool(cl.get("team_option", false))):
        return "No team option on that deal."
    if FContracts.years_left(emp, franchise_year()) > 1:
        return "The option opens in the last year of the deal."
    c["end"] = int(c["end"]) + 1
    c["years"] = int(c["years"]) + 1
    c["total"] = FContracts.total_of({"salary": c["salary"], "years": c["years"], "bonus": c.get("bonus", 0.0)})
    cl["team_option"] = "used"
    FStaff.shift_morale(emp, -2.0, "kept on the option")
    _fr_log("OPTION: you exercised %s's team option: one more year at %s, through %d." % [String(emp["name"]), _rgn_money(float(c["salary"])), int(c["end"])])
    _refresh_ui()
    return "%s stays through %d on the option." % [String(emp["name"]), int(c["end"])]

## Uptime bonuses at season end.
func _fr_pay_incentives(year: int) -> void:
    var up := float(_fr_snapshot("player").get("uptime", 0.0))
    for raw in _fr_company("player").get("staff", []):
        var emp: Dictionary = raw
        var cl: Dictionary = (emp.get("contract", {}) as Dictionary).get("clauses", {})
        if not bool(cl.get("incentive", false)):
            continue
        if up >= FContracts.INCENTIVE_UPTIME:
            var pay := roundf(FStaff.salary(emp) * FContracts.INCENTIVE_SHARE / 100.0) * 100.0
            player["cash"] = float(player.get("cash", 0.0)) - pay
            FStaff.shift_morale(emp, 3.0, "hit the uptime bonus")
            _fr_log("BONUS: %s earned the %d uptime bonus: %s (uptime %.1f%%)." % [String(emp["name"]), year, _rgn_money(pay), up * 100.0])
        else:
            FStaff.shift_morale(emp, -2.0, "missed the uptime bonus")

# -- the inbox (v0.213) -------------------------------------------------------------------------

## Everything waiting on you, most urgent first: {text, tab, emp (id or -1), key (rival), urgent}.
func franchise_inbox() -> Array:
    var out: Array = []
    var now := elapsed_campaign_days
    var year := franchise_year()
    for raw in franchise.get("poach", []):
        var pc: Dictionary = raw
        var emp := _fr_find(int(pc["emp_id"]))
        if not emp.is_empty():
            out.append({"text": "%s is trying to poach %s. They decide by %s." % [String((pc["offer"] as Dictionary)["company"]), String(emp["name"]), rgn_date_text(float(pc["decide"]))],
                "tab": "roster", "emp": int(emp["id"]), "urgent": true, "kind": "POACH"})
    for raw in franchise.get("bids", []):
        var bid: Dictionary = raw
        var who := franchise_person(int(bid["emp_id"]))
        if not who.is_empty():
            out.append({"text": "Your bid for %s: %s can match until %s." % [String(who["emp"]["name"]), String(bid["company"]), rgn_date_text(float(bid["decide"]))],
                "tab": "rivals", "emp": int(bid["emp_id"]), "key": String(bid["key"]), "urgent": false, "kind": "BID"})
    for raw in _fr_company("player").get("staff", []):
        var e: Dictionary = raw
        if bool(e.get("founder", false)):
            continue
        var m := FStaff.morale(e)
        if m < 52:
            out.append({"text": "%s is %s (%d): %s." % [String(e["name"]), FStaff.mood(m).to_lower(), m, String(e.get("morale_why", "unhappy"))],
                "tab": "roster", "emp": int(e["id"]), "urgent": m < 35, "kind": "MORALE"})
        var left := FContracts.years_left(e, year)
        if left <= 1:
            var opt := FContracts.has_clause(e, "team_option")
            out.append({"text": "%s's deal ends this season.%s" % [String(e["name"]), " You hold a team option." if opt else " Extend or they hit free agency."],
                "tab": "roster", "emp": int(e["id"]), "urgent": false, "kind": "CONTRACT"})
    var tax := franchise_luxury_tax()
    if tax > 0.0:
        out.append({"text": "Payroll is over the soft cap: %s a year in luxury tax." % _rgn_money(tax), "tab": "payroll", "emp": -1, "urgent": true, "kind": "CAP"})
    var dates := franchise_draft_dates(-1)
    var d: Dictionary = franchise.get("draft", {})
    var state := String(d.get("state", ""))
    if state == "live" and franchise_draft_on_clock() == "player":
        out.append({"text": "Draft day: you're on the clock.", "tab": "draft", "emp": -1, "urgent": true, "kind": "DRAFT"})
    elif float(dates["draft"]) > now and float(dates["draft"]) - now <= 45.0:
        out.append({"text": "Draft day is %s. Scout the class." % rgn_date_text(float(dates["draft"])), "tab": "draft", "emp": -1, "urgent": false, "kind": "DRAFT"})
    elif float(dates["announce"]) > now and float(dates["announce"]) - now <= 30.0:
        out.append({"text": "The draft class is announced %s." % rgn_date_text(float(dates["announce"])), "tab": "draft", "emp": -1, "urgent": false, "kind": "DRAFT"})
    if now >= franchise_team_event_ready() and FStaff.average_morale(_fr_company("player").get("staff", [])) < 60.0:
        out.append({"text": "Team morale is low. A team offsite would help.", "tab": "payroll", "emp": -1, "urgent": false, "kind": "MORALE"})
    out.append_array(corp_inbox())
    for raw in out:
        var it: Dictionary = raw
        if not it.has("cat"):
            it["cat"] = INBOX_CATS.get(String(it["kind"]), "STAFF")
    out.sort_custom(func(a, b) -> bool: return bool(a["urgent"]) and not bool(b["urgent"]))
    return out

## Recent front-office news, newest first.
func franchise_recent_log(n: int = 14) -> Array:
    var log: Array = franchise.get("log", [])
    var out: Array = log.slice(maxi(0, log.size() - n))
    out.reverse()
    return out

## Next season's payroll before you sign anyone: deals still running, what
## it would take to re-sign the people whose deals end, and the tax on that.
func franchise_payroll_forecast() -> Dictionary:
    var next_year := franchise_year() + 1
    var committed := 0.0
    var resign := 0.0
    var expiring: Array = []
    for raw in _fr_company("player").get("staff", []):
        var e: Dictionary = raw
        var c: Dictionary = e.get("contract", {})
        if bool(e.get("founder", false)) or c.is_empty():
            continue
        if int(c.get("end", 0)) >= next_year:
            committed += float(c.get("salary", 0.0))
        else:
            # A year older and better: what the market would ask for them.
            var ask := FContracts.market_salary(e, 3) * (1.0 + maxf(0.0, 60.0 - float(FStaff.morale(e))) / 200.0)
            resign += ask
            expiring.append({"name": String(e["name"]), "now": FStaff.salary(e), "ask": roundf(ask / 500.0) * 500.0, "option": FContracts.has_clause(e, "team_option")})
    var cap := franchise_salary_cap()
    var projected := committed + resign
    return {"year": next_year, "committed": committed, "resign": resign, "projected": projected, "cap": cap,
        "tax": maxf(0.0, projected - cap) * LUXURY_TAX_RATE, "expiring": expiring}

# -- the salary cap (v0.212) --------------------------------------------------------------

## A soft cap that grows with your fleet. Payroll above it pays a luxury tax.
const LUXURY_TAX_RATE := 0.5

func franchise_salary_cap() -> float:
    return 300000.0 + float(int(player.get("machines", 0))) * 1000.0

## The yearly luxury tax at today's payroll.
func franchise_luxury_tax() -> float:
    var payroll := FStaff.payroll_per_day(_fr_company("player").get("staff", [])) * 365.0
    return maxf(0.0, payroll - franchise_salary_cap()) * LUXURY_TAX_RATE

## Salary already promised for each of the next `n` seasons.
func franchise_commitments(n: int = 6) -> Array:
    var year := franchise_year()
    var out: Array = []
    for i in range(n):
        var y := year + i
        var total := 0.0
        var people := 0
        for raw in _fr_company("player").get("staff", []):
            var emp: Dictionary = raw
            var c: Dictionary = emp.get("contract", {})
            if bool(emp.get("founder", false)) or c.is_empty():
                continue
            if int(c.get("start", year)) <= y and int(c.get("end", year)) >= y:
                total += float(c.get("salary", 0.0))
                people += 1
        out.append({"year": y, "salary": total, "people": people})
    return out

## Contracts that ran out at the end of the season.
func _fr_expire_contracts(key: String, next_year: int) -> void:
    var c := _fr_company(key)
    var staff: Array = c["staff"]
    var avg := FStaff.average_ovr(staff)
    for emp in staff.duplicate():
        if bool(emp.get("founder", false)) or FContracts.years_left(emp, next_year) > 0:
            continue
        if key != "player" and bool(c.get("active", true)) and float(FStaff.overall(emp)) >= avg - 3.0 \
                and franchise_rng.randf() < 0.6 and _fr_cash(key) > FContracts.market_salary(emp, 3) * 4.0 \
                and _fr_can_afford(key, FContracts.market_salary(emp, 3) - FStaff.salary(emp)):
            var offer := FContracts.rival_offer(emp, _fr_ctx(emp, key), key, franchise_rng, elapsed_campaign_days)
            emp["contract"] = FContracts.make_contract(float(offer["salary"]), int(offer["years"]), next_year, "re-signed")
            continue
        staff.erase(emp)
        _fr_to_market(emp, "contract expired", String(c["name"]), key, 10.0, 45.0)
        if key == "player":
            _fr_log("FREE AGENT: %s's contract ran out. They are on the market (FREE AGENCY tab) and remember you." % String(emp["name"]))

func _fr_contract_year_notice(year: int) -> void:
    var names: Array = []
    for emp in _fr_company("player").get("staff", []):
        if FContracts.expiring(emp, year):
            names.append(String(emp["name"]))
    if not names.is_empty():
        _fr_log("CONTRACT YEAR: %s enter%s the last year of their deal%s. Extend from ROSTER before 31 Dec." % [", ".join(names), "s" if names.size() == 1 else "", "" if names.size() == 1 else "s"])

# -- the draft ---------------------------------------------------------------------------

func franchise_draft_dates(year: int = -1) -> Dictionary:
    var y := franchise_year() if year < 0 else year
    return {"announce": _fr_day_of(y, FContracts.DRAFT_ANNOUNCE.x, FContracts.DRAFT_ANNOUNCE.y),
        "draft": _fr_day_of(y, FContracts.DRAFT_DAY.x, FContracts.DRAFT_DAY.y), "year": y}

## Worst first: last season's Company of the Year scores, or this season's so far.
func _fr_draft_order() -> Array:
    var hist: Array = franchise.get("history", [])
    var table := {}
    if not hist.is_empty():
        table = (hist[-1] as Dictionary)["table"]
    else:
        for key in franchise["companies"]:
            var c: Dictionary = franchise["companies"][key]
            if bool(c.get("active", true)):
                table[key] = FLeague.season_values(c["acc"], _fr_snapshot(key))
    var scores := FLeague.coty_scores(table)
    var keys: Array = []
    for k in scores:
        if bool(_fr_company(String(k)).get("active", true)):
            keys.append(String(k))
    keys.sort_custom(func(a, b) -> bool: return float(scores[a]) < float(scores[b]))
    return keys

func _fr_draft_tick() -> void:
    var dates := franchise_draft_dates()
    var d: Dictionary = franchise.get("draft", {})
    var year := int(dates["year"])
    if int(d.get("year", 0)) != year and elapsed_campaign_days >= float(dates["announce"]) and elapsed_campaign_days < float(dates["draft"]) + 30.0:
        _fr_draft_announce(year)
        d = franchise["draft"]
    if String(d.get("state", "")) == "scouting" and elapsed_campaign_days >= float(dates["draft"]):
        d["state"] = "live"
        _fr_log("DRAFT DAY: the %d Hash Race Draft is under way." % year)
        _fr_draft_run(false)

func _fr_draft_announce(year: int) -> void:
    var base := _fr_draft_order()
    var order: Array = []
    for r in range(FContracts.DRAFT_ROUNDS):
        order += base
    var c := _fr_company("player")
    var quality := clampf(0.42 + float(year - RGN_START_YEAR) * 0.005, 0.4, 0.55)
    var klass := FContracts.draft_class(franchise_rng, _fr_next_id, year, order.size() + 8, quality)
    var spread := maxi(2, 9 - int(c.get("facility", 0)) - int(float(c.get("prestige", 0.0)) * 0.3))
    for emp in klass:
        FContracts.scout_range(emp, franchise_rng, spread)
    klass.sort_custom(func(a, b) -> bool: return _fr_board_value(a) > _fr_board_value(b))
    franchise["draft"] = {"year": year, "state": "scouting", "class": klass, "order": order, "pick": 0, "picks": [], "waiting": false}
    var mine: Array = []
    for i in range(order.size()):
        if String(order[i]) == "player":
            mine.append(i + 1)
    _fr_log("DRAFT CLASS: %d graduates declared for the %d draft (1 June). You pick %s. Scout them in FRANCHISE ▸ DRAFT." % [klass.size(), year,
        ", ".join(mine.map(func(n) -> String: return "#%d" % n))])
    var top: Dictionary = klass[0]
    franchise["bolt_pending"] = {"id": "draft_class", "pages": [
        "Boss! The %d draft class just graduated: %d engineers and analysts. The headliner is %s, a %s out of %s." % [year, klass.size(), String(top["name"]), String(FStaff.SPECIALTIES[String(top["specialty"])]["name"]).to_lower(), String(top["school"])],
        "Draft day is 1 June, and we pick %s. The worst record picks first, so losing this season has one silver lining." % ", ".join(mine.map(func(n) -> String: return "#%d" % n)),
        "Open FRANCHISE (F7) and go to DRAFT. A scouting visit narrows a prospect's ceiling and tells you how hard they work. Potential on paper isn't everything!",
    ]}

## Mock-draft board value as your scouts see it.
func _fr_board_value(emp: Dictionary) -> float:
    return float(int(emp.get("pot_lo", emp["pot"])) + int(emp.get("pot_hi", emp["pot"]))) * 0.5 * 0.65 + float(FStaff.overall(emp)) * 0.35

func franchise_draft_available() -> Array:
    var out: Array = []
    for e in (franchise.get("draft", {}) as Dictionary).get("class", []):
        if not (e as Dictionary).has("drafted_by"):
            out.append(e)
    return out

func franchise_draft_on_clock() -> String:
    var d: Dictionary = franchise.get("draft", {})
    if String(d.get("state", "")) != "live" or int(d.get("pick", 0)) >= (d.get("order", []) as Array).size():
        return ""
    return String(d["order"][int(d["pick"])])

## Run picks until it's your turn (or to the end with `auto_player`).
func _fr_draft_run(auto_player: bool) -> void:
    var d: Dictionary = franchise["draft"]
    var order: Array = d["order"]
    while int(d["pick"]) < order.size():
        var key := String(order[int(d["pick"])])
        if franchise_draft_available().is_empty():
            break
        if key == "player":
            if not auto_player:
                d["waiting"] = true
                franchise["draft_open_pending"] = true
                return
            # v0.210 Your scouts only pick for you if you can fund a year of it.
            var mine := _fr_draft_best("player")
            var rc := FContracts.rookie_contract(mine, int(d["pick"]) + 1, int(d["year"])) if not mine.is_empty() else {}
            if not mine.is_empty() and float(player.get("cash", 0.0)) < float(rc["salary"]) + float(rc["bonus"]):
                _fr_log("DRAFT: your scouts passed at #%d. A rookie deal (%s) is more than the cash on hand." % [int(d["pick"]) + 1,
                    FContracts.deal_text(float(rc["salary"]), int(rc["years"]), float(rc["bonus"]), _rgn_money)])
                _fr_draft_record_pass("player")
                continue
            _fr_draft_take("player", mine, true)
            continue
        var best_r := _fr_draft_best(key)
        var afford := best_r.is_empty() or _fr_can_afford(key, float(FContracts.rookie_contract(best_r, int(d["pick"]) + 1, int(d["year"]))["salary"]))
        if not bool(_fr_company(key).get("active", true)) or not _fr_rival_room(key, 2) or not afford:
            _fr_draft_record_pass(key)
            continue
        _fr_draft_take(key, _fr_draft_best(key), false)
    _fr_draft_finish()

func _fr_draft_best(key: String) -> Dictionary:
    var best: Dictionary = {}
    var best_v := -1.0
    var staff: Array = _fr_company(key).get("staff", [])
    for e in franchise_draft_available():
        var v := FContracts.draft_value(e, staff, franchise_rng) if key != "player" else _fr_board_value(e)
        if v > best_v:
            best_v = v
            best = e
    return best

func _fr_draft_take(key: String, emp: Dictionary, auto: bool) -> void:
    var d: Dictionary = franchise["draft"]
    var pick := int(d["pick"]) + 1
    d["pick"] = pick
    if emp.is_empty():
        return
    var c := _fr_company(key)
    var year := int(d["year"])
    var contract := FContracts.rookie_contract(emp, pick, year)
    emp["drafted_by"] = key
    var per_round := maxi(1, int(float((d["order"] as Array).size()) / float(FContracts.DRAFT_ROUNDS)))
    var rnd := 1 + int(float(pick - 1) / float(per_round))
    (d["picks"] as Array).append({"pick": pick, "round": rnd, "key": key, "company": String(c["name"]), "name": String(emp["name"]),
        "ovr": FStaff.overall(emp), "pot": int(emp["pot"]), "specialty": String(emp["specialty"]), "auto": auto, "school": String(emp.get("school", ""))})
    var rookie := emp.duplicate(true)
    rookie.erase("drafted_by")
    rookie.erase("pot_lo")
    rookie.erase("pot_hi")
    rookie["contract"] = contract
    rookie["hired_year"] = year
    rookie["drafted"] = {"year": year, "pick": pick, "round": rnd}
    (c["staff"] as Array).append(rookie)
    if key == "player":
        player["cash"] = float(player.get("cash", 0.0)) - float(contract["bonus"])
        _fr_log("DRAFTED #%d: %s, %s from %s (%d OVR). Rookie deal: %s.%s" % [pick, String(emp["name"]),
            String(FStaff.SPECIALTIES[String(emp["specialty"])]["name"]), String(emp["school"]), FStaff.overall(emp),
            FContracts.deal_text(float(contract["salary"]), int(contract["years"]), float(contract["bonus"]), _rgn_money), "  (your scouts made the pick)" if auto else ""])
    _v193_post("DRAFT #%d: %s selects %s (%s, %s)" % [pick, String(c["name"]), String(emp["name"]), String(FStaff.SPECIALTIES[String(emp["specialty"])]["name"]), String(emp["school"])])
    _fr_refresh_fx()

func _fr_draft_finish() -> void:
    var d: Dictionary = franchise["draft"]
    if String(d.get("state", "")) == "done":
        return
    d["state"] = "done"
    d["waiting"] = false
    franchise["draft_open_pending"] = false
    var undrafted := franchise_draft_available()
    for e in undrafted:
        e["drafted_by"] = "undrafted"
        var free := (e as Dictionary).duplicate(true)
        free.erase("drafted_by")
        _fr_to_market(free, "undrafted graduate", "", "", 5.0, 35.0)
    var lines: Array = []
    for p in d["picks"]:
        if int(p["round"]) == 1 or String(p["key"]) == "player":
            lines.append("#%d %s%s: %s, %s (%d OVR)" % [int(p["pick"]), String(p["company"]), " (YOU)" if String(p["key"]) == "player" else "",
                String(p["name"]), String(FStaff.SPECIALTIES[String(p["specialty"])]["name"]), int(p["ovr"])])
    lines.append("%d undrafted graduates are now free agents." % undrafted.size())
    franchise["draft_summary"] = {"year": int(d["year"]), "lines": lines}
    franchise["draft_summary_pending"] = true
    _fr_log("DRAFT COMPLETE: %d picks. Undrafted graduates join free agency." % (d["picks"] as Array).size())

## Your pick. Returns a status line.
func franchise_draft_pick(emp_id: int) -> String:
    if franchise_draft_on_clock() != "player":
        return "You're not on the clock."
    var target: Dictionary = {}
    for e in franchise_draft_available():
        if int(e["id"]) == emp_id:
            target = e
    if target.is_empty():
        return "That prospect is gone."
    if (_fr_company("player")["staff"] as Array).size() >= franchise_roster_cap():
        return "Roster full (%d). Release someone or PASS." % franchise_roster_cap()
    var bonus := float(FContracts.rookie_contract(target, int(franchise["draft"]["pick"]) + 1, int(franchise["draft"]["year"]))["bonus"])
    if float(player.get("cash", 0.0)) < bonus:
        return "The rookie signing bonus is %s. PASS if you can't cover it." % _rgn_money(bonus)
    franchise["draft"]["waiting"] = false
    var name := String(target["name"])
    _fr_draft_take("player", target, false)
    _fr_draft_run(false)
    return "You drafted %s." % name

func franchise_draft_pass() -> String:
    if franchise_draft_on_clock() != "player":
        return "You're not on the clock."
    franchise["draft"]["waiting"] = false
    _fr_draft_record_pass("player")
    _fr_draft_run(false)
    return "You passed."

func _fr_draft_record_pass(key: String) -> void:
    var d: Dictionary = franchise["draft"]
    (d["picks"] as Array).append({"pick": int(d["pick"]) + 1, "round": 0, "key": key, "company": String(_fr_company(key).get("name", key)),
        "name": "(pass)", "ovr": 0, "pot": 0, "specialty": "mining_ops", "auto": false, "school": ""})
    d["pick"] = int(d["pick"]) + 1

func franchise_draft_auto() -> String:
    if franchise_draft_on_clock() != "player":
        return "You're not on the clock."
    var best := _fr_draft_best("player")
    return franchise_draft_pick(int(best["id"])) if not best.is_empty() else franchise_draft_pass()

## A scouting visit: the real ceiling (within a point) and work ethic.
func franchise_scout_person(emp_id: int) -> String:
    var who := franchise_person(emp_id)
    if who.is_empty() or String(who["where"]) == "roster":
        return "Nobody to scout."
    var emp: Dictionary = who["emp"]
    if bool(emp.get("scouted", false)):
        return "Already scouted."
    var cost := franchise_scout_person_cost()
    if float(player.get("cash", 0.0)) < cost:
        return "A scouting visit costs %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    emp["scouted"] = true
    var pot := int(emp["pot"])
    emp["pot_lo"] = maxi(FStaff.overall(emp), pot - 1)
    emp["pot_hi"] = mini(FStaff.MAX_RATING, pot + 1)
    _refresh_ui()
    return "Scouted %s: POT %d-%d. %s." % [String(emp["name"]), int(emp["pot_lo"]), int(emp["pot_hi"]), FContracts.ethic_text(emp)]

func franchise_scout_person_cost() -> float:
    return 6000.0 * float(1 + int(_fr_company("player").get("facility", 0)))

func franchise_report(emp_id: int) -> Array:
    var who := franchise_person(emp_id)
    if who.is_empty():
        return []
    var hof: Array = []
    for h in franchise.get("hof", []):
        hof.append(String(h["name"]))
    var emp: Dictionary = who["emp"]
    return FContracts.report(emp, franchise_year(), bool(emp.get("scouted", false)) or String(who["where"]) == "roster", hof)

# -- the front office: BOLT's scripts, draft day, talks closing ------------------------------

## F7 and the drawer: BOLT gives the tour the first time.
func franchise_request_open(tab: String = "leaders") -> void:
    if not bool(player.get("franchise_intro_done", false)) and _fr_bolt_say("franchise_intro", FRANCHISE_SCRIPT_INTRO):
        franchise["after_script_tab"] = tab
        return
    open_franchise(tab)

func _fr_bolt_say(id: String, pages: Array) -> bool:
    if not is_instance_valid(tutorial_bot) or not tutorial_bot.has_method("start_script") or not tutorial_can_start() or tutorial_talking():
        return false
    if DisplayServer.get_name() == "headless":
        return false
    tutorial_bot.call("start_script", id, pages)
    return true

## BOLT finished (or was skipped) on a franchise script.
func tutorial_script_finished(id: String) -> void:
    if id == "franchise_intro":
        player["franchise_intro_done"] = true
        open_franchise(String(franchise.get("after_script_tab", "leaders")))

func _fr_process_front_office() -> void:
    if live_quarter_confirmation_pending or _negotiation_is_active() or someone_talking():
        return
    var talks: Dictionary = franchise.get("talks", {})
    if not talks.is_empty():
        franchise["talks"] = {}
        open_franchise(String(talks.get("tab", "free_agency")))
        if is_instance_valid(franchise_panel) and String(talks.get("message", "")) != "":
            franchise_panel.call("show_status", String(talks["message"]))
        return
    var d: Dictionary = franchise.get("draft", {})
    if bool(franchise.get("draft_open_pending", false)):
        franchise["draft_open_pending"] = false
        open_franchise("draft")
        return
    # Left the draft while on the clock: the scouts make the pick.
    if bool(d.get("waiting", false)) and not franchise_open():
        d["waiting"] = false
        _fr_draft_take("player", _fr_draft_best("player"), true)
        _fr_draft_run(false)
        return
    if bool(franchise.get("draft_summary_pending", false)) and not franchise_open():
        franchise["draft_summary_pending"] = false
        var sm: Dictionary = franchise.get("draft_summary", {})
        _open_message("%d HASH RACE DRAFT" % int(sm.get("year", 0)), "\n".join(sm.get("lines", [])) + "\n\nRookies are on your ROSTER. F7 ▸ DRAFT for every pick.")
        return
    var bolt: Dictionary = franchise.get("bolt_pending", {})
    if not bolt.is_empty() and not franchise_open() and not (is_instance_valid(dialog_panel) and dialog_panel.visible):
        if _fr_bolt_say(String(bolt["id"]), bolt["pages"]) or DisplayServer.get_name() == "headless":
            franchise["bolt_pending"] = {}

# ==========================================================================
# v0.203 The training facility stands on a lot you own. It is a lot business
# ("training" in lot_catalog.gd) that grows in place one level at a time, as
# far as the lot has room for. Staff train at the last finished level while
# an upgrade is under construction. One facility per company.
# ==========================================================================

## The lot your training facility stands on ("" if none).
func franchise_facility_lot() -> String:
    for id in rgn_lots.keys():
        if String((rgn_lots[id] as Dictionary).get("biz", "")) == "training":
            return String(id)
    return ""

## Build Lv1 on an empty lot, or the next level where it stands.
func franchise_build_facility(lot_id: String) -> String:
    var lot_def := RGN_LOT_CATALOG.lot(lot_id)
    if lot_def.is_empty():
        return "No such lot."
    if not rgn_lots.has(lot_id):
        return "Buy %s first: walk onto it and press E." % String(lot_def["name"])
    var l: Dictionary = rgn_lots[lot_id]
    var here := String(l.get("biz", ""))
    var at := franchise_facility_lot()
    if at != "" and at != lot_id:
        return "Your training facility is at %s. Upgrade it there, or demolish it first." % String(RGN_LOT_CATALOG.lot(at)["name"])
    if here != "" and here != "training":
        return "%s already has a %s." % [String(lot_def["name"]), String(RGN_LOT_CATALOG.business(here)["name"])]
    if here == "training" and float(l.get("days_left", 0.0)) > 0.0:
        return "The %s is still under construction (%d days)." % [String(RGN_LOT_CATALOG.training_spec(int(l.get("level", 1)))["name"]), int(ceil(float(l["days_left"])))]
    var level := (int(l.get("level", 1)) + 1) if here == "training" else 1
    if level > 5:
        return "Your Advanced Technology Institute is the best there is."
    if not RGN_LOT_CATALOG.training_fits(lot_def, level):
        var spec0 := RGN_LOT_CATALOG.training_spec(level)
        return "%s (%s) has no room for a %s: it needs %s+ and a wider plot. Lots that fit: %s." % [String(lot_def["name"]), UNITS.land(rgn_lot_acres(lot_id)),
            String(spec0["name"]), UNITS.land(float(spec0["min_acres"])), ", ".join(franchise_lots_for_level(level))]
    var q := franchise_facility_quote(level)
    if float(player.get("cash", 0.0)) < float(q["cost"]):
        return "The %s costs %s." % [String(q["name"]), _rgn_money(float(q["cost"]))]
    player["cash"] = float(player["cash"]) - float(q["cost"])
    l["biz"] = "training"
    l["level"] = level
    l["days_left"] = float(q["days"])
    l["built"] = float(l.get("built", 0.0)) + float(q["cost"])
    rgn_lots[lot_id] = l
    _fr_sync_facility()
    _fr_log("BUILDING: %s on %s for %s, open in %d days.%s" % [String(q["name"]), String(lot_def["name"]), _rgn_money(float(q["cost"])), int(ceil(float(q["days"]))),
        "  Staff keep training at Lv%d meanwhile." % (level - 1) if level > 1 else ""])
    _refresh_ui()
    return "Building a %s on %s: %s, open in %d days (XP x%.2f)." % [String(q["name"]), String(lot_def["name"]), _rgn_money(float(q["cost"])), int(ceil(float(q["days"]))), float(q["mult"])]

## Cost and build days (your construction staff cut both), upkeep and power.
func franchise_facility_quote(level: int) -> Dictionary:
    var spec := RGN_LOT_CATALOG.training_spec(level)
    var bm := float(franchise_effects("player").get("build_mult", 1.0)) if not franchise.is_empty() else 1.0
    spec["cost"] = roundf(float(spec["cost"]) * bm / 100.0) * 100.0
    spec["days"] = float(spec["days"]) * bm
    return spec

## Names of the lots with room for a facility of `level`.
func franchise_lots_for_level(level: int) -> Array:
    var out: Array = []
    for l in RGN_LOT_CATALOG.all_lots():
        if RGN_LOT_CATALOG.training_fits(l, level):
            out.append("%s (%s)" % [String(l["name"]), String(l["region"])])
    return out

## Every lot with what it could hold, for the TRAINING tab.
func franchise_facility_sites() -> Array:
    var out: Array = []
    for l in RGN_LOT_CATALOG.all_lots():
        var id := String(l["id"])
        var st := rgn_lot_state(id)
        out.append({"id": id, "name": String(l["name"]), "region": String(l["region"]), "acres": rgn_lot_acres(id), "max": RGN_LOT_CATALOG.training_max_level(l),
            "owned": bool(st["owned"]), "biz": String(st["biz"]), "price": rgn_lot_price(id)})
    # Your own lots first: the panel has room for 15 of them.
    out.sort_custom(func(a, b) -> bool:
        if bool(a["owned"]) != bool(b["owned"]):
            return bool(a["owned"])
        return int(a["max"]) > int(b["max"]) or (int(a["max"]) == int(b["max"]) and float(a["price"]) < float(b["price"])))
    return out

## The franchise level is whatever has finished building on the lot. Old
## saves with a facility but no lot get its cost back: it has to stand
## somewhere you own now.
func _fr_sync_facility() -> void:
    var c := _fr_company("player")
    if c.is_empty():
        return
    var at := franchise_facility_lot()
    var level := 0
    if at != "":
        var l: Dictionary = rgn_lots[at]
        level = int(l.get("level", 1))
        if float(l.get("days_left", 0.0)) > 0.0:
            level -= 1
    elif int(c.get("facility", 0)) > 0 and not bool(franchise.get("facility_on_lot", false)):
        var refund := 0.0
        for lv in range(1, int(c["facility"]) + 1):
            refund += float(FStaff.facility(lv)["cost"])
        player["cash"] = float(player.get("cash", 0.0)) + refund
        _fr_log("TRAINING FACILITY: it now has to stand on a lot you own. %s refunded; build it on a lot from FRANCHISE > TRAINING." % _rgn_money(refund))
    franchise["facility_on_lot"] = true
    if int(c.get("facility", 0)) != level:
        if level > int(c.get("facility", 0)) and at != "":
            var spec := RGN_LOT_CATALOG.training_spec(level)
            _fr_log("OPEN: %s Lv%d at %s. Staff XP x%.2f." % [String(spec["name"]), level, String(RGN_LOT_CATALOG.lot(at)["name"]), float(spec["mult"])])
        c["facility"] = level
        _fr_refresh_fx()
        if is_instance_valid(franchise_hq):
            franchise_hq.queue_redraw()

## Levels, upkeep and power come from the generic lot levels (v0.204);
## your construction staff cut the training facility's cost and build time.
func rgn_biz_quote(id: String, biz_id: String, level: int = 0) -> Dictionary:
    var q: Dictionary = super.rgn_biz_quote(id, biz_id, level)
    if biz_id != "training" or q.is_empty():
        return q
    var spec := franchise_facility_quote(int(q["level"]))
    q["cost"] = float(spec["cost"])
    q["days"] = float(spec["days"])
    q["payback"] = -1.0
    return q

func rgn_build_business(id: String, biz_id: String) -> String:
    var blocked := _rnd_build_block(id, biz_id)
    if blocked != "":
        return blocked
    if biz_id == "training":
        return franchise_build_facility(id)
    var msg: String = super.rgn_build_business(id, biz_id)
    var tail := msg.find(", then about")
    if biz_id == "rnd" and tail >= 0:
        msg = msg.left(tail).replace(" a R&D", " an R&D").replace(" to a Adv", " to an Adv") + ", then your research and chip design run faster for about %s a month." % _rgn_money(-float(rgn_biz_quote(id, "rnd", int((rgn_lots[id] as Dictionary).get("level", 1)))["net"]))
    return msg

func rgn_demolish_business(id: String) -> String:
    var out: String = super.rgn_demolish_business(id)
    _fr_sync_facility()
    return out

func rgn_sell_lot(id: String) -> String:
    var out: String = super.rgn_sell_lot(id)
    _fr_sync_facility()
    return out

func rgn_lot_sign(id: String) -> Dictionary:
    var sign: Dictionary = super.rgn_lot_sign(id)
    var st := rgn_lot_state(id)
    if String(st.get("biz", "")) == "rnd" and rnd_lab_level() > 0:
        sign["line"] = "open • research x%.2f • press E" % research_points_mult()
        return sign
    if String(st.get("biz", "")) != "training":
        return sign
    var spec := RGN_LOT_CATALOG.training_spec(int(st["level"]))
    if bool(st["open"]) and not bool(st["upgrading"]):
        sign["line"] = "open • staff XP x%.2f • press E" % float(spec["mult"])
    return sign


# ==========================================================================
# v0.205 Personal vehicles (systems/vehicles.gd). Bought once, kept in the
# player's garage (player["vehicles"]); the one being ridden is
# player["riding"]. You steer them yourself, in HQ City and on every region
# map, at a multiple of walking speed. V gets on and off; with nothing to
# ride (or SHIFT+V) it opens the dealer (vehicle_shop.gd).
# ==========================================================================

const VEHICLES = preload("res://systems/vehicles.gd")
## v0.214 Display units (metric or imperial), a saved preference; UNITS
## is declared in world_overworld.gd.
var units_installed := false

func units_imperial() -> bool:
    return UNITS.imperial()

## save=false is for tests: it changes the display for this run only.
func units_set_imperial(on: bool, save: bool = true) -> void:
    UNITS.set_imperial(on, save)
    _units_refresh()

func units_toggle() -> void:
    units_set_imperial(not UNITS.imperial())

func _units_refresh() -> void:
    if is_instance_valid(drawer_panel):
        for child in drawer_panel.get_children():
            if child is Button and String((child as Button).text).begins_with("UNITS"):
                (child as Button).text = "UNITS: %s" % UNITS.system_name()

## Adds a UNITS slot to the MENU drawer, under WARDROBE.
func _try_install_wardrobe() -> void:
    super._try_install_wardrobe()
    if units_installed or not wardrobe_installed or not is_instance_valid(drawer_panel):
        return
    units_installed = true
    drawer_panel.size.y += 44.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "CLEAR PANELS":
            (child as Button).position.y += 44.0
    _add_menu_button("UNITS: %s" % UNITS.system_name(), 494.0, Callable(self, "units_toggle"))
    # v0.217 Difficulty sliders and the market and service desk.
    drawer_panel.size.y += 88.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "CLEAR PANELS":
            (child as Button).position.y += 88.0
    _add_menu_button("DIFFICULTY: %s" % diff_label(), 538.0, Callable(self, "open_difficulty"))
    _add_menu_button("MARKET & SERVICE DESK  [K / J]", 582.0, Callable(self, "open_ops_desk").bind("market"))
    # v0.218 The picture shop catalog.
    drawer_panel.size.y += 44.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "CLEAR PANELS":
            (child as Button).position.y += 44.0
    _add_menu_button("SHOP CATALOG  [B]", 626.0, Callable(self, "open_shop_catalog").bind("ALL"))
    # v0.220 Build mode.
    drawer_panel.size.y += 44.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "CLEAR PANELS":
            (child as Button).position.y += 44.0
    _add_menu_button("BUILD MODE  [U]", 670.0, Callable(self, "_build_from_menu"))
    # v0.223 Your company name and the HASHWIRE archive share rows with the
    # shop and build mode (half width), so the drawer stays on screen.
    for child in drawer_panel.get_children():
        if child is Button and (String((child as Button).text).begins_with("SHOP CATALOG") or String((child as Button).text).begins_with("BUILD MODE")):
            (child as Button).size.x = 119.0
            (child as Button).add_theme_font_size_override("font_size", 11)
    var rn := _add_menu_button("BRAND & NAME", 626.0, Callable(self, "open_news_desk").bind("brand", ""))
    var hw := _add_menu_button("HASHWIRE  [I]", 670.0, Callable(self, "open_news_desk").bind("news", ""))
    for b in [rn, hw]:
        (b as Button).position.x = 137.0
        (b as Button).size.x = 119.0
        (b as Button).add_theme_font_size_override("font_size", 11)
    # v0.225 The career screen (scorecard, milestones, fleet companies)
    # shares the market desk's row.
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text).begins_with("MARKET & SERVICE"):
            (child as Button).size.x = 119.0
            (child as Button).text = "MARKET DESK [K]"
            (child as Button).add_theme_font_size_override("font_size", 11)
    var cr := _add_menu_button("CAREER  [Z]", 582.0, Callable(self, "open_career_desk").bind(""))
    (cr as Button).position.x = 137.0
    (cr as Button).size.x = 119.0
    (cr as Button).add_theme_font_size_override("font_size", 11)
    # v0.226 The mining pool and the chip lab share the units and
    # difficulty rows.
    for child in drawer_panel.get_children():
        if child is Button and (String((child as Button).text).begins_with("UNITS:") or String((child as Button).text).begins_with("DIFFICULTY:")):
            (child as Button).size.x = 119.0
            (child as Button).add_theme_font_size_override("font_size", 11)
    var mp := _add_menu_button("MINING POOL [F8]", 494.0, Callable(self, "open_pool_desk").bind(""))
    var cl := _add_menu_button("CHIP LAB  [F9]", 538.0, Callable(self, "open_chip_lab").bind(""))
    # v0.229 The operations desk shares the CLEAR PANELS row.
    var clear_y := drawer_panel.size.y - 44.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "CLEAR PANELS":
            clear_y = (child as Button).position.y
            (child as Button).size.x = 119.0
            (child as Button).add_theme_font_size_override("font_size", 11)
    var od := _add_menu_button("OPS DESK [F10]", clear_y, Callable(self, "open_om_desk").bind(""))
    # v0.232 Company ratings and the scouting book share the scanner's row.
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text).begins_with("SCANNER"):
            (child as Button).size.x = 119.0
            (child as Button).add_theme_font_size_override("font_size", 11)
    var cp := _add_menu_button("RATINGS [C]", 362.0, Callable(self, "open_impact_desk").bind("", ""))
    # The tackle box and the fish log share the wardrobe's row.
    var wardrobe_y := 450.0
    for child in drawer_panel.get_children():
        if child is Button and String((child as Button).text) == "WARDROBE":
            wardrobe_y = (child as Button).position.y
            (child as Button).size.x = 119.0
            (child as Button).add_theme_font_size_override("font_size", 11)
    var fb := _add_menu_button("FISHING", wardrobe_y, Callable(self, "fishing_open_box").bind(""))
    for b in [mp, cl, od, cp, fb]:
        (b as Button).position.x = 137.0
        (b as Button).size.x = 119.0
        (b as Button).add_theme_font_size_override("font_size", 11)
    # A button keeps the width its first, longer text asked for, so the left
    # half of a shared row could lie under the right one.
    for child in drawer_panel.get_children():
        if child is Button and (child as Button).has_theme_font_size_override("font_size") and (child as Button).get_theme_font_size("font_size") == 11:
            (child as Button).clip_text = true
            (child as Button).size.x = 119.0
            if String((child as Button).text).begins_with("DIFFICULTY:"):
                (child as Button).add_theme_font_size_override("font_size", 10)
const VEHICLE_ART = preload("res://scripts/vehicle_art.gd")
const VEHICLE_SHOP = preload("res://scripts/vehicle_shop.gd")
var vehicle_shop: CanvasLayer

## Owned vehicles still in the catalog (an old save's e-bike is dropped).
func vehicle_owned() -> Array:
    var out: Array = []
    for k in (player.get("vehicles", []) as Array):
        if not VEHICLES.info(String(k)).is_empty():
            out.append(String(k))
    return out

func vehicle_riding() -> String:
    var r := String(player.get("riding", ""))
    return r if not VEHICLES.info(r).is_empty() else ""

func vehicle_color(kind: String) -> Color:
    return VEHICLES.paint_color(kind, int((player.get("vehicle_paint", {}) as Dictionary).get(kind, 0)))

## v0.213 Respray: the next colour in the list, for a flat fee.
func vehicle_repaint(kind: String) -> String:
    if not vehicle_owned().has(kind):
        return "You don't own that."
    if float(player.get("cash", 0.0)) < VEHICLES.RESPRAY_COST:
        return "A respray costs %s." % _rgn_money(VEHICLES.RESPRAY_COST)
    var paints: Dictionary = player.get("vehicle_paint", {})
    var idx := (int(paints.get(kind, 0)) + 1) % VEHICLES.PAINTS.size()
    paints[kind] = idx
    player["vehicle_paint"] = paints
    player["cash"] = float(player["cash"]) - VEHICLES.RESPRAY_COST
    _refresh_ui()
    return "Resprayed the %s: %s (%s)." % [String(VEHICLES.info(kind)["name"]), String(VEHICLES.PAINTS[idx]["name"]), _rgn_money(VEHICLES.RESPRAY_COST)]

func vehicle_paint_name(kind: String) -> String:
    return String(VEHICLES.PAINTS[clampi(int((player.get("vehicle_paint", {}) as Dictionary).get(kind, 0)), 0, VEHICLES.PAINTS.size() - 1)]["name"])

## Sell one back to the dealer at RESALE of the price.
func vehicle_sell(kind: String) -> String:
    var owned := vehicle_owned()
    if not owned.has(kind):
        return "You don't own that."
    var refund := roundf(float(VEHICLES.info(kind)["price"]) * VEHICLES.RESALE / 100.0) * 100.0
    if VEHICLES.is_work(kind) and vehicle_count(kind) > 1:
        var fleet: Dictionary = player["fleet"]
        fleet[kind] = vehicle_count(kind) - 1
        player["cash"] = float(player.get("cash", 0.0)) + refund
        _refresh_ui()
        return "Sold a %s for %s: %d left in the fleet." % [String(VEHICLES.info(kind)["name"]), _rgn_money(refund), int(fleet[kind])]
    if player.get("fleet", {}) is Dictionary:
        (player.get("fleet", {}) as Dictionary).erase(kind)
    owned.erase(kind)
    player["vehicles"] = owned
    if vehicle_riding() == kind:
        player["riding"] = ""
    if String(player.get("last_vehicle", "")) == kind:
        player["last_vehicle"] = ""
    player["cash"] = float(player.get("cash", 0.0)) + refund
    _refresh_ui()
    return "Sold the %s for %s." % [String(VEHICLES.info(kind)["name"]), _rgn_money(refund)]

## What the garage costs a year in insurance and servicing.
func vehicle_upkeep_per_year() -> float:
    var t := 0.0
    for k in vehicle_owned():
        t += VEHICLES.upkeep(String(k)) * float(vehicle_count(String(k)))
    return t

## Running costs: upkeep for the days that passed plus fuel for the
## kilometres ridden since the last settlement.
func _vehicle_after_settle(days: float) -> void:
    var upkeep := vehicle_upkeep_per_year() / 365.0 * days
    var fuel := float(player.get("vehicle_fuel_due", 0.0))
    var total := upkeep + fuel
    if total <= 0.0:
        return
    player["cash"] = float(player.get("cash", 0.0)) - total
    player["vehicle_fuel_due"] = 0.0
    player["vehicle_costs_total"] = float(player.get("vehicle_costs_total", 0.0)) + total

## The driver seen through the glass: the player's skin, hair and suit.
func vehicle_driver_look() -> Dictionary:
    var look := CharacterCustomization.look_for(player)
    var hair: Array = Palettes.HAIR_RAMPS[clampi(int(look["hair_color"]), 0, Palettes.HAIR_RAMPS.size() - 1)]["ramp"]
    return {"skin": Color(CharacterCustomization.skin_tone(int(look["skin"]))["skin"]), "hair": Color(hair[2]), "suit": Color(look["accent"]),
        "lens": Color(look["lens"])}

## Walking speed multiple right now.
func vehicle_speed_scale() -> float:
    var r := vehicle_riding()
    return VEHICLES.speed(r) if r != "" else 1.0

func vehicle_buy(kind: String) -> String:
    var v := VEHICLES.info(kind)
    if v.is_empty():
        return "No such vehicle."
    var owned := vehicle_owned()
    # v0.225 A vehicle unlocks the first time your cash reaches its price.
    vehicle_unlock_check()
    if not vehicle_unlocked(kind):
        return "LOCKED: the %s unlocks when you have %s in cash (you have %s)." % [String(v["name"]), _rgn_money(VEHICLES.unlock_cash(kind)), _rgn_money(float(player.get("cash", 0.0)))]
    if owned.has(kind) and not VEHICLES.is_work(kind):
        return "You already own the %s." % String(v["name"])
    var price := float(v["price"])
    if float(player.get("cash", 0.0)) < price:
        return "The %s costs %s." % [String(v["name"]), _rgn_money(price)]
    player["cash"] = float(player["cash"]) - price
    if VEHICLES.is_work(kind):
        # Work vehicles: run as many as you like.
        var fleet: Dictionary = player.get("fleet", {})
        fleet[kind] = vehicle_count(kind) + 1
        player["fleet"] = fleet
        if owned.has(kind):
            _refresh_ui()
            return "Bought another %s for %s: %d in the fleet." % [String(v["name"]), _rgn_money(price), int(fleet[kind])]
    owned.append(kind)
    player["vehicles"] = owned
    player["riding"] = kind
    _refresh_ui()
    return "Bought the %s for %s. You're riding it: V to get off." % [String(v["name"]), _rgn_money(price)]

func vehicle_ride(kind: String) -> String:
    if not vehicle_owned().has(kind):
        return "You don't own a %s." % String(VEHICLES.info(kind).get("name", kind))
    player["riding"] = kind
    player["last_vehicle"] = kind
    return "On the %s: %.1fx walking speed." % [String(VEHICLES.info(kind)["name"]), VEHICLES.speed(kind)]

func vehicle_dismount() -> String:
    if vehicle_riding() == "":
        return "You're on foot."
    var was := String(VEHICLES.info(vehicle_riding())["name"])
    player["riding"] = ""
    return "Off the %s, on foot." % was

## V: get off, or get on the last ridden (else the fastest) vehicle. "" =
## nothing owned: the caller opens the dealer.
func vehicle_toggle() -> String:
    if vehicle_riding() != "":
        return vehicle_dismount()
    var owned := vehicle_owned()
    if owned.is_empty():
        return ""
    var kind := String(player.get("last_vehicle", ""))
    if not owned.has(kind):
        kind = VEHICLES.best(owned)
    player["last_vehicle"] = kind
    return vehicle_ride(kind)

func _walk(delta: float) -> void:
    walker.speed_scale = vehicle_speed_scale()
    var before := rep_pos
    var speed_before: float = walker.velocity.length()
    super._walk(delta)
    if runs_motion(speed_before, walker.velocity.length()):
        _show_toast("BUMP! Cargo at %d%%." % int(roundf(float(runs_cargo().get("condition", 1.0)) * 100.0)))
    vehicle_add_distance((rep_pos - before).length())

## Distance moved (map pixels): fuel is owed for it if you were riding.
func vehicle_add_distance(px: float) -> void:
    var r := vehicle_riding()
    if r == "" or px <= 0.0:
        return
    var km := px / VEHICLES.KM_PX
    player["vehicle_km"] = float(player.get("vehicle_km", 0.0)) + km
    player["vehicle_fuel_due"] = float(player.get("vehicle_fuel_due", 0.0)) + km * VEHICLES.fuel_per_km(r)

func open_vehicle_shop() -> void:
    vehicle_unlock_check(false)
    if is_instance_valid(vehicle_banner):
        vehicle_banner.queue_free()
    if not is_instance_valid(vehicle_shop):
        vehicle_shop = VEHICLE_SHOP.new(self)
        add_child(vehicle_shop)
    vehicle_shop.open()

func _unhandled_input(event: InputEvent) -> void:
    if build_active:
        if _build_input(event):
            get_viewport().set_input_as_handled()
            return
        if event is InputEventMouseButton:
            # No click-to-walk while building.
            return
    if event is InputEventKey:
        var k := event as InputEventKey
        if k.pressed and not k.echo and k.keycode == KEY_U and run_ready and get_viewport().gui_get_focus_owner() == null:
            build_toggle()
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and (k.keycode == KEY_J or k.keycode == KEY_K) and get_viewport().gui_get_focus_owner() == null:
            open_ops_desk("service" if k.keycode == KEY_J else "market")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_I and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(news_desk) and news_desk.visible:
                news_desk.call("close")
            else:
                open_news_desk("news")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_C and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(impact_desk) and impact_desk.visible:
                impact_desk.call("close")
            else:
                open_impact_desk("")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and (k.keycode == KEY_F8 or k.keycode == KEY_F9) and run_ready and get_viewport().gui_get_focus_owner() == null:
            var desk: CanvasLayer = pool_desk if k.keycode == KEY_F8 else chip_lab
            if is_instance_valid(desk) and desk.visible:
                desk.call("close")
            elif k.keycode == KEY_F8:
                open_pool_desk("")
            else:
                open_chip_lab("")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_F10 and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(om_desk) and om_desk.visible:
                om_desk.call("close")
            elif not tutorial_talking():
                open_om_desk("")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_Z and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(career_desk) and career_desk.visible:
                career_desk.call("close")
            else:
                open_career_desk("")
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_O and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(stock_desk) and stock_desk.visible:
                stock_desk.call("close")
            else:
                open_stock_desk()
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_L and run_ready and get_viewport().gui_get_focus_owner() == null:
            if is_instance_valid(leaderboard) and leaderboard.visible:
                leaderboard.call("close")
            else:
                open_leaderboard()
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_B and get_viewport().gui_get_focus_owner() == null:
            open_shop_catalog()
            get_viewport().set_input_as_handled()
            return
        if k.pressed and not k.echo and k.keycode == KEY_V and get_viewport().gui_get_focus_owner() == null:
            var msg := "" if k.shift_pressed else vehicle_toggle()
            if msg == "":
                open_vehicle_shop()
            else:
                _show_toast(msg)
            get_viewport().set_input_as_handled()
            return
    super._unhandled_input(event)

# ==========================================================================
# v0.217 Difficulty, the hashprice market desk and service runs
# ==========================================================================

const DIFFICULTY = preload("res://systems/difficulty.gd")
const DIFFICULTY_PANEL = preload("res://scripts/difficulty_panel.gd")
const HASH_MARKET = preload("res://systems/hash_market.gd")
const SERVICE_RUNS = preload("res://systems/service_runs.gd")
const OPS_DESK = preload("res://scripts/ops_desk.gd")
var diff_cache: Dictionary = {}
var diff_cache_src: Variant = null
var difficulty_panel: CanvasLayer
var ops_desk: CanvasLayer
var runs_layer: CanvasLayer
var runs_label: Label
## Tests set this to a value in [0, 1) to make the dice predictable.
var runs_roll_override := -1.0
var runs_bump_cooldown := 0.0

# -- difficulty -------------------------------------------------------------

func diff_values() -> Dictionary:
    var src: Variant = player.get("difficulty", null) if not player.is_empty() else null
    if diff_cache.is_empty() or not is_same(src, diff_cache_src):
        diff_cache = DIFFICULTY.normalize(src if src is Dictionary else {})
        diff_cache_src = src
    return diff_cache

func _diff_mult(key: String) -> float:
    if player.is_empty():
        return 1.0
    return float(diff_values().get(key, 1.0))

func diff_label() -> String:
    return DIFFICULTY.label(diff_values())

## Mid-campaign change from MENU > DIFFICULTY. Starting cash stays as it was.
func diff_set(values: Dictionary) -> void:
    var v := DIFFICULTY.normalize(values)
    v["cash"] = float(diff_values()["cash"])
    player["difficulty"] = v
    diff_cache = {}
    _diff_refresh_menu()
    _refresh_ui()

## A new campaign: scale starting cash and the rivals' war chests.
func _diff_start(values: Variant) -> void:
    var v := DIFFICULTY.normalize(values if values is Dictionary else {})
    player["difficulty"] = v
    diff_cache = {}
    player["cash"] = float(player.get("cash", 0.0)) * float(v["cash"])
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        rival["cash"] = float(rival.get("cash", 0.0)) * float(v["rivals"])
        rivals[i] = rival

func open_difficulty() -> void:
    if not is_instance_valid(difficulty_panel):
        difficulty_panel = DIFFICULTY_PANEL.new(diff_values(), Callable(self, "diff_set"), ["cash"])
        add_child(difficulty_panel)
    difficulty_panel.call("set_values", diff_values())
    difficulty_panel.call("open")

func _diff_refresh_menu() -> void:
    if is_instance_valid(drawer_panel):
        for child in drawer_panel.get_children():
            if child is Button and String((child as Button).text).begins_with("DIFFICULTY"):
                (child as Button).text = "DIFFICULTY: %s" % diff_label()

# -- the hashprice desk -------------------------------------------------------

func hp_spot() -> float:
    return HASH_MARKET.hashprice_ph(block_subsidy_btc + average_fees_btc, btc_price, network_hashrate_th)

func hp_days_to_halving() -> float:
    var nh := rgn_next_halving_day()
    return nh - elapsed_campaign_days if nh >= 0.0 else -1.0

func hp_cut() -> float:
    return HASH_MARKET.halving_cut(block_subsidy_btc, average_fees_btc)

## Your hashrate in PH/s (machines running now).
func hp_player_ph() -> float:
    if player.is_empty():
        return 0.0
    return maxf(0.0, _hashrate_th()) / 1000.0

func hp_hedges() -> Array:
    return player.get("hedges", [])

func hp_hedged_ph() -> float:
    var t := 0.0
    for raw in hp_hedges():
        t += float((raw as Dictionary)["ph"])
    return t

func hp_room_ph() -> float:
    return maxf(0.0, hp_player_ph() * HASH_MARKET.MAX_HEDGE_SHARE - hp_hedged_ph())

func hp_history() -> Array:
    return player.get("hp_history", [])

## What the desk offers for a swap on `share` of your hashrate for `days`.
func hp_quote_swap(share: float, days: float) -> Dictionary:
    var spot := hp_spot()
    var ph := minf(hp_player_ph() * share, hp_room_ph())
    var k := HASH_MARKET.swap_strike(spot, days, hp_days_to_halving(), hp_cut())
    return {"kind": "swap", "ph": ph, "strike": k, "days": days, "spot": spot,
        "collateral": k * ph * days * HASH_MARKET.SWAP_COLLATERAL, "expected": HASH_MARKET.curve_average(spot, days, hp_days_to_halving(), hp_cut())}

func hp_quote_floor(level: float, share: float, days: float) -> Dictionary:
    var spot := hp_spot()
    var ph := minf(hp_player_ph() * share, hp_room_ph())
    var per := HASH_MARKET.floor_premium(spot, level, days, hp_days_to_halving(), hp_cut())
    return {"kind": "floor", "ph": ph, "strike": spot * level, "days": days, "spot": spot, "level": level,
        "premium": per * ph * days, "premium_per": per}

func _hp_desk_name() -> String:
    var seq := int(player.get("hedge_seq", 0))
    return String(HASH_MARKET.DESKS[seq % HASH_MARKET.DESKS.size()])

func _hp_add(q: Dictionary, paid: float) -> Dictionary:
    var seq := int(player.get("hedge_seq", 0)) + 1
    var h := {"id": "H%d" % seq, "kind": String(q["kind"]), "ph": float(q["ph"]), "strike": float(q["strike"]),
        "start": elapsed_campaign_days, "end": elapsed_campaign_days + float(q["days"]), "desk": _hp_desk_name(),
        "collateral": float(q.get("collateral", 0.0)), "premium": paid, "settled": 0.0}
    player["hedge_seq"] = seq
    var list := hp_hedges()
    list.append(h)
    player["hedges"] = list
    return h

func hp_sign_swap(share: float, days: float) -> String:
    var q := hp_quote_swap(share, days)
    if float(q["ph"]) < 0.001:
        return "No hashrate left to hedge: the desk caps hedges at 90% of what you run."
    if float(player.get("cash", 0.0)) < float(q["collateral"]):
        return "The desk wants %s of collateral for that swap." % _rgn_money(float(q["collateral"]))
    player["cash"] = float(player["cash"]) - float(q["collateral"])
    var h := _hp_add(q, 0.0)
    _refresh_ui()
    _rgn_news("Hashprice swap with %s: %.2f PH/s at $%.2f/PH/day for %d days." % [String(h["desk"]), float(q["ph"]), float(q["strike"]), int(days)])
    return "SWAP SIGNED with %s: %.2f PH/s sold forward at $%.2f/PH/day for %d days (spot $%.2f). %s collateral held until it ends." % [
        String(h["desk"]), float(q["ph"]), float(q["strike"]), int(days), float(q["spot"]), _rgn_money(float(q["collateral"]))]

func hp_sign_floor(level: float, share: float, days: float) -> String:
    var q := hp_quote_floor(level, share, days)
    if float(q["ph"]) < 0.001:
        return "No hashrate left to hedge: the desk caps hedges at 90% of what you run."
    if float(player.get("cash", 0.0)) < float(q["premium"]):
        return "That floor costs %s up front." % _rgn_money(float(q["premium"]))
    player["cash"] = float(player["cash"]) - float(q["premium"])
    var h := _hp_add(q, float(q["premium"]))
    _refresh_ui()
    _rgn_news("Hashprice floor from %s: %.2f PH/s at $%.2f/PH/day for %d days." % [String(h["desk"]), float(q["ph"]), float(q["strike"]), int(days)])
    return "FLOOR BOUGHT from %s for %s: if hashprice falls below $%.2f/PH/day in the next %d days, they pay you the difference on %.2f PH/s." % [
        String(h["desk"]), _rgn_money(float(q["premium"])), float(q["strike"]), int(days), float(q["ph"])]

func hp_close_value(id: String) -> float:
    for raw in hp_hedges():
        var h: Dictionary = raw
        if String(h["id"]) == id:
            var left := float(h["end"]) - elapsed_campaign_days
            return HASH_MARKET.close_value(h, hp_spot(), left, hp_days_to_halving() if hp_days_to_halving() < left else -1.0, hp_cut())
    return 0.0

func hp_close(id: String) -> String:
    var list := hp_hedges()
    for i in range(list.size()):
        var h: Dictionary = list[i]
        if String(h["id"]) != id:
            continue
        var value := hp_close_value(id)
        var back := float(h.get("collateral", 0.0))
        if float(player.get("cash", 0.0)) + back + value < 0.0:
            return "Closing costs %s: not enough cash." % _rgn_money(-value)
        player["cash"] = float(player["cash"]) + back + value
        list.remove_at(i)
        player["hedges"] = list
        _refresh_ui()
        return "Closed %s %s with %s: %s %s%s." % [String(h["kind"]).to_upper(), id, String(h["desk"]),
            "received" if value >= 0.0 else "paid", _rgn_money(absf(value)), (" and %s collateral back" % _rgn_money(back)) if back > 0.0 else ""]
    return "No such hedge."

func _hp_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0:
        return
    var spot := hp_spot()
    var last := float(player.get("hp_last", spot))
    # Over a long turn, settle on the average of the start and the end.
    var hp := (spot + last) * 0.5
    player["hp_last"] = spot
    var hist: Array = player.get("hp_history", [])
    if hist.is_empty() or elapsed_campaign_days - float((hist[-1] as Array)[0]) >= 0.999:
        hist.append([elapsed_campaign_days, spot, btc_price])
        if hist.size() > 1500:
            hist = hist.slice(hist.size() - 1500)
    player["hp_history"] = hist
    var keep: Array = []
    var net := 0.0
    for raw in hp_hedges():
        var h: Dictionary = raw
        var span := minf(days, maxf(0.0, float(h["end"]) - (elapsed_campaign_days - days)))
        var pay := HASH_MARKET.daily_payout(h, hp) * span
        net += pay
        h["settled"] = float(h.get("settled", 0.0)) + pay
        if elapsed_campaign_days >= float(h["end"]) - 0.001:
            player["cash"] = float(player.get("cash", 0.0)) + float(h.get("collateral", 0.0))
            var total := float(h["settled"]) - float(h.get("premium", 0.0))
            _rgn_news("%s %s with %s ended: net %s%s." % [String(h["kind"]).to_upper(), String(h["id"]), String(h["desk"]), "+" if total >= 0.0 else "-", _rgn_money(absf(total))])
        else:
            keep.append(h)
    player["hedges"] = keep
    if absf(net) > 0.0:
        player["cash"] = float(player.get("cash", 0.0)) + net
        player["hedge_total"] = float(player.get("hedge_total", 0.0)) + net
    _hp_fire_sale_tick(days)

# -- fire sales: distressed rivals sell miners cheap -------------------------

func hp_fire_sales() -> Array:
    var out: Array = []
    for raw in player.get("fire_sales", []):
        if float((raw as Dictionary)["until"]) > elapsed_campaign_days:
            out.append(raw)
    return out

func _hp_fire_sale_tick(days: float) -> void:
    player["fire_sales"] = hp_fire_sales()
    var acc := float(player.get("fire_sale_acc", 0.0)) + days
    while acc >= 30.0:
        acc -= 30.0
        _hp_fire_sale_month()
    player["fire_sale_acc"] = acc

func _hp_fire_sale_month() -> void:
    var offers: Array = player.get("fire_sales", [])
    if offers.size() >= 3:
        return
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if bool(rival.get("merged", false)) or bool(rival.get("receivership", false)):
            continue
        var pos := _v193_rival_position(rival)
        if String(pos["band"]) != "DISTRESSED" or int(rival.get("machines", 0)) < 50 or _runs_roll() > 0.4:
            continue
        var already := false
        for o in offers:
            already = already or int((o as Dictionary)["rival"]) == i
        if already:
            continue
        _asic_rival_sync(rival)
        var best: Dictionary = {}
        for lraw in rival.get("asic_lots", []):
            var lot: Dictionary = lraw
            if int(lot["count"]) > 0 and (best.is_empty() or float(lot["jth"]) < float(best["jth"])):
                best = lot
        if best.is_empty():
            continue
        var n := clampi(int(float(rival["machines"]) * lerpf(0.08, 0.2, _runs_roll())), 10, int(best["count"]))
        var used := float(best["th"]) * AsicCatalog.price_per_th(float(best["jth"]), _asic_frontier())
        var unit := HASH_MARKET.fire_sale_price(used, float(pos["score"]))
        var seq := int(player.get("fire_seq", 0)) + 1
        player["fire_seq"] = seq
        var model := {"id": String(best["id"]), "name": String(best["name"]), "th": float(best["th"]), "kw": float(best["kw"]),
            "jth": float(best["jth"]), "cooling": String(best.get("cooling", "air"))}
        offers.append({"id": "F%d" % seq, "rival": i, "name": String(rival["name"]), "model": model, "count": n,
            "unit": unit, "used": used, "until": elapsed_campaign_days + 21.0})
        _clock_alert("FIRE SALE: %s needs cash and offers %s %s at %s each (%d%% under used value). Market desk: K." % [
            String(rival["name"]), _rgn_group(n), String(model["name"]), _rgn_money(unit), int(roundf((1.0 - unit / maxf(1.0, used)) * 100.0))], "notify")
        if offers.size() >= 3:
            break
    player["fire_sales"] = offers

func _queued_miners() -> int:
    var queued := 0
    for o in rgn_orders:
        if String((o as Dictionary).get("kind", "")) in ["used_miners", "sea_miners"]:
            queued += int((o as Dictionary).get("count", 0))
    return queued

func hp_buy_fire_sale(id: String, part: float = 1.0) -> String:
    var offers := hp_fire_sales()
    for i in range(offers.size()):
        var o: Dictionary = offers[i]
        if String(o["id"]) != id:
            continue
        var room := rgn_miner_room() - _queued_miners()
        var n := mini(maxi(1, int(roundf(float(o["count"]) * part))), room)
        n = mini(n, int(floor(float(player.get("cash", 0.0)) / maxf(1.0, float(o["unit"])))))
        if room <= 0:
            return "No room for more miners: build site modules first (deliveries already on the way count)."
        if n <= 0:
            return "Need %s a machine." % _rgn_money(float(o["unit"]))
        var cost := float(n) * float(o["unit"])
        player["cash"] = float(player["cash"]) - cost
        var ri := int(o["rival"])
        if ri >= 0 and ri < rivals.size():
            var rival: Dictionary = rivals[ri]
            rival["cash"] = float(rival.get("cash", 0.0)) + cost
            rival["machines"] = maxi(0, int(rival.get("machines", 0)) - n)
            rivals[ri] = rival
        rgn_orders.append({"kind": "used_miners", "count": n, "days_left": 10.0, "asic_model": (o["model"] as Dictionary).duplicate(),
            "label": "Fire-sale lot from %s (%d)" % [String(o["name"]), n]})
        o["count"] = int(o["count"]) - n
        if int(o["count"]) <= 0:
            offers.remove_at(i)
        player["fire_sales"] = offers
        _refresh_ui()
        _rgn_news("Bought %s %s from %s's fire sale for %s." % [_rgn_group(n), String(o["model"]["name"]), String(o["name"]), _rgn_money(cost)])
        return "Bought %s × %s from %s for %s. They ship in 10 days; about 5%% arrive dead." % [_rgn_group(n), String(o["model"]["name"]), String(o["name"]), _rgn_money(cost)]
    return "That sale has closed."

# -- service runs ----------------------------------------------------------------

func _runs_roll() -> float:
    return runs_roll_override if runs_roll_override >= 0.0 else randf()

func runs_jobs() -> Array:
    return player.get("service_jobs", [])

func runs_job(id: String) -> Dictionary:
    for raw in runs_jobs():
        if String((raw as Dictionary)["id"]) == id:
            return raw
    return {}

func runs_cargo() -> Dictionary:
    return player.get("cargo", {})

## MW a site mines with right now.
func _runs_site_mining_mw(i: int) -> float:
    var total := 0.0
    for m in (rgn_sites[i] as Dictionary).get("modules", []):
        if _rgn_module_mining(m):
            total += float((m as Dictionary)["mw"])
    return total

func runs_uptime_loss() -> float:
    if player.is_empty():
        return 0.0
    var total := maxf(0.001, float(player.get("mw", 0.0)))
    var loss := 0.0
    for raw in runs_jobs():
        var job: Dictionary = raw
        if String(job["type"]) != "fault":
            continue
        var i := int(job["site"])
        if i >= 0 and i < rgn_sites.size():
            loss += SERVICE_RUNS.current_loss(job) * _runs_site_mining_mw(i) / total
    return clampf(loss, 0.0, 0.6)

func _runs_place(i: int) -> String:
    var region := String(RGN_REGIONS.site_def(i)["region"])
    return "%s (%s)" % [_rgn_site_name(i), String(RGN_REGIONS.REGIONS[region]["name"])]

const RUNS_PICKUP_NAMES := {"asic_market": "the ASIC Market", "cooling_dealer": "Immersion & Cooling", "transformer_yard": "the Transformer Yard"}

func runs_pickup_name(kind: String) -> String:
    return "%s (Supply Port, east)" % String(RUNS_PICKUP_NAMES.get(kind, kind))

func _runs_add(job: Dictionary) -> Dictionary:
    var seq := int(player.get("service_seq", 0)) + 1
    player["service_seq"] = seq
    job["id"] = "J%d" % seq
    var list := runs_jobs()
    list.append(job)
    player["service_jobs"] = list
    return job

## Roll new faults and pickup deals, escalate overdue faults, finish crews.
func _runs_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0:
        return
    var keep: Array = []
    for raw in runs_jobs():
        var job: Dictionary = raw
        if String(job["type"]) == "pickup":
            if elapsed_campaign_days < float(job["until"]) and int(job["units"]) > 0:
                keep.append(job)
            elif String(runs_cargo().get("job", "")) == String(job["id"]):
                keep.append(job)
            continue
        var crew := float(job.get("crew_until", -1.0))
        if crew >= 0.0 and elapsed_campaign_days >= crew - 0.001:
            _rgn_news("Crew fixed the %s at %s." % [String(SERVICE_RUNS.fault(String(job["kind"]))["name"]).to_lower(), _rgn_site_name(int(job["site"]))])
            continue
        var step := SERVICE_RUNS.escalate(job, elapsed_campaign_days)
        if step != "":
            var where := _runs_place(int(job["site"]))
            if step == "dead":
                var i := int(job["site"])
                var share := _runs_site_mining_mw(i) / maxf(0.001, float(player.get("mw", 0.0)))
                var dead := int(roundf(float(player.get("machines", 0)) * share * SERVICE_RUNS.DEAD_SHARE))
                if dead > 0:
                    player["machines"] = maxi(0, int(player["machines"]) - dead)
                _clock_alert("FAULT WORSE at %s: %d%% down and %s machines have died. J for the service board." % [where, int(job["loss"] * 100.0), _rgn_group(dead)], "notify")
            else:
                _clock_alert("FAULT WORSE at %s: %d%% of the site is down now. J for the service board." % [where, int(job["loss"] * 100.0)], "notify")
        keep.append(job)
    player["service_jobs"] = keep
    _runs_roll_faults(days)
    _runs_roll_pickups(days)

func _runs_open_faults() -> int:
    var n := 0
    for raw in runs_jobs():
        if String((raw as Dictionary)["type"]) == "fault":
            n += 1
    return n

func _runs_roll_faults(days: float) -> void:
    var rate := SERVICE_RUNS.PER_SITE_YEAR * _diff_mult("breakdowns") * franchise_fault_mult()
    if rate <= 0.0:
        return
    var heat := WorldEvents.is_active(_econ_active(), "heatwave")
    for i in range(rgn_sites.size()):
        if _runs_open_faults() >= SERVICE_RUNS.MAX_OPEN:
            return
        var mw := _runs_site_mining_mw(i)
        if mw <= 0.0:
            continue
        var busy := false
        for raw in runs_jobs():
            busy = busy or (String((raw as Dictionary)["type"]) == "fault" and int((raw as Dictionary)["site"]) == i)
        if busy or _runs_roll() >= SERVICE_RUNS.chance(rate, days):
            continue
        var kind := SERVICE_RUNS.pick_kind(_runs_roll(), heat)
        var job := _runs_add(SERVICE_RUNS.make_fault(kind, i, elapsed_campaign_days, mw, [_runs_roll(), _runs_roll()]))
        var f := SERVICE_RUNS.fault(kind)
        var parts := "Parts: %d crate%s at %s." % [int(job["crates"]), "" if int(job["crates"]) == 1 else "s", runs_pickup_name(String(job["pickup"]))] if int(job["crates"]) > 0 else "No parts needed: get someone on site."
        _clock_alert("FAULT at %s: %s. %d%% of the site is down. %s Fix it or send a crew: J." % [_runs_place(i), String(f["name"]), int(float(job["loss"]) * 100.0), parts], "notify")

func _runs_roll_pickups(days: float) -> void:
    var have_site := false
    for i in range(rgn_sites.size()):
        have_site = have_site or _runs_site_mining_mw(i) > 0.0
    if not have_site:
        return
    for raw in runs_jobs():
        if String((raw as Dictionary)["type"]) == "pickup":
            return
    if _runs_roll() >= SERVICE_RUNS.chance(2.5, days):
        return
    var model := _asic_buy_model()
    if model.is_empty():
        return
    var units := 30 + int(_runs_roll() * 90.0)
    var unit := _asic_list_price(model) * (1.0 - SERVICE_RUNS.PICKUP_DISCOUNT)
    _runs_add(SERVICE_RUNS.make_pickup(model, units, unit, elapsed_campaign_days))
    _clock_alert("PICKUP DEAL: the ASIC Market has %d %s at %d%% off for %d days, collect only. Haul them to your sites (3 a crate; a pickup truck takes 48). J." % [
        units, String(model["name"]), int(SERVICE_RUNS.PICKUP_DISCOUNT * 100.0), int(SERVICE_RUNS.PICKUP_DEAL_DAYS)], "notify")

func runs_capacity() -> int:
    var r := vehicle_riding()
    return VEHICLES.cargo(r) if r != "" else 1

func runs_crew_quote(id: String) -> Dictionary:
    var job := runs_job(id)
    if job.is_empty() or String(job["type"]) != "fault":
        return {}
    var q: Dictionary = SERVICE_RUNS.crew_quote(job, franchise_fault_mult())
    q = fleet_crew_adjust(job, q)
    q["cost"] = float(q["cost"]) * om_crew_mult()
    return q

func runs_dispatch_crew(id: String) -> String:
    var job := runs_job(id)
    if job.is_empty() or String(job["type"]) != "fault":
        return "No such fault."
    if float(job.get("crew_until", -1.0)) >= 0.0:
        return "A crew is already on the way."
    var q := runs_crew_quote(id)
    if float(player.get("cash", 0.0)) < float(q["cost"]):
        return "A crew costs %s." % _rgn_money(float(q["cost"]))
    player["cash"] = float(player["cash"]) - float(q["cost"])
    job["crew_until"] = elapsed_campaign_days + float(q["days"])
    _refresh_ui()
    return "Crew dispatched to %s for %s: fixed in about %.1f days (the site stays down until then)." % [_runs_place(int(job["site"])), _rgn_money(float(q["cost"])), float(q["days"])]

## What you can do here: at a Supply Port store (kind) or a site (site_idx).
func runs_actions(kind: String, site_idx: int = -1) -> Array:
    var out: Array = []
    var cargo := runs_cargo()
    for raw in runs_jobs():
        var job: Dictionary = raw
        var id := String(job["id"])
        if cargo.is_empty() and String(job.get("pickup", "")) == kind and kind != "":
            if String(job["type"]) == "fault" and float(job.get("crew_until", -1.0)) < 0.0:
                var left := int(job["crates"]) - int(job["delivered"])
                if left > 0:
                    out.append({"label": "LOAD PARTS: %s\nfor %s" % [String(SERVICE_RUNS.fault(String(job["kind"]))["name"]), _rgn_site_name(int(job["site"]))], "method": "runs_load", "args": [id]})
            elif String(job["type"]) == "pickup" and int(job["units"]) > 0:
                out.append({"label": "LOAD %s\n%d left at %s" % [String(job["model"]["name"]), int(job["units"]), _rgn_money(float(job["unit_price"]))], "method": "runs_load", "args": [id]})
        if site_idx >= 0 and String(job["type"]) == "fault" and int(job["site"]) == site_idx and int(job["crates"]) == 0:
            out.append({"label": "RESET THE UPLINK\n(on site, free)", "method": "runs_fix_on_site", "args": [id]})
    if site_idx >= 0 and not cargo.is_empty():
        var cj := runs_job(String(cargo["job"]))
        if not cj.is_empty() and (String(cj["type"]) == "pickup" or int(cj["site"]) == site_idx):
            out.append({"label": "UNLOAD %d CRATE%s" % [int(cargo["crates"]), "" if int(cargo["crates"]) == 1 else "S"], "method": "runs_deliver", "args": [site_idx]})
    return out

func runs_load(id: String) -> String:
    var job := runs_job(id)
    if job.is_empty():
        return "That job is gone."
    if not runs_cargo().is_empty():
        return "You're already carrying a load."
    var cap := runs_capacity()
    var crates := 0
    var cost := 0.0
    var dest := -1
    if String(job["type"]) == "fault":
        crates = mini(cap, int(job["crates"]) - int(job["delivered"]))
        cost = float(crates) * float(SERVICE_RUNS.fault(String(job["kind"]))["part"])
        dest = int(job["site"])
    else:
        var per := VEHICLES.MINERS_PER_CRATE
        var units := mini(int(job["units"]), cap * per)
        units = mini(units, int(floor(float(player.get("cash", 0.0)) / maxf(1.0, float(job["unit_price"])))))
        crates = int(ceil(float(units) / float(per)))
        cost = float(units) * float(job["unit_price"])
        job["units"] = int(job["units"]) - units
        job["loaded_units"] = units
    if crates <= 0:
        return "Nothing to load (or not enough cash)."
    if float(player.get("cash", 0.0)) < cost:
        return "The parts cost %s." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var to_region := String(RGN_REGIONS.site_def(dest)["region"]) if dest >= 0 else "west"
    var hops := SERVICE_RUNS.hops(RGN_REGIONS.GRID_CELL, String(RGN_REGIONS.EAST), to_region)
    var secs := SERVICE_RUNS.rush_seconds(hops, _diff_mult("rush"))
    player["cargo"] = {"job": id, "crates": crates, "condition": 1.0, "rush_left": secs, "rush_total": secs, "paid": cost,
        "units": int(job.get("loaded_units", 0)), "dest": dest, "bumps": 0}
    _refresh_ui()
    var where := _runs_place(dest) if dest >= 0 else "any of your sites"
    var ride := vehicle_riding()
    return "Loaded %d crate%s (%s) on %s. Get them to %s: RUSH %d s for a bonus. Drive smooth: knocks break crates." % [
        crates, "" if crates == 1 else "s", _rgn_money(cost), String(VEHICLES.info(ride)["name"]).to_lower() if ride != "" else "your back", where, int(secs)]

func runs_drop_cargo() -> String:
    var cargo := runs_cargo()
    if cargo.is_empty():
        return "You're not carrying anything."
    var job := runs_job(String(cargo["job"]))
    if not job.is_empty() and String(job["type"]) == "pickup":
        job["units"] = int(job["units"]) + int(cargo.get("units", 0))
    var refund := float(cargo.get("paid", 0.0)) * 0.5 * clampf(float(cargo["condition"]), 0.0, 1.0)
    player["cash"] = float(player.get("cash", 0.0)) + refund
    player["cargo"] = {}
    _refresh_ui()
    return "Returned the load to the store for %s (half its value, less any damage)." % _rgn_money(refund)

func runs_deliver(site_idx: int) -> String:
    var cargo := runs_cargo()
    if cargo.is_empty():
        return "Nothing to unload."
    var job := runs_job(String(cargo["job"]))
    if job.is_empty():
        player["cargo"] = {}
        return "That job has closed; the load is written off."
    var crates := int(cargo["crates"])
    var broken := SERVICE_RUNS.broken(crates, float(cargo["condition"]))
    var good := crates - broken
    var on_time := float(cargo["rush_left"]) > 0.0
    var lines: Array = []
    if String(job["type"]) == "fault":
        if int(job["site"]) != site_idx:
            return "These parts are for %s." % _rgn_site_name(int(job["site"]))
        job["delivered"] = int(job["delivered"]) + good
        var left := int(job["crates"]) - int(job["delivered"])
        lines.append("Delivered %d crate%s to %s." % [good, "" if good == 1 else "s", _rgn_site_name(site_idx)])
        if broken > 0:
            lines.append("%d broke on the way." % broken)
        if left <= 0:
            var list := runs_jobs()
            list.erase(job)
            player["service_jobs"] = list
            lines.append("FIXED: the site is back to full power.")
        else:
            lines.append("%d more crate%s needed." % [left, "" if left == 1 else "s"])
        if on_time and good > 0:
            var bonus := float(cargo["paid"]) * float(good) / float(maxi(1, crates))
            player["cash"] = float(player.get("cash", 0.0)) + bonus
            if not player_personality.is_empty():
                player_personality["reputation"] = _clamp_rating(int(player_personality.get("reputation", 50)) + 1)
            lines.append("RUSH BEATEN: the vendor's warranty pays back the parts (%s) and your reputation rises." % _rgn_money(bonus))
    else:
        var units := int(cargo.get("units", 0))
        var lost := mini(units, broken * VEHICLES.MINERS_PER_CRATE)
        var fit := mini(units - lost, maxi(0, rgn_miner_room()))
        if fit > 0:
            _asic_begin_intake(job["model"])
            player["machines"] = int(player.get("machines", 0)) + fit
            _asic_end_intake()
        lines.append("Installed %d %s at %s." % [fit, String(job["model"]["name"]), _rgn_site_name(site_idx)])
        if lost > 0:
            lines.append("%d were damaged in transit and scrapped." % lost)
        if units - lost - fit > 0:
            lines.append("%d didn't fit (no room); the store takes them back at cost." % (units - lost - fit))
            player["cash"] = float(player.get("cash", 0.0)) + float(units - lost - fit) * float(job["unit_price"])
        if on_time and fit > 0:
            var rebate := float(fit) * float(job["unit_price"]) * SERVICE_RUNS.RUSH_BONUS_SHARE
            player["cash"] = float(player.get("cash", 0.0)) + rebate
            lines.append("RUSH BEATEN: an early-install rebate of %s." % _rgn_money(rebate))
    player["runs_done"] = int(player.get("runs_done", 0)) + 1
    player["cargo"] = {}
    _refresh_ui()
    return " ".join(lines)

func runs_fix_on_site(id: String) -> String:
    var job := runs_job(id)
    if job.is_empty():
        return "Already fixed."
    var list := runs_jobs()
    list.erase(job)
    player["service_jobs"] = list
    player["runs_done"] = int(player.get("runs_done", 0)) + 1
    _refresh_ui()
    return "You reset the uplink at %s: every miner is back on the pool." % _rgn_site_name(int(job["site"]))

## Real seconds pass: the rush clock runs down.
func runs_tick(delta: float) -> void:
    runs_bump_cooldown = maxf(0.0, runs_bump_cooldown - delta)
    var cargo := runs_cargo()
    if cargo.is_empty():
        return
    cargo["rush_left"] = float(cargo["rush_left"]) - delta

## The walker's speed before and after a frame (px/s): a sudden stop at
## speed is a knock. Returns true if the load took damage.
func runs_motion(speed_before: float, speed_after: float) -> bool:
    var cargo := runs_cargo()
    if cargo.is_empty() or runs_bump_cooldown > 0.0:
        return false
    var top := PlayerWalker.SPEED * vehicle_speed_scale()
    if speed_before < top * 0.55 or speed_after > speed_before * 0.45:
        return false
    runs_bump_cooldown = 0.5
    var r := vehicle_riding()
    var hit := SERVICE_RUNS.bump_damage(vehicle_speed_scale(), VEHICLES.handling(r) if r != "" else 2.0)
    cargo["condition"] = maxf(0.0, float(cargo["condition"]) - hit)
    cargo["bumps"] = int(cargo.get("bumps", 0)) + 1
    return true

## One line for the HUD while you carry a load ("" when not).
func runs_status_line() -> String:
    var cargo := runs_cargo()
    if cargo.is_empty():
        var open := runs_jobs().size()
        return "" if open == 0 else "SERVICE: %d job%s open  •  J board" % [open, "" if open == 1 else "s"]
    var job := runs_job(String(cargo["job"]))
    var left := float(cargo["rush_left"])
    var rush := "RUSH %d:%02d" % [int(left) / 60, int(left) % 60] if left > 0.0 else "RUSH MISSED"
    var to := _rgn_site_name(int(cargo["dest"])) if int(cargo["dest"]) >= 0 else "any site"
    var what := String(SERVICE_RUNS.fault(String(job.get("kind", "")))["name"]) if String(job.get("type", "")) == "fault" else "%d %s" % [int(cargo.get("units", 0)), String((job.get("model", {}) as Dictionary).get("name", "miners"))]
    return "CARGO %d crate%s (%s) → %s  •  %s  •  condition %d%%" % [int(cargo["crates"]), "" if int(cargo["crates"]) == 1 else "s", what, to, rush, int(roundf(float(cargo["condition"]) * 100.0))]

func open_ops_desk(tab: String = "service") -> void:
    if not is_instance_valid(ops_desk):
        ops_desk = OPS_DESK.new(self)
        add_child(ops_desk)
    ops_desk.call("open", tab)

## A line for a region panel: what's waiting at this store, or wrong at this site.
func runs_place_note(kind: String, site_idx: int) -> String:
    var lines: Array = []
    for raw in runs_jobs():
        var job: Dictionary = raw
        if String(job["type"]) == "fault":
            var f := SERVICE_RUNS.fault(String(job["kind"]))
            if site_idx >= 0 and int(job["site"]) == site_idx:
                lines.append("FAULT: %s, %d%% of this site down (%d/%d crates in)." % [String(f["name"]), int(SERVICE_RUNS.current_loss(job) * 100.0), int(job["delivered"]), int(job["crates"])])
            elif kind != "" and String(job["pickup"]) == kind and float(job.get("crew_until", -1.0)) < 0.0:
                lines.append("PARTS WAITING: %d crate%s for the %s at %s." % [int(job["crates"]) - int(job["delivered"]), "" if int(job["crates"]) - int(job["delivered"]) == 1 else "s", String(f["name"]).to_lower(), _rgn_site_name(int(job["site"]))])
        elif kind == "asic_market":
            lines.append("PICKUP DEAL: %d %s at %d%% off, collect only (3 a crate)." % [int(job["units"]), String(job["model"]["name"]), int(SERVICE_RUNS.PICKUP_DISCOUNT * 100.0)])
    if lines.is_empty():
        return ""
    lines.append("You carry %d crate%s a trip." % [runs_capacity(), "" if runs_capacity() == 1 else "s"])
    return " ".join(lines)

func _runs_hud_process(delta: float) -> void:
    var paused := (is_instance_valid(ops_desk) and ops_desk.visible) or (is_instance_valid(dialog_panel) and dialog_panel.visible) \
        or (is_instance_valid(shop_catalog) and shop_catalog.visible)
    if not paused:
        runs_tick(delta)
    if not is_instance_valid(runs_layer):
        runs_layer = CanvasLayer.new()
        runs_layer.layer = 12
        add_child(runs_layer)
        runs_label = Label.new()
        runs_label.position = Vector2(300.0, 118.0)
        runs_label.size = Vector2(840.0, 24.0)
        runs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        runs_label.add_theme_font_size_override("font_size", 14)
        runs_label.add_theme_color_override("font_color", Color("ffcf72"))
        runs_label.add_theme_color_override("font_outline_color", Color.BLACK)
        runs_label.add_theme_constant_override("outline_size", 5)
        runs_label.set_meta("neon_skip", true)
        runs_layer.add_child(runs_label)
    runs_label.text = runs_status_line()

# ==========================================================================
# v0.218 The shop catalog: every item you can buy, by category, with a
# picture (scripts/shop_catalog.gd draws the panel, catalog_art.gd the art).
# ==========================================================================

const SHOP_CATALOG = preload("res://scripts/shop_catalog.gd")
const SHOP_DATA = preload("res://systems/shop_catalog_data.gd")
var shop_catalog: CanvasLayer

func open_shop_catalog(category: String = "") -> void:
    if not is_instance_valid(shop_catalog):
        shop_catalog = SHOP_CATALOG.new(self)
        add_child(shop_catalog)
    shop_catalog.call("open", category)

## Every buyable thing as a catalog entry: ASIC models, cooling retrofits,
## infrastructure, the used market and vehicles. Each carries its picture
## id, price, spec rows, what you own, a needs / next-step note and the
## buttons it offers ({label, op, arg, enabled}).
func shop_entries() -> Array:
    var out: Array = []
    if player.is_empty():
        return out
    _shop_used_refresh()
    _shop_history_sample()
    out.append_array(_shop_asic_entries())
    out.append_array(_shop_retrofit_entries())
    out.append_array(_shop_item_entries())
    out.append_array(_shop_used_entries())
    out.append_array(_shop_vehicle_entries())
    out.append_array(_shop_land_entries())
    out.append_array(_shop_company_entries())
    out.append_array(_shop_pool_entries())
    out.append_array(_shop_robot_entries())
    out.append_array(_shop_rod_entries())
    out.append_array(_shop_maker_entries())
    var advice := shop_advice()
    for e in out:
        e["recommend"] = (e["key"] in advice["keys"])
    _impact_annotate(out)
    return out

func shop_entry(key: String) -> Dictionary:
    for e in shop_entries():
        if String((e as Dictionary)["key"]) == key:
            return e
    return {}

# --- v0.219 per-site quotes ------------------------------------------------

## "" quotes at the fleet's average power price; otherwise a power pool id.
var shop_quote_pool := ""

func shop_quote_pools() -> Array:
    var out: Array = [{"id": "", "name": "Fleet average", "price": _effective_power_cost()}]
    if player.has("machine_tier"):
        for pool in rgn_power_pools():
            out.append({"id": String(pool["id"]), "name": String(pool["name"]), "price": float(pool["price"])})
    return out

func shop_quote_name() -> String:
    for pool in shop_quote_pools():
        if String(pool["id"]) == shop_quote_pool:
            return "%s ($%.3f/kWh)" % [String(pool["name"]), float(pool["price"])]
    shop_quote_pool = ""
    return "Fleet average ($%.3f/kWh)" % _effective_power_cost()

func shop_quote_cycle() -> String:
    var pools := shop_quote_pools()
    var idx := 0
    for i in range(pools.size()):
        if String(pools[i]["id"]) == shop_quote_pool:
            idx = i
    shop_quote_pool = String(pools[(idx + 1) % pools.size()]["id"])
    return "Quoting miners at %s." % shop_quote_name()

func _shop_power_price() -> float:
    for pool in shop_quote_pools():
        if String(pool["id"]) == shop_quote_pool:
            return float(pool["price"])
    return _effective_power_cost()

# --- miners ----------------------------------------------------------------

func _shop_asic_quote(model: Dictionary, unit: float) -> Dictionary:
    var reward := block_subsidy_btc + average_fees_btc
    var kw := float(model["kw"]) * 1.06
    var power := _shop_power_price()
    return {"now": RunEconomy.machine_quote(float(model["th"]), kw, unit, power, btc_price, network_hashrate_th, reward, _uptime()),
        "after_cut": RunEconomy.machine_quote(float(model["th"]), kw, unit, power, btc_price, network_hashrate_th, block_subsidy_btc * 0.5 + average_fees_btc, _uptime())}

## What a new unit of this model costs right now (the Supply Port's price).
func _shop_asic_unit(m: Dictionary) -> float:
    var keep := String(player.get("asic_model", ASIC_DEFAULT_MODEL))
    player["asic_model"] = String(m["id"])
    # A model the site can't cool yet isn't on sale, so scale the price
    # of whatever the Supply Port would sell instead.
    var unit := _rgn_unit_price() * _asic_list_price(m) / maxf(1.0, _asic_list_price(_asic_buy_model()))
    player["asic_model"] = keep
    return unit

func _shop_cooling_needs(m: Dictionary) -> String:
    if String(m["cooling"]) == "air":
        return ""
    var level := int(player.get("cooling_level", 0))
    return "Both cooling retrofits (COOLING tab): you have %d of 2." % level if level < 2 else ""

func _shop_asic_specs(m: Dictionary, unit: float) -> Array:
    var q := _shop_asic_quote(m, unit)
    var specs: Array = [
        ["Maker", "%s  •  %d%s" % [String(m["maker"]), int(m["year"]), "  (projected)" if bool(m.get("projected", false)) else ""]],
        ["Cooling", String(m["cooling"]).capitalize()],
        ["Hashrate", "%s TH/s" % SHOP_DATA._num(float(m["th"]))],
        ["Power", "%.2f kW" % float(m["kw"])],
        ["Efficiency", "%.1f J/TH" % float(m["jth"])],
        ["Power price", "$%.3f/kWh" % _shop_power_price()],
        ["Profit now", "%s / day each" % _rgn_money(float(q["now"]["profit"]))],
        ["After the next halving", "%s / day each" % _rgn_money(float(q["after_cut"]["profit"]))],
    ]
    var payback := float(q["now"].get("payback_days", -1.0))
    specs.append(["Payback", ("%d days" % roundi(payback)) if payback > 0.0 and payback < 3650.0 else "never at today's prices"])
    return specs

func _shop_asic_entries() -> Array:
    var out: Array = []
    if not player.has("machine_tier"):
        return out
    _asic_sync()
    var keep := String(player.get("asic_model", ASIC_DEFAULT_MODEL))
    var room := rgn_miner_room()
    var owned := {}
    for lot in player.get("asic_lots", []):
        owned[String((lot as Dictionary)["id"])] = int(owned.get(String((lot as Dictionary)["id"]), 0)) + int((lot as Dictionary)["count"])
    var cash := float(player.get("cash", 0.0))
    for raw in AsicCatalog.on_sale(_asic_models(), 2):
        var m: Dictionary = raw
        var id := String(m["id"])
        var unit := _shop_asic_unit(m)
        var needs := _shop_cooling_needs(m)
        var ok := needs == ""
        var actions: Array = []
        for n in [1, 10, 100]:
            actions.append({"label": "BUY %d" % n, "op": "asic_buy", "arg": n, "enabled": ok and room > 0 and cash >= unit})
        actions.append({"label": "FILL ROOM (%s)" % _rgn_group(room), "op": "asic_buy", "arg": room, "enabled": ok and room > 0 and cash >= unit})
        var desc := "%s %s miner. %s" % [String(m["maker"]) if not bool(m.get("projected", false)) else "A projected next-generation", String(m["cooling"]),
            String(SHOP_COOLING_NOTES.get(String(m["cooling"]), ""))]
        out.append({"key": "asic:" + id, "kind": "asic", "id": id, "cat": "MINERS", "name": String(m["name"]), "price": unit,
            "art": "asic_" + String(m["cooling"]), "maker": String(m["maker"]), "tag": "%s TH/s  •  %.1f J/TH" % [SHOP_DATA._num(float(m["th"])), float(m["jth"])],
            "specs": _shop_asic_specs(m, unit), "desc": desc, "lock": "" if ok else "Locked: needs top-level cooling.", "selected": id == keep,
            "needs": needs, "next": "Machine slots and power to run them (FACILITY, POWER)." if room < 50 else "",
            "history": shop_price_history(id),
            "owned": "You run %s. Room for %s more (machine slots and power)." % [_rgn_group(int(owned.get(id, 0))), _rgn_group(room)],
            "owned_count": int(owned.get(id, 0)), "actions": actions})
    return out

const SHOP_COOLING_NOTES := {
    "air": "Fans pull air through three hashboards: the cheapest to run on any site.",
    "hydro": "Cold plates on every chip, fed by a water loop: the most hash per unit.",
    "immersion": "No fans: the boards sit in dielectric fluid, which runs them cooler and quieter.",
}

func _shop_retrofit_entries() -> Array:
    var level := int(player.get("cooling_level", 0))
    if level >= SHOP_DATA.COOLING_RETROFITS.size():
        return []
    var r: Array = SHOP_DATA.COOLING_RETROFITS[level]
    var price := float(r[1])
    return [{"key": "upgrade:cooling", "kind": "upgrade", "id": "cooling", "cat": "COOLING", "name": String(r[0]), "price": price,
        "art": String(r[2]), "tag": "Cooling level %d → %d" % [level, level + 1],
        "specs": [["Cooling level", "%d → %d of 2" % [level, level + 1]], ["Delivery", "Installed at once"]],
        "desc": "Retrofits every site's halls for liquid cooling. After both retrofits you can run hydro and immersion miners, the most efficient machines on sale.",
        "lock": "", "needs": "" if level == 0 else "The immersion retrofit (done).", "next": "Hydro and immersion miners (MINERS)." if level == 1 else "The hydro cooling retrofit.",
        "owned": "Cooling level %d of 2." % level, "owned_count": 0,
        "actions": [{"label": "INSTALL", "op": "cooling_upgrade", "arg": 0, "enabled": float(player.get("cash", 0.0)) >= price}]}]

# --- infrastructure: stock, delivery, finance ------------------------------

func shop_stock(id: String) -> int:
    var stock: Dictionary = player.get("shop_stock", {})
    if stock.has(id):
        return int(stock[id])
    var item: Dictionary = infrastructure_inventory.item(id)
    return SHOP_DATA.shelf_stock(float(item.get("price", 0.0)))

func _shop_set_stock(id: String, n: int) -> void:
    var stock: Dictionary = player.get("shop_stock", {})
    stock[id] = n
    player["shop_stock"] = stock

func shop_orders() -> Array:
    return player.get("shop_orders", [])

func _shop_pending(id: String) -> int:
    var n := 0
    for o in shop_orders():
        if String((o as Dictionary)["id"]) == id:
            n += 1
    return n

## Days until one more can be delivered: the lead time, or longer when
## the shelf is empty and the next is still being built.
func shop_lead_days(id: String, expedite: bool = false) -> int:
    var price := float(infrastructure_inventory.item(id).get("price", 0.0))
    var lead := SHOP_DATA.lead_days(price)
    if shop_stock(id) <= 0:
        var restock: Dictionary = player.get("shop_restock", {})
        lead += maxi(1, int(ceil(float(lead) + SHOP_DATA.RESTOCK_EXTRA_DAYS - float(restock.get(id, 0.0)))))
    if expedite and lead > 0:
        lead = maxi(1, int(ceil(float(lead) * 0.5)))
    return lead

func shop_finance_rate() -> float:
    var offer: Dictionary = _eligible_lender()
    var base := _loan_rate(offer) if not offer.is_empty() else clampf(federal_rate + SHOP_DATA.FINANCE_NO_LENDER_SPREAD * _diff_mult("interest"), 0.02, 0.30)
    return base + SHOP_DATA.FINANCE_PREMIUM

func shop_notes() -> Array:
    return player.get("shop_notes", [])

func shop_notes_monthly() -> float:
    var t := 0.0
    for n in shop_notes():
        t += float((n as Dictionary)["monthly"])
    return t

func _shop_delivery_text(id: String) -> String:
    var lead := shop_lead_days(id)
    var stock := shop_stock(id)
    if lead <= 0:
        return "In stock (%d on the shelf)" % stock
    if stock <= 0:
        return "Sold out: %d days" % lead
    return "%d days (%d in stock)" % [lead, stock]

func _shop_item_entries() -> Array:
    var out: Array = []
    if infrastructure_inventory == null:
        return out
    var cash := float(player.get("cash", 0.0))
    var rate := shop_finance_rate()
    for res in infrastructure_inventory.catalog_resources():
        var id := String(res.get("id"))
        if id in SHOP_DATA.HIDDEN_ITEMS:
            continue
        var item: Dictionary = infrastructure_inventory.item(id)
        var price := float(item["price"])
        var stored: int = infrastructure_inventory.stored_quantity(id)
        var deployed: int = infrastructure_inventory.deployed_quantity(id)
        var pending := _shop_pending(id)
        var deployable := bool(item.get("deployable", true))
        var specs: Array = SHOP_DATA.effect_lines(item.merged({"power_output_mw": res.get("power_output_mw"), "capacity_factor": res.get("capacity_factor"),
            "cooling_capacity_mw": res.get("cooling_capacity_mw"), "uptime_bonus": res.get("uptime_bonus"), "power_cost_delta": res.get("power_cost_delta"),
            "effect_amount": res.get("effect_amount")}, true))
        var upkeep := float(res.get("maintenance"))
        if upkeep > 0.0:
            specs.append(["Upkeep", "%s a quarter" % _rgn_money(upkeep)])
        var lead := shop_lead_days(id)
        specs.append(["Delivery", _shop_delivery_text(id)])
        var finance := price >= SHOP_DATA.FINANCE_MIN_PRICE
        if finance:
            var monthly := SHOP_DATA.monthly_payment(price * (1.0 - SHOP_DATA.FINANCE_DOWN), rate, SHOP_DATA.FINANCE_MONTHS)
            specs.append(["Finance", "%s down, %s/mo × %d at %.1f%%" % [_rgn_money(price * SHOP_DATA.FINANCE_DOWN), _rgn_money(monthly), SHOP_DATA.FINANCE_MONTHS, rate * 100.0]])
        var actions: Array = []
        var lock := ""
        var pad_ok := not (id in DEDICATED_POWER_ART) or _dedicated_power_pad_available(id)
        var one_pad := id in DEDICATED_POWER_ART and deployed + pending > 0
        if one_pad:
            pad_ok = false
            lock = "One per campus: you already have one%s." % (" on order" if pending > 0 else "")
        elif not pad_ok:
            lock = "No clear campus pad for another one."
        var buy_label := ("BUY + DEPLOY" if deployable else "BUY") if lead <= 0 else ("ORDER (%d DAYS)" % lead)
        actions.append({"label": buy_label, "op": "item_deploy_buy", "arg": 1, "enabled": cash >= price and (pad_ok or not deployable)})
        if lead > 0:
            actions.append({"label": "EXPEDITE (%d DAYS, +%d%%)" % [shop_lead_days(id, true), roundi(SHOP_DATA.EXPEDITE_COST * 100.0)], "op": "item_expedite", "arg": 1,
                "enabled": cash >= price * (1.0 + SHOP_DATA.EXPEDITE_COST) and (pad_ok or not deployable)})
        if finance:
            actions.append({"label": "FINANCE (%d%% DOWN)" % roundi(SHOP_DATA.FINANCE_DOWN * 100.0), "op": "item_finance", "arg": 1,
                "enabled": cash >= price * SHOP_DATA.FINANCE_DOWN and (pad_ok or not deployable)})
        if deployable and not (id in DEDICATED_POWER_ART):
            actions.append({"label": "BUY TO STORAGE", "op": "item_store_buy", "arg": 1, "enabled": cash >= price})
        if stored > 0 and deployable:
            actions.append({"label": "DEPLOY STORED", "op": "item_deploy", "arg": 1, "enabled": pad_ok or not (id in DEDICATED_POWER_ART)})
        var owned := ("You have %d deployed and %d in storage." % [deployed, stored]) if deployable else ("Owned." if deployed > 0 else "Not owned.")
        if pending > 0:
            owned += "  %d on order." % pending
        out.append({"key": "item:" + id, "kind": "item", "id": id, "cat": String(item["category"]), "name": String(item["name"]), "price": price,
            "art": String(SHOP_DATA.ART_ALIAS.get(id, id)), "tag": String(specs[0][1]) if not specs.is_empty() else "", "specs": specs,
            "desc": SHOP_DATA.blurb(id, String(res.get("description"))), "lock": lock,
            "needs": String(SHOP_DATA.NEEDS.get(id, "")), "next": String(SHOP_DATA.NEXT_STEP.get(id, "")),
            "lead": lead, "plan": id in DEDICATED_POWER_ART,
            "owned": owned, "owned_count": deployed + stored, "actions": actions})
    return out

# --- used and refurbished miners --------------------------------------------

func _shop_month() -> int:
    return int(floor(elapsed_campaign_days / 30.0))

func _shop_used_refresh() -> void:
    if not player.has("machine_tier"):
        return
    var used: Dictionary = player.get("shop_used", {})
    if int(used.get("month", -1)) == _shop_month():
        return
    var models: Array = AsicCatalog.on_sale(_asic_models(), 2).duplicate()
    models.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["jth"]) > float(b["jth"]))
    var pool := models.slice(0, maxi(1, int(ceil(models.size() * 0.6))))
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("%d:%s" % [_shop_month(), String(player.get("name", ""))])
    var offers: Array = []
    for i in range(SHOP_DATA.USED_OFFERS):
        var m: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
        var cond := snappedf(rng.randf_range(SHOP_DATA.USED_COND_MIN, SHOP_DATA.USED_COND_MAX), 0.01)
        offers.append({"oid": "U%d_%d" % [_shop_month(), i], "model": m.duplicate(), "count": [40, 80, 150, 300][rng.randi_range(0, 3)],
            "cond": cond, "seller": ["a closing hosting site", "a rival's liquidation", "a broker's refurb bench", "an insurer's salvage lot"][i % 4]})
    player["shop_used"] = {"month": _shop_month(), "offers": offers}

func shop_used_offers() -> Array:
    _shop_used_refresh()
    return (player.get("shop_used", {}) as Dictionary).get("offers", [])

## Average wear of the refurbished part of the fleet costs uptime; a repair
## lab halves it.
func shop_used_uptime_loss() -> float:
    var wear := float(player.get("used_wear", 0.0))
    var machines := maxf(1.0, float(player.get("machines", 0)))
    wear = minf(wear, machines)
    var loss := minf(SHOP_DATA.USED_UPTIME_CAP, wear / machines * SHOP_DATA.USED_UPTIME_PER_WEAR)
    if infrastructure_inventory != null and infrastructure_inventory.deployed_quantity("repair_lab") > 0:
        loss *= 0.5
    return loss

func _shop_used_entries() -> Array:
    var out: Array = []
    if not player.has("machine_tier"):
        return out
    var room := rgn_miner_room()
    var cash := float(player.get("cash", 0.0))
    for raw in shop_used_offers():
        var o: Dictionary = raw
        if int(o["count"]) <= 0:
            continue
        var m: Dictionary = o["model"]
        var unit := _shop_asic_unit(m) * SHOP_DATA.used_price_share(float(o["cond"]))
        var needs := _shop_cooling_needs(m)
        var ok := needs == ""
        var specs := _shop_asic_specs(m, unit)
        specs.insert(0, ["Condition", "%d%%" % roundi(float(o["cond"]) * 100.0)])
        specs.insert(1, ["Lot", "%d units from %s" % [int(o["count"]), String(o["seller"])]])
        var actions: Array = []
        for n in [10, int(o["count"])]:
            var k := mini(n, int(o["count"]))
            actions.append({"label": "BUY %d" % k if k < int(o["count"]) else "BUY THE LOT (%d)" % k, "op": "used_buy", "arg": k, "enabled": ok and room > 0 and cash >= unit})
        out.append({"key": "used:" + String(o["oid"]), "kind": "used", "id": String(o["oid"]), "cat": "USED", "name": "Refurb " + String(m["name"]),
            "price": unit, "art": "asic_" + String(m["cooling"]), "maker": String(m["maker"]), "condition": float(o["cond"]),
            "tag": "%d%% condition  •  %d left" % [roundi(float(o["cond"]) * 100.0), int(o["count"])], "specs": specs,
            "desc": "Second-hand machines, cleaned and tested. %d%% of the new price, but worn boards drop out more often: the fleet's uptime falls a little for each one you run. A repair lab halves that." % roundi(SHOP_DATA.used_price_share(float(o["cond"])) * 100.0),
            "lock": "" if ok else "Locked: needs top-level cooling.", "needs": needs, "next": "A repair lab and spares to keep worn machines up.",
            "owned": "Refurbished machines in your fleet cost %.1f%% uptime." % (shop_used_uptime_loss() * 100.0), "owned_count": 0, "actions": actions})
    # Selling back: the least efficient machines first.
    var machines := int(player.get("machines", 0))
    var sell: Array = []
    for n in [10, 100]:
        sell.append({"label": "SELL %d" % n, "op": "sell_back", "arg": n, "enabled": machines > 0})
    out.append({"key": "used:sellback", "kind": "sellback", "id": "sellback", "cat": "USED", "name": "Sell Back Old Miners", "price": 0.0,
        "art": "spares", "tag": "Least efficient first", "specs": [["Fleet", "%s machines" % _rgn_group(machines)]],
        "desc": "A broker takes your least efficient machines at scrap value, freeing slots and power for newer ones. To sell a whole model to a rival at a better price, use the Supply Port.",
        "lock": "", "needs": "", "next": "Newer, more efficient miners for the freed room.", "owned": "", "owned_count": 0, "actions": sell})
    return out

# --- vehicles ----------------------------------------------------------------

func _shop_vehicle_entries() -> Array:
    var out: Array = []
    var owned := vehicle_owned()
    var riding := vehicle_riding()
    var cash := float(player.get("cash", 0.0))
    for kind in VEHICLES.ALL:
        var v := VEHICLES.info(String(kind))
        var have := owned.has(kind)
        var locked := not vehicle_unlocked(String(kind))
        var specs: Array = [
            ["Top speed", UNITS.speed(VEHICLES.top_kmh(String(kind)))],
            ["Speed on the map", "%.1f× walking" % VEHICLES.speed(String(kind))],
            ["Cargo", "%d crate%s (%d miners)" % [VEHICLES.cargo(String(kind)), "" if VEHICLES.cargo(String(kind)) == 1 else "s", VEHICLES.cargo(String(kind)) * VEHICLES.MINERS_PER_CRATE]],
            ["Upkeep", "%s a year" % _rgn_money(VEHICLES.upkeep(String(kind)))],
            ["Fuel", UNITS.per_distance(VEHICLES.fuel_per_km(String(kind)))],
        ]
        var actions: Array = []
        if locked:
            pass
        elif not have or VEHICLES.is_work(String(kind)):
            actions.append({"label": "BUY" if not have else "BUY ANOTHER", "op": "vehicle_buy", "arg": 0, "enabled": cash >= float(v["price"])})
        if have and riding != kind:
            actions.append({"label": "RIDE IT", "op": "vehicle_ride", "arg": 0, "enabled": true})
        out.append({"key": "vehicle:" + String(kind), "kind": "vehicle", "id": String(kind), "cat": "VEHICLES", "name": String(v["name"]), "price": float(v["price"]),
            "art": "vehicle", "color": vehicle_color(String(kind)) if have else Color(v["color"]), "tag": "%s top  •  %d crates" % [UNITS.speed(VEHICLES.top_kmh(String(kind))), VEHICLES.cargo(String(kind))],
            "specs": specs, "desc": String(v["blurb"]), "lock": ("Unlocks at %s cash" % _rgn_money(VEHICLES.unlock_cash(String(kind)))) if locked else "",
            "needs": ("Have %s in cash at once (you have %s)." % [_rgn_money(VEHICLES.unlock_cash(String(kind))), _rgn_money(cash)]) if locked else "",
            "next": "Service runs: bigger vehicles haul more crates (J). Trucks and vans can grow into companies of their own (Z)." if VEHICLES.cargo(String(kind)) >= 8 else "",
            "owned": ("%d in the fleet%s." % [vehicle_count(String(kind)), ", and you're riding one" if riding == kind else ""]) if have and VEHICLES.is_work(String(kind)) else (("Yours, and you're riding it." if riding == kind else "Yours: in the garage.") if have else "Not owned."),
            "owned_count": vehicle_count(String(kind)), "actions": actions})
    return out

# --- what to buy next ----------------------------------------------------------

## The company's tightest constraint right now and the catalog keys that
## lift it: {text, keys}.
func shop_advice() -> Dictionary:
    if not player.has("machine_tier"):
        return {"text": "", "keys": []}
    var slot_room := ModularMiningHall.machine_slots(player) - int(player["machines"])
    var kw_room := int(floor((float(player["mw"]) * 1000.0 - _machine_load_kw()) / maxf(0.001, _rgn_unit_kw())))
    if mini(slot_room, kw_room) <= 0:
        if slot_room <= kw_room:
            return {"text": "NEXT STEP: you're out of machine slots. Add a container, hall or warehouse (FACILITY).", "keys": ["item:container", "item:modular_dc"]}
        return {"text": "NEXT STEP: you're out of power. Add a transformer (POWER) or a generator (ENERGY).", "keys": ["item:transformer_1mw", "item:transformer_5mw", "item:gas_turbine"]}
    if int(player.get("cooling_level", 0)) < 2:
        return {"text": "NEXT STEP: a cooling retrofit opens the efficient hydro and immersion miners (COOLING).", "keys": ["upgrade:cooling"]}
    var best := ""
    var best_payback := INF
    for raw in AsicCatalog.on_sale(_asic_models(), int(player.get("cooling_level", 0))):
        var m: Dictionary = raw
        var pb := float(_shop_asic_quote(m, _shop_asic_unit(m))["now"].get("payback_days", -1.0))
        if pb > 0.0 and pb < best_payback:
            best_payback = pb
            best = String(m["id"])
    if best == "":
        return {"text": "NEXT STEP: no miner pays back at today's prices. Cut your power cost first (ENERGY).", "keys": ["item:solar_array", "item:wind_farm"]}
    return {"text": "NEXT STEP: room for %s more miners. Fastest payback: %s (%d days)." % [_rgn_group(mini(slot_room, kw_room)), String(AsicCatalog.find(_asic_models(), best).get("name", best)), roundi(best_payback)], "keys": ["asic:" + best]}

# --- price history ------------------------------------------------------------

func _shop_history_sample() -> void:
    if not player.has("machine_tier"):
        return
    var hist: Dictionary = player.get("shop_price_hist", {})
    var last := float(player.get("shop_price_hist_day", -1.0e9))
    if elapsed_campaign_days - last < SHOP_DATA.HISTORY_EVERY_DAYS and not hist.is_empty():
        return
    player["shop_price_hist_day"] = elapsed_campaign_days
    for raw in AsicCatalog.on_sale(_asic_models(), 2):
        var m: Dictionary = raw
        var row: Array = hist.get(String(m["id"]), [])
        row.append(_shop_asic_unit(m))
        if row.size() > SHOP_DATA.HISTORY_POINTS:
            row = row.slice(row.size() - SHOP_DATA.HISTORY_POINTS)
        hist[String(m["id"])] = row
    player["shop_price_hist"] = hist

func shop_price_history(id: String) -> Array:
    return (player.get("shop_price_hist", {}) as Dictionary).get(id, [])

# --- settlement: deliveries, restock, rivals, notes ---------------------------

func _shop_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0 or infrastructure_inventory == null:
        return
    # Deliveries.
    var keep: Array = []
    for raw in shop_orders():
        var o: Dictionary = raw
        o["days_left"] = float(o["days_left"]) - days
        if float(o["days_left"]) > 0.0:
            keep.append(o)
            continue
        var item: Dictionary = infrastructure_inventory.item(String(o["id"]))
        # Paid at order: credit it back for the purchase that installs it.
        player["cash"] = float(player["cash"]) + float(item.get("price", 0.0))
        var ok := false
        if bool(o.get("deploy", true)):
            ok = infrastructure_inventory.purchase_and_deploy(String(o["id"]), player, 1)
        if not ok:
            ok = infrastructure_inventory.purchase(String(o["id"]), player, 1)
        if not ok:
            player["cash"] = float(player["cash"]) - float(item.get("price", 0.0))
        _rgn_news("DELIVERED: %s%s." % [String(item.get("name", o["id"])), " and installed" if ok and bool(o.get("deploy", true)) and bool(item.get("deployable", true)) else ", into storage"])
    player["shop_orders"] = keep
    # Restock sold-out items; rivals buy built-to-order stock.
    var restock: Dictionary = player.get("shop_restock", {})
    for res in infrastructure_inventory.catalog_resources():
        var id := String(res.get("id"))
        if id in SHOP_DATA.HIDDEN_ITEMS:
            continue
        var price := float(res.get("price"))
        var lead := SHOP_DATA.lead_days(price)
        var stock := shop_stock(id)
        if stock < SHOP_DATA.shelf_stock(price):
            restock[id] = float(restock.get(id, 0.0)) + days
            if float(restock[id]) >= float(lead) + SHOP_DATA.RESTOCK_EXTRA_DAYS:
                restock[id] = 0.0
                stock += 1
        if lead > 0 and stock > 0 and not rivals.is_empty() and randf() < SHOP_DATA.RIVAL_BUY_PER_DAY * days:
            stock -= 1
            if stock == 0:
                var rival: Dictionary = rivals[randi() % rivals.size()]
                _rgn_news("%s bought the last %s on the market. The next one is weeks away." % [String(rival.get("name", "A rival")), String(res.get("display_name"))])
        _shop_set_stock(id, stock)
    player["shop_restock"] = restock
    # Equipment notes.
    var notes: Array = []
    for raw in shop_notes():
        var n: Dictionary = raw
        var months := minf(days / 30.0, float(n["months_left"]))
        n["balance"] = float(n["balance"]) * (1.0 + float(n["rate"]) * days / 365.0)
        var pay := minf(float(n["balance"]), float(n["monthly"]) * months)
        n["months_left"] = float(n["months_left"]) - days / 30.0
        if float(n["months_left"]) <= 0.0:
            pay = float(n["balance"])
        player["cash"] = float(player["cash"]) - pay
        n["balance"] = float(n["balance"]) - pay
        n["paid"] = float(n.get("paid", 0.0)) + pay
        if float(n["balance"]) > 0.5:
            notes.append(n)
        else:
            _rgn_news("PAID OFF: the equipment note on the %s." % String(n["name"]))
    player["shop_notes"] = notes
    _shop_history_sample()

# --- site plan ---------------------------------------------------------------

## Where a one-per-campus item goes: {ok, pos, rect, existing}. Only in
## HQ City, where the campus is.
func shop_plan(id: String) -> Dictionary:
    if not (id in DEDICATED_POWER_ART) or not is_inside_tree():
        return {}
    var art: GDScript = DEDICATED_POWER_ART[id]
    var placed := _shop_placed_pad(id)
    if placed != Vector2.ZERO:
        return {"ok": true, "existing": true, "pos": placed, "rect": art.call("destination", placed), "origin": _energy_campus_origin()}
    var pad := _find_dedicated_power_pad(id)
    if pad == Vector2.ZERO:
        return {"ok": false, "existing": false, "pos": _energy_campus_origin(), "rect": Rect2(), "origin": _energy_campus_origin()}
    return {"ok": true, "existing": false, "pos": pad, "rect": art.call("destination", pad), "origin": _energy_campus_origin()}

func _shop_placed_pad(id: String) -> Vector2:
    match id:
        OilPumpjack.ITEM_ID: return pumpjack_pad
        GeothermalPlant.ITEM_ID: return geothermal_pad
        LpgGeneratorArt.ITEM_ID: return lpg_pad
        MethaneGeneratorArt.ITEM_ID: return methane_pad
        CoalPlantArt.ITEM_ID: return coal_pad
        DryCoolerArt.ITEM_ID: return cooler_pad
        AiRackArt.ITEM_ID: return ai_rack_pad
        HydroLoopArt.ITEM_ID: return hydro_loop_pad
        SubstationArt.ITEM_ID: return substation_pad
        BackupArt.ITEM_ID: return backup_pad
        FuelTankArt.ITEM_ID: return fuel_tank_pad
        TransformerArt.ITEM_ID: return kva_transformer_pad
    return Vector2.ZERO

# --- buying --------------------------------------------------------------------

## Runs one catalog button. Returns the line for the status bar
## (shop_buy, below, adds what it did for the company's ratings).
func _shop_buy_now(key: String, op: String, arg: int = 1) -> String:
    var id := key.get_slice(":", 1)
    var msg := ""
    match op:
        "asic_buy":
            var keep := String(player.get("asic_model", ASIC_DEFAULT_MODEL))
            player["asic_model"] = id
            msg = rgn_buy_miners(maxi(1, arg))
            # The pick stays: the Supply Port now sells this model too.
            if not msg.begins_with("Installed"):
                player["asic_model"] = keep
            elif shop_quote_pool != "":
                for raw in player.get("asic_lots", []):
                    if String((raw as Dictionary)["id"]) == id:
                        (raw as Dictionary)["site"] = shop_quote_pool
                msg += " This model now runs at %s." % shop_quote_name()
        "used_buy":
            msg = _shop_buy_used(id, maxi(1, arg))
        "sell_back":
            msg = rgn_scrap_miners(maxi(1, arg))
            player["used_wear"] = minf(float(player.get("used_wear", 0.0)), float(player.get("machines", 0)))
        "cooling_upgrade":
            var before := int(player.get("cooling_level", 0))
            _upgrade_cooling()
            msg = "Cooling retrofit installed: level %d of 2." % int(player["cooling_level"]) if int(player["cooling_level"]) > before else "Not enough cash for the retrofit."
        "item_deploy_buy", "item_store_buy", "item_deploy", "item_expedite", "item_finance":
            msg = _shop_buy_item(id, op)
        "vehicle_buy":
            msg = vehicle_buy(id)
        "vehicle_ride":
            msg = vehicle_ride(id)
        "land_claim":
            msg = rgn_claim_site(int(id))
        "land_lease":
            msg = rgn_lease_site(int(id))
        "land_buyout":
            msg = rgn_buy_land(int(id))
        "lot_buy":
            msg = rgn_buy_lot(id)
        "landmark_buy":
            msg = rgn_buy_landmark(id)
        "acq_buyout":
            msg = acq_buyout(int(id))
        "acq_merger":
            msg = acq_merger(int(id))
        "open_leaderboard":
            open_leaderboard()
            return ""
        "open_stock_desk":
            open_stock_desk()
            return ""
        "pool_join":
            msg = pm_join(id)
        "robot_buy":
            msg = robot_buy(id, false)
        "robot_lease":
            msg = robot_buy(id, true)
        "rod_buy":
            msg = fishing_buy_rod(id)
        "rod_use":
            msg = fishing_use_rod(id)
        "open_pool_market":
            open_pool_desk("market")
            return ""
        "open_miner_sales":
            open_chip_lab("sales")
            return ""
        _:
            msg = "Nothing to do."
    _refresh_ui()
    return msg

func _shop_buy_item(id: String, op: String) -> String:
    var item: Dictionary = infrastructure_inventory.item(id)
    if item.is_empty():
        return "Unknown item."
    var price := float(item["price"])
    var name := String(item["name"])
    var deploy := op != "item_store_buy"
    if deploy and op != "item_deploy" and id in DEDICATED_POWER_ART and (not _dedicated_power_pad_available(id) or _shop_pending(id) > 0):
        return "No clear campus pad is available. No cash was charged."
    if op == "item_deploy":
        var ok_d: bool = infrastructure_inventory.deploy(id, player, 1)
        _shop_refresh_site()
        return "Deployed a %s from storage." % name if ok_d else "Couldn't deploy it: no room on the campus."
    var lead := shop_lead_days(id, op == "item_expedite")
    var cost := price * (1.0 + SHOP_DATA.EXPEDITE_COST) if op == "item_expedite" else price
    var due := cost * SHOP_DATA.FINANCE_DOWN if op == "item_finance" else cost
    if float(player.get("cash", 0.0)) < due:
        return "Need %s." % _rgn_money(due)
    if op == "item_finance":
        var rate := shop_finance_rate()
        var principal := price * (1.0 - SHOP_DATA.FINANCE_DOWN)
        var notes := shop_notes()
        notes.append({"name": name, "balance": principal, "rate": rate, "months_left": float(SHOP_DATA.FINANCE_MONTHS),
            "monthly": SHOP_DATA.monthly_payment(principal, rate, SHOP_DATA.FINANCE_MONTHS)})
        player["shop_notes"] = notes
        # The full price is "paid" now; the note puts the rest back.
        player["cash"] = float(player["cash"]) + principal
    var fin := "  Financed: %s down, %s a month for %d months." % [_rgn_money(due), _rgn_money(float(shop_notes()[-1]["monthly"])), SHOP_DATA.FINANCE_MONTHS] if op == "item_finance" else ""
    if lead <= 0:
        var ok := false
        if op == "item_store_buy" or not bool(item.get("deployable", true)):
            ok = infrastructure_inventory.purchase(id, player, 1)
        else:
            ok = infrastructure_inventory.purchase_and_deploy(id, player, 1)
        if ok:
            _shop_set_stock(id, maxi(0, shop_stock(id) - 1))
        elif op == "item_finance":
            player["cash"] = float(player["cash"]) - price * (1.0 - SHOP_DATA.FINANCE_DOWN)
            var undo := shop_notes()
            undo.pop_back()
            player["shop_notes"] = undo
        _shop_refresh_site()
        if not ok:
            return "Not done: no room to deploy it."
        if op == "item_store_buy" and bool(item.get("deployable", true)):
            return "Bought a %s for %s. It's in storage.%s" % [name, _rgn_money(price), fin]
        return "Bought a %s for %s%s.%s" % [name, _rgn_money(price), " and deployed it" if bool(item.get("deployable", true)) else "", fin]
    # Built to order: pay now, delivered (and installed) in `lead` days.
    player["cash"] = float(player["cash"]) - cost
    if op == "item_expedite":
        # The premium is a cost of its own; delivery credits back the list price.
        pass
    var orders := shop_orders()
    orders.append({"id": id, "days_left": float(lead), "deploy": deploy})
    player["shop_orders"] = orders
    _shop_set_stock(id, maxi(0, shop_stock(id) - 1))
    _refresh_ui()
    return "Ordered a %s for %s: delivery in %d days.%s" % [name, _rgn_money(cost), lead, fin]

func _shop_refresh_site() -> void:
    _refresh_ui()
    if has_method("_refresh_energy_status"):
        call("_refresh_energy_status")
    queue_redraw()

func _shop_buy_used(oid: String, count: int) -> String:
    var offer: Dictionary = {}
    for raw in shop_used_offers():
        if String((raw as Dictionary)["oid"]) == oid:
            offer = raw
    if offer.is_empty() or int(offer["count"]) <= 0:
        return "That lot has sold."
    var m: Dictionary = offer["model"]
    if _shop_cooling_needs(m) != "":
        return "Locked: those need top-level cooling."
    var unit_new := _shop_asic_unit(m)
    var unit := unit_new * SHOP_DATA.used_price_share(float(offer["cond"]))
    var n := mini(count, int(offer["count"]))
    n = mini(n, int(floor(float(player["cash"]) / maxf(1.0, unit))))
    if n <= 0:
        return "Need %s a unit." % _rgn_money(unit)
    var cash_before := float(player["cash"])
    var machines_before := int(player["machines"])
    var keep := String(player.get("asic_model", ASIC_DEFAULT_MODEL))
    player["asic_model"] = String(m["id"])
    # Buy at the new price with a top-up, then settle at the used price.
    player["cash"] = cash_before + (unit_new - unit) * float(n) + 1.0
    rgn_buy_miners(n)
    player["asic_model"] = keep
    var got := int(player["machines"]) - machines_before
    player["cash"] = cash_before - unit * float(got)
    if got <= 0:
        return "No room: every machine slot or every kW is in use."
    offer["count"] = int(offer["count"]) - got
    player["used_wear"] = float(player.get("used_wear", 0.0)) + float(got) * (1.0 - float(offer["cond"]))
    _refresh_ui()
    return "Installed %s refurbished %s at %d%% condition for %s." % [_rgn_group(got), String(m["name"]), roundi(float(offer["cond"]) * 100.0), _rgn_money(unit * float(got))]

# ==========================================================================
# v0.220 Build mode: drag and drop campus buildings
# ==========================================================================

const BUILD_MODE = preload("res://scripts/build_mode.gd")
## Each campus building keeps its pad, facing and blocked cells in variables
## named <prefix>_pad, <prefix>_facing and <prefix>_owned_cells.
const BUILD_PREFIX := {
    OilPumpjack.ITEM_ID: "pumpjack",
    GeothermalPlant.ITEM_ID: "geothermal",
    LpgGeneratorArt.ITEM_ID: "lpg",
    MethaneGeneratorArt.ITEM_ID: "methane",
    CoalPlantArt.ITEM_ID: "coal",
    DryCoolerArt.ITEM_ID: "cooler",
    AiRackArt.ITEM_ID: "ai_rack",
    HydroLoopArt.ITEM_ID: "hydro_loop",
    SubstationArt.ITEM_ID: "substation",
    BackupArt.ITEM_ID: "backup",
    FuelTankArt.ITEM_ID: "fuel_tank",
    TransformerArt.ITEM_ID: "kva_transformer",
}
## Equipment that crews must be able to walk up to.
const BUILD_NEEDS_ACCESS := [HydroLoopArt.ITEM_ID, SubstationArt.ITEM_ID, BackupArt.ITEM_ID, FuelTankArt.ITEM_ID, TransformerArt.ITEM_ID]
const BUILD_LOT_HALF := Vector2(1150.0, 900.0)
const BUILD_PAN_SPEED := 760.0
const BUILD_DRAG_PX := 14.0
const BUILD_GRID := 48.0
var build_layer: CanvasLayer
var build_active := false
var build_held := ""
var build_from := Vector2.ZERO
var build_from_facing := 0
var build_ghost := Vector2.ZERO
var build_facing := 0
var build_pan := Vector2.ZERO
var build_press_at := Vector2.INF
var build_hover := ""
var build_check: Dictionary = {}

func _build_setup() -> void:
    if is_instance_valid(build_layer):
        return
    build_layer = BUILD_MODE.new()
    add_child(build_layer)
    build_layer.call("setup", self)

## Campus buildings this save can draw (all dedicated pad equipment).
func build_ids() -> Array:
    var out: Array = []
    for id in BUILD_PREFIX.keys():
        var art: GDScript = DEDICATED_POWER_ART[id]
        if art.texture(0) != null:
            out.append(String(id))
    return out

func build_name(id: String) -> String:
    var info: Dictionary = infrastructure_inventory.item(id) if infrastructure_inventory != null else {}
    return String(info.get("name", id.capitalize()))

func build_pad(id: String) -> Vector2:
    return Vector2(get(String(BUILD_PREFIX[id]) + "_pad"))

func build_facing_of(id: String) -> int:
    return int(get(String(BUILD_PREFIX[id]) + "_facing"))

func build_rect(id: String, base: Vector2) -> Rect2:
    var art: GDScript = DEDICATED_POWER_ART[id]
    return art.destination(base)

func build_foot(id: String, base: Vector2) -> Rect2:
    var art: GDScript = DEDICATED_POWER_ART[id]
    return art.ground(base)

func build_texture(id: String, facing: int) -> Texture2D:
    var art: GDScript = DEDICATED_POWER_ART[id]
    return art.texture(facing)

## Buildings standing on the campus now.
func build_placed() -> Array:
    var out: Array = []
    for id in build_ids():
        if build_pad(String(id)) != Vector2.ZERO:
            out.append(id)
    return out

## Buildings you own but have in storage.
func build_stored() -> Array:
    var out: Array = []
    if infrastructure_inventory == null:
        return out
    for id in build_ids():
        if build_pad(String(id)) == Vector2.ZERO and infrastructure_inventory.stored_quantity(String(id)) > 0:
            out.append(id)
    return out

func build_lot() -> Rect2:
    var origin := _energy_campus_origin()
    var lot := Rect2(origin - BUILD_LOT_HALF, BUILD_LOT_HALF * 2.0)
    return lot.intersection(Rect2(Vector2(42.0, 42.0), WORLD_SIZE - Vector2(84.0, 84.0)))

## Snaps a world point to the same 48 px pad grid the auto placer uses.
func build_snap(world_pos: Vector2) -> Vector2:
    if grid_nav == null:
        return (world_pos / BUILD_GRID).floor() * BUILD_GRID
    return grid_nav.cell_to_world(grid_nav.world_to_cell(world_pos)) + Vector2(0.0, 8.0)

func _build_exclusions(id: String) -> Array[Rect2]:
    var origin := _energy_campus_origin()
    var out: Array[Rect2] = [
        Rect2(origin + Vector2(-384, -332), Vector2(316, 272)),
        Rect2(origin + Vector2(5, -326), Vector2(300, 235)),
        Rect2(origin + Vector2(110, 107), Vector2(195, 171)),
        Rect2(origin + Vector2(-300, 115), Vector2(190, 166)),
    ]
    for other in BUILD_PREFIX.keys():
        var oid := String(other)
        if oid == id:
            continue
        var pad := build_pad(oid)
        if pad != Vector2.ZERO:
            out.append(build_rect(oid, pad).grow(10.0))
    out.append_array(_archive_prop_visual_bounds())
    return out

## Can `id` stand with its base at `base`? Returns {"ok": bool, "reason": text}.
## `full` adds the crew access check, which runs a path search, so the drag
## preview leaves it to the drop.
func build_can_place(id: String, base: Vector2, full: bool = false) -> Dictionary:
    if not BUILD_PREFIX.has(id) or grid_nav == null:
        return {"ok": false, "reason": "Nothing to place."}
    var dest := build_rect(id, base).grow(8.0)
    if not build_lot().encloses(dest):
        return {"ok": false, "reason": "Outside your campus lot."}
    for existing in _build_exclusions(id):
        if dest.intersects(existing):
            return {"ok": false, "reason": "Overlaps another building."}
    var foot := build_foot(id, base)
    if foot.grow(12.0).has_point(rep_pos + Vector2(0, 43)):
        return {"ok": false, "reason": "Your rep is standing there."}
    for cell in _v165_cells_for_rect(dest):
        var tile := int(art_cells.get(_world_to_art_cell(grid_nav.cell_to_world(cell)), TILE_WATER))
        if tile == TILE_WATER:
            return {"ok": false, "reason": "Can't build on water."}
    var own: Array = get(String(BUILD_PREFIX[id]) + "_owned_cells")
    for cell in _v165_cells_for_rect(foot):
        var tile := int(art_cells.get(_world_to_art_cell(grid_nav.cell_to_world(cell)), TILE_WATER))
        if tile == TILE_ROAD:
            return {"ok": false, "reason": "Keep the road clear."}
        if not grid_nav.is_walkable(cell) and not own.has(cell):
            return {"ok": false, "reason": "Ground is taken."}
    for raw_entity in entities:
        var entity: Dictionary = raw_entity
        var kind := String(entity.get("kind", ""))
        var at := Vector2(entity.get("pos", Vector2.ZERO))
        var half := Vector2(70.0, 65.0)
        if WorldScale.is_building_kind(kind):
            half = WorldScale.size_for_kind(kind) * 0.5 + Vector2(24.0, 26.0)
        if dest.intersects(Rect2(at - half, half * 2.0)):
            return {"ok": false, "reason": "Too close to %s." % String(entity.get("name", "a building"))}
    if full and id in BUILD_NEEDS_ACCESS:
        var others := _build_exclusions(id)
        if _dedicated_equipment_approach(build_rect(id, base), base, others) == Vector2.INF:
            return {"ok": false, "reason": "Crews couldn't reach it there."}
    return {"ok": true, "reason": "Clear to build."}

## Moves a standing building. Frees its old cells, blocks the new ones and
## remembers the spot in the save. Returns false if the spot is not clear.
func build_move(id: String, base: Vector2, facing: int = -1, force: bool = false) -> bool:
    if not BUILD_PREFIX.has(id) or build_pad(id) == Vector2.ZERO:
        return false
    if not force and not bool(build_can_place(id, base, true).get("ok", false)):
        return false
    var prefix := String(BUILD_PREFIX[id])
    var cells: Array = get(prefix + "_owned_cells")
    for cell in cells:
        grid_nav.set_blocked(cell, false)
    cells.clear()
    set(prefix + "_pad", base)
    if facing >= 0:
        set(prefix + "_facing", facing % 4)
    for cell in _v165_cells_for_rect(build_foot(id, base)):
        if grid_nav.is_walkable(cell):
            cells.append(cell)
            grid_nav.set_blocked(cell, true)
    var saved: Dictionary = player.get("building_pads", {})
    saved[id] = [base.x, base.y, build_facing_of(id)]
    player["building_pads"] = saved
    queue_redraw()
    return true

## Puts saved spots back after the auto placer runs (load, deploy).
func _build_apply_saved() -> void:
    var saved: Dictionary = player.get("building_pads", {})
    for raw_id in saved.keys():
        var id := String(raw_id)
        if not BUILD_PREFIX.has(id) or build_pad(id) == Vector2.ZERO or id == build_held:
            continue
        var spot: Array = saved[raw_id]
        if spot.size() < 3:
            continue
        var base := Vector2(float(spot[0]), float(spot[1]))
        set(String(BUILD_PREFIX[id]) + "_facing", int(spot[2]) % 4)
        if base != build_pad(id) and bool(build_can_place(id, base).get("ok", false)):
            build_move(id, base, int(spot[2]))

## The building whose picture is under `world_pos`, topmost first.
func build_at(world_pos: Vector2) -> String:
    var best := ""
    var best_y := -INF
    for raw in build_placed():
        var id := String(raw)
        var pad := build_pad(id)
        if build_rect(id, pad).has_point(world_pos) and pad.y > best_y:
            best = id
            best_y = pad.y
    return best

func build_toggle() -> void:
    if build_active:
        build_exit()
    else:
        build_enter()

func build_enter() -> void:
    if build_active:
        return
    _build_setup()
    build_active = true
    build_pan = Vector2.ZERO
    build_held = ""
    build_hover = ""
    build_layer.call("open")
    _show_toast("BUILD MODE: drag a building to move it. R rotates, X stores, Esc leaves.")
    queue_redraw()

func build_exit() -> void:
    if not build_active:
        return
    if build_held != "":
        build_cancel()
    build_active = false
    build_pan = Vector2.ZERO
    if is_instance_valid(camera):
        camera.position = _screen_grid(rep_pos)
    if is_instance_valid(build_layer):
        build_layer.call("close")
    queue_redraw()

## Picks a standing building up so it follows the pointer.
func build_pick(id: String) -> bool:
    if not BUILD_PREFIX.has(id) or build_pad(id) == Vector2.ZERO:
        return false
    if not build_active:
        build_enter()
    build_held = id
    build_hover = ""
    build_from = build_pad(id)
    build_from_facing = build_facing_of(id)
    build_facing = build_from_facing
    build_ghost = build_from
    build_check = build_can_place(id, build_ghost)
    _build_refresh()
    return true

## Opens build mode with `id` in hand: used by the shop catalog.
func build_start(id: String) -> bool:
    build_enter()
    if build_pad(id) == Vector2.ZERO and build_stored().has(id):
        return build_place_from_storage(id)
    return build_pick(id)

func build_hold_at(world_pos: Vector2) -> void:
    if build_held == "":
        build_hover = build_at(world_pos)
        _build_refresh()
        return
    # The pointer holds the building by the middle of its picture.
    var rect := build_rect(build_held, Vector2.ZERO)
    var base := build_snap(world_pos - rect.get_center())
    if base != build_ghost or build_check.is_empty():
        build_ghost = base
        build_check = build_can_place(build_held, base)
        _build_refresh()

func build_rotate() -> void:
    if build_held == "":
        if build_hover != "":
            build_pick(build_hover)
        else:
            return
    build_facing = (build_facing + 1) % 4
    set(String(BUILD_PREFIX[build_held]) + "_facing", build_facing)
    _build_refresh()
    queue_redraw()

## Drops the held building at the ghost. Returns the status line.
func build_drop() -> String:
    if build_held == "":
        return ""
    var id := build_held
    build_check = build_can_place(id, build_ghost, true)
    if not bool(build_check.get("ok", false)):
        _build_refresh()
        return "Can't build here: %s" % String(build_check.get("reason", ""))
    build_held = ""
    build_move(id, build_ghost, build_facing, true)
    _build_refresh()
    return "%s placed." % build_name(id)

func build_cancel() -> void:
    if build_held == "":
        return
    set(String(BUILD_PREFIX[build_held]) + "_facing", build_from_facing)
    build_held = ""
    build_check = {}
    _build_refresh()
    queue_redraw()

## Returns the held building (or the one under the pointer) to storage.
func build_store() -> String:
    var id := build_held if build_held != "" else build_hover
    if id == "":
        return ""
    if build_held != "":
        build_cancel()
    var ok := infrastructure_inventory.undeploy(id, player, 1)
    build_hover = ""
    _refresh_ui()
    _refresh_energy_status()
    _build_refresh()
    return ("%s moved to storage." % build_name(id)) if ok else "Couldn't store that."

## Deploys a stored building and puts it in your hand to place.
func build_place_from_storage(id: String) -> bool:
    if not build_stored().has(id):
        return false
    if not _dedicated_power_pad_available(id):
        _show_toast("No clear spot on the campus for %s." % build_name(id))
        return false
    # Forget an old spot so the auto placer's pad is the starting point.
    var saved: Dictionary = player.get("building_pads", {})
    saved.erase(id)
    if not infrastructure_inventory.deploy(id, player, 1):
        return false
    _refresh_ui()
    _refresh_energy_status()
    return build_pick(id)

func _build_refresh() -> void:
    if is_instance_valid(build_layer):
        build_layer.call("refresh")

func _build_process(delta: float) -> void:
    if not build_active or not is_instance_valid(camera):
        return
    var pan := Vector2.ZERO
    if get_viewport().gui_get_focus_owner() == null:
        if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
            pan.x -= 1.0
        if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
            pan.x += 1.0
        if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
            pan.y -= 1.0
        if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
            pan.y += 1.0
    if pan != Vector2.ZERO:
        build_pan += pan.normalized() * BUILD_PAN_SPEED * delta
        var lot := build_lot()
        var want := (rep_pos + build_pan).clamp(lot.position, lot.end)
        build_pan = want - rep_pos
        build_hold_at(get_global_mouse_position())
        queue_redraw()
    camera.position_smoothing_enabled = false
    camera.position = _screen_grid(rep_pos + build_pan)

## Mouse and keys while build mode is open. Returns true when used.
func _build_input(event: InputEvent) -> bool:
    if not build_active:
        return false
    if event is InputEventMouseMotion:
        build_hold_at(get_global_mouse_position())
        return build_held != ""
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        var at := get_global_mouse_position()
        if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
            if build_held != "":
                build_cancel()
            else:
                build_rotate_hover(at)
            return true
        if mb.button_index != MOUSE_BUTTON_LEFT:
            return false
        if mb.pressed:
            build_press_at = mb.position
            if build_held != "":
                build_hold_at(at)
                _build_status(build_drop())
            else:
                var id := build_at(at)
                if id != "":
                    build_pick(id)
                    build_hold_at(at)
            return true
        # Releasing after a drag drops the building (drag and drop). A plain
        # click keeps it in hand until the next click (click to move).
        if build_held != "" and build_press_at != Vector2.INF and mb.position.distance_to(build_press_at) > BUILD_DRAG_PX:
            build_hold_at(at)
            _build_status(build_drop())
        build_press_at = Vector2.INF
        return true
    if event is InputEventKey:
        var k := event as InputEventKey
        if not k.pressed or k.echo:
            return false
        match k.keycode:
            KEY_ESCAPE:
                if build_held != "":
                    build_cancel()
                else:
                    build_exit()
                return true
            KEY_U:
                build_exit()
                return true
            KEY_R:
                build_rotate()
                return true
            KEY_X, KEY_DELETE:
                _build_status(build_store())
                return true
            KEY_E, KEY_ENTER, KEY_SPACE:
                if build_held != "":
                    _build_status(build_drop())
                return true
    return false

func build_rotate_hover(at: Vector2) -> void:
    var id := build_at(at)
    if id == "":
        return
    var facing := (build_facing_of(id) + 1) % 4
    build_move(id, build_pad(id), facing, true)
    _build_refresh()

func _build_status(line: String) -> void:
    if line != "" and is_instance_valid(build_layer):
        build_layer.call("set_status", line)

func _build_from_menu() -> void:
    if is_instance_valid(drawer_panel) and drawer_panel.visible:
        _toggle_drawer()
    build_enter()

# ==========================================================================
# v0.221 Valuation, the financial leaderboard, acquisitions and land listings
# ==========================================================================

const VALUATION = preload("res://systems/company_valuation.gd")
const LEADERBOARD = preload("res://scripts/leaderboard.gd")
const LOT_CATALOG_221 = preload("res://scripts/lot_catalog.gd")
const REGION_CATALOG_221 = preload("res://scripts/region_catalog.gd")
const COMPANY_COLORS := [Color("ff5a7a"), Color("5ab0ff"), Color("ffb347"), Color("b48cff"), Color("4fe0c0"),
    Color("ff7a1a"), Color("9ae66e"), Color("ffd84d"), Color("6ad0ff"), Color("ff8ad8")]
var leaderboard: CanvasLayer
## Tests set this in [0, 1) to make the merger vote predictable.
var acq_roll_override := -1.0

func company_color(idx: int) -> Color:
    if idx < 0:
        return Color("64ff8c")
    var profile := int((rivals[idx] as Dictionary).get("profile_idx", idx))
    return COMPANY_COLORS[posmod(profile, COMPANY_COLORS.size())]

## Region sites a rival holds.
func val_rival_sites(idx: int) -> Array:
    var out: Array = []
    for s in range(rgn_sites.size()):
        if int((rgn_sites[s] as Dictionary).get("rival_owner", -1)) == idx:
            out.append(s)
    return out

func _val_notes_debt() -> float:
    var t := 0.0
    for n in shop_notes():
        t += float((n as Dictionary).get("balance", 0.0))
    return t

## Books and market value of one company: idx -1 is you, else a rival.
func val_company(idx: int) -> Dictionary:
    var out := {}
    if idx < 0:
        if player.is_empty():
            return {}
        _asic_sync()
        var cash := float(player.get("cash", 0.0))
        var debt := float(player.get("debt", 0.0)) + _val_notes_debt()
        var standing := rgn_company_standing()
        var daily := float(_scaled_financial_preview(1.0).get("profit", 0.0))
        var sites := 0
        for s in rgn_sites:
            if bool((s as Dictionary).get("claimed", false)):
                sites += 1
        out = {"idx": -1, "name": String(player.get("name", "You")), "is_player": true, "cash": cash, "debt": debt,
            "btc": float(player.get("sats", 0.0)) / SATS_PER_BTC, "assets": _asset_value() + fleet_cos_value() + pool_value() + chip_value() + maker_value() + robots_value(), "daily": daily + fleet_cos_daily() + pool_daily(),
            "band": String(standing["band"]), "th": _hashrate_th(), "mw": float(player.get("mw", 0.0)),
            "acres": float(player.get("acres", 0.0)), "machines": int(player.get("machines", 0)), "sites": sites,
            "lots": rgn_lots.size(), "merged": false, "fleet_jth": CompanyStanding.fleet_jth(player.get("asic_lots", []))}
    else:
        var r: Dictionary = rivals[idx]
        _asic_rival_sync(r)
        var pos := _v193_rival_position(r)
        var frontier := _asic_frontier()
        var fleet := 0.0
        var th := 0.0
        for raw in r.get("asic_lots", []):
            var lot: Dictionary = raw
            th += float(lot["count"]) * float(lot["th"])
            fleet += float(lot["count"]) * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), frontier)
        var sites := val_rival_sites(idx)
        var cash := float(r.get("cash", 0.0))
        var btc := float(r.get("sats", 0.0)) / SATS_PER_BTC
        var assets := maxf(0.0, cash) + btc * btc_price + fleet * 0.70 + float(r.get("mw", 0.0)) * 90000.0 \
            + float(r.get("acres", 0.0)) * land_price_per_acre + float(sites.size()) * VALUATION.SITE_CLAIM_VALUE
        var daily := RunEconomy.lots_margin(r.get("asic_lots", []), float(r.get("mw", 0.0)) * 1000.0, float(r.get("debt", 0.0)),
            btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, _econ_rival_power(r))
        if bool(r.get("receivership", false)):
            daily = minf(daily, 0.0)
        out = {"idx": idx, "name": String(r.get("name", "Rival")), "is_player": false, "cash": cash, "debt": float(r.get("debt", 0.0)),
            "btc": btc, "assets": assets, "daily": daily, "band": String(pos["band"]), "reason": String(pos["reason"]),
            "th": th, "mw": float(r.get("mw", 0.0)), "acres": float(r.get("acres", 0.0)), "machines": int(r.get("machines", 0)),
            "sites": sites.size(), "lots": 0, "merged": bool(r.get("merged", false)), "acquired_by": int(r.get("acquired_by", -1)),
            "fleet_jth": CompanyStanding.fleet_jth(r.get("asic_lots", [])), "founder": String(_founder(r)["name"])}
    var shares := stock_shares() if idx < 0 else val_rival_shares(idx)
    out.merge(VALUATION.value(float(out["assets"]), float(out["debt"]), float(out["cash"]), float(out["daily"]), String(out["band"]), shares))
    if idx < 0:
        # v0.223 The market's reaction to your latest name change.
        var mood := brand_sentiment() * brand_rep_mult()
        out["price"] = float(out["price"]) * mood
        out["mcap"] = float(out["mcap"]) * mood
    out["shares"] = shares
    out["monthly"] = float(out["daily"]) * 30.0
    var hist: Array = val_history(idx)
    out["change_30"] = VALUATION.change(float(out["mcap"]), float(hist[-1]) if not hist.is_empty() else 0.0)
    out["change_365"] = VALUATION.change(float(out["mcap"]), float(hist[maxi(0, hist.size() - 12)]) if not hist.is_empty() else 0.0)
    return out

func _val_key(idx: int) -> String:
    return "p" if idx < 0 else "r%d" % idx

func val_history(idx: int) -> Array:
    var rows: Dictionary = (player.get("val_hist", {}) as Dictionary).get("rows", {})
    return rows.get(_val_key(idx), [])

## Takes a valuation sample every 30 campaign days (settlement calls this).
func val_sample(force: bool = false) -> void:
    if player.is_empty():
        return
    var h: Dictionary = player.get("val_hist", {"day": -1000.0, "rows": {}})
    if not force and elapsed_campaign_days - float(h.get("day", -1000.0)) < VALUATION.HISTORY_DAYS:
        return
    h["day"] = elapsed_campaign_days
    var rows: Dictionary = h.get("rows", {})
    for idx in range(-1, rivals.size()):
        if idx >= 0 and bool((rivals[idx] as Dictionary).get("merged", false)):
            continue
        var key := _val_key(idx)
        var series: Array = rows.get(key, [])
        series.append(float(val_company(idx)["mcap"]))
        while series.size() > VALUATION.HISTORY_POINTS:
            series.pop_front()
        rows[key] = series
    h["rows"] = rows
    player["val_hist"] = h

## Every company, biggest market cap first. Companies already bought out
## come last.
func val_table() -> Array:
    var live: Array = []
    var gone: Array = []
    for idx in range(-1, rivals.size()):
        var row := val_company(idx)
        if row.is_empty():
            continue
        if bool(row["merged"]):
            gone.append(row)
        else:
            live.append(row)
    live.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["mcap"]) > float(b["mcap"]))
    for i in range(live.size()):
        (live[i] as Dictionary)["rank"] = i + 1
    return live + gone

## Your rank by market cap and your share of the industry's value.
func val_summary() -> Dictionary:
    var total := 0.0
    var mine := 0.0
    var rank := 0
    for row in val_table():
        if bool(row["merged"]):
            continue
        total += float(row["mcap"])
        if bool(row["is_player"]):
            mine = float(row["mcap"])
            rank = int(row["rank"])
    return {"rank": rank, "mcap": mine, "share": mine / total * 100.0 if total > 0.0 else 0.0, "total": total}

func open_leaderboard() -> void:
    if not is_instance_valid(leaderboard):
        leaderboard = LEADERBOARD.new()
        add_child(leaderboard)
        leaderboard.call("setup", self)
    if is_instance_valid(shop_catalog) and shop_catalog.visible:
        shop_catalog.call("close_catalog")
    leaderboard.call("open")

# --- acquisitions -----------------------------------------------------------

func acq_list() -> Array:
    return player.get("acquisitions", [])

## Prices to buy rival idx, and whether you can: {} if it's gone.
func acq_quote(idx: int) -> Dictionary:
    if idx < 0 or idx >= rivals.size() or bool((rivals[idx] as Dictionary).get("merged", false)):
        return {}
    var r: Dictionary = rivals[idx]
    var v := val_company(idx)
    var fire := _v193_fire_sale_factor(r)
    var keep := v193_merge_target
    v193_merge_target = -1
    var culture := _merger_cost_multiplier()
    v193_merge_target = keep
    var n := acq_list().size()
    var tender := VALUATION.tender_price(float(v["mcap"]), fire, culture, n)
    var merger := VALUATION.merger_price(float(v["mcap"]), fire, culture, n)
    var chance := clampf(_merger_acceptance_chance(r, merger) * VALUATION.MERGER_ODDS, 1.0, VALUATION.MERGER_ODDS_CAP)
    var stake := stock_stake_share(idx)
    if stake > 0.0:
        tender *= 1.0 - stake
        merger *= 1.0 - stake
    if legacy_charter() == "raider":
        tender *= 0.9
        merger *= 0.9
    if stake >= VALUATION.CONTROL_STAKE:
        chance = 100.0
    var offers: Dictionary = player.get("acq_offers", {})
    var wait := maxf(0.0, float(offers.get(_val_key(idx), -1000.0)) + VALUATION.MERGER_COOLDOWN_DAYS - elapsed_campaign_days)
    var cash := float(player.get("cash", 0.0))
    return {"idx": idx, "name": String(r["name"]), "mcap": float(v["mcap"]), "tender": tender, "merger": merger,
        "chance": chance, "fire": fire < 1.0, "stake": stake, "antitrust": VALUATION.antitrust(n), "wait": wait,
        "their_cash": float(v["cash"]), "their_debt": float(v["debt"]),
        "net_tender": tender - float(v["cash"]) + float(v["debt"]),
        "can_tender": cash >= tender, "can_merge": cash >= merger and wait <= 0.0}

## Hostile buyout: pay the tender price and the company is yours.
func acq_buyout(idx: int) -> String:
    var q := acq_quote(idx)
    if q.is_empty():
        return "That company is no longer for sale."
    if not bool(q["can_tender"]):
        return "Need %s cash to buy out %s (you have %s)." % [_rgn_money(float(q["tender"])), String(q["name"]), _rgn_money(float(player.get("cash", 0.0)))]
    return _acq_take(idx, float(q["tender"]), "buyout")

## Friendly merger: cheaper, but their board votes. One offer a month each.
func acq_merger(idx: int) -> String:
    var q := acq_quote(idx)
    if q.is_empty():
        return "That company is no longer for sale."
    if float(q["wait"]) > 0.0:
        return "%s's board won't hear another offer for %d days." % [String(q["name"]), int(ceil(float(q["wait"])))]
    if float(player.get("cash", 0.0)) < float(q["merger"]):
        return "Need %s cash to make a merger offer to %s." % [_rgn_money(float(q["merger"])), String(q["name"])]
    var offers: Dictionary = player.get("acq_offers", {})
    offers[_val_key(idx)] = elapsed_campaign_days
    player["acq_offers"] = offers
    var roll := acq_roll_override if acq_roll_override >= 0.0 else randf()
    if roll * 100.0 >= float(q["chance"]):
        _v165_set_rival_relationship(idx, _v165_rival_relationship(idx) - 5)
        _v193_post("%s's board rejects a merger offer from %s" % [String(q["name"]), String(player.get("name", "a rival"))])
        return "REJECTED: %s's board voted it down (%.0f%% chance). Try again in %d days, or buy them out." % [String(q["name"]), float(q["chance"]), int(VALUATION.MERGER_COOLDOWN_DAYS)]
    return _acq_take(idx, float(q["merger"]), "merger")

## Folds rival idx into your company: cash, debt, BTC, fleet, power, land
## and their region sites.
func _acq_take(idx: int, paid: float, how: String) -> String:
    var r: Dictionary = rivals[idx]
    _asic_rival_sync(r)
    var name := String(r["name"])
    var got_cash := float(r.get("cash", 0.0))
    var got_debt := float(r.get("debt", 0.0))
    var got_machines := int(r.get("machines", 0))
    player["cash"] = float(player["cash"]) - paid + maxf(0.0, got_cash)
    player["debt"] = float(player.get("debt", 0.0)) + got_debt + maxf(0.0, -got_cash)
    player["sats"] = float(player.get("sats", 0.0)) + float(r.get("sats", 0.0))
    player["mw"] = float(player.get("mw", 0.0)) + float(r.get("mw", 0.0))
    player["acres"] = float(player.get("acres", 0.0)) + float(r.get("acres", 0.0))
    var sites := val_rival_sites(idx)
    for s in sites:
        var site: Dictionary = rgn_sites[s]
        site.erase("rival_owner")
        site["claimed"] = true
        site["land"] = "own"
        site["acres"] = RGN_SITE_CLAIM_ACRES
        site["bought_from"] = name
        rgn_sites[s] = site
        player["acres"] = float(player["acres"]) + RGN_SITE_CLAIM_ACRES
    var sub_model := _asic_rival_main_lot(r).duplicate()
    if got_machines > 0:
        _asic_begin_intake(_asic_rival_main_lot(r))
        player["machines"] = int(player.get("machines", 0)) + got_machines
        _asic_end_intake()
    # Their machines come with their racks: make room if your halls are full.
    var short := int(player["machines"]) - ModularMiningHall.machine_slots(player)
    if short > 0:
        player["machine_capacity"] = int(player.get("machine_capacity", 0)) + short
    r["merged"] = true
    r["receivership"] = false
    r["acquired_by"] = -2
    rivals[idx] = r
    _sub_create(idx, name, sub_model, paid, got_machines, float(r.get("mw", 0.0)), float(r.get("acres", 0.0)), sites)
    var stock: Dictionary = stock_state()
    (stock["stakes"] as Dictionary).erase(_val_key(idx))
    (stock["cost"] as Dictionary).erase(_val_key(idx))
    (stock["marks"] as Dictionary).erase(_val_key(idx))
    var deals: Array = acq_list()
    deals.append({"idx": idx, "name": name, "paid": paid, "how": how, "day": elapsed_campaign_days,
        "machines": got_machines, "sites": sites.size()})
    player["acquisitions"] = deals
    var headline := "%s %s %s for %s" % [String(player.get("name", "You")).to_upper(), "ACQUIRES" if how == "buyout" else "MERGES WITH", name, _v193_short(paid)]
    _v193_post(headline)
    _founder_on_buyout(idx, paid)
    _run_check_goal()
    _refresh_ui()
    queue_redraw()
    var parts: Array = ["+%s miners" % _rgn_group(got_machines), "%.1f MW" % float(r.get("mw", 0.0))]
    if float(r.get("sats", 0.0)) > 0.0:
        parts.append("%.2f BTC" % (float(r["sats"]) / SATS_PER_BTC))
    if sites.size() > 0:
        parts.append("%d site%s" % [sites.size(), "" if sites.size() == 1 else "s"])
    parts.append("%s cash" % _v193_short(got_cash))
    parts.append("%s debt" % _v193_short(got_debt))
    return "%s %s for %s: %s." % ["BOUGHT OUT" if how == "buyout" else "MERGER ACCEPTED:", name, _v193_short(paid), ", ".join(parts)]

# --- shop entries: companies ----------------------------------------------------

func _shop_company_entries() -> Array:
    var out: Array = []
    for idx in range(rivals.size()):
        var r: Dictionary = rivals[idx]
        var mine := int(r.get("acquired_by", -1)) == -2
        if bool(r.get("merged", false)) and not mine:
            continue
        var v := val_company(idx)
        var q := acq_quote(idx)
        var specs: Array = [
            ["Market cap", _v193_short(float(v["mcap"]))],
            ["Share price", "$%.2f" % float(v["price"])],
            ["Book value", _v193_short(float(v["book"]))],
            ["Cash  /  debt", "%s  /  %s" % [_v193_short(float(v["cash"])), _v193_short(float(v["debt"]))]],
            ["BTC held", "%.2f BTC" % float(v["btc"])],
            ["Fleet", "%s miners  •  %s" % [_rgn_group(int(v["machines"])), _val_hash(float(v["th"]))]],
            ["Power  /  land", "%.1f MW  /  %s" % [float(v["mw"]), UNITS.land(float(v["acres"]), 0)]],
            ["Region sites", str(int(v["sites"]))],
            ["Profit / month", _v193_short(float(v["monthly"]))],
            ["P/E", "%.1f×" % float(v["pe"]) if float(v["pe"]) > 0.0 else "n/a (losing money)"],
            ["Standing", String(v["band"])],
        ]
        var actions: Array = []
        var lock := ""
        var price := float(v["mcap"])
        if not q.is_empty():
            price = float(q["tender"])
            actions.append({"label": "BUY OUT  %s" % _v193_short(float(q["tender"])), "op": "acq_buyout", "arg": 0, "enabled": bool(q["can_tender"])})
            var m_label := "MERGER OFFER  %s  (%.0f%%)" % [_v193_short(float(q["merger"])), float(q["chance"])]
            if float(q["wait"]) > 0.0:
                m_label = "MERGER: wait %dd" % int(ceil(float(q["wait"])))
            actions.append({"label": m_label, "op": "acq_merger", "arg": 0, "enabled": bool(q["can_merge"])})
            if not bool(q["can_tender"]):
                lock = "Need %s cash to buy out (you have %s)." % [_v193_short(float(q["tender"])), _v193_short(float(player.get("cash", 0.0)))]
        actions.append({"label": "LEADERBOARD", "op": "open_leaderboard", "arg": 0, "enabled": true})
        actions.append({"label": "STOCK DESK", "op": "open_stock_desk", "arg": 0, "enabled": true})
        var desc := "Founded by %s. %s Buying it out costs market cap plus a %d%% control premium%s, and you take over its cash, debt, BTC, miners, power, land and region sites. A merger offer is cheaper but the board votes on it." % [
            String(v["founder"]), String(v.get("reason", "")) + "." if String(v.get("reason", "")) != "" else "", int(VALUATION.CONTROL_PREMIUM * 100.0),
            " (fire-sale discount: they're distressed)" if not q.is_empty() and bool(q["fire"]) else ""]
        var owned := "Yours: acquired." if mine else "Independent  •  rank #%d by market cap." % _val_rank(idx)
        out.append({"key": "company:%d" % idx, "kind": "company", "id": str(idx), "cat": "COMPANIES", "name": String(r["name"]),
            "price": 0.0 if mine else price, "art": "company", "color": company_color(idx), "band": String(v["band"]),
            "tag": "Mcap %s  •  %s" % [_v193_short(float(v["mcap"])), String(v["band"])],
            "specs": specs, "desc": desc, "lock": "" if mine else lock, "needs": "",
            "next": "" if mine or q.is_empty() or float(q["antitrust"]) <= 1.0 else "Each company you own adds %d%% to the next buyout price." % int(VALUATION.ANTITRUST_STEP * 100.0),
            "owned": owned, "owned_count": 1 if mine else 0, "actions": [] if mine else actions})
    return out

func _val_rank(idx: int) -> int:
    for row in val_table():
        if int(row["idx"]) == idx:
            return int(row.get("rank", 0))
    return 0

func _val_hash(th: float) -> String:
    if th >= 1000000.0:
        return "%.2f EH/s" % (th / 1000000.0)
    if th >= 1000.0:
        return "%.1f PH/s" % (th / 1000.0)
    return "%.0f TH/s" % th

# --- shop entries: land and lots ------------------------------------------------

func _shop_region_name(region_id: String) -> String:
    var reg: Dictionary = REGION_CATALOG_221.REGIONS.get(region_id, {})
    return String(reg.get("name", region_id.capitalize()))

func _shop_land_entries() -> Array:
    var out: Array = []
    var cash := float(player.get("cash", 0.0))
    for i in range(mini(rgn_sites.size(), REGION_CATALOG_221.site_count())):
        var site: Dictionary = rgn_sites[i]
        var d: Dictionary = REGION_CATALOG_221.site_def(i)
        var claimed := bool(site.get("claimed", false))
        var owner := _econ_site_owner(i)
        var cost := rgn_claim_cost(i) + (rgn_site_buyout_price(i) if owner >= 0 else 0.0)
        var lease := rgn_lease_quote(i)
        var specs: Array = [
            ["Region", _shop_region_name(String(d.get("region", "")))],
            ["Land", UNITS.land(RGN_SITE_CLAIM_ACRES, 0) + " to start"],
            ["Power", "$%.3f/kWh  (%.0f%% of market)" % [rgn_site_power_cost(i), float(d.get("power", 1.0)) * 100.0]],
            ["Grid included", RGN_SITES.format_mw(float(d.get("grid_mw", RGN_SITES.STARTING_GRID_LIMIT_MW)))],
            ["Room to grow", RGN_SITES.format_mw(rgn_site_cap(i))],
            ["Uptime", "%+.1f%%" % (float(d.get("uptime", 0.0)) * 100.0)],
            ["Build cost", "%.0f%% of normal" % (float(d.get("capex", 1.0)) * 100.0)],
            ["Seller", _founder_tag(rivals[owner]) if owner >= 0 else String(d.get("seller", ""))],
        ]
        var actions: Array = []
        var owned_text := "For sale."
        if claimed:
            var kind := _rgn_land_kind(i)
            owned_text = "Yours (%s): %s, %s built." % ["freehold" if kind == "own" else "ground lease", UNITS.land(rgn_site_acres(i), 0), RGN_SITES.format_mw(rgn_site_mw(i))]
            if kind == "lease":
                actions.append({"label": "BUY THE LAND  %s" % _v193_short(rgn_land_value(i) * (1.0 - _rgn_land_discount())), "op": "land_buyout", "arg": 0,
                    "enabled": cash >= rgn_land_value(i) * (1.0 - _rgn_land_discount())})
        else:
            actions.append({"label": "BUY  %s" % _v193_short(cost), "op": "land_claim", "arg": 0, "enabled": cash >= cost})
            actions.append({"label": "LEASE  %s + rent" % _v193_short(float(lease["fee"])), "op": "land_lease", "arg": 0, "enabled": cash >= float(lease["fee"]) and owner < 0})
            if owner >= 0:
                owned_text = "Owned by %s: they sell at a premium." % String(rivals[owner]["name"])
        out.append({"key": "site:%d" % i, "kind": "land", "id": str(i), "cat": "LAND", "name": "%s  (mining site)" % String(d["name"]).capitalize(),
            "price": cost, "art": "land_site", "color": Color(d.get("detail", d.get("ground", Color("8a7b48")))), "biome": String(d.get("id", "")),
            "tag": "%s  •  $%.3f/kWh" % [_shop_region_name(String(d.get("region", ""))), rgn_site_power_cost(i)],
            "specs": specs, "desc": String(d.get("note", "")) + " Build containers and halls here, from 1 MW up.",
            "lock": "", "needs": "", "next": "After buying, build modules on the region map (T to travel).",
            "owned": owned_text, "owned_count": 1 if claimed else 0, "actions": actions})
    for raw in LOT_CATALOG_221.all_lots():
        var lot: Dictionary = raw
        var id := String(lot["id"])
        var owned := rgn_lot_owned(id)
        var price := rgn_lot_price(id)
        var best := rgn_lot_best(id)
        var q := rgn_biz_quote(id, best)
        var specs: Array = [
            ["Region", _shop_region_name(String(lot["region"]))],
            ["Land", UNITS.land(rgn_lot_acres(id))],
            ["Owner", String(lot["owner"])],
            ["Location premium", "%.1f× land market" % float(lot.get("mult", 1.0))],
            ["Best business", "%s  (%s/mo net)" % [String(q.get("name", best)), _v193_short(float(q.get("net", 0.0)))]],
            ["Good here", rgn_region_good(String(lot["region"]), 3)],
            ["Watch out", rgn_region_bad(String(lot["region"]), 3)],
        ]
        var actions: Array = []
        var owned_text := "For sale."
        if owned:
            var st := rgn_lot_state(id)
            owned_text = "Yours: %s." % (("running %s Lv%d" % [String(LOT_CATALOG_221.business(String(st["biz"])).get("name", st["biz"])), int(st["level"])]) if String(st["biz"]) != "" else "empty, ready to build")
        else:
            actions.append({"label": "BUY LOT  %s" % _v193_short(price), "op": "lot_buy", "arg": 0, "enabled": cash >= price})
        out.append({"key": "lot:" + id, "kind": "lot", "id": id, "cat": "LAND", "name": "%s  (lot %s)" % [String(lot["name"]), id],
            "price": price, "art": "land_lot", "color": Color("84796a") if RGN_METRO.has(String(lot["region"])) else Color("5f9b4c"), "tag": "%s  •  %s" % [_shop_region_name(String(lot["region"])), UNITS.land(rgn_lot_acres(id))],
            "specs": specs, "desc": "Open land for one business: a diner, repair shop, offices, freight depot, greenhouse, solar farm, batteries, AI hall or hosting yard. It earns every day once built.",
            "lock": "", "needs": "", "next": "Build a business on it from the region map.",
            "owned": owned_text, "owned_count": 1 if owned else 0, "actions": actions})
    for raw in RGN_LANDMARKS.LANDMARKS:
        var mark: Dictionary = raw
        var id := String(mark["id"])
        var owned := rgn_landmark_owned(id)
        var mq := rgn_landmark_quote(id)
        var price := float(mq["price"])
        var actions: Array = []
        if not owned:
            actions.append({"label": "BUY  %s" % _v193_short(price), "op": "landmark_buy", "arg": 0, "enabled": cash >= price})
        out.append({"key": "landmark:" + id, "kind": "landmark", "id": id, "cat": "LAND", "name": "%s  (landmark)" % String(mark["name"]),
            "price": price, "art": "landmark", "mark": String(mark["kind"]), "color": Color("8fd3ff"), "tag": "%s  •  landmark" % _shop_region_name(String(mark["region"])),
            "specs": [["Region", _shop_region_name(String(mark["region"]))], ["Owner", "You" if owned else String(mark["owner"])], ["Benefit", String(mark["gain"])],
                ["Earns", "%s/mo net" % _v193_short(float(mq["net"]))], ["Pays back in", "%d months" % int(ceil(float(mq["payback"])))]],
            "desc": String(mark["blurb"]) + " It carries your name once it is yours.",
            "lock": "", "needs": "", "next": "Walk up to it in Neon Bay to see your name on it, or to sell it.",
            "owned": "Yours." if owned else "For sale.", "owned_count": 1 if owned else 0, "actions": actions})
    return out

func _shop_slots_221() -> int:
    return ModularMiningHall.machine_slots(player)

# ==========================================================================
# v0.222 The stock market (IPO, offerings, buybacks, stakes, raiders) and
# subsidiaries (rename, fold in, sell off)
# ==========================================================================

const STOCK_DESK = preload("res://scripts/stock_desk.gd")
var stock_desk: CanvasLayer
## Tests set this in [0, 1) to force (0) or block (0.99) a raid.
var stock_raid_roll_override := -1.0

func open_stock_desk(tab: String = "") -> void:
    if not is_instance_valid(stock_desk):
        stock_desk = STOCK_DESK.new()
        add_child(stock_desk)
        stock_desk.call("setup", self)
    for layer in [shop_catalog, leaderboard]:
        if is_instance_valid(layer) and (layer as CanvasLayer).visible:
            (layer as CanvasLayer).call("close_catalog" if layer == shop_catalog else "close")
    stock_desk.call("open", tab)

## Your listing and holdings. shares: all your shares; insider: yours (the
## founders'); holders: rival stakes in you; stakes / cost / marks: your
## shares in rivals, what they cost, and their last price.
func stock_state() -> Dictionary:
    if not player.has("stock"):
        player["stock"] = {"public": false, "shares": 1000000.0, "insider": 1000000.0, "holders": {}, "ipo_day": -1.0,
            "last_issue": -1000.0, "bid": {}, "board": {}, "stakes": {}, "cost": {}, "marks": {}, "days": 0.0}
    return player["stock"]

func stock_shares() -> float:
    return float(stock_state()["shares"])

func stock_public() -> bool:
    return bool(stock_state()["public"])

func stock_held_by_rivals() -> float:
    var t := 0.0
    for v in (stock_state()["holders"] as Dictionary).values():
        t += float(v)
    return t

func stock_insider_share() -> float:
    return float(stock_state()["insider"]) / maxf(1.0, stock_shares())

## Shares the public trades (not yours, not a rival's).
func stock_float() -> float:
    return maxf(0.0, stock_shares() - float(stock_state()["insider"]) - stock_held_by_rivals() - activist_shares())

func stock_price() -> float:
    return float(val_company(-1)["price"])

## Who owns you: [{name, shares, share, kind}].
func stock_holders() -> Array:
    var st := stock_state()
    var total := stock_shares()
    var out: Array = [{"name": "%s (founders)" % String(player.get("name", "You")), "shares": float(st["insider"]), "share": float(st["insider"]) / total, "kind": "insider", "idx": -1}]
    for key in (st["holders"] as Dictionary).keys():
        var idx := int(String(key).substr(1))
        var n := float(st["holders"][key])
        out.append({"name": String(rivals[idx]["name"]), "shares": n, "share": n / total, "kind": "rival", "idx": idx})
    for fund in (st.get("activists", {}) as Dictionary).keys():
        var fs := float((st["activists"][fund] as Dictionary)["shares"])
        out.append({"name": String(fund), "shares": fs, "share": fs / total, "kind": "activist", "idx": -1})
    if stock_public():
        out.append({"name": "Public float", "shares": stock_float(), "share": stock_float() / total, "kind": "public", "idx": -1})
    return out

# --- going public ------------------------------------------------------------------

## {ok, why, float, new_shares, price, raise}
func stock_ipo_quote(i: int) -> Dictionary:
    var f := float(VALUATION.IPO_FLOATS[clampi(i, 0, VALUATION.IPO_FLOATS.size() - 1)])
    var v := val_company(-1)
    var n := VALUATION.ipo_new_shares(stock_shares(), f)
    var price := float(v["price"]) * (1.0 - VALUATION.IPO_DISCOUNT)
    var raise := n * price * (1.0 - VALUATION.IPO_FEE * (0.5 if legacy_charter() == "public" else 1.0))
    var why := ""
    if stock_public():
        why = "You're already listed."
    elif float(v["mcap"]) < VALUATION.IPO_MIN_MCAP:
        why = "Banks list miners worth %s or more (you: %s)." % [_v193_short(VALUATION.IPO_MIN_MCAP), _v193_short(float(v["mcap"]))]
    elif not String(v["band"]) in VALUATION.IPO_BANDS:
        why = "Your books look %s; banks want STABLE or better." % String(v["band"])
    return {"ok": why == "", "why": why, "float": f, "new_shares": n, "price": price, "raise": raise}

func stock_ipo(i: int) -> String:
    var q := stock_ipo_quote(i)
    if not bool(q["ok"]):
        return String(q["why"])
    var st := stock_state()
    st["public"] = true
    st["shares"] = stock_shares() + float(q["new_shares"])
    st["ipo_day"] = elapsed_campaign_days
    st["last_issue"] = elapsed_campaign_days
    player["cash"] = float(player["cash"]) + float(q["raise"])
    var line := "%s GOES PUBLIC: %.0f%% float at $%.2f a share raises %s" % [String(player.get("name", "You")).to_upper(), float(q["float"]) * 100.0, float(q["price"]), _v193_short(float(q["raise"]))]
    _v193_post(line)
    _refresh_ui()
    return "IPO DONE: sold %.0f%% of the company at $%.2f a share and raised %s after fees. You still own %.0f%%." % [float(q["float"]) * 100.0, float(q["price"]), _rgn_money(float(q["raise"])), stock_insider_share() * 100.0]

## {ok, why, new_shares, price, raise, insider_after}
func stock_issue_quote(i: int) -> Dictionary:
    var size := float(VALUATION.ISSUE_SIZES[clampi(i, 0, VALUATION.ISSUE_SIZES.size() - 1)])
    var n := stock_shares() * size
    var price := stock_price() * (1.0 - VALUATION.ISSUE_DISCOUNT)
    var wait := float(stock_state()["last_issue"]) + VALUATION.ISSUE_COOLDOWN_DAYS - elapsed_campaign_days
    var why := ""
    if not stock_public():
        why = "Go public first."
    elif wait > 0.0:
        why = "Investors won't take more stock for %d days." % int(ceil(wait))
    return {"ok": why == "", "why": why, "size": size, "new_shares": n, "price": price, "raise": n * price * (1.0 - VALUATION.ISSUE_FEE),
        "insider_after": float(stock_state()["insider"]) / (stock_shares() + n)}

func stock_issue(i: int) -> String:
    var q := stock_issue_quote(i)
    if not bool(q["ok"]):
        return String(q["why"])
    var st := stock_state()
    st["shares"] = stock_shares() + float(q["new_shares"])
    st["last_issue"] = elapsed_campaign_days
    player["cash"] = float(player["cash"]) + float(q["raise"])
    _v193_post("%s sells %s new shares, raising %s" % [String(player.get("name", "You")), _rgn_group(int(q["new_shares"])), _v193_short(float(q["raise"]))])
    _refresh_ui()
    return "OFFERING DONE: %s new shares at $%.2f raised %s. You now own %.1f%%." % [_rgn_group(int(q["new_shares"])), float(q["price"]), _rgn_money(float(q["raise"])), stock_insider_share() * 100.0]

func stock_buyback_quote(i: int) -> Dictionary:
    var size := float(VALUATION.BUYBACK_SIZES[clampi(i, 0, VALUATION.BUYBACK_SIZES.size() - 1)])
    var n := minf(stock_shares() * size, stock_float())
    var price := stock_price() * (1.0 + VALUATION.BUYBACK_PREMIUM)
    var why := ""
    if not stock_public():
        why = "You're private: there are no public shares to buy."
    elif n < 1.0:
        why = "No public shares left to buy."
    elif float(player.get("cash", 0.0)) < n * price:
        why = "Need %s cash." % _rgn_money(n * price)
    return {"ok": why == "", "why": why, "shares": n, "price": price, "cost": n * price,
        "insider_after": float(stock_state()["insider"]) / maxf(1.0, stock_shares() - n)}

func stock_buyback(i: int) -> String:
    var q := stock_buyback_quote(i)
    if not bool(q["ok"]):
        return String(q["why"])
    stock_state()["shares"] = stock_shares() - float(q["shares"])
    player["cash"] = float(player["cash"]) - float(q["cost"])
    _refresh_ui()
    return "BUYBACK DONE: retired %s shares for %s. You now own %.1f%%." % [_rgn_group(int(q["shares"])), _rgn_money(float(q["cost"])), stock_insider_share() * 100.0]

# --- your stakes in rivals ------------------------------------------------------------

func stock_stake_shares(idx: int) -> float:
    return float((stock_state()["stakes"] as Dictionary).get(_val_key(idx), 0.0))

func stock_stake_share(idx: int) -> float:
    if idx < 0 or idx >= rivals.size():
        return 0.0
    return stock_stake_shares(idx) / val_rival_shares(idx)

## Market value of every stake you hold, at its last price.
func stock_stakes_value() -> float:
    if player.is_empty() or not player.has("stock"):
        return 0.0
    var st: Dictionary = player["stock"]
    var t := 0.0
    for key in (st["stakes"] as Dictionary).keys():
        t += float(st["stakes"][key]) * float((st["marks"] as Dictionary).get(key, 0.0))
    return t

## Re-prices your stakes (monthly, and whenever the desk opens).
func stock_mark_all() -> void:
    var st := stock_state()
    for key in (st["stakes"] as Dictionary).keys():
        var idx := int(String(key).substr(1))
        if idx >= 0 and idx < rivals.size() and not bool(rivals[idx].get("merged", false)):
            st["marks"][key] = float(val_company(idx)["price"])

## {ok, why, shares, price, cost, after}
func stock_stake_quote(idx: int, i: int) -> Dictionary:
    var size := float(VALUATION.STAKE_SIZES[clampi(i, 0, VALUATION.STAKE_SIZES.size() - 1)])
    if idx < 0 or idx >= rivals.size() or bool(rivals[idx].get("merged", false)):
        return {"ok": false, "why": "Not listed.", "shares": 0.0, "price": 0.0, "cost": 0.0, "after": 0.0}
    var total := val_rival_shares(idx)
    var have := stock_stake_shares(idx)
    var n := minf(total * size, total * 0.999 - have)
    var after := (have + n) / total
    var price := VALUATION.stake_buy_price(float(val_company(idx)["price"]), after)
    var why := ""
    if n <= 0.0:
        why = "You own it all."
    elif float(player.get("cash", 0.0)) < n * price:
        why = "Need %s cash." % _rgn_money(n * price)
    return {"ok": why == "", "why": why, "shares": n, "price": price, "cost": n * price, "after": after}

func stock_buy_stake(idx: int, i: int) -> String:
    var q := stock_stake_quote(idx, i)
    if not bool(q["ok"]):
        return String(q["why"])
    var st := stock_state()
    var key := _val_key(idx)
    st["stakes"][key] = stock_stake_shares(idx) + float(q["shares"])
    st["cost"][key] = float((st["cost"] as Dictionary).get(key, 0.0)) + float(q["cost"])
    st["marks"][key] = float(val_company(idx)["price"])
    player["cash"] = float(player["cash"]) - float(q["cost"])
    var share := float(q["after"]) * 100.0
    if share >= 5.0 and share - float(VALUATION.STAKE_SIZES[i]) * 100.0 < 5.0:
        _v193_post("%s discloses a %.0f%% stake in %s" % [String(player.get("name", "You")), share, String(rivals[idx]["name"])])
    if float(q["after"]) >= VALUATION.CONTROL_STAKE:
        _v193_post("%s now controls %s's vote" % [String(player.get("name", "You")), String(rivals[idx]["name"])])
    _refresh_ui()
    var tail := " You hold the votes: a merger offer now passes." if float(q["after"]) >= VALUATION.CONTROL_STAKE else ""
    return "Bought %s shares of %s at $%.2f (%s). Stake: %.1f%%.%s" % [_rgn_group(int(q["shares"])), String(rivals[idx]["name"]), float(q["price"]), _rgn_money(float(q["cost"])), share, tail]

## Sells `share` of the company's stock you hold (1.0 = all of it).
func stock_sell_stake(idx: int, share: float = 1.0) -> String:
    var have := stock_stake_shares(idx)
    if have <= 0.0:
        return "You hold no %s stock." % String(rivals[idx]["name"])
    var total := val_rival_shares(idx)
    var n := minf(have, total * share) if share < 1.0 else have
    var price := float(val_company(idx)["price"]) * (1.0 - VALUATION.STAKE_SELL_HAIRCUT)
    var st := stock_state()
    var key := _val_key(idx)
    var cost := float((st["cost"] as Dictionary).get(key, 0.0))
    var cost_part := cost * n / have
    st["cost"][key] = cost - cost_part
    st["stakes"][key] = have - n
    if float(st["stakes"][key]) <= 0.5:
        (st["stakes"] as Dictionary).erase(key)
        (st["cost"] as Dictionary).erase(key)
        (st["marks"] as Dictionary).erase(key)
    player["cash"] = float(player["cash"]) + n * price
    _refresh_ui()
    return "Sold %s shares of %s at $%.2f for %s (%s on cost)." % [_rgn_group(int(n)), String(rivals[idx]["name"]), price, _rgn_money(n * price), _signed_money(n * price - cost_part)]

func _signed_money(v: float) -> String:
    return ("+" if v >= 0.0 else "-") + _v193_short(absf(v))

## A rival you hold stock in was taken over: you're paid your share.
func _stock_cash_out(idx: int, price_total: float, buyer: String) -> void:
    if player.is_empty() or not player.has("stock"):
        return
    var have := stock_stake_shares(idx)
    if have <= 0.0:
        return
    var share := have / val_rival_shares(idx)
    var paid := price_total * share
    var st := stock_state()
    var key := _val_key(idx)
    (st["stakes"] as Dictionary).erase(key)
    (st["cost"] as Dictionary).erase(key)
    (st["marks"] as Dictionary).erase(key)
    player["cash"] = float(player["cash"]) + paid
    _rgn_news("%s bought %s: your %.1f%% stake was paid out, %s." % [buyer, String(rivals[idx]["name"]), share * 100.0, _rgn_money(paid)])

# --- raiders ----------------------------------------------------------------------------

## Once a month a strong rival may buy into your float. At the bid stake it
## launches a hostile bid you have 30 days to beat.
func _stock_raid_month() -> void:
    if not stock_public():
        return
    var st := stock_state()
    var bid: Dictionary = st["bid"]
    if not bid.is_empty():
        if elapsed_campaign_days >= float(bid["deadline"]):
            _stock_resolve_bid()
        return
    var price := stock_price()
    for idx in range(rivals.size()):
        var r: Dictionary = rivals[idx]
        if bool(r.get("merged", false)) or bool(r.get("receivership", false)):
            continue
        if not String(_v193_rival_position(r)["band"]) in ["STRONG", "DOMINANT"]:
            continue
        var roll := stock_raid_roll_override if stock_raid_roll_override >= 0.0 else _econ_roll()
        if roll >= VALUATION.RAID_CHANCE * (2.0 if run_market == "hashwar" else 1.0):
            continue
        var step := lerpf(VALUATION.RAID_STEP_MIN, VALUATION.RAID_STEP_MAX, _econ_roll())
        var n := minf(stock_shares() * step, stock_float())
        if n < 1.0 or float(r.get("cash", 0.0)) < n * price * 2.0:
            continue
        r["cash"] = float(r["cash"]) - n * price
        var key := _val_key(idx)
        st["holders"][key] = float((st["holders"] as Dictionary).get(key, 0.0)) + n
        var share := float(st["holders"][key]) / stock_shares()
        _v193_post("%s buys %.1f%% of %s stock" % [String(r["name"]), share * 100.0, String(player.get("name", "your"))])
        _rgn_news("%s has built a %.1f%% stake in your company." % [String(r["name"]), share * 100.0])
        if share >= stock_bid_stake():
            st["bid"] = {"idx": idx, "start": elapsed_campaign_days, "deadline": elapsed_campaign_days + VALUATION.RAID_DEADLINE_DAYS,
                "tender": price * (1.0 + TAKEOVER_PREMIUM)}
            var text := "HOSTILE BID: %s holds %.0f%% of your stock and offers your shareholders $%.2f a share (%.0f%% over the market). If they reach 50%% in %d days, they take the company. Defend (O: stock desk)." % [
                String(r["name"]), share * 100.0, price * (1.0 + TAKEOVER_PREMIUM), TAKEOVER_PREMIUM * 100.0, int(VALUATION.RAID_DEADLINE_DAYS)]
            _rgn_news(text)
            _clock_alert(text, "pause")
        return

## The bid's deadline: a founders' majority votes it down; otherwise the
## raider takes board seats.
func _stock_resolve_bid() -> void:
    var st := stock_state()
    var bid: Dictionary = st["bid"]
    st["bid"] = {}
    var idx := int(bid.get("idx", -1))
    if idx < 0 or idx >= rivals.size():
        return
    var key := _val_key(idx)
    var share := float((st["holders"] as Dictionary).get(key, 0.0)) / stock_shares()
    var name := String(rivals[idx]["name"])
    # v0.225 The tender offer: some of the public float sells to the raider,
    # and hostile activist funds sell them everything.
    var tender := takeover_tender_outcome(idx, bid)
    if share < stock_bid_stake():
        _rgn_news("%s's bid lapsed: their stake fell to %.1f%%." % [name, share * 100.0])
        _takeover_defended("lapsed")
    elif takeover_pacman_blocks(idx):
        _rgn_news("%s withdrew: you own %.0f%% of them, and they can't buy a company that is buying them." % [name, stock_stake_share(idx) * 100.0])
        _v193_post("%s abandons its bid for %s" % [name, String(player.get("name", "Your"))])
        _takeover_defended("counter-bid")
    elif takeover_vote_share() >= 0.5:
        _rgn_news("You voted down %s's bid: the founders and friendly funds hold %.0f%%." % [name, takeover_vote_share() * 100.0])
        _v193_post("%s shareholders reject %s's bid" % [String(player.get("name", "Your")), name])
        _takeover_defended("vote")
    elif float(tender["after"]) >= 0.5:
        _takeover_complete(idx, tender)
    else:
        st["board"][key] = true
        var text := "%s WINS BOARD SEATS: they now take %.0f%% of every profitable month until you buy them out." % [name.to_upper(), VALUATION.BOARD_SKIM * 100.0]
        _rgn_news(text)
        _clock_alert(text, "pause")

func stock_greenmail_quote(idx: int) -> Dictionary:
    var n := float((stock_state()["holders"] as Dictionary).get(_val_key(idx), 0.0))
    var cost := n * stock_price() * (1.0 + VALUATION.GREENMAIL_PREMIUM)
    return {"ok": n > 0.0 and float(player.get("cash", 0.0)) >= cost, "shares": n, "cost": cost}

## Buys a raider's whole stake back at a premium and retires it.
func stock_greenmail(idx: int) -> String:
    var q := stock_greenmail_quote(idx)
    if float(q["shares"]) <= 0.0:
        return "%s holds none of your stock." % String(rivals[idx]["name"])
    if not bool(q["ok"]):
        return "Need %s cash to buy %s out." % [_rgn_money(float(q["cost"])), String(rivals[idx]["name"])]
    var st := stock_state()
    var key := _val_key(idx)
    (st["holders"] as Dictionary).erase(key)
    (st["board"] as Dictionary).erase(key)
    if int((st["bid"] as Dictionary).get("idx", -1)) == idx:
        st["bid"] = {}
        _takeover_defended("greenmail")
    st["shares"] = stock_shares() - float(q["shares"])
    player["cash"] = float(player["cash"]) - float(q["cost"])
    rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) + float(q["cost"])
    _v193_post("%s pays %s to buy back %s's stake" % [String(player.get("name", "You")), _v193_short(float(q["cost"])), String(rivals[idx]["name"])])
    _refresh_ui()
    return "BOUGHT BACK: %s's %s shares for %s. They're off your register." % [String(rivals[idx]["name"]), _rgn_group(int(q["shares"])), _rgn_money(float(q["cost"]))]

## New shares to a friendly investor, enough to push the raider under the
## bid stake. {ok, why, new_shares, price, raise}
func stock_knight_quote() -> Dictionary:
    var st := stock_state()
    var bid: Dictionary = st["bid"]
    if bid.is_empty():
        return {"ok": false, "why": "No bid to fight.", "new_shares": 0.0, "price": 0.0, "raise": 0.0}
    var held := float((st["holders"] as Dictionary).get(_val_key(int(bid["idx"])), 0.0))
    var n := maxf(0.0, held / (stock_bid_stake() - 0.005) - stock_shares())
    var price := stock_price() * (1.0 - VALUATION.KNIGHT_DISCOUNT)
    return {"ok": n > 0.0, "why": "" if n > 0.0 else "They're already under %.0f%%." % (stock_bid_stake() * 100.0), "new_shares": n, "price": price, "raise": n * price,
        "insider_after": float(st["insider"]) / (stock_shares() + n)}

func stock_white_knight() -> String:
    var q := stock_knight_quote()
    if not bool(q["ok"]):
        return String(q["why"])
    var st := stock_state()
    var idx := int(st["bid"]["idx"])
    st["shares"] = stock_shares() + float(q["new_shares"])
    st["bid"] = {}
    _takeover_defended("white knight")
    player["cash"] = float(player["cash"]) + float(q["raise"])
    _v193_post("White knight: %s issues stock to a friendly investor, blocking %s" % [String(player.get("name", "You")), String(rivals[idx]["name"])])
    _refresh_ui()
    return "WHITE KNIGHT: a friendly fund bought %s new shares at $%.2f (%s). %s is below %.0f%% and the bid is dead. You own %.1f%%." % [
        _rgn_group(int(q["new_shares"])), float(q["price"]), _rgn_money(float(q["raise"])), String(rivals[idx]["name"]), stock_bid_stake() * 100.0, stock_insider_share() * 100.0]

# --- monthly ----------------------------------------------------------------------------

func _stock_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0:
        return
    _brand_check_dispute()
    var st := stock_state()
    st["days"] = float(st.get("days", 0.0)) + days
    while float(st["days"]) >= 30.0:
        st["days"] = float(st["days"]) - 30.0
        _stock_month()

func _stock_month() -> void:
    var st := stock_state()
    if stock_public():
        player["cash"] = float(player["cash"]) - VALUATION.LISTING_COST_YEAR / 12.0
    var monthly := float(_scaled_financial_preview(1.0).get("profit", 0.0)) * 30.0
    for key in (st["board"] as Dictionary).keys():
        var idx := int(String(key).substr(1))
        if monthly > 0.0 and idx >= 0 and idx < rivals.size():
            var skim := monthly * VALUATION.BOARD_SKIM
            player["cash"] = float(player["cash"]) - skim
            rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) + skim
    _stock_raid_month()
    _activist_month()
    stock_mark_all()
    _sub_month()
    _brand_month()

# --- subsidiaries -----------------------------------------------------------------------

func subs() -> Array:
    return player.get("subs", [])

func sub_find(id: int) -> Dictionary:
    for s in subs():
        if int((s as Dictionary)["id"]) == id:
            return s
    return {}

func _sub_create(idx: int, name: String, model: Dictionary, paid: float, machines: int, mw: float, acres: float, sites: Array) -> void:
    var list := subs()
    var staff: Array = []
    if not franchise.is_empty():
        var c := _fr_company("r%d" % idx)
        if not c.is_empty():
            staff = (c.get("staff", []) as Array).duplicate()
            c["staff"] = []
            c["active"] = false
    var lot := model.duplicate()
    lot.erase("site")
    list.append({"id": int(player.get("sub_next", 1)), "name": name, "orig": name, "idx": idx, "day": elapsed_campaign_days, "paid": paid,
        "model": lot, "machines": machines, "mw": mw, "acres": acres, "sites": sites.duplicate(), "staff": staff, "status": "sub"})
    player["sub_next"] = int(player.get("sub_next", 1)) + 1
    player["subs"] = list

## {overhead, brand, payroll, net} a month for a live subsidiary.
func sub_books(s: Dictionary) -> Dictionary:
    var payroll := FStaff.payroll_per_day(s.get("staff", [])) * 30.0
    var overhead := VALUATION.SUB_OVERHEAD_BASE + VALUATION.SUB_OVERHEAD_PER_MINER * float(s["machines"]) + payroll
    var brand := VALUATION.SUB_BRAND_PER_MINER * float(s["machines"])
    return {"overhead": overhead, "brand": brand, "payroll": payroll, "net": brand - overhead}

func sub_folded_count() -> int:
    var n := 0
    for s in subs():
        if String((s as Dictionary)["status"]) == "folded":
            n += 1
    return n

## Monthly power bill saving from folded-in companies' shared procurement.
func sub_power_saving() -> float:
    var rate := minf(VALUATION.FOLD_POWER_SAVING_CAP, VALUATION.FOLD_POWER_SAVING * float(sub_folded_count()))
    return rate * _machine_load_kw() * 24.0 * 30.0 * _effective_power_cost()

func _sub_month() -> void:
    for raw in subs():
        var s: Dictionary = raw
        if String(s["status"]) != "sub":
            continue
        var b := sub_books(s)
        player["cash"] = float(player["cash"]) + float(b["net"])
        s["last_net"] = float(b["net"])
    if sub_folded_count() > 0:
        var save := sub_power_saving()
        player["cash"] = float(player["cash"]) + save
        player["sub_last_saving"] = save

func sub_rename(id: int, name: String) -> String:
    var s := sub_find(id)
    var clean := name.strip_edges().substr(0, 28)
    if s.is_empty() or String(s["status"]) != "sub":
        return "No such subsidiary."
    if clean == "":
        return "Give it a name."
    var old := String(s["name"])
    s["name"] = clean
    _v193_post("%s renames %s to %s" % [String(player.get("name", "You")), old, clean])
    return "Renamed %s to %s." % [old, clean]

func sub_fold_cost(s: Dictionary) -> float:
    return maxf(VALUATION.FOLD_COST_MIN, float(s["paid"]) * VALUATION.FOLD_COST_SHARE)

## Folds a subsidiary into your company: one integration bill, no more
## overhead or brand revenue, its staff join your roster (as many as fit),
## and shared procurement cuts your power bill.
func sub_fold(id: int) -> String:
    var s := sub_find(id)
    if s.is_empty() or String(s["status"]) != "sub":
        return "No such subsidiary."
    var cost := sub_fold_cost(s)
    if float(player.get("cash", 0.0)) < cost:
        return "Need %s to fold %s in." % [_rgn_money(cost), String(s["name"])]
    player["cash"] = float(player["cash"]) - cost
    var joined := 0
    var left := 0
    if not franchise.is_empty():
        var mine: Array = _fr_company("player").get("staff", [])
        for emp in s.get("staff", []):
            if mine.size() < franchise_roster_cap():
                mine.append(emp)
                joined += 1
            else:
                _fr_to_market(emp, "company folded", String(s["name"]), "r%d" % int(s["idx"]))
                left += 1
        _fr_refresh_fx()
    s["staff"] = []
    s["status"] = "folded"
    s["fold_day"] = elapsed_campaign_days
    _v193_post("%s folds %s into the company" % [String(player.get("name", "You")), String(s["name"])])
    _refresh_ui()
    return "FOLDED IN: %s for %s. %d staff joined your roster%s. Shared buying now saves %.1f%% of your power bill." % [String(s["name"]), _rgn_money(cost), joined,
        (", %d went to the market" % left) if left > 0 else "", minf(VALUATION.FOLD_POWER_SAVING_CAP, VALUATION.FOLD_POWER_SAVING * float(sub_folded_count())) * 100.0]

## What the market pays for a subsidiary: {ok, why, price, machines, value}
func sub_sell_quote(id: int) -> Dictionary:
    var s := sub_find(id)
    if s.is_empty() or String(s["status"]) != "sub":
        return {"ok": false, "why": "No such subsidiary.", "price": 0.0}
    var n := mini(int(s["machines"]), int(player.get("machines", 0)))
    var lot: Dictionary = (s["model"] as Dictionary).duplicate()
    lot["count"] = n
    var fleet := 0.0
    if lot.has("jth") and lot.has("th"):
        fleet = float(n) * float(lot["th"]) * AsicCatalog.price_per_th(float(lot["jth"]), _asic_frontier()) * 0.70
    var keep_sites := 0
    for site_i in s["sites"]:
        if not ((rgn_sites[int(site_i)] as Dictionary).get("modules", []) as Array).is_empty():
            keep_sites += 1
    var sold_sites := (s["sites"] as Array).size() - keep_sites
    var assets := fleet + float(s["mw"]) * 90000.0 + float(s["acres"]) * land_price_per_acre + float(sold_sites) * VALUATION.SITE_CLAIM_VALUE
    var daily := 0.0
    if n > 0 and lot.has("jth"):
        daily = RunEconomy.lots_margin([lot], float(s["mw"]) * 1000.0, 0.0, btc_price, network_hashrate_th, block_subsidy_btc + average_fees_btc, _asic_rival_power())
    daily += float(sub_books(s)["net"]) / 30.0
    var v := VALUATION.value(assets, 0.0, 0.0, daily, "STABLE", 1.0)
    var price := float(v["mcap"]) * (1.0 - VALUATION.SELL_FEE)
    # The rest of your fleet has to run on what power is left.
    var kw_left := (float(player.get("mw", 0.0)) - float(s["mw"])) * 1000.0
    var kw_need := _machine_load_kw() - float(n) * float(lot.get("kw", 0.0)) * 1.06
    var why := ""
    if kw_need > kw_left + 0.5:
        why = "Your other miners use its power. Add MW or scrap miners first."
    return {"ok": why == "", "why": why, "price": price, "machines": n, "sites": sold_sites, "kept_sites": keep_sites}

## Sells a subsidiary off as its own company again (its old seat on the
## map comes back under its brand), or to a fund if that seat is taken.
func sub_sell(id: int) -> String:
    var s := sub_find(id)
    var q := sub_sell_quote(id)
    if not bool(q["ok"]):
        return String(q["why"])
    var n := int(q["machines"])
    # Take its machines, power, land and empty sites off your books.
    var lots: Array = player.get("asic_lots", [])
    var want := String((s["model"] as Dictionary).get("id", ""))
    var left := n
    for raw in lots:
        var lot: Dictionary = raw
        if String(lot.get("id", "")) == want and left > 0:
            var take := mini(left, int(lot["count"]))
            lot["count"] = int(lot["count"]) - take
            left -= take
    player["asic_lots"] = lots.filter(func(lot: Dictionary) -> bool: return int(lot["count"]) > 0)
    player["machines"] = int(player["machines"]) - n
    _asic_sync()
    player["mw"] = maxf(0.0, float(player["mw"]) - float(s["mw"]))
    player["acres"] = maxf(0.0, float(player["acres"]) - float(s["acres"]))
    var idx := int(s["idx"])
    var revive := idx >= 0 and idx < rivals.size() and bool(rivals[idx].get("merged", false)) and int(rivals[idx].get("acquired_by", -1)) == -2
    var freed: Array = []
    for raw_site in s["sites"]:
        var si := int(raw_site)
        if not ((rgn_sites[si] as Dictionary).get("modules", []) as Array).is_empty():
            continue
        player["acres"] = maxf(0.0, float(player["acres"]) - RGN_SITE_CLAIM_ACRES)
        var blank := _rgn_blank_site(si)
        if revive:
            blank["rival_owner"] = idx
        rgn_sites[si] = blank
        freed.append(si)
    player["cash"] = float(player["cash"]) + float(q["price"])
    var who := "a private-equity fund"
    if revive:
        var r: Dictionary = rivals[idx]
        r["name"] = String(s["name"])
        r["merged"] = false
        r.erase("acquired_by")
        r["receivership"] = false
        r["cash"] = maxf(250000.0, float(q["price"]) * 0.1)
        r["debt"] = float(q["price"]) * 0.6
        r["sats"] = 0.0
        r["mw"] = float(s["mw"])
        r["acres"] = float(s["acres"])
        r["machines"] = n
        var lot2: Dictionary = (s["model"] as Dictionary).duplicate()
        lot2["count"] = n
        r["asic_lots"] = [lot2] if n > 0 else []
        r.erase("v193_band")
        # The founder's comeback is off: their old company is back.
        var returns: Array = player.get("founder_returns", [])
        player["founder_returns"] = returns.filter(func(e: Dictionary) -> bool: return int(e.get("idx", -1)) != idx)
        if not franchise.is_empty():
            var c := _fr_company("r%d" % idx)
            if not c.is_empty():
                c["name"] = String(s["name"])
                c["staff"] = s.get("staff", [])
                c["active"] = true
        who = "the market, as an independent company"
    else:
        if not franchise.is_empty():
            for emp in s.get("staff", []):
                _fr_to_market(emp, "company sold", String(s["name"]), "r%d" % idx)
    s["staff"] = []
    s["status"] = "sold"
    s["sold_day"] = elapsed_campaign_days
    s["sold_for"] = float(q["price"])
    _v193_post("%s sells %s to %s for %s" % [String(player.get("name", "You")), String(s["name"]), who, _v193_short(float(q["price"]))])
    _refresh_ui()
    return "SOLD: %s to %s for %s. %s miners, %.1f MW and %d site%s went with it." % [String(s["name"]), who, _rgn_money(float(q["price"])), _rgn_group(n), float(s["mw"]), freed.size(), "" if freed.size() == 1 else "s"]

# --- v0.223 Company names, rebrands and the categorized HASHWIRE -------------------------
# Rename your company at any time (MENU > COMPANY NAME, or the NAME tab of the
# HASHWIRE desk, I). The market, your staff and your rivals react to the name.
# Rivals rebrand too: after mergers, when they're in trouble, when they go big.
# Every headline is filed under a category, and the inbox sorts by category.

const BRAND = preload("res://systems/brand_names.gd")
const NEWS_DESK = preload("res://scripts/news_desk.gd")
const WIRE_LIMIT := 150
const INBOX_CATS := {"POACH": "STAFF", "BID": "STAFF", "MORALE": "STAFF", "DRAFT": "STAFF", "CONTRACT": "CONTRACTS", "CAP": "CONTRACTS"}
const INBOX_CATEGORIES := ["STAFF", "CONTRACTS", "CORPORATE"]
var news_desk: CanvasLayer
## Tests set this to a value in [0, 1) to make rival rebrands predictable.
var brand_roll_override := -1.0

func val_rival_shares(idx: int) -> float:
    var r: Dictionary = rivals[idx]
    return VALUATION.shares(String(r.get("orig_name", r["name"])), false)

func open_news_desk(tab: String = "", cat: String = "") -> void:
    if not is_instance_valid(news_desk):
        news_desk = NEWS_DESK.new()
        add_child(news_desk)
        news_desk.call("setup", self)
    for layer in [shop_catalog, leaderboard, stock_desk]:
        if is_instance_valid(layer) and (layer as CanvasLayer).visible:
            (layer as CanvasLayer).call("close_catalog" if layer == shop_catalog else "close")
    news_desk.call("open", tab, cat)

# -- the wire ------------------------------------------------------------------------------

func _wire_add(entry: Dictionary) -> void:
    if player.is_empty():
        return
    var w: Array = player.get("wire", [])
    w.push_front(entry.duplicate())
    while w.size() > WIRE_LIMIT:
        w.pop_back()
    player["wire"] = w

## Headlines, newest first; cat "" or "ALL" for every category.
func wire(cat: String = "") -> Array:
    var src: Array = player.get("wire", []) if not player.is_empty() and player.has("wire") else v193_news
    if cat == "" or cat == "ALL":
        return src
    var out: Array = []
    for raw in src:
        if String((raw as Dictionary).get("cat", BRAND.categorize(String(raw["text"])))) == cat:
            out.append(raw)
    return out

func wire_counts() -> Dictionary:
    var out := {"ALL": 0}
    for c in BRAND.CATEGORIES:
        out[c] = 0
    for raw in wire():
        var c := String((raw as Dictionary).get("cat", "MARKETS"))
        out[c] = int(out.get(c, 0)) + 1
        out["ALL"] = int(out["ALL"]) + 1
    return out

# -- name history --------------------------------------------------------------------------

## Every name change on the map, newest first: {day, old, new, who ("p" or "r3"), why}.
func name_log() -> Array:
    return player.get("name_log", []) if not player.is_empty() else []

func _name_log_add(old: String, new_name: String, who: String, why: String) -> void:
    if player.is_empty():
        return
    var log: Array = player.get("name_log", [])
    log.push_front({"day": elapsed_campaign_days, "old": old, "new": new_name, "who": who, "why": why})
    while log.size() > 80:
        log.pop_back()
    player["name_log"] = log

## Earlier names of one company ("p" or "r3"), oldest first.
func former_names(who: String) -> Array:
    var out: Array = []
    for raw in name_log():
        var e: Dictionary = raw
        if String(e["who"]) == who and not out.has(String(e["old"])):
            out.push_front(String(e["old"]))
    return out

## Every name in use, so nobody picks a taken one.
func _names_taken() -> Array:
    var out: Array = [String(player.get("name", ""))]
    for r in rivals:
        out.append(String((r as Dictionary)["name"]))
    for s in subs():
        out.append(String((s as Dictionary)["name"]))
    return out

## Active rivals by name: {name: idx}.
func brand_others() -> Dictionary:
    var out := {}
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        if not _fr_rival_gone(r):
            out[String(r["name"])] = i
    return out

## A name change reaches every place that stores the name as text: map
## entities and towns, the front office, open poaching and bidding offers.
func _name_propagate(old: String, new_name: String, fr_key: String) -> void:
    for arr_name in ["entities", "town_zones"]:
        var arr: Variant = get(arr_name)
        if arr is Array:
            for raw in (arr as Array):
                if raw is Dictionary:
                    var d: Dictionary = raw
                    for k in ["name", "company"]:
                        if d.has(k) and String(d[k]) == old:
                            d[k] = new_name
    if not franchise.is_empty():
        var c := _fr_company(fr_key)
        if not c.is_empty():
            c["name"] = new_name
        for raw in franchise.get("poach", []):
            var offer: Dictionary = (raw as Dictionary).get("offer", {})
            if String(offer.get("company", "")) == old:
                offer["company"] = new_name
        for raw in franchise.get("bids", []):
            if String((raw as Dictionary).get("company", "")) == old:
                (raw as Dictionary)["company"] = new_name
    for raw in player.get("fire_sales", []):
        if String((raw as Dictionary).get("name", "")) == old:
            (raw as Dictionary)["name"] = new_name

# -- your name -----------------------------------------------------------------------------

## {day (of the last rename, -1 none), score, hype, dispute: {}}
func brand_state() -> Dictionary:
    if not player.has("brand"):
        player["brand"] = {"day": -1.0, "score": 0, "hype": false, "dispute": {}}
    return player["brand"]

func brand_recent() -> int:
    var n := 0
    for raw in name_log():
        var e: Dictionary = raw
        if String(e["who"]) == "p" and String(e["why"]) != "court order" and elapsed_campaign_days - float(e["day"]) < BRAND.FATIGUE_DAYS:
            n += 1
    return n

func brand_cost() -> float:
    var sites := 0
    for s in rgn_sites:
        if bool((s as Dictionary).get("claimed", false)):
            sites += 1
    return BRAND.RENAME_BASE + BRAND.RENAME_PER_SITE * float(sites)

## Share-price multiplier from your latest rename (1.0 when it has faded).
func brand_sentiment() -> float:
    if player.is_empty():
        return 1.0
    var st := brand_state()
    if float(st["day"]) < 0.0:
        return 1.0
    return BRAND.sentiment(int(st["score"]), bool(st["hype"]), elapsed_campaign_days - float(st["day"]))

func _brand_morale_delta(score: int) -> float:
    return 2.0 if score >= 3 else (-3.0 if score < 0 else -1.0)

func _brand_dispute_cost(idx: int) -> float:
    var v := val_company(idx)
    return maxf(BRAND.DISPUTE_MIN, float(v.get("mcap", 0.0)) * BRAND.DISPUTE_MCAP_SHARE)

## What a rename to `raw` would do, before you commit.
func brand_preview(raw: String) -> Dictionary:
    var q := BRAND.assess(raw, String(player.get("name", "")), brand_others(), former_names("p"), brand_recent())
    q["cost"] = brand_cost()
    q["afford"] = float(player.get("cash", 0.0)) >= float(q["cost"])
    q["price_move"] = float(q["score"]) * BRAND.SENTIMENT_PER_POINT
    q["morale"] = _brand_morale_delta(int(q["score"]))
    q["dispute_cost"] = _brand_dispute_cost(int(q["similar_idx"])) if int(q["similar_idx"]) >= 0 else 0.0
    q["rep_now"] = brand_rep()
    q["rep_after"] = brand_rep() * LOGO_RENAME_KEEP
    if bool(q["ok"]) and not bool(q["afford"]):
        q["ok"] = false
        q["why"] = "Need %s for the filings and new signs." % _rgn_money(float(q["cost"]))
    return q

## Rename your company. The market, staff and rivals react.
func brand_rename(raw: String) -> String:
    var q := brand_preview(raw)
    if not bool(q["ok"]):
        return String(q["why"])
    player["cash"] = float(player["cash"]) - float(q["cost"])
    var old := String(player.get("name", ""))
    var new_name := String(q["name"])
    _brand_apply(old, new_name, "rebrand")
    var st := brand_state()
    st["day"] = elapsed_campaign_days
    st["score"] = int(q["score"])
    st["hype"] = bool(q["hype"])
    st["rep"] = brand_rep() * LOGO_RENAME_KEEP
    # Staff.
    var delta := float(q["morale"])
    var staff_n := 0
    if not franchise.is_empty():
        for raw_e in _fr_company("player").get("staff", []):
            var e: Dictionary = raw_e
            if not bool(e.get("founder", false)):
                FStaff.shift_morale(e, delta, "the new company name")
                staff_n += 1
    # A trademark claim.
    var dispute_text := ""
    if int(q["similar_idx"]) >= 0:
        var idx := int(q["similar_idx"])
        st["dispute"] = {"idx": idx, "name": String(rivals[idx]["name"]), "deadline": elapsed_campaign_days + BRAND.DISPUTE_DAYS,
            "settle": float(q["dispute_cost"]), "revert": old}
        _v193_post("TRADEMARK: %s sues %s over its new name" % [String(rivals[idx]["name"]), new_name], "REBRANDS")
        _clock_alert("%s says %s copies their name. Settle or rename within %d days." % [String(rivals[idx]["name"]), new_name, int(BRAND.DISPUTE_DAYS)], "pause")
        dispute_text = " %s is suing: settle for %s or rename by %s." % [String(rivals[idx]["name"]), _rgn_money(float(q["dispute_cost"])), rgn_date_text(elapsed_campaign_days + BRAND.DISPUTE_DAYS)]
    else:
        st["dispute"] = {}
    # The wire.
    _v193_post("REBRAND: %s is now %s. %s" % [old, new_name, BRAND.analyst_line(int(q["score"]), bool(q["hype"]), String(q["similar_name"]))], "REBRANDS")
    var others := brand_others()
    if not others.is_empty():
        var names: Array = others.keys()
        names.sort()
        var ridx := int(others[names[int(elapsed_campaign_days) % names.size()]])
        _v193_post("%s's %s on %s: \"%s\"" % [String(rivals[ridx]["name"]), String(_founder(rivals[ridx])["name"]), new_name,
            BRAND.rival_quip(int(q["score"]), bool(q["hype"]), int(elapsed_campaign_days) + ridx)], "REBRANDS")
    _refresh_ui()
    var mood := "liked it" if delta > 0.0 else "miss the old name"
    return "RENAMED: %s is now %s (%s). Share price %+.1f%% on the news. %d staff %s (%+.0f morale).%s" % [old, new_name, _rgn_money(float(q["cost"])),
        float(q["price_move"]) * 100.0, staff_n, mood, delta, dispute_text]

func _brand_apply(old: String, new_name: String, why: String) -> void:
    player["name"] = new_name
    _name_propagate(old, new_name, "player")
    _name_log_add(old, new_name, "p", why)

## Pay the rival to drop the trademark claim.
func brand_settle() -> String:
    var st := brand_state()
    var d: Dictionary = st.get("dispute", {})
    if d.is_empty():
        return "No trademark claim against you."
    var cost := float(d["settle"])
    if float(player["cash"]) < cost:
        return "Need %s to settle." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var idx := int(d["idx"])
    if idx >= 0 and idx < rivals.size():
        rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) + cost
    st["dispute"] = {}
    _v193_post("%s settles trademark claim with %s for %s" % [String(player["name"]), String(d["name"]), _v193_short(cost)], "REBRANDS")
    _refresh_ui()
    return "SETTLED: you paid %s %s and keep the name %s." % [String(d["name"]), _rgn_money(cost), String(player["name"])]

## A rename that clears the look-alike ends the claim for free.
func _brand_check_dispute() -> void:
    var st := brand_state()
    var d: Dictionary = st.get("dispute", {})
    if d.is_empty():
        return
    var idx := int(d["idx"])
    if idx < 0 or idx >= rivals.size() or _fr_rival_gone(rivals[idx]) or not BRAND.similar(String(player["name"]), String(rivals[idx]["name"])):
        st["dispute"] = {}
        _v193_post("%s drops its trademark claim against %s" % [String(d["name"]), String(player["name"])], "REBRANDS")
        return
    if elapsed_campaign_days >= float(d["deadline"]):
        var fine := float(d["settle"]) * BRAND.DISPUTE_FINE_MULT
        player["cash"] = float(player["cash"]) - fine
        rivals[idx]["cash"] = float(rivals[idx].get("cash", 0.0)) + fine
        var forced := String(d["revert"])
        if BRAND._taken(forced, _names_taken()):
            forced = forced + " Co."
        var old := String(player["name"])
        _brand_apply(old, forced, "court order")
        st["rep"] = brand_rep() * LOGO_RENAME_KEEP
        st["dispute"] = {}
        st["day"] = elapsed_campaign_days
        st["score"] = -3
        st["hype"] = false
        _v193_post("COURT: %s must drop the name %s, pay %s %s and trade as %s again" % [old, old, String(d["name"]), _v193_short(fine), forced], "REBRANDS")
        _clock_alert("The court sided with %s: you pay %s and go back to %s." % [String(d["name"]), _rgn_money(fine), forced], "pause")
        _refresh_ui()

# -- rival rebrands ------------------------------------------------------------------------

func _brand_roll() -> float:
    return brand_roll_override if brand_roll_override >= 0.0 else randf()

## Rename a rival everywhere and put it on the wire.
func rival_rename(idx: int, new_name: String, why: String) -> void:
    var r: Dictionary = rivals[idx]
    var old := String(r["name"])
    if new_name == "" or new_name == old:
        return
    if not r.has("orig_name"):
        r["orig_name"] = old
    r["name"] = new_name
    r["renamed_day"] = elapsed_campaign_days
    _name_propagate(old, new_name, "r%d" % idx)
    _name_log_add(old, new_name, "r%d" % idx, why)
    _v193_post("REBRAND: %s renames itself %s %s" % [old, new_name, why], "REBRANDS")
    var st := brand_state()
    var d: Dictionary = st.get("dispute", {})
    if not d.is_empty() and int(d["idx"]) == idx:
        d["name"] = new_name

func _brand_after_takeover(buyer_idx: int, target_idx: int) -> void:
    if _brand_roll() >= BRAND.RIVAL_MERGE_RENAME_CHANCE:
        return
    var n := BRAND.merged_name(String(rivals[buyer_idx]["name"]), String(rivals[target_idx]["name"]), int(elapsed_campaign_days) + buyer_idx * 13, _names_taken())
    rival_rename(buyer_idx, n, "to mark the %s merger" % String(rivals[target_idx]["name"]))

func _brand_month() -> void:
    _brand_check_dispute()
    _brand_rep_month()
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        if _fr_rival_gone(r) or elapsed_campaign_days - float(r.get("renamed_day", -100000.0)) < BRAND.RIVAL_RENAME_COOLDOWN:
            continue
        var band := String(_v193_rival_position(r)["band"])
        var seed := int(elapsed_campaign_days) * 7 + i * 101
        if band == "DISTRESSED" and _brand_roll() < BRAND.RIVAL_DISTRESS_CHANCE:
            rival_rename(i, BRAND.rival_name(seed, _names_taken()), "to leave its troubles behind")
        elif band == "DOMINANT" and _brand_roll() < BRAND.RIVAL_DOMINANT_CHANCE:
            rival_rename(i, BRAND.big_name(String(r["name"]), seed, _names_taken()), "as it goes global")

# -- the inbox's corporate desk --------------------------------------------------------------

func corp_inbox() -> Array:
    var out: Array = []
    if player.is_empty():
        return out
    var d: Dictionary = brand_state().get("dispute", {})
    if not d.is_empty():
        out.append({"text": "%s sues over your name: settle for %s or rename by %s." % [
            String(d["name"]), _rgn_money(float(d["settle"])), rgn_date_text(float(d["deadline"]))],
            "tab": "", "emp": -1, "urgent": true, "kind": "TRADEMARK", "cat": "CORPORATE", "open": "open_news_desk", "arg": "name"})
    var bid: Dictionary = stock_state().get("bid", {})
    if not bid.is_empty():
        out.append({"text": "Hostile bid: %s holds %.1f%% of your stock. Decide by %s." % [String(rivals[int(bid["idx"])]["name"]),
            float((stock_state()["holders"] as Dictionary).get(_val_key(int(bid["idx"])), 0.0)) / maxf(1.0, stock_shares()) * 100.0, rgn_date_text(float(bid.get("deadline", elapsed_campaign_days)))],
            "tab": "", "emp": -1, "urgent": true, "kind": "RAID", "cat": "CORPORATE", "open": "open_stock_desk", "arg": "stock"})
    var st := brand_state()
    if float(st["day"]) >= 0.0 and elapsed_campaign_days - float(st["day"]) <= 60.0:
        out.append({"text": "Your rename: the market has the share price %+.1f%% on it so far." % ((brand_sentiment() - 1.0) * 100.0),
            "tab": "", "emp": -1, "urgent": false, "kind": "BRAND", "cat": "CORPORATE", "open": "open_news_desk", "arg": "name"})
    for raw in name_log():
        var e: Dictionary = raw
        if elapsed_campaign_days - float(e["day"]) > 45.0:
            break
        if String(e["who"]) == "p":
            continue
        out.append({"text": "%s is now %s (%s, %s)." % [String(e["old"]), String(e["new"]), String(e["why"]), rgn_date_text(float(e["day"]))],
            "tab": "", "emp": -1, "urgent": false, "kind": "REBRAND", "cat": "CORPORATE", "open": "open_news_desk", "arg": "names"})
    return out

# --- v0.224 Brand identity: logos and brand reputation --------------------------------------
# Pick one of 48 logos in one of 16 palettes (HASHWIRE desk, BRAND tab). Your
# logo hangs on your HQ sign and appears on the leaderboard and the wire;
# every rival has one too. Brand reputation (0-100) builds month by month
# with your standing. It adds up to 5% to your market cap and cuts what new
# hires ask by up to 8%. A rename keeps 75% of it, a new logo 85%.

const LOGO = preload("res://systems/logo_art.gd")
const LOGO_CHANGE_BASE := 25000.0
const LOGO_CHANGE_PER_SITE := 8000.0
const LOGO_CHANGE_KEEP := 0.85
const LOGO_RENAME_KEEP := 0.75
const BRAND_REP_START := 20.0
const BRAND_REP_VALUE := 0.0005
const BRAND_REP_HIRE := 0.0008
const BRAND_REP_MONTH := {"DOMINANT": 4.0, "STRONG": 3.0, "STABLE": 2.0, "STRETCHED": 0.0, "DISTRESSED": -4.0}
const BRAND_REP_LOYAL_DAYS := 365.0

func _name_seed(n: String) -> int:
    var h := 0
    for i in range(n.length()):
        h = (h * 31 + n.unicode_at(i)) % 1000003
    return h

func brand_logo() -> int:
    var st := brand_state()
    if not st.has("logo"):
        st["logo"] = _name_seed(String(player.get("name", ""))) % LOGO.BASE
        st["palette"] = 0
        st["logo_day"] = elapsed_campaign_days
    return int(st["logo"])

func brand_palette() -> int:
    brand_logo()
    return int(brand_state().get("palette", 0))

func brand_rep() -> float:
    var st := brand_state()
    if not st.has("rep"):
        st["rep"] = BRAND_REP_START
    return float(st["rep"])

func brand_rep_mult() -> float:
    return 1.0 + brand_rep() * BRAND_REP_VALUE if not player.is_empty() else 1.0

func brand_hire_mult() -> float:
    return 1.0 - brand_rep() * BRAND_REP_HIRE if not player.is_empty() else 1.0

func brand_rep_tier() -> String:
    var r := brand_rep()
    return "HOUSEHOLD NAME" if r >= 80.0 else ("RESPECTED" if r >= 55.0 else ("KNOWN" if r >= 30.0 else ("NEW FACE" if r >= 10.0 else "UNKNOWN")))

## This month's change, before it happens: {delta, why}.
func brand_rep_outlook() -> Dictionary:
    var band := String(rgn_company_standing()["band"])
    var d := float(BRAND_REP_MONTH.get(band, 0.0))
    var why := "%s standing %+.0f" % [band, d]
    brand_logo()
    if elapsed_campaign_days - float(brand_state().get("logo_day", 0.0)) >= BRAND_REP_LOYAL_DAYS and float(brand_state().get("day", -1.0)) < elapsed_campaign_days - BRAND_REP_LOYAL_DAYS:
        d += 1.0
        why += ", same name and logo for a year +1"
    return {"delta": d, "why": why}

func _brand_rep_month() -> void:
    var o := brand_rep_outlook()
    brand_state()["rep"] = clampf(brand_rep() + float(o["delta"]), 0.0, 100.0)

## {id, p, q} for a company (-1 = you).
func company_logo(idx: int) -> Dictionary:
    if idx < 0:
        var pal: Array = LOGO.PALETTES[brand_palette()]
        return {"id": brand_logo(), "p": pal[1], "q": pal[2]}
    var r: Dictionary = rivals[idx]
    var seed := _name_seed(String(r.get("orig_name", r["name"])))
    return {"id": int(r.get("logo", (seed + idx * 7) % LOGO.BASE)), "p": company_color(idx), "q": Color("0b1016")}

## Whose name is this text? -1 you, a rival index, or -99 nobody.
func logo_owner(text: String) -> int:
    if player.is_empty():
        return -99
    if text == String(player.get("name", "")):
        return -1
    for i in range(rivals.size()):
        if text == String((rivals[i] as Dictionary)["name"]):
            return i
    return -99

## The company a headline is about: the name that appears first in it.
func headline_owner(text: String) -> int:
    var best := -99
    var at := 1 << 30
    var me := text.find(String(player.get("name", "~")))
    if me >= 0:
        best = -1
        at = me
    for i in range(rivals.size()):
        var k := text.find(String((rivals[i] as Dictionary)["name"]))
        if k >= 0 and k < at:
            at = k
            best = i
    return best

func logo_change_cost() -> float:
    var sites := 0
    for s in rgn_sites:
        if bool((s as Dictionary).get("claimed", false)):
            sites += 1
    return LOGO_CHANGE_BASE + LOGO_CHANGE_PER_SITE * float(sites)

## A new logo and/or palette. A palette-only change is free and keeps reputation.
func brand_set_logo(id: int, palette: int) -> String:
    id = posmod(id, LOGO.COUNT)
    palette = posmod(palette, LOGO.PALETTES.size())
    if not legacy_unlocked(LOGO.logo_unlock(id)) or not legacy_unlocked(LOGO.palette_unlock(palette)):
        var need := LOGO.logo_unlock(id) if not legacy_unlocked(LOGO.logo_unlock(id)) else LOGO.palette_unlock(palette)
        return "LOCKED: earn the %s milestone (%s)" % [String(LEGACY.source_of(need).get("name", "?")), String(LEGACY.source_of(need).get("how", ""))]
    var st := brand_state()
    var old_id := brand_logo()
    if id == old_id and palette == brand_palette():
        return "That's already your logo."
    if id == old_id:
        st["palette"] = palette
        _refresh_ui()
        return "NEW COLORS: your %s logo is now in %s." % [String(LOGO.NAMES[id]), String(LOGO.PALETTES[palette][0])]
    var cost := logo_change_cost()
    if float(player["cash"]) < cost:
        return "Need %s for the new signs and uniforms." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var before := brand_rep()
    st["logo"] = id
    st["palette"] = palette
    st["logo_day"] = elapsed_campaign_days
    st["rep"] = before * LOGO_CHANGE_KEEP
    _v193_post("%s unveils a new logo: the %s" % [String(player["name"]), String(LOGO.NAMES[id])], "REBRANDS")
    _refresh_ui()
    return "NEW LOGO: the %s in %s (%s). Brand reputation %.0f -> %.0f while people learn it." % [String(LOGO.NAMES[id]), String(LOGO.PALETTES[palette][0]),
        _rgn_money(cost), before, float(st["rep"])]

# Campaign story director: the existing dialog, contracts and settlement remain authoritative.
const StoryDirector = preload("res://systems/campaign_story.gd")
var campaign_story = StoryDirector.new()

func _story_context() -> Dictionary:
    return {"company": player.get("name", "Your company"), "region": run_region,
        "cash": player.get("cash", 0.0), "debt": player.get("debt", 0.0),
        "daily_margin": _project_scaled_profit(1.0), "fixed_price": rgn_fixed_price,
        "chip": player.get("chip_level", 0), "machines": player.get("machines", 0), "rivals": rivals,
        "people": (_fr_company("player").get("staff", []) as Array).size(), "star": dialogue_context().get("star", "your best engineer"), "lab": RESEARCH.blocked(research_state(), rnd_lab_level()) == ""}

func _rgn_events() -> Array:
    var events := super._rgn_events()
    if run_ready and run_active:
        events.append_array(campaign_story.deadlines(elapsed_campaign_days))
    return events

func _story_tick() -> void:
    campaign_story.tutorial_progress(int(player.get("machines", 0)), _hashrate_th(), true, float(player.get("last_profit", 0.0)))
    var event: Dictionary = campaign_story.update(elapsed_campaign_days, _story_context())
    if not event.is_empty():
        _rgn_news("STORY: " + String(event["title"]))
        if is_instance_valid(dialog_text):
            dialog_text.text += "\nHASHWIRE: " + String(event["title"]) + " • Y to review."

func _story_open() -> void:
    var pending: Dictionary = campaign_story.state["pending"]
    var stage := String(campaign_story.state["tutorial"])
    var lines: Array[String] = ["%s • %s" % [String(player.get("name", "Your company")), rgn_date_text(elapsed_campaign_days)]]
    var actions: Array = []
    if not pending.is_empty():
        lines.append(String(pending["title"]) + "\n" + String(pending["detail"]))
        lines.append("Deadline: " + rgn_date_text(float(pending["expires"])))
        var kind := String(pending["kind"])
        if kind == "receivership":
            var idx := int(pending["rival"])
            if idx >= 0 and idx < rivals.size():
                var rival: Dictionary = rivals[idx]
                lines.append("Company fleet: %d ASICs • %.2f MW • cash %s • debt %s\nEstimated company acquisition value: %s (not an individual facility auction)." % [int(rival.get("machines", 0)), float(rival.get("mw", 0.0)), _rgn_money(float(rival.get("cash", 0.0))), _rgn_money(float(rival.get("debt", 0.0))), _rgn_money(_v193_rival_sale_price(rival))])
                if not bool(rival.get("merged", false)):
                    actions.append({"label": "REVIEW RIVAL DEALS", "call": Callable(self, "_story_rival").bind(idx)})
        elif kind == "power":
            actions.append({"label": "SIGN 2-YEAR FIXED POWER", "call": Callable(self, "_story_power")})
        elif kind == "choice":
            for ch in pending.get("choices", []):
                actions.append({"label": String(ch[0]), "call": Callable(self, "_story_choice").bind(String(ch[1]))})
        elif kind == "research":
            actions.append({"label": "VISIT PARTNER RIDGE", "call": Callable(self, "_story_research")})
        else:
            actions.append({"label": "REVIEW ECONOMICS", "call": Callable(self, "_run_report")})
        actions.append({"label": "DECLINE STORY OFFER", "call": Callable(self, "_story_decline")})
    else:
        lines.append("No pending offer. New stories respond to company finances, rival distress and technology.")
    if stage == "offered":
        lines.append("Optional tutorial: install an ASIC and settle a profitable turn.")
        actions.append({"label": "START TUTORIAL", "call": Callable(self, "_story_tutorial_start")})
        actions.append({"label": "SKIP TUTORIAL", "call": Callable(self, "_story_tutorial_skip")})
    elif stage == "install":
        campaign_story.tutorial_progress(int(player.get("machines", 0)), _hashrate_th(), false, 0.0)
        if String(campaign_story.state["tutorial"]) == "install":
            lines.append("Tutorial: install one more ASIC. Existing room: %d • unit cost %s. If full, expand power and slots at the Frontier first." % [rgn_miner_room(), _rgn_money(_rgn_unit_price())])
            actions.append({"label": "INSTALL 1 ASIC", "call": Callable(self, "_story_install")})
        else:
            lines.append("Tutorial: settle a profitable turn.")
        actions.append({"label": "SKIP TUTORIAL", "call": Callable(self, "_story_tutorial_skip")})
    elif stage == "settle":
        lines.append("Tutorial: use END TURN and confirm a positive cash settlement. F6 shows your margins.")
        actions.append({"label": "SKIP TUTORIAL", "call": Callable(self, "_story_tutorial_skip")})
    elif stage == "complete":
        lines.append("Tutorial complete: expanded the active fleet and settled a profitable turn.")
    actions.append({"label": "STORY HISTORY", "call": Callable(self, "_story_history")})
    _story_present("HASHWIRE • CAMPAIGN JOURNAL", "\n\n".join(lines), actions)

func _story_history() -> void:
    var lines: Array[String] = []
    for raw in campaign_story.state["history"]:
        var entry: Dictionary = raw
        lines.append("%s • %s" % [rgn_date_text(float(entry["day"])), String(entry["text"])])
    _story_present("HASHWIRE • STORY HISTORY", "\n".join(lines) if not lines.is_empty() else "Your company's story starts here.", [{"label": "BACK TO JOURNAL", "call": Callable(self, "_story_open")}])

func _story_decline() -> void:
    campaign_story.finish(elapsed_campaign_days, "Declined by player")
    _run_save()
    _story_open()

func _story_power() -> void:
    if String(campaign_story.state["pending"].get("kind", "")) != "power":
        return
    if rgn_fixed_price > 0.0:
        campaign_story.finish(elapsed_campaign_days, "Existing contract already active")
        _run_save()
        _story_open()
        return
    var note := rgn_sign_fixed(2)
    campaign_story.finish(elapsed_campaign_days, note)
    _run_save()
    _story_present("HASHWIRE • POWER", note, [{"label": "BACK TO JOURNAL", "call": Callable(self, "_story_open")}])

func _story_research() -> void:
    campaign_story.finish(elapsed_campaign_days, "Player elected to visit Partner Ridge")
    _run_save()
    rgn_travel_to("north")

func _story_rival(idx: int) -> void:
    if idx < 0 or idx >= rivals.size() or bool(rivals[idx].get("merged", false)):
        _story_open()
        return
    for raw in entities:
        var entity: Dictionary = raw
        if String(entity.get("kind", "")) == "rival_rep" and int(entity.get("rival_idx", -1)) == idx:
            _open_rival_rep(entity)
            if is_instance_valid(dialog_panel):
                dialog_panel.show()
            return
    _rgn_toast("Visit the rival's representative to negotiate.")

func _story_tutorial_start() -> void:
    campaign_story.state["tutorial"] = "install"
    campaign_story.state["baseline"] = int(player.get("machines", 0))
    _run_save()
    _story_open()

func _story_tutorial_skip() -> void:
    campaign_story.state["tutorial"] = "skipped"
    _run_save()
    _story_open()

func _story_install() -> void:
    if String(campaign_story.state["tutorial"]) != "install":
        return
    var note := rgn_buy_miners(1)
    campaign_story.tutorial_progress(int(player.get("machines", 0)), _hashrate_th(), false, 0.0)
    _run_save()
    _story_present("TUTORIAL • ASIC INSTALL", note, [{"label": "BACK TO JOURNAL", "call": Callable(self, "_story_open")}])

var story_window: Window

func _story_close() -> void:
    if is_instance_valid(story_window):
        var closing := story_window
        story_window = null
        closing.hide()
        closing.queue_free()

func _story_choose(action: Callable) -> void:
    _story_close()
    action.call()

func _story_window_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        _story_close()

func _story_present(title: String, body: String, actions: Array) -> void:
    _story_close()
    story_window = Window.new()
    story_window.name = "CampaignStoryWindow"
    story_window.title = title
    story_window.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_MAIN_WINDOW_SCREEN
    story_window.size = Vector2i(720, 520)
    story_window.min_size = Vector2i(400, 360)
    story_window.transient = true
    story_window.exclusive = true
    story_window.close_requested.connect(_story_close)
    story_window.window_input.connect(_story_window_input)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 18)
    story_window.add_child(margin)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    margin.add_child(layout)
    var heading := Label.new()
    heading.text = title
    heading.add_theme_color_override("font_color", Color("64ff8c"))
    heading.add_theme_font_size_override("font_size", 20)
    layout.add_child(heading)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    layout.add_child(scroll)
    var contents := VBoxContainer.new()
    contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    contents.add_theme_constant_override("separation", 8)
    scroll.add_child(contents)
    var description := Label.new()
    description.name = "StoryDescription"
    description.text = body
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_font_size_override("font_size", 16)
    contents.add_child(description)
    for raw in actions:
        var action: Dictionary = raw
        var button := Button.new()
        button.text = String(action["label"])
        button.custom_minimum_size.y = 36.0
        button.pressed.connect(_story_choose.bind(action["call"]))
        contents.add_child(button)
    var close := Button.new()
    close.text = "CLOSE (ESC)"
    close.custom_minimum_size.y = 36.0
    close.pressed.connect(_story_close)
    layout.add_child(close)
    story_window.hide()
    add_child(story_window)
    story_window.popup_centered()

# Reconciled #163 deal sheet. The mixed fleet and founder systems own state.
func _release_deal_terms(context: Dictionary, position: Dictionary) -> Dictionary:
    var kind := String(context.get("deal_type", ""))
    var band := String(position.get("band", "STABLE"))
    var reason := String(position.get("reason", "steady books"))
    var label := String(context.get("target_asset_label", "Contract"))
    var out := {"sheet_you_get": label, "sheet_you_give": "Cash",
        "sheet_they_want": reason, "sheet_want_quote": reason}
    if kind != "rival_asics":
        return out
    var idx := int(context.get("rival_idx", -1))
    var qty := int(context.get("reward_machines", 0))
    if idx < 0 or idx >= rivals.size() or qty <= 0:
        return out
    var rival: Dictionary = rivals[idx]
    var lot := _asic_rival_main_lot(rival)
    if String(lot.get("id", "")) != String(context.get("sheet_lot_id", "")):
        return out
    var max_qty := mini(int(lot.get("count", 0)), maxi(qty, qty * 3))
    out.merge({"sheet_unit": "used ASIC", "sheet_qty": float(qty), "sheet_qty_min": 1.0,
        "sheet_qty_max": float(max_qty), "sheet_qty_step": 1.0,
        "sheet_unit_price": float(context.get("deal_value_usd", 0.0)) / qty,
        "sheet_you_get": "{qty} • " + String(lot["name"]),
        "sheet_they_want": "Cash to stabilize operations" if band in ["DISTRESSED", "STRETCHED"] else "Cash for the next upgrade cycle"}, true)
    return out

# ==========================================================================
# v0.225 Legacy (milestones, unlocks and the scorecard), the work fleet and
# the companies it grows into, activist funds, and takeovers that can end a
# campaign.
# ==========================================================================

const LEGACY = preload("res://systems/legacy.gd")
const FLEET_BIZ = preload("res://systems/fleet_business.gd")
const CAREER_DESK = preload("res://scripts/career_desk.gd")
var career_desk: CanvasLayer
var legacy_cache: Dictionary = {}
## Tests set this in [0, 1) to force (0) or block (0.99) an activist fund.
var activist_roll_override := -1.0

## A hostile bidder offers your shareholders this much over the market.
const TAKEOVER_PREMIUM := 0.30
## Own this much of the bidder and their bid dies (the counter-bid).
const PACMAN_STAKE := 0.25
const PACMAN_PREMIUM := 0.10
const ACTIVISTS := ["Ironclad Capital", "Vantage Activist Partners", "Northgate Holdings"]
const ACTIVIST_CHANCE := 0.16
const ACTIVIST_DEMAND_DAYS := 60.0
const ACTIVIST_SETTLE_PREMIUM := 0.15

func open_career_desk(tab: String = "") -> void:
    if not is_instance_valid(career_desk):
        career_desk = CAREER_DESK.new()
        add_child(career_desk)
        career_desk.call("setup", self)
    career_desk.call("open", tab)

# --- legacy --------------------------------------------------------------------------

func legacy_profile() -> Dictionary:
    if legacy_cache.is_empty():
        legacy_cache = LEGACY.load_profile()
    return legacy_cache

func legacy_reload() -> void:
    legacy_cache = {}

func legacy_unlocked(unlock: String) -> bool:
    return unlock == "" or LEGACY.unlocked(legacy_profile(), unlock)

func legacy_charter() -> String:
    return String(player.get("charter", "standard")) if not player.is_empty() else "standard"

## This campaign's tallies.
func career_state() -> Dictionary:
    if not player.has("career"):
        player["career"] = {"peak_th": 0.0, "year": 0, "year_profit": 0.0, "best_year": 0.0, "best_year_no": 0, "defended": 0,
            "halving_debt": false, "awards": 0, "best_season_awards": 0, "finished": false, "seen_win": false, "earned": [], "ipo": false}
    return player["career"]

## Rivals you bought out or merged with.
func legacy_buyouts() -> int:
    var n := 0
    for r in rivals:
        if int((r as Dictionary).get("acquired_by", -1)) == -2:
            n += 1
    return n

func _legacy_on_halving() -> void:
    if player.is_empty():
        return
    if float(player.get("debt", 0.0)) > maxf(0.0, float(player.get("cash", 0.0))):
        career_state()["halving_debt"] = true

func _legacy_awards_scan() -> void:
    var cs := career_state()
    var total := 0
    var best := 0
    for h in (franchise.get("history", []) as Array):
        var n := 0
        for a in ((h as Dictionary).get("awards", []) as Array):
            if String((a as Dictionary).get("key", "")) == "player":
                n += 1
        total += n
        best = maxi(best, n)
    cs["awards"] = total
    cs["best_season_awards"] = best

## Which milestones this campaign has met right now.
func legacy_conditions() -> Dictionary:
    var cs := career_state()
    var value := float(val_company(-1).get("mcap", 0.0))
    return {
        "first_ipo": stock_public() or bool(cs.get("ipo", false)),
        "first_buyout": legacy_buyouts() >= 1,
        "three_buyouts": legacy_buyouts() >= 3,
        "fend_off": int(cs["defended"]) >= 1,
        "halving_in_debt": bool(cs["halving_debt"]),
        "award_sweep": int(cs["best_season_awards"]) >= 5,
        "road_warrior": int(player.get("runs_done", 0)) >= 25,
        "logistics": not fleet_co("logistics").is_empty(),
        "repair_co": not fleet_co("repair").is_empty(),
        "objective": run_won,
        "exahash": maxf(float(cs["peak_th"]), _hashrate_th()) >= 1.0e6,
        "unicorn": value >= 1.0e9,
        "best_year": maxf(float(cs["best_year"]), float(cs["year_profit"])) >= 25.0e6,
        "finish": bool(cs["finished"]) and String(player.get("taken_over", "")) == "",
    }

## Earns every milestone met for the first time (on any campaign).
func _legacy_check() -> void:
    if player.is_empty():
        return
    var prof := legacy_profile()
    var cond := legacy_conditions()
    for m in LEGACY.MILESTONES:
        var id := String(m["id"])
        if not bool(cond.get(id, false)):
            continue
        var cs := career_state()
        if not (cs["earned"] as Array).has(id):
            (cs["earned"] as Array).append(id)
        if LEGACY.earn(prof, id, String(player.get("name", "")), elapsed_campaign_days):
            var what: Array = []
            for u in m["unlocks"]:
                what.append(String(LEGACY.UNLOCKS[String(u)]["name"]))
            var text := "MILESTONE: %s. Unlocked for every campaign: %s." % [String(m["name"]).to_upper(), ", ".join(what)]
            _rgn_news(text)
            _rgn_toast(text)

func _v225_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0:
        return
    var cs := career_state()
    cs["peak_th"] = maxf(float(cs["peak_th"]), _hashrate_th())
    if stock_public():
        cs["ipo"] = true
    var year := int(floor(elapsed_campaign_days / 365.0))
    if year != int(cs["year"]):
        if float(cs["year_profit"]) > float(cs["best_year"]):
            cs["best_year"] = float(cs["year_profit"])
            cs["best_year_no"] = int(cs["year"]) + 1
        cs["year"] = year
        cs["year_profit"] = 0.0
    cs["year_profit"] = float(cs["year_profit"]) + float(player.get("last_profit", 0.0))
    _legacy_awards_scan()
    vehicle_unlock_check()
    # Hash War: the network races ahead of the usual pace.
    if run_market == "hashwar" and run_active:
        network_hashrate_th *= exp(0.25 * days / 365.0)
    player["fleet_days"] = float(player.get("fleet_days", 0.0)) + days
    while float(player["fleet_days"]) >= 30.0:
        player["fleet_days"] = float(player["fleet_days"]) - 30.0
        _fleet_month()
    _legacy_check()
    if campaign_complete and not bool(cs["finished"]):
        _legacy_finish("Campaign complete")
    elif run_won and not bool(cs["seen_win"]):
        cs["seen_win"] = true
        open_career_desk("score")

func legacy_stats() -> Dictionary:
    var cs := career_state()
    var v := val_company(-1)
    return {"value": float(v.get("mcap", 0.0)), "peak_th": maxf(float(cs["peak_th"]), _hashrate_th()),
        "best_year": maxf(float(cs["best_year"]), float(cs["year_profit"])), "awards": int(cs["awards"]), "buyouts": legacy_buyouts(),
        "defended": int(cs["defended"]), "halvings": run_halvings, "ipo": stock_public() or bool(cs["ipo"]), "objective": run_won,
        "runs_done": int(player.get("runs_done", 0)), "fleet_cos": fleet_cos().size(), "taken_over": String(player.get("taken_over", "")) != ""}

## The scorecard: {stats, points, grade, outcome, met: [milestone ids]}.
func legacy_scorecard() -> Dictionary:
    var stats := legacy_stats()
    var pts := LEGACY.score(stats)
    var cond := legacy_conditions()
    var met: Array = []
    for m in LEGACY.MILESTONES:
        if bool(cond.get(String(m["id"]), false)):
            met.append(String(m["id"]))
    var cs := career_state()
    var outcome := String(player.get("outcome", ""))
    if outcome == "":
        outcome = "Objective complete: you may keep playing" if run_won else "In progress"
    return {"stats": stats, "points": pts, "grade": LEGACY.grade(pts), "outcome": outcome, "met": met, "finished": bool(cs["finished"]),
        "best_year_no": int(cs["best_year_no"]) if float(cs["best_year"]) >= float(cs["year_profit"]) else int(cs["year"]) + 1}

## The campaign is over: score it, keep it in the profile, show it.
func _legacy_finish(outcome: String) -> void:
    var cs := career_state()
    if bool(cs["finished"]):
        return
    cs["finished"] = true
    player["outcome"] = outcome
    _legacy_check()
    var card := legacy_scorecard()
    LEGACY.record_run(legacy_profile(), {"company": String(player.get("name", "")), "outcome": outcome, "grade": String(card["grade"]),
        "points": int(card["points"]), "years": snappedf(elapsed_campaign_days / 365.0, 0.1), "value": float(card["stats"]["value"]),
        "date": Time.get_date_string_from_system(), "milestones": (card["met"] as Array).size()})
    open_career_desk("score")

## A new campaign's founding charter (setup screen).
func legacy_apply_charter(id: String) -> void:
    if player.is_empty():
        return
    if not LEGACY.CHARTERS.has(id) or not legacy_unlocked(String(LEGACY.CHARTERS[id]["unlock"])):
        id = "standard"
    player["charter"] = id
    if id == "standard":
        return
    var owned := vehicle_owned()
    var fleet: Dictionary = player.get("fleet", {})
    match id:
        "freight":
            for k in ["boxtruck", "van"]:
                if not owned.has(k):
                    owned.append(k)
                fleet[k] = 1
        "repair":
            if not owned.has("van"):
                owned.append("van")
            fleet["van"] = 1
        "raider":
            player["cash"] = float(player.get("cash", 0.0)) + 5000000.0
            player["debt"] = float(player.get("debt", 0.0)) + 5000000.0
        "public":
            brand_state()["rep"] = 45.0
    player["vehicles"] = owned
    player["fleet"] = fleet
    _rgn_news("FOUNDING CHARTER: %s. %s" % [String(LEGACY.CHARTERS[id]["name"]), String(LEGACY.CHARTERS[id]["blurb"])])
    _refresh_ui()

# --- the work fleet and its companies ----------------------------------------------

## How many of a vehicle you run (work vehicles come in fleets).
func vehicle_count(kind: String) -> int:
    if not vehicle_owned().has(kind):
        return 0
    if VEHICLES.is_work(kind):
        return maxi(1, int((player.get("fleet", {}) as Dictionary).get(kind, 1)))
    return 1

func fleet_counts() -> Dictionary:
    var out := {}
    for k in vehicle_owned():
        out[String(k)] = vehicle_count(String(k))
    return out

func fleet_cos() -> Array:
    return player.get("fleet_cos", []) if not player.is_empty() else []

func fleet_co(kind: String) -> Dictionary:
    for c in fleet_cos():
        if String((c as Dictionary)["kind"]) == kind:
            return c
    return {}

func _fleet_facility() -> int:
    var c := _fr_company("player") if not franchise.is_empty() else {}
    return int(c.get("facility", 0))

func _fleet_trainers() -> int:
    var c := _fr_company("player") if not franchise.is_empty() else {}
    var n := 0
    for a in c.get("alumni", []):
        if String((a as Dictionary).get("role", "")) == "Trainer":
            n += 1
    return n

## The best diagnostics rating on your staff (50 without a roster).
func _fleet_skill() -> float:
    var c := _fr_company("player") if not franchise.is_empty() else {}
    var best := 50.0
    for e in c.get("staff", []):
        best = maxf(best, float(((e as Dictionary).get("attrs", {}) as Dictionary).get("diagnostics", 0)))
    return best

func fleet_requirements(kind: String) -> Dictionary:
    var relaxed := (kind == "logistics" and legacy_charter() == "freight") or (kind == "repair" and legacy_charter() == "repair")
    return FLEET_BIZ.requirements(kind, fleet_counts(), int(player.get("runs_done", 0)), _fleet_facility(), _fleet_trainers(), relaxed)

## Vehicles each company runs: logistics takes the trucks; field repair
## takes the vans (and the box trucks, if there's no logistics company).
func fleet_units(kind: String) -> Dictionary:
    var counts := fleet_counts()
    var out := {}
    if kind == "logistics":
        for k in FLEET_BIZ.FREIGHT.keys():
            if int(counts.get(k, 0)) > 0:
                out[k] = int(counts[k])
    else:
        out["van"] = int(counts.get("van", 0))
        if fleet_co("logistics").is_empty() and int(counts.get("boxtruck", 0)) > 0:
            out["boxtruck"] = int(counts["boxtruck"])
    return out

## A month's books for a company: {revenue, cost, profit, units, ...}.
func fleet_books(co: Dictionary) -> Dictionary:
    var units := fleet_units(String(co["kind"]))
    if String(co["kind"]) == "logistics":
        return FLEET_BIZ.logistics_month(units, int(co.get("level", 1)))
    var vans := 0
    for v in units.values():
        vans += int(v)
    return FLEET_BIZ.repair_month(vans, int(co.get("level", 1)), _fleet_skill())

func fleet_found(kind: String) -> String:
    var info := FLEET_BIZ.info(kind)
    if info.is_empty():
        return "No such business."
    if not fleet_co(kind).is_empty():
        return "You already run %s." % String(fleet_co(kind)["name"])
    var req := fleet_requirements(kind)
    if not bool(req["ok"]):
        return String(req["why"])
    var cost := float(info["found"])
    if float(player.get("cash", 0.0)) < cost:
        return "Founding it costs %s (permits, insurance, a depot and dispatch)." % _rgn_money(cost)
    player["cash"] = float(player["cash"]) - cost
    var co := {"kind": kind, "name": "%s %s" % [String(player.get("name", "Your")), String(info["suffix"])], "day": elapsed_campaign_days,
        "months": 0, "level": 1, "earned": 0.0, "last": {}}
    var list: Array = player.get("fleet_cos", [])
    list.append(co)
    player["fleet_cos"] = list
    _v193_post("%s launches %s" % [String(player.get("name", "")), String(co["name"])], "DEALS")
    _rgn_news("NEW COMPANY: %s. %s" % [String(co["name"]), String(info["blurb"])])
    _legacy_check()
    _refresh_ui()
    return "FOUNDED %s for %s. It trades from next month: %s" % [String(co["name"]).to_upper(), _rgn_money(cost), String(info["blurb"])]

func fleet_rename(kind: String, name: String) -> String:
    var co := fleet_co(kind)
    var clean := name.strip_edges()
    if co.is_empty() or clean.length() < 2 or clean.length() > 40:
        return "Names need 2 to 40 characters."
    co["name"] = clean
    return "Renamed: %s." % clean

func _fleet_month() -> void:
    for raw in fleet_cos():
        var co: Dictionary = raw
        var books := fleet_books(co)
        player["cash"] = float(player.get("cash", 0.0)) + float(books["profit"])
        co["months"] = int(co.get("months", 0)) + 1
        var before := int(co.get("level", 1))
        co["level"] = FLEET_BIZ.level_for(int(co["months"]), int(books["units"]))
        co["earned"] = float(co.get("earned", 0.0)) + float(books["profit"])
        co["last"] = books
        career_state()["year_profit"] = float(career_state()["year_profit"]) + float(books["profit"])
        if int(co["level"]) > before:
            _rgn_news("%s grows to level %d: more contracts, %.0f%% of its fleet busy." % [String(co["name"]), int(co["level"]), FLEET_BIZ.utilisation(int(co["level"])) * 100.0])

func fleet_cos_daily() -> float:
    var t := 0.0
    for c in fleet_cos():
        t += float(fleet_books(c)["profit"]) / 30.0
    return t

func fleet_cos_value() -> float:
    var t := 0.0
    for c in fleet_cos():
        var b := fleet_books(c)
        var units := fleet_units(String((c as Dictionary)["kind"]))
        var price := 0.0
        for k in units.keys():
            price += float(VEHICLES.info(String(k)).get("price", 0.0)) * float(units[k])
        t += FLEET_BIZ.value(float(b["profit"]), 1, price)
    return t

## Service-run crews: the logistics company drives them (cheaper, a day
## sooner); field repair fixes boards and PSUs at half price, next day.
func fleet_crew_adjust(job: Dictionary, q: Dictionary) -> Dictionary:
    if q.is_empty():
        return q
    if not fleet_co("repair").is_empty() and String(job.get("kind", "")) in ["hashboards", "psu"]:
        q["cost"] = float(q["cost"]) * FLEET_BIZ.REPAIR_CREW_MULT
        q["days"] = minf(float(q["days"]), 1.0)
        q["by"] = String(fleet_co("repair")["name"])
    elif not fleet_co("logistics").is_empty():
        q["cost"] = float(q["cost"]) * FLEET_BIZ.LOGI_CREW_MULT
        q["days"] = maxf(0.5, float(q["days"]) - 1.0)
        q["by"] = String(fleet_co("logistics")["name"])
    return q

# --- takeovers --------------------------------------------------------------------------

## The stake a raider needs before it can bid (a Fortress Board needs more).
func stock_bid_stake() -> float:
    return VALUATION.RAID_BID_STAKE + (0.10 if legacy_charter() == "fortress" else 0.0)

func activist_shares() -> float:
    var t := 0.0
    if player.is_empty() or not player.has("stock"):
        return 0.0
    for v in ((player["stock"] as Dictionary).get("activists", {}) as Dictionary).values():
        t += float((v as Dictionary)["shares"])
    return t

## Votes on your side: the founders plus funds you've won over.
func takeover_vote_share() -> float:
    var st := stock_state()
    var votes := float(st["insider"])
    for v in (st.get("activists", {}) as Dictionary).values():
        if bool((v as Dictionary).get("friendly", false)):
            votes += float((v as Dictionary)["shares"])
    return votes / maxf(1.0, stock_shares())

## What happens at the deadline: how much of the float sells to the bidder
## (the premium pulls; your brand and a rising share price hold holders
## back) and hostile funds sell everything. {held, tendered, take, hostile,
## after (the bidder's share once it closes), offer}
func takeover_tender_outcome(idx: int, bid: Dictionary) -> Dictionary:
    var st := stock_state()
    var total := maxf(1.0, stock_shares())
    var held := float((st["holders"] as Dictionary).get(_val_key(idx), 0.0))
    var price := maxf(0.01, stock_price())
    var offer := float(bid.get("tender", price * (1.0 + TAKEOVER_PREMIUM)))
    var premium := offer / price - 1.0
    var loyalty := (brand_rep() - 50.0) / 200.0 + clampf(float(val_company(-1).get("change_365", 0.0)) / 400.0, -0.15, 0.15)
    var take := clampf(0.15 + premium * 1.2 - loyalty, 0.05, 0.9)
    var tendered := stock_float() * take
    var hostile := 0.0
    for v in (st.get("activists", {}) as Dictionary).values():
        if bool((v as Dictionary).get("hostile", false)):
            hostile += float((v as Dictionary)["shares"])
    return {"held": held / total, "tendered": tendered / total, "take": take, "hostile": hostile / total,
        "after": (held + tendered + hostile) / total, "offer": offer}

func takeover_pacman_blocks(idx: int) -> bool:
    return stock_stake_share(idx) >= PACMAN_STAKE

## The counter-bid: buy enough of the bidder to own PACMAN_STAKE of it.
func takeover_counter_quote() -> Dictionary:
    var bid: Dictionary = stock_state()["bid"]
    if bid.is_empty():
        return {"ok": false, "why": "No bid to fight.", "cost": 0.0, "shares": 0.0, "idx": -1}
    var idx := int(bid["idx"])
    var total := val_rival_shares(idx)
    var n := maxf(0.0, total * PACMAN_STAKE - stock_stake_shares(idx))
    var price := VALUATION.stake_buy_price(float(val_company(idx)["price"]), PACMAN_STAKE) * (1.0 + PACMAN_PREMIUM)
    var cost := n * price
    var why := ""
    if n <= 0.0:
        why = "You already own %.0f%% of them." % (PACMAN_STAKE * 100.0)
    elif float(player.get("cash", 0.0)) < cost:
        why = "Need %s cash to buy %.0f%% of %s." % [_rgn_money(cost), PACMAN_STAKE * 100.0, String(rivals[idx]["name"])]
    return {"ok": why == "", "why": why, "cost": cost, "shares": n, "price": price, "idx": idx}

func takeover_counter_bid() -> String:
    var q := takeover_counter_quote()
    if not bool(q["ok"]):
        return String(q["why"])
    var idx := int(q["idx"])
    var st := stock_state()
    var key := _val_key(idx)
    st["stakes"][key] = stock_stake_shares(idx) + float(q["shares"])
    st["cost"][key] = float((st["cost"] as Dictionary).get(key, 0.0)) + float(q["cost"])
    st["marks"][key] = float(val_company(idx)["price"])
    player["cash"] = float(player["cash"]) - float(q["cost"])
    st["bid"] = {}
    var name := String(rivals[idx]["name"])
    _v193_post("COUNTER-BID: %s buys %.0f%% of %s, which drops its bid" % [String(player.get("name", "")), PACMAN_STAKE * 100.0, name], "DEALS")
    _takeover_defended("counter-bid")
    _refresh_ui()
    return "COUNTER-BID: you bought %.0f%% of %s for %s. A company can't buy a company that's buying it: their bid is dead, and the stake is yours to keep or sell." % [
        PACMAN_STAKE * 100.0, name, _rgn_money(float(q["cost"]))]

func _takeover_defended(how: String) -> void:
    if player.is_empty():
        return
    var cs := career_state()
    cs["defended"] = int(cs["defended"]) + 1
    _rgn_news("TAKEOVER DEFEATED (%s). Shareholders saw you fight." % how)
    _legacy_check()

## The bidder closed above 50%: the company is theirs and the run ends.
func _takeover_complete(idx: int, tender: Dictionary) -> void:
    var name := String(rivals[idx]["name"])
    var st := stock_state()
    st["bid"] = {}
    var payout := float(st["insider"]) * float(tender["offer"])
    player["taken_over"] = name
    player["takeover_payout"] = payout
    _v193_post("%s TAKES OVER %s at $%.2f a share" % [name.to_upper(), String(player.get("name", "")).to_upper(), float(tender["offer"])], "DEALS")
    var text := "TAKEN OVER: %s closed its offer with %.0f%% of your company (%.0f%% it held, %.0f%% tendered by the public%s). Your founders' shares are bought out for %s. The campaign is over." % [
        name, float(tender["after"]) * 100.0, float(tender["held"]) * 100.0, float(tender["tendered"]) * 100.0,
        (", %.0f%% from activist funds" % (float(tender["hostile"]) * 100.0)) if float(tender["hostile"]) > 0.0 else "", _rgn_money(payout)]
    _rgn_news(text)
    campaign_complete = true
    if is_instance_valid(quarter_button):
        quarter_button.disabled = true
        quarter_button.text = "TAKEN OVER"
    _clock_alert(text, "pause")
    _legacy_finish("Taken over by %s" % name)

# --- activist funds ----------------------------------------------------------------------

## Funds buy into a lagging stock, then make a demand: buy stock back, or
## sell a subsidiary. Meet it, or pay to settle, and they vote with you.
## Ignore it and they turn hostile: they sell to any bidder.
func _activist_month() -> void:
    if not stock_public():
        return
    var st := stock_state()
    if not st.has("activists"):
        st["activists"] = {}
    var acts: Dictionary = st["activists"]
    for fund in acts.keys():
        var a: Dictionary = acts[fund]
        if String(a.get("demand", "")) == "" or bool(a.get("hostile", false)) or bool(a.get("friendly", false)):
            continue
        if activist_demand_met(String(fund)):
            a["friendly"] = true
            _rgn_news("%s is satisfied and will vote with management." % String(fund))
            _v193_post("%s backs %s's board" % [String(fund), String(player.get("name", ""))], "STOCK")
        elif elapsed_campaign_days >= float(a["deadline"]):
            a["hostile"] = true
            brand_state()["rep"] = maxf(0.0, brand_rep() - 4.0)
            var text := "%s TURNS HOSTILE: you ignored its demand. It will sell its %.1f%% to any bidder." % [String(fund).to_upper(), float(a["shares"]) / stock_shares() * 100.0]
            _rgn_news(text)
            _v193_post("%s goes to war with %s's board" % [String(fund), String(player.get("name", ""))], "STOCK")
    var v := val_company(-1)
    var lagging := float(v.get("change_365", 0.0)) < -10.0 or String(v.get("band", "")) in ["DISTRESSED", "STRETCHED"]
    var roll := activist_roll_override if activist_roll_override >= 0.0 else _econ_roll()
    if roll >= ACTIVIST_CHANCE * (1.0 if lagging else 0.35):
        return
    var fund := ""
    for f in ACTIVISTS:
        if not acts.has(f):
            fund = String(f)
            break
    if fund == "":
        return
    var n := minf(stock_shares() * lerpf(0.03, 0.06, _econ_roll()), stock_float())
    if n < 1.0:
        return
    var demand := "sell_sub" if not subs().is_empty() and _econ_roll() < 0.5 else "buyback"
    acts[fund] = {"shares": n, "demand": demand, "deadline": elapsed_campaign_days + ACTIVIST_DEMAND_DAYS, "shares_at": stock_shares(),
        "subs_at": subs().size(), "hostile": false, "friendly": false, "day": elapsed_campaign_days}
    var text := "ACTIVIST: %s bought %.1f%% of your stock and demands %s within %d days." % [fund, n / stock_shares() * 100.0, activist_demand_text(fund), int(ACTIVIST_DEMAND_DAYS)]
    _rgn_news(text)
    _v193_post("%s takes a stake in %s and demands change" % [fund, String(player.get("name", ""))], "STOCK")
    _clock_alert(text, "pause")

func activist_demand_text(fund: String) -> String:
    var a: Dictionary = (stock_state().get("activists", {}) as Dictionary).get(fund, {})
    match String(a.get("demand", "")):
        "buyback":
            return "a share buyback (retire at least 2% of your stock)"
        "sell_sub":
            return "the sale of a subsidiary"
    return "nothing"

func activist_demand_met(fund: String) -> bool:
    var a: Dictionary = (stock_state().get("activists", {}) as Dictionary).get(fund, {})
    match String(a.get("demand", "")):
        "buyback":
            return stock_shares() <= float(a["shares_at"]) * 0.98
        "sell_sub":
            return subs().size() < int(a["subs_at"])
    return false

func activist_settle_quote(fund: String) -> Dictionary:
    var a: Dictionary = (stock_state().get("activists", {}) as Dictionary).get(fund, {})
    if a.is_empty():
        return {"ok": false, "cost": 0.0, "why": "No such fund."}
    var cost := float(a["shares"]) * stock_price() * (1.0 + ACTIVIST_SETTLE_PREMIUM)
    return {"ok": float(player.get("cash", 0.0)) >= cost, "cost": cost, "why": "" if float(player.get("cash", 0.0)) >= cost else "Need %s." % _rgn_money(cost)}

## Buys the fund out at a premium and retires its shares.
func activist_settle(fund: String) -> String:
    var q := activist_settle_quote(fund)
    if not bool(q["ok"]):
        return String(q["why"])
    var st := stock_state()
    var a: Dictionary = st["activists"][fund]
    st["shares"] = stock_shares() - float(a["shares"])
    (st["activists"] as Dictionary).erase(fund)
    player["cash"] = float(player["cash"]) - float(q["cost"])
    _v193_post("%s buys out %s" % [String(player.get("name", "")), fund], "STOCK")
    _refresh_ui()
    return "SETTLED: bought %s's stake back for %s and retired it." % [fund, _rgn_money(float(q["cost"]))]

# --- v0.225 vehicles unlock with money ------------------------------------------

## Kinds the dealer has unlocked this campaign. The first look quietly unlocks
## whatever the starting cash already covers.
func vehicles_unlocked() -> Array:
    if player.is_empty():
        return []
    if not player.has("veh_unlocked"):
        # Quietly open whatever the starting cash covers, with no NEW tags.
        player["veh_unlocked"] = []
        player["veh_new"] = null
        vehicle_unlock_check(false)
        player["veh_new"] = []
    return player["veh_unlocked"] as Array

func vehicle_unlocked(kind: String) -> bool:
    return vehicles_unlocked().has(kind)

## Vehicles unlocked since you last visited the dealer (tagged NEW there).
func vehicles_new() -> Array:
    vehicles_unlocked()
    return player.get("veh_new", []) as Array

func vehicles_seen() -> void:
    vehicles_unlocked()
    player["veh_new"] = []

## Unlocks every vehicle whose price your cash now covers. With announce, a
## first unlock makes the news and pops an alert. Returns the newly unlocked kinds.
func vehicle_unlock_check(announce: bool = true) -> Array:
    if player.is_empty():
        return []
    var have := vehicles_unlocked()
    var cash := float(player.get("cash", 0.0))
    var fresh: Array = []
    for kind in VEHICLES.ALL:
        if not have.has(kind) and cash >= VEHICLES.unlock_cash(String(kind)):
            have.append(kind)
            fresh.append(kind)
    if fresh.is_empty() or player.get("veh_new", null) == null:
        return fresh
    for kind in fresh:
        (player["veh_new"] as Array).append(kind)
    if not announce:
        return fresh
    var names: Array = []
    for kind in fresh:
        names.append("%s (%s)" % [String(VEHICLES.info(String(kind))["name"]), _rgn_money(VEHICLES.unlock_cash(String(kind)))])
    var text := "NEW VEHICLE%s AVAILABLE: %s. Your cash covers %s now: Shift+V for the dealer." % ["S" if fresh.size() > 1 else "", ", ".join(names), "them" if fresh.size() > 1 else "it"]
    _rgn_news(text)
    _clock_alert(text, "toast")
    _vehicle_unlock_banner(fresh)
    return fresh

var vehicle_banner: CanvasLayer

## A banner at the top of the screen: the cars your cash just unlocked, with
## a button to the dealer. It closes itself after a while.
func _vehicle_unlock_banner(kinds: Array) -> void:
    if not is_inside_tree():
        return
    if is_instance_valid(vehicle_banner):
        vehicle_banner.queue_free()
    vehicle_banner = CanvasLayer.new()
    vehicle_banner.layer = 60
    add_child(vehicle_banner)
    var panel := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.03, 0.05, 0.06, 0.96)
    sb.border_color = Color("ffd166")
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(8)
    sb.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel", sb)
    panel.position = Vector2(400.0, 70.0)
    panel.custom_minimum_size = Vector2(640.0, 0.0)
    vehicle_banner.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var title := Label.new()
    title.text = "NEW VEHICLE%s AVAILABLE!" % ("S" if kinds.size() > 1 else "")
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", Color("ffd166"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(title)
    var lines: Array = []
    for kind in kinds:
        lines.append("%s  •  %s  •  top speed %s" % [String(VEHICLES.info(String(kind))["name"]).to_upper(), _rgn_money(VEHICLES.unlock_cash(String(kind))), UNITS.speed(VEHICLES.top_kmh(String(kind)))])
    var body := Label.new()
    body.text = "You made the money: your cash now covers\n" + "\n".join(lines)
    body.add_theme_font_size_override("font_size", 16)
    body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(body)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 16)
    box.add_child(row)
    var go := Button.new()
    go.text = "OPEN DEALER"
    go.custom_minimum_size = Vector2(200.0, 40.0)
    go.pressed.connect(func() -> void:
        if is_instance_valid(vehicle_banner):
            vehicle_banner.queue_free()
        open_vehicle_shop())
    row.add_child(go)
    var later := Button.new()
    later.text = "LATER"
    later.custom_minimum_size = Vector2(140.0, 40.0)
    later.pressed.connect(func() -> void:
        if is_instance_valid(vehicle_banner):
            vehicle_banner.queue_free())
    row.add_child(later)
    var bn := vehicle_banner
    get_tree().create_timer(14.0).timeout.connect(func() -> void:
        if is_instance_valid(bn):
            bn.queue_free())


# --- v0.226 your own mining pool -------------------------------------------------
# systems/mining_pool.gd holds the rules; this is the pool's state and its
# month. The pool's state lives in player["pool"].

const POOL = preload("res://systems/mining_pool.gd")
const POOL_DESK = preload("res://scripts/pool_desk.gd")
var pool_desk: CanvasLayer
var pool_rng := RandomNumberGenerator.new()
## Tests: a fixed luck multiplier (found = expected × this) and no random events.
var pool_luck_override := -1.0
var pool_events_off := false

func open_pool_desk(tab: String = "") -> void:
    if not is_instance_valid(pool_desk):
        pool_desk = POOL_DESK.new()
        add_child(pool_desk)
        pool_desk.call("setup", self)
    pool_desk.call("open", tab)

func hr_text(th: float) -> String:
    if th >= 1000000.0:
        return "%.2f EH/s" % (th / 1000000.0)
    if th >= 1000.0:
        return "%.1f PH/s" % (th / 1000.0)
    return "%.0f TH/s" % th

func pool_state() -> Dictionary:
    return player.get("pool", {}) as Dictionary

func pool_open() -> bool:
    return not pool_state().is_empty()

## One block in dollars, and the share of it that is transaction fees.
func pool_reward_usd() -> float:
    return (block_subsidy_btc + average_fees_btc) * btc_price

func pool_fee_share() -> float:
    return average_fees_btc / maxf(0.0001, block_subsidy_btc + average_fees_btc)

## Tests: a fixed own hashrate (-1 = the real one).
var pool_own_override := -1.0

func pool_own_th() -> float:
    return pool_own_override if pool_own_override >= 0.0 else _hashrate_th()

func pool_requirements() -> Dictionary:
    var lines: Array = []
    var th := pool_own_th()
    var cash := float(player.get("cash", 0.0))
    lines.append([th >= POOL.NEED_TH, "Your own hashrate: %s of %s (members trust a pool its owner mines on)" % [hr_text(th), hr_text(POOL.NEED_TH)]])
    lines.append([cash >= POOL.FOUND_COST, "Cash for servers, payout software and launch: %s of %s" % [_rgn_money(cash), _rgn_money(POOL.FOUND_COST)]])
    var ok := true
    for l in lines:
        ok = ok and bool(l[0])
    return {"ok": ok, "lines": lines}

## What a set of choices would do, in plain numbers.
func pool_preview(scheme_id: String, fee: float, tier_id: String) -> Dictionary:
    var st := pool_state()
    var rep := float(st.get("rep", 30.0))
    var members := float(st.get("member_th", 0.0))
    var own := pool_own_th()
    var app := POOL.appeal(scheme_id, fee, tier_id, rep, members + own)
    var war := 1.3 if int(st.get("fee_war", 0)) > 0 else 1.0
    var target := pool_target_th(app, war)
    var reward := pool_reward_usd()
    var fs := pool_fee_share()
    var basis := maxf(members, target * 0.5)
    var avg := POOL.average_profit(scheme_id, fee, tier_id, target, own, network_hashrate_th, reward, fs)
    var bad := POOL.bad_month(scheme_id, basis, own, network_hashrate_th, reward, fs)
    return {"appeal": app, "target_th": target, "avg_profit": avg, "bad_month": bad,
        "reserve": POOL.reserve_needed(scheme_id, basis, own, network_hashrate_th, reward, fs),
        "risk": POOL.risk_label(bad, avg), "blocks": POOL.expected_blocks(target + own, network_hashrate_th)}

func pool_found(preset_id: String = "starter") -> String:
    if pool_open():
        return "You already run %s." % String(pool_state()["name"])
    var req := pool_requirements()
    if not bool(req["ok"]):
        return "Not yet: " + "; ".join((req["lines"] as Array).filter(func(l: Array) -> bool: return not bool(l[0])).map(func(l: Array) -> String: return String(l[1])))
    var p: Dictionary = POOL.PRESETS.get(preset_id, POOL.PRESETS["starter"])
    var check := _pool_reserve_check(String(p["scheme"]), 0.0)
    if check != "":
        p = POOL.PRESETS["starter"]
    player["cash"] = float(player["cash"]) - POOL.FOUND_COST
    pool_rng.randomize()
    player["pool"] = {"name": "%s Pool" % String(player.get("name", "Your")), "scheme": String(p["scheme"]), "fee": float(p["fee"]),
        "tier": String(p["tier"]), "member_th": 0.0, "rep": 30.0, "months": 0, "days": 0.0, "history": [], "earned": 0.0,
        "fee_war": 0, "seed": pool_rng.randi() % POOL.MEMBER_NAMES.size(), "last": {}, "events": []}
    var text := "%s opens: stratum servers live, payouts on %s at a %.1f%% fee. Your own %s mines in it from day one." % [String(player["pool"]["name"]), String(POOL.scheme(String(p["scheme"]))["name"]), float(p["fee"]), hr_text(pool_own_th())]
    _rgn_news(text)
    return text + ((" (" + check + " so it starts on Starter.)") if check != "" else "")

## Schemes that carry the luck need a cash reserve.
func _pool_reserve_check(scheme_id: String, members: float) -> String:
    if scheme_id == "pplns":
        return ""
    var pv := pool_preview(scheme_id, float(pool_state().get("fee", 2.0)), String(pool_state().get("tier", "basic")))
    var need := maxf(float(pv["reserve"]), POOL.reserve_needed(scheme_id, maxf(members, float(pv["target_th"])), pool_own_th(), network_hashrate_th, pool_reward_usd(), pool_fee_share()))
    if float(player.get("cash", 0.0)) < need:
        return "%s needs %s cash in reserve to cover bad-luck months; you have %s" % [String(POOL.scheme(scheme_id)["name"]), _rgn_money(need), _rgn_money(float(player.get("cash", 0.0)))]
    return ""

## Change the scheme, fee or servers. A server move costs a month of the
## new tier; the rest is free.
func pool_set(scheme_id: String, fee: float, tier_id: String) -> String:
    if not pool_open():
        return "Found a pool first."
    var st := pool_state()
    fee = snappedf(clampf(fee, POOL.FEE_MIN, POOL.FEE_MAX), 0.1)
    if scheme_id != String(st["scheme"]):
        var check := _pool_reserve_check(scheme_id, float(st["member_th"]))
        if check != "":
            return "Can't switch: " + check + "."
    var cost := 0.0
    if tier_id != String(st["tier"]):
        cost = float(POOL.tier(tier_id)["cost"])
        if float(player.get("cash", 0.0)) < cost:
            return "Moving to %s servers costs %s up front." % [String(POOL.tier(tier_id)["name"]), _rgn_money(cost)]
        player["cash"] = float(player["cash"]) - cost
    var changes: Array = []
    if scheme_id != String(st["scheme"]):
        changes.append("payouts now %s" % String(POOL.scheme(scheme_id)["name"]))
    if not is_equal_approx(fee, float(st["fee"])):
        changes.append("fee %.1f%% → %.1f%%" % [float(st["fee"]), fee])
    if tier_id != String(st["tier"]):
        changes.append("%s servers (%s one-off)" % [String(POOL.tier(tier_id)["name"]), _rgn_money(cost)])
    st["scheme"] = scheme_id
    st["fee"] = fee
    st["tier"] = tier_id
    if changes.is_empty():
        return "No change."
    return "%s: %s." % [String(st["name"]), ", ".join(changes)]

func pool_apply_preset(preset_id: String) -> String:
    var p: Dictionary = POOL.PRESETS.get(preset_id, {})
    if p.is_empty():
        return "No such setup."
    return pool_set(String(p["scheme"]), float(p["fee"]), String(p["tier"]))

func pool_shut_down() -> String:
    if not pool_open():
        return "No pool to close."
    var name := String(pool_state()["name"])
    player.erase("pool")
    _rgn_news("%s shuts down; its miners move to other pools." % name)
    return "%s is closed. Members have moved on." % name

## The month: members drift toward the pool's appeal, blocks are found by
## luck, members are paid by the scheme, events happen.
func _pool_month() -> void:
    var st := pool_state()
    if st.is_empty():
        return
    var notes: Array = []
    var own := pool_own_th()
    var app := POOL.appeal(String(st["scheme"]), float(st["fee"]), String(st["tier"]), float(st["rep"]), float(st["member_th"]) + own)
    var war := 1.3 if int(st.get("fee_war", 0)) > 0 else 1.0
    var target := pool_target_th(app, war)
    st["member_th"] = maxf(0.0, float(st["member_th"]) + (target - float(st["member_th"])) * POOL.DRIFT)
    var tier: Dictionary = POOL.tier(String(st["tier"]))
    var down := 1.0
    if not pool_events_off:
        if pool_rng.randf() < float(tier["ddos"]):
            down = 0.9
            st["member_th"] = float(st["member_th"]) * 0.92
            st["rep"] = maxf(0.0, float(st["rep"]) - 5.0)
            notes.append("DDoS ATTACK: the pool was off line for about three days; 8% of members left.")
        if pool_rng.randf() < 0.06:
            var whale := network_hashrate_th * POOL.ADDRESSABLE * 0.01 * (1.0 + float(st["rep"]) / 50.0)
            st["member_th"] = float(st["member_th"]) + whale
            notes.append("A hosting firm, %s, points %s at the pool." % [String(POOL.MEMBER_NAMES[pool_rng.randi() % POOL.MEMBER_NAMES.size()]), hr_text(whale)])
        if int(st.get("fee_war", 0)) <= 0 and pool_rng.randf() < 0.05:
            st["fee_war"] = 3
            notes.append("FEE WAR: a big rival pool cuts its fee for three months. Shopping miners are harder to win.")
    st["fee_war"] = maxi(0, int(st.get("fee_war", 0)) - 1)
    var pool_th := float(st["member_th"]) + own
    var lam := POOL.expected_blocks(pool_th, network_hashrate_th) * (1.0 - float(tier["stale"])) * down
    var found := 0.0
    if pool_luck_override >= 0.0:
        found = lam * pool_luck_override
    else:
        found = float(POOL.poisson(lam, pool_rng))
        if not pool_events_off and found >= 2.0 and pool_rng.randf() < 0.08:
            found -= 1.0
            notes.append("ORPHANED BLOCK: another pool's block won a race; one of yours didn't count.")
    var books := POOL.month_books(String(st["scheme"]), float(st["fee"]), String(st["tier"]), float(st["member_th"]), own,
        network_hashrate_th, found, pool_reward_usd(), pool_fee_share())
    books["expected"] = POOL.expected_blocks(pool_th, network_hashrate_th)
    books["luck"] = found / maxf(0.0001, float(books["expected"]))
    player["cash"] = float(player.get("cash", 0.0)) + float(books["profit"])
    if float(player["cash"]) < 0.0 and float(books["profit"]) < 0.0 and String(st["scheme"]) != "pplns":
        st["rep"] = maxf(0.0, float(st["rep"]) - 15.0)
        st["member_th"] = float(st["member_th"]) * 0.7
        notes.append("PAYOUT SHORTFALL: bad luck emptied your cash and payouts ran late. 30% of members left.")
    elif notes.is_empty() or down >= 1.0:
        st["rep"] = minf(100.0, float(st["rep"]) + 2.0)
    st["months"] = int(st["months"]) + 1
    st["earned"] = float(st["earned"]) + float(books["profit"])
    career_state()["year_profit"] = float(career_state()["year_profit"]) + float(books["profit"])
    books["member_th"] = float(st["member_th"])
    books["notes"] = notes
    st["last"] = books
    var hist: Array = st["history"]
    hist.append({"found": found, "expected": float(books["expected"]), "profit": float(books["profit"]), "member_th": float(st["member_th"])})
    while hist.size() > 12:
        hist.pop_front()
    var ev: Array = st["events"]
    for n in notes:
        ev.push_front(String(n))
        _rgn_news("%s: %s" % [String(st["name"]), String(n)])
    while ev.size() > 8:
        ev.pop_back()

func pool_avg_profit() -> float:
    var st := pool_state()
    if st.is_empty():
        return 0.0
    return POOL.average_profit(String(st["scheme"]), float(st["fee"]), String(st["tier"]), float(st["member_th"]), pool_own_th(),
        network_hashrate_th, pool_reward_usd(), pool_fee_share())

func pool_daily() -> float:
    return pool_avg_profit() / 30.0 if pool_open() else 0.0

func pool_value() -> float:
    return POOL.value(pool_avg_profit()) if pool_open() else 0.0

## The biggest members, for the members list: [name, TH/s].
func pool_members() -> Array:
    var st := pool_state()
    var out: Array = []
    var th := float(st.get("member_th", 0.0))
    if th <= 0.0:
        return out
    var n := clampi(int(th / 40000.0) + 1, 1, 10)
    var weights: Array = []
    var total := 0.0
    for i in range(n):
        var w := 1.0 / pow(float(i) + 1.0, 0.9)
        weights.append(w)
        total += w
    for i in range(n):
        out.append([String(POOL.MEMBER_NAMES[(int(st.get("seed", 0)) + i * 3) % POOL.MEMBER_NAMES.size()]), th * 0.8 * float(weights[i]) / total])
    out.append(["%d home and small miners" % (n * 37 + 12), th * 0.2])
    return out

## One plain-language tip about the pool's settings.
func pool_advice() -> String:
    var st := pool_state()
    if st.is_empty():
        return ""
    var s: Dictionary = POOL.scheme(String(st["scheme"]))
    var pv := pool_preview(String(st["scheme"]), float(st["fee"]), String(st["tier"]))
    if float(st["fee"]) > float(s["fee_norm"]) + 0.6:
        return "TIP: your %.1f%% fee is well above the usual %.1f%% for %s. Miners are drifting away; a lower fee grows the pool." % [float(st["fee"]), float(s["fee_norm"]), String(s["name"])]
    if String(st["scheme"]) != "pplns" and float(player.get("cash", 0.0)) < float(pv["reserve"]):
        return "TIP: your cash (%s) is below the reserve %s needs (%s). A bad-luck month could make payouts late: switch to PPLNS or build cash." % [_rgn_money(float(player.get("cash", 0.0))), String(s["name"]), _rgn_money(float(pv["reserve"]))]
    if float(pv["avg_profit"]) < 0.0:
        return "TIP: the servers cost more than the fee brings in. Use cheaper servers until the pool grows, or raise the fee a little."
    if String(st["tier"]) == "basic" and float(st["member_th"]) > 300000.0:
        return "TIP: a pool this size is a DDoS target. Redundant servers cut the attack risk from 12% to 4% a month."
    if String(st["scheme"]) == "pplns" and float(st["rep"]) >= 60.0 and float(player.get("cash", 0.0)) > float(pool_preview("pps", 2.2, String(st["tier"]))["reserve"]) * 2.0:
        return "TIP: with this reputation and cash you can afford PPS+: miners like a steady payout, so the pool will grow faster."
    return "The pool is well set up. Members settle where your appeal puts them over a few months."

# --- v0.226 your own mining chips -------------------------------------------------
# systems/asic_design.gd holds the rules. State: player["chip_lab"].

const CHIPS = preload("res://systems/asic_design.gd")
const CHIP_LAB = preload("res://scripts/chip_lab.gd")
var chip_lab: CanvasLayer
var chip_rng := RandomNumberGenerator.new()
## Tests: fixed bring-up rolls (-1 = random).
var chip_roll_override := -1.0
var chip_roll2_override := -1.0

func open_chip_lab(tab: String = "") -> void:
    if not is_instance_valid(chip_lab):
        chip_lab = CHIP_LAB.new()
        add_child(chip_lab)
        chip_lab.call("setup", self)
    chip_lab.call("open", tab)

func chip_state() -> Dictionary:
    return player.get("chip_lab", {}) as Dictionary

func chip_lab_open() -> bool:
    return not chip_state().is_empty()

func chip_requirements() -> Dictionary:
    var value := float(val_company(-1).get("mcap", 0.0))
    var cash := float(player.get("cash", 0.0))
    var lines: Array = [
        [value >= CHIPS.NEED_VALUE, "Company value: %s of %s (foundries only take serious customers)" % [_rgn_money(value), _rgn_money(CHIPS.NEED_VALUE)]],
        [cash >= CHIPS.FOUND_COST, "Cash for a chip lead, design-tool licences and a lab: %s of %s" % [_rgn_money(cash), _rgn_money(CHIPS.FOUND_COST)]],
    ]
    var ok := true
    for l in lines:
        ok = ok and bool(l[0])
    return {"ok": ok, "lines": lines}

func chip_found() -> String:
    if chip_lab_open():
        return "The chip lab is already open."
    var req := chip_requirements()
    if not bool(req["ok"]):
        return "Not yet: " + "; ".join((req["lines"] as Array).filter(func(l: Array) -> bool: return not bool(l[0])).map(func(l: Array) -> String: return String(l[1])))
    player["cash"] = float(player["cash"]) - CHIPS.FOUND_COST
    chip_rng.randomize()
    player["chip_lab"] = {"shipped": 0, "project": {}, "chips": [], "warehouse": {}, "batches": [], "auto_install": true,
        "sold_month": 0, "sold": 0, "earned": 0.0, "days": 0.0, "history": []}
    var text := "%s opens a chip lab: a chip lead hired, design tools licensed. Design your first mining ASIC." % String(player.get("name", "You"))
    _rgn_news(text)
    return text

## The best machine of a cooling on sale now: what a new chip is measured against.
func chip_best_on_sale(cooling: String) -> Dictionary:
    var best: Dictionary = {}
    for raw in AsicCatalog.on_sale(_asic_models(), 2):
        var m: Dictionary = raw
        var c := "hydro" if String(m["cooling"]) != "air" else "air"
        if c == cooling and (best.is_empty() or float(m["jth"]) < float(best["jth"])):
            best = m
    if best.is_empty():
        best = {"name": "today's best", "th": 270.0, "jth": 13.5}
    return best

func _chip_model_from(spec: Dictionary, cooling: String, name: String, id: String) -> Dictionary:
    return {"id": id, "name": name, "maker": String(player.get("name", "You")), "cooling": cooling, "th": float(spec["th"]),
        "kw": float(spec["kw"]), "jth": float(spec["jth"]), "projected": false, "custom": true}

func _chip_next_name(cooling: String) -> String:
    var n := int(chip_state().get("shipped", 0)) + (chip_state().get("chips", []) as Array).size() + 1
    if not (chip_state().get("project", {}) as Dictionary).is_empty():
        n = int((chip_state()["project"] as Dictionary).get("number", n))
    var tag := LOGO.initials(String(player.get("name", "HR")))
    if tag.length() < 2:
        tag = String(player.get("name", "HR")).replace(" ", "").substr(0, 2).to_upper()
    return "%s-%d %s" % [tag, n, "Hydro" if cooling == "hydro" else "Air"]

## Everything the design screen shows for a set of choices.
func chip_preview(node_id: String, focus_id: String, team_id: String, verify_id: String, cooling: String) -> Dictionary:
    var best := chip_best_on_sale(cooling)
    # v0.232 Breakthroughs improve the design; the R&D building and its lead
    # shorten it and make first silicon likelier to work.
    var spec := RESEARCH.apply(CHIPS.spec(node_id, focus_id, best), research_state())
    var b := CHIPS.budget(node_id, team_id, verify_id)
    var nominal := float(b["design_months"])
    b["design_months"] = nominal / research_design_speed()
    b["months"] = float(b["design_months"]) + CHIPS.FAB_MONTHS
    b["payroll"] = float(CHIPS.TEAMS[team_id]["month_cost"]) * float(b["months"])
    b["total"] = float(b["payroll"]) + float(b["nre"])
    var chance := minf(0.97, CHIPS.success_chance(node_id, team_id, verify_id, int(chip_state().get("shipped", 0))) + RESEARCH.success_bonus(rnd_lab_level(), _research_lead_skill()))
    var model := _chip_model_from(spec, cooling, _chip_next_name(cooling), "preview")
    var market := _asic_list_price(model)
    var build := CHIPS.build_cost(market, node_id)
    var q := rgn_asic_quote(model)
    var need := int(CHIPS.node(node_id).get("needs_shipped", 0))
    return {"spec": spec, "best": best, "budget": b, "nominal_months": nominal, "chance": chance, "risk": CHIPS.risk_label(chance), "market_unit": market,
        "build_unit": build, "vs_best": 1.0 - float(spec["jth"]) / maxf(0.01, float(best["jth"])), "name": String(model["name"]),
        "profit_day": float(q["now"]["profit"]), "locked": int(chip_state().get("shipped", 0)) < need,
        "lock_text": "Ship %d chip first: foundries sell leading-edge capacity only to proven teams." % need if need > 0 else ""}

func chip_start(node_id: String, focus_id: String, team_id: String, verify_id: String, cooling: String, chip_name: String = "") -> String:
    if not chip_lab_open():
        return "Open the chip lab first."
    var lab := chip_state()
    if not (lab["project"] as Dictionary).is_empty():
        return "Your team is already on %s." % String(lab["project"]["name"])
    if chip_name.strip_edges() != "":
        var bad := _chip_name_problem(chip_name)
        if bad != "":
            return bad
    var pv := chip_preview(node_id, focus_id, team_id, verify_id, cooling)
    if chip_name.strip_edges() != "":
        pv["name"] = chip_name.strip_edges()
    if bool(pv["locked"]):
        return "LOCKED: " + String(pv["lock_text"])
    var b: Dictionary = pv["budget"]
    var need := float(b["total"]) * 0.25
    if float(player.get("cash", 0.0)) < need:
        return "Starting needs about a quarter of the budget in cash (%s); you have %s." % [_rgn_money(need), _rgn_money(float(player.get("cash", 0.0)))]
    lab["project"] = {"name": String(pv["name"]), "number": int(lab.get("shipped", 0)) + (lab["chips"] as Array).size() + 1,
        "node": node_id, "focus": focus_id, "team": team_id, "verify": verify_id, "cooling": cooling, "spec": pv["spec"],
        "best_name": String((pv["best"] as Dictionary).get("name", "")), "stage": "design", "progress": 0.0,
        "design_days": float(pv["nominal_months"]) * 30.0, "fab_days": 0.0, "chance": float(pv["chance"]), "result": "",
        "spent": 0.0, "respins": 0, "custom_name": chip_name.strip_edges() != ""}
    var text := "%s: chip project %s begins on %s with a %s team. First silicon in about %.0f months." % [String(player.get("name", "You")), String(pv["name"]), String(CHIPS.node(node_id)["name"]), String(CHIPS.TEAMS[team_id]["name"]).to_lower(), float(b["months"])]
    _rgn_news(text)
    return text

func chip_project() -> Dictionary:
    return chip_state().get("project", {}) as Dictionary

## Pay for the mask set and send the design to the foundry.
func chip_tapeout() -> String:
    var p := chip_project()
    if p.is_empty() or String(p["stage"]) != "tapeout":
        return "Nothing is ready to tape out."
    var nre := float(CHIPS.node(String(p["node"]))["nre"])
    if float(player.get("cash", 0.0)) < nre:
        return "The mask set costs %s; you have %s. The team waits (and is still paid)." % [_rgn_money(nre), _rgn_money(float(player.get("cash", 0.0)))]
    player["cash"] = float(player["cash"]) - nre
    p["spent"] = float(p["spent"]) + nre
    p["stage"] = "fab"
    p["fab_days"] = CHIPS.FAB_MONTHS * 30.0
    var text := "TAPE-OUT: %s goes to the foundry (%s mask set). First wafers in about %d months." % [String(p["name"]), _rgn_money(nre), int(CHIPS.FAB_MONTHS)]
    _rgn_news(text)
    return text

## After a failed bring-up: "ship" (as is, minor only), "metal", "full" or "shelve".
func chip_choose(option: String) -> String:
    var p := chip_project()
    if p.is_empty() or String(p["stage"]) != "bringup":
        return "No first-silicon decision waiting."
    var nre := float(CHIPS.node(String(p["node"]))["nre"])
    match option:
        "ship":
            if String(p["result"]) != "minor":
                return "A chip with a major bug can't ship."
            var spec: Dictionary = (p["spec"] as Dictionary).duplicate()
            spec["jth"] = snappedf(float(spec["jth"]) * CHIPS.SHIP_AS_IS_JTH, 0.01)
            spec["kw"] = snappedf(float(spec["th"]) * float(spec["jth"]) / 1000.0, 0.001)
            p["spec"] = spec
            return _chip_ship("%s ships as is, running %.0f%% less efficiently than designed." % [String(p["name"]), (CHIPS.SHIP_AS_IS_JTH - 1.0) * 100.0])
        "metal", "full":
            var r: Dictionary = CHIPS.METAL_RESPIN if option == "metal" else CHIPS.FULL_RESPIN
            if option == "metal" and String(p["result"]) != "minor":
                return "A major bug needs a full respin."
            var cost := nre * float(r["nre"])
            if float(player.get("cash", 0.0)) < cost:
                return "The respin costs %s; you have %s." % [_rgn_money(cost), _rgn_money(float(player.get("cash", 0.0)))]
            player["cash"] = float(player["cash"]) - cost
            p["spent"] = float(p["spent"]) + cost
            p["stage"] = "fab"
            p["fab_days"] = float(r["months"]) * 30.0
            p["chance"] = minf(0.97, float(p["chance"]) + float(r["success"]))
            p["respins"] = int(p["respins"]) + 1
            var text := "%s: %s respin under way (%s, about %d months)." % [String(p["name"]), "metal-layer" if option == "metal" else "full", _rgn_money(cost), int(r["months"])]
            _rgn_news(text)
            return text
        "shelve":
            chip_state()["project"] = {}
            var text2 := "%s is shelved. The team moves on to the next design." % String(p["name"])
            _rgn_news(text2)
            return text2
    return "Unknown choice."

func _chip_ship(text: String) -> String:
    var lab := chip_state()
    var p := chip_project()
    var id := "chip_%d_%s" % [int(p["number"]), String(p["cooling"])]
    var model := _chip_model_from(p["spec"], String(p["cooling"]), String(p["name"]), id)
    model["node"] = String(p["node"])
    model["reference"] = true
    model["die"] = "die_%d" % int(p["number"])
    (lab["chips"] as Array).append(model)
    if not lab.has("dies"):
        lab["dies"] = []
    (lab["dies"] as Array).append({"id": "die_%d" % int(p["number"]), "name": String(p["name"]) if bool(p.get("custom_name", false)) else String(p["name"]).get_slice(" ", 0) + " chip", "node": String(p["node"]),
        "cooling": String(p["cooling"]), "th": float(model["th"]), "kw": float(model["kw"]), "jth": float(model["jth"])})
    if maker_launched():
        maker_listing(id)
    lab["shipped"] = int(lab.get("shipped", 0)) + 1
    (lab["history"] as Array).append({"name": String(p["name"]), "spent": float(p["spent"]), "respins": int(p["respins"]), "jth": float(model["jth"])})
    lab["project"] = {}
    var full := "FIRST SILICON WORKS: %s. %s: %.0f TH/s at %.2f J/TH a machine. Order production in the chip lab (F9)." % [text, String(model["name"]), float(model["th"]), float(model["jth"])]
    _rgn_news(full)
    _clock_alert(full, "toast")
    return full

func chip_models() -> Array:
    return chip_state().get("chips", []) as Array

func chip_model(id: String) -> Dictionary:
    for m in chip_models():
        if String((m as Dictionary)["id"]) == id:
            return m
    return {}

func chip_unit_cost(id: String) -> float:
    var m := chip_model(id)
    if m.is_empty():
        return 0.0
    if m.has("die_cost"):
        return float(m["die_cost"]) * float(m.get("cost_mult", 1.0)) + float(m.get("parts", 0.0))
    return CHIPS.build_cost(_asic_list_price(m), String(m.get("node", "5nm")))

func chip_market_price(id: String) -> float:
    var m := chip_model(id)
    return _asic_list_price(m) if not m.is_empty() else 0.0

func chip_order(id: String, count: int) -> String:
    var m := chip_model(id)
    if m.is_empty():
        return "No such chip."
    var cost := chip_unit_cost(id) * float(count)
    if float(player.get("cash", 0.0)) < cost:
        return "%d miners cost %s to build; you have %s." % [count, _rgn_money(cost), _rgn_money(float(player.get("cash", 0.0)))]
    player["cash"] = float(player["cash"]) - cost
    (chip_state()["batches"] as Array).append({"id": id, "count": count, "days": CHIPS.BATCH_DAYS})
    return "Production order: %d %s miners for %s (%s each, vs %s to buy). Ready in about %d days." % [count, String(m["name"]), _rgn_money(cost), _rgn_money(chip_unit_cost(id)), _rgn_money(chip_market_price(id)), int(CHIPS.BATCH_DAYS)]

func chip_warehouse(id: String) -> int:
    return int((chip_state().get("warehouse", {}) as Dictionary).get(id, 0))

func chip_install(id: String, count: int = -1) -> String:
    var m := chip_model(id)
    var have := chip_warehouse(id)
    if m.is_empty() or have <= 0:
        return "None of those in the warehouse."
    if String(m["cooling"]) != "air" and int(player.get("cooling_level", 0)) < 2:
        return "%s is hydro-cooled: it needs the top cooling level to run. Sell them, or upgrade cooling." % String(m["name"])
    var want := have if count < 0 else mini(count, have)
    var fit := mini(want, rgn_miner_room())
    if fit <= 0:
        return "No room: build more slots or power first (%d waiting in the warehouse)." % have
    _asic_begin_intake(m)
    player["machines"] = int(player.get("machines", 0)) + fit
    _asic_end_intake()
    chip_state()["warehouse"][id] = have - fit
    _refresh_ui()
    return "Installed %d %s miners%s." % [fit, String(m["name"]), (" (%d still in the warehouse: no more room)" % (have - fit)) if have - fit > 0 else ""]

## Sell from the warehouse to other miners (the market takes about 2,000 a month).
func chip_sell(id: String, count: int) -> String:
    var m := chip_model(id)
    var have := chip_warehouse(id)
    if m.is_empty() or have <= 0:
        return "None of those in the warehouse."
    var room := CHIPS.SELL_CAP_MONTH - int(chip_state().get("sold_month", 0))
    var n := mini(mini(count, have), room)
    if n <= 0:
        return "Buyers have taken all they want this month (%d). Try again next month." % CHIPS.SELL_CAP_MONTH
    var price := chip_market_price(id) * CHIPS.SELL_SHARE
    var total := price * float(n)
    player["cash"] = float(player.get("cash", 0.0)) + total
    chip_state()["warehouse"][id] = have - n
    chip_state()["sold_month"] = int(chip_state().get("sold_month", 0)) + n
    chip_state()["sold"] = int(chip_state().get("sold", 0)) + n
    chip_state()["earned"] = float(chip_state().get("earned", 0.0)) + total - chip_unit_cost(id) * float(n)
    var buyer := String(rivals[randi() % rivals.size()].get("name", "a rival")) if not rivals.is_empty() else "other miners"
    _rgn_news("%s buys %d %s miners from %s." % [buyer, n, String(m["name"]), String(player.get("name", "you"))])
    return "Sold %d %s miners for %s (%s each); %s was the biggest buyer." % [n, String(m["name"]), _rgn_money(total), _rgn_money(price), buyer]

func chip_value() -> float:
    var t := 0.0
    for m in chip_models():
        t += float(chip_warehouse(String((m as Dictionary)["id"]))) * chip_market_price(String((m as Dictionary)["id"])) * 0.7
    for b in chip_state().get("batches", []):
        t += float((b as Dictionary)["count"]) * chip_market_price(String((b as Dictionary)["id"])) * 0.7
    return t

## Time passes for the lab: payroll, design progress, the fab, deliveries.
func _chip_advance(days: float) -> void:
    var lab := chip_state()
    if lab.is_empty() or days <= 0.0:
        return
    lab["days"] = float(lab.get("days", 0.0)) + days
    while float(lab["days"]) >= 30.0:
        lab["days"] = float(lab["days"]) - 30.0
        lab["sold_month"] = 0
        _maker_month()
    var p := chip_project()
    if not p.is_empty():
        var pay := float(CHIPS.TEAMS[String(p["team"])]["month_cost"]) * days / 30.0
        player["cash"] = float(player.get("cash", 0.0)) - pay
        p["spent"] = float(p["spent"]) + pay
        career_state()["year_profit"] = float(career_state()["year_profit"]) - pay
        match String(p["stage"]):
            "design":
                var before := CHIPS.phase_at(float(p["progress"]))
                p["progress"] = minf(1.0, float(p["progress"]) + days * research_design_speed() / maxf(1.0, float(p["design_days"])))
                var after := CHIPS.phase_at(float(p["progress"]))
                if String(after["id"]) != String(before["id"]):
                    if String(after["id"]) == "tapeout":
                        p["stage"] = "tapeout"
                        var t := "%s is ready to tape out. Pay for the mask set (%s) in the chip lab (F9)." % [String(p["name"]), _rgn_money(float(CHIPS.node(String(p["node"]))["nre"]))]
                        _rgn_news(t)
                        _clock_alert(t, "toast")
                    else:
                        _rgn_news("%s: %s done, %s begins." % [String(p["name"]), String(before["name"]), String(after["name"]).to_lower()])
            "fab":
                p["fab_days"] = float(p["fab_days"]) - days
                if float(p["fab_days"]) <= 0.0:
                    var roll := chip_roll_override if chip_roll_override >= 0.0 else chip_rng.randf()
                    var roll2 := chip_roll2_override if chip_roll2_override >= 0.0 else chip_rng.randf()
                    var result := CHIPS.bring_up(float(p["chance"]), roll, roll2)
                    p["result"] = result
                    if result == "pass":
                        _chip_ship("%s passes bring-up on the first try" % String(p["name"]) if int(p["respins"]) == 0 else "%s works after the respin" % String(p["name"]))
                    else:
                        p["stage"] = "bringup"
                        var t2 := ("BRING-UP: %s has a minor bug: it hashes, but %.0f%% less efficiently. Ship it as is, or pay for a metal-layer respin (F9)." % [String(p["name"]), (CHIPS.SHIP_AS_IS_JTH - 1.0) * 100.0]) if result == "minor" else ("BRING-UP: %s has a major bug: the chip doesn't hash. A full respin is needed, or shelve it (F9)." % String(p["name"]))
                        _rgn_news(t2)
                        _clock_alert(t2, "toast")
    _machine_advance(days)
    var batches: Array = lab["batches"]
    for b in batches.duplicate():
        b["days"] = float(b["days"]) - days
        if float(b["days"]) <= 0.0:
            batches.erase(b)
            var wh: Dictionary = lab["warehouse"]
            wh[String(b["id"])] = int(wh.get(String(b["id"]), 0)) + int(b["count"])
            var m := chip_model(String(b["id"]))
            var msg := "Production batch ready: %d %s miners." % [int(b["count"]), String(m.get("name", "?"))]
            if bool(lab.get("auto_install", true)):
                msg += " " + chip_install(String(b["id"]))
            _rgn_news(msg)

func _v226_after_settle(days: float) -> void:
    if player.is_empty() or days <= 0.0:
        return
    var st := pool_state()
    if not st.is_empty():
        st["days"] = float(st.get("days", 0.0)) + days
        while float(st["days"]) >= 30.0:
            st["days"] = float(st["days"]) - 30.0
            _pool_month()
    _chip_advance(days)
    _pm_advance(days)
    # Tell the player once when each business becomes possible.
    if not pool_open() and not bool(player.get("hint_pool", false)) and bool(pool_requirements()["ok"]):
        player["hint_pool"] = true
        _clock_alert("NEW: you can now run your own MINING POOL. Other miners pay you a fee to mine with you. Press F8 (or MENU > MINING POOL).", "toast")
    if not chip_lab_open() and not bool(player.get("hint_chip", false)) and bool(chip_requirements()["ok"]):
        player["hint_chip"] = true
        _clock_alert("NEW: your company is big enough to DESIGN ITS OWN MINING CHIP. Press F9 (or MENU > CHIP LAB).", "toast")


# --- v0.226 the mining pool market -------------------------------------------
# Eight rival pools with their own payout schemes, fees and incentives. Market
# share follows where hashrate actually goes: each pool keeps a loyal base,
# the shopping miners drift toward the most appealing pools every month, and
# every company's fleet (yours and each rival's) points at one pool.

const PMARKET = preload("res://systems/pool_market.gd")
var pm_rng := RandomNumberGenerator.new()
## Tests: no random market events, and a fixed PPLNS luck (-1 = random).
var pm_events_off := false
var pm_luck_override := -1.0

func pm_state() -> Dictionary:
    if player.is_empty():
        return {}
    if not player.has("pool_market"):
        var pools := {}
        for p in PMARKET.POOLS:
            pools[String(p["id"])] = {"fee": float(p["fee"]), "rep": float(p["rep"]), "shop_th": 0.0, "hist": [], "th": 0.0, "promo": 0}
        player["pool_market"] = {"pools": pools, "joined": PMARKET.DEFAULT, "joined_day": 0.0, "days": 0.0, "luck": 1.0,
            "news": [], "moves": [], "base_sum": 0.0, "months": 0}
        var st: Dictionary = player["pool_market"]
        pm_rng.seed = hash(String(player.get("name", "")) + "pools")
        # Rival fleets start where their size says: the big ones on the big pools.
        for i in range(rivals.size()):
            var r: Dictionary = rivals[i]
            if not r.has("pool"):
                r["pool"] = String(PMARKET.POOLS[i % 4]["id"])
        var total := 0.0
        for id in pools:
            total += _pm_appeal(String(id))
        st["base_sum"] = total
        var shop := network_hashrate_th * POOL.ADDRESSABLE
        for id in pools:
            (pools[id] as Dictionary)["shop_th"] = shop * _pm_appeal(String(id)) / total
        _pm_tally()
        for id in pools:
            (pools[id] as Dictionary)["hist"] = [float((pools[id] as Dictionary)["th"]) / maxf(1.0, network_hashrate_th)]
    return player["pool_market"] as Dictionary

func pm_info(id: String) -> Dictionary:
    return PMARKET.info(id)

func _pm_appeal(id: String) -> float:
    var info := PMARKET.info(id)
    var p: Dictionary = (player["pool_market"]["pools"] as Dictionary)[id]
    var size := float(p.get("th", 0.0))
    if size <= 0.0:
        size = network_hashrate_th * float(info["base"])
    var a := POOL.appeal(String(info["scheme"]), float(p["fee"]), String(info["tier"]), float(p["rep"]), size)
    var inc: Dictionary = info["incentive"]
    if String(inc["kind"]) == "bonus":
        a *= 1.0 + float(inc["amount"]) * 0.12
    elif String(inc["kind"]) == "loyalty":
        a *= 1.04
    elif String(inc["kind"]) == "promo" or int(p.get("promo", 0)) > 0:
        a *= 1.06
    return a

## The rival pools' combined pull, scaled so today's market is the
## incumbent strength the pool rules were tuned on.
func _pm_rival_pull() -> float:
    var st := pm_state()
    if st.is_empty() or float(st["base_sum"]) <= 0.0:
        return POOL.INCUMBENTS
    var total := 0.0
    for id in st["pools"]:
        total += _pm_appeal(String(id))
    return POOL.INCUMBENTS * total / float(st["base_sum"])

func pool_target_th(app: float, war: float = 1.0) -> float:
    return network_hashrate_th * POOL.ADDRESSABLE * app / (app + _pm_rival_pull() * war)

func _pm_rival_th(idx: int) -> float:
    var th := 0.0
    for raw in (rivals[idx] as Dictionary).get("asic_lots", []):
        th += float((raw as Dictionary)["count"]) * float((raw as Dictionary)["th"])
    return th

func _pm_own_pool_th() -> float:
    var st := pool_state()
    return float(st.get("member_th", 0.0)) + pool_own_th() if not st.is_empty() else 0.0

## Each pool's hashrate: its loyal base, the shopping miners it holds, and
## the company fleets pointed at it.
func _pm_tally() -> void:
    var st: Dictionary = player["pool_market"]
    var pools: Dictionary = st["pools"]
    var net := network_hashrate_th
    var fleets := {}
    var fleet_total := 0.0
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        if bool(r.get("merged", false)):
            continue
        var th := _pm_rival_th(i)
        var id := String(r.get("pool", PMARKET.DEFAULT))
        fleets[id] = float(fleets.get(id, 0.0)) + th
        fleet_total += th
    var mine := 0.0 if pool_open() else _hashrate_th()
    var joined := String(st["joined"])
    if not pool_open():
        fleets[joined] = float(fleets.get(joined, 0.0)) + mine
    var shop_total := 0.0
    for id in pools:
        shop_total += float((pools[id] as Dictionary)["shop_th"])
    var locked := maxf(0.0, net * (1.0 - PMARKET.SOLO) - shop_total - fleet_total - mine - _pm_own_pool_th())
    var base_total := 0.0
    for p in PMARKET.POOLS:
        base_total += float(p["base"])
    for p in PMARKET.POOLS:
        var id := String(p["id"])
        var row: Dictionary = pools[id]
        row["th"] = locked * float(p["base"]) / base_total + float(row["shop_th"]) + float(fleets.get(id, 0.0))

func _pm_advance(days: float) -> void:
    var st := pm_state()
    if st.is_empty():
        return
    st["days"] = float(st["days"]) + days
    while float(st["days"]) >= 30.0:
        st["days"] = float(st["days"]) - 30.0
        _pm_month()

func _pm_news(line: String) -> void:
    var st := pm_state()
    var news: Array = st["news"]
    news.push_front(line)
    while news.size() > 10:
        news.pop_back()
    _rgn_news("POOLS: " + line)

func _pm_month() -> void:
    var st := pm_state()
    var pools: Dictionary = st["pools"]
    st["months"] = int(st["months"]) + 1
    # The shopping miners move a third of the way toward where appeal puts them.
    var shop := network_hashrate_th * POOL.ADDRESSABLE
    var own_app := 0.0
    var ps := pool_state()
    if not ps.is_empty():
        own_app = POOL.appeal(String(ps["scheme"]), float(ps["fee"]), String(ps["tier"]), float(ps["rep"]), _pm_own_pool_th())
    var scale := POOL.INCUMBENTS / maxf(0.001, float(st["base_sum"]))
    var pull_total := own_app
    for id in pools:
        pull_total += _pm_appeal(String(id)) * scale
    for id in pools:
        var row: Dictionary = pools[id]
        var target := shop * _pm_appeal(String(id)) * scale / maxf(0.001, pull_total)
        row["shop_th"] = float(row["shop_th"]) + (target - float(row["shop_th"])) * POOL.DRIFT
    if not pm_events_off:
        _pm_events()
        if pm_rng.randf() < 0.35:
            _pm_host_move()
    _pm_rival_moves()
    _pm_tally()
    # PPLNS luck for the month, on the pool your fleet uses.
    var joined := String(st["joined"])
    var info := PMARKET.info(joined)
    st["luck"] = 1.0
    if not pool_open() and String(info.get("scheme", "")) == "pplns":
        var lam := POOL.expected_blocks(float((pools[joined] as Dictionary)["th"]), network_hashrate_th)
        st["luck"] = pm_luck_override if pm_luck_override >= 0.0 else clampf(float(POOL.poisson(lam, pm_rng)) / maxf(0.001, lam), 0.5, 1.6)
    for id in pools:
        var row: Dictionary = pools[id]
        var hist: Array = row["hist"]
        hist.append(float(row["th"]) / maxf(1.0, network_hashrate_th))
        while hist.size() > 13:
            hist.pop_front()
        row["promo"] = maxi(0, int(row.get("promo", 0)) - 1)
        var base := float(PMARKET.info(String(id))["rep"])
        row["rep"] = float(row["rep"]) + clampf(base - float(row["rep"]), -1.0, 1.5)

func _pm_events() -> void:
    var pools: Dictionary = pm_state()["pools"]
    for p in PMARKET.POOLS:
        var id := String(p["id"])
        var row: Dictionary = pools[id]
        var share := float(row["th"]) / maxf(1.0, network_hashrate_th)
        var tier: Dictionary = POOL.tier(String(p["tier"]))
        if pm_rng.randf() < float(tier["ddos"]) * 0.5:
            row["rep"] = maxf(20.0, float(row["rep"]) - 8.0)
            row["shop_th"] = float(row["shop_th"]) * 0.85
            _pm_news("%s went down for a day after a DDoS attack. Miners are pointing their machines elsewhere." % String(p["name"]))
        elif share > 0.30 and pm_rng.randf() < 0.35:
            row["rep"] = maxf(20.0, float(row["rep"]) - 4.0)
            _pm_news("%s now finds %.0f%% of all blocks. Developers warn about centralization, and some miners leave on principle." % [String(p["name"]), share * 100.0])
        else:
            var hist: Array = row["hist"]
            if hist.size() >= 4 and float(hist[hist.size() - 1]) < float(hist[hist.size() - 4]) - 0.008 and pm_rng.randf() < 0.3 and not bool(p.get("fixed", false)):
                var floor_fee := 0.0 if String(p["scheme"]) == "pplns" else 1.2
                if float(row["fee"]) - 0.3 >= floor_fee:
                    row["fee"] = snappedf(float(row["fee"]) - 0.3, 0.1)
                    _pm_news("Losing hashrate, %s cuts its fee to %.1f%%." % [String(p["name"]), float(row["fee"])])
            elif share > 0.2 and pm_rng.randf() < 0.05 and not bool(p.get("fixed", false)):
                row["fee"] = snappedf(float(row["fee"]) + 0.2, 0.1)
                _pm_news("%s raises its fee to %.1f%%, betting its size keeps members." % [String(p["name"]), float(row["fee"])])
            elif pm_rng.randf() < 0.02:
                row["promo"] = 3
                _pm_news("%s launches a promotion: 0.5 points off the fee for new members for three months." % String(p["name"]))

## Shopping hashrate also moves in lumps: a hosting firm takes its clients'
## machines to the pool that pays them best.
func _pm_host_move() -> void:
    var pools: Dictionary = pm_state()["pools"]
    var best := ""
    var best_score := -INF
    for id in pools:
        var sc := _pm_score(String(id)) + pm_rng.randf_range(-0.5, 0.5)
        if sc > best_score:
            best_score = sc
            best = String(id)
    var ids: Array = pools.keys()
    var from := String(ids[pm_rng.randi() % ids.size()])
    if from == best or float((pools[from] as Dictionary)["shop_th"]) <= 0.0:
        return
    var amount := minf(float((pools[from] as Dictionary)["shop_th"]) * 0.5, network_hashrate_th * pm_rng.randf_range(0.003, 0.012))
    (pools[from] as Dictionary)["shop_th"] = float((pools[from] as Dictionary)["shop_th"]) - amount
    (pools[best] as Dictionary)["shop_th"] = float((pools[best] as Dictionary)["shop_th"]) + amount
    _pm_news("%s moves %s of client machines from %s to %s." % [String(PMARKET.HOSTS[pm_rng.randi() % PMARKET.HOSTS.size()]), hr_text(amount),
        String(PMARKET.info(from)["name"]), String(PMARKET.info(best)["name"])])

## Rival companies weigh their pool's pay and steadiness, and some move.
func _pm_rival_moves() -> void:
    var pools: Dictionary = pm_state()["pools"]
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        if bool(r.get("merged", false)) or (not pm_events_off and pm_rng.randf() > 0.15):
            continue
        var cur := String(r.get("pool", PMARKET.DEFAULT))
        var best := cur
        var best_score := _pm_score(cur)
        for id in pools:
            var sc := _pm_score(String(id))
            if sc > best_score + 0.4:
                best = String(id)
                best_score = sc
        if best != cur:
            r["pool"] = best
            _pm_news("%s moves its fleet (%s) from %s to %s." % [String(r["name"]), hr_text(_pm_rival_th(i)), String(PMARKET.info(cur)["name"]), String(PMARKET.info(best)["name"])])

## A big fleet's view of a pool: net pay in points, steadier pay worth a bit.
func _pm_score(id: String) -> float:
    var info := PMARKET.info(id)
    var row: Dictionary = (pm_state()["pools"] as Dictionary)[id]
    var inc: Dictionary = info["incentive"]
    var pay := 100.0 - float(row["fee"]) + (float(inc["amount"]) if String(inc["kind"]) == "bonus" else 0.0)
    if String(inc["kind"]) == "loyalty":
        pay += float(inc["amount"]) * 0.5
    var steady := 0.0 if String(info["scheme"]) == "pplns" else 0.6
    return pay + steady + (float(row["rep"]) - 70.0) * 0.03

## What your fleet pays and earns in a pool, right now (or if you joined today).
func pm_terms(id: String, as_new: bool = false) -> Dictionary:
    var st := pm_state()
    var info := PMARKET.info(id)
    var row: Dictionary = (st["pools"] as Dictionary)[id]
    var days := 0.0 if as_new or String(st["joined"]) != id else elapsed_campaign_days - float(st["joined_day"])
    var promo := 1.0 if int(row.get("promo", 0)) > 0 and (as_new or days < 90.0) else 0.0
    var e := PMARKET.effective(float(row["fee"]), info["incentive"], days, promo)
    var luck := float(st["luck"]) if not as_new and String(st["joined"]) == id else 1.0
    e["mult"] = PMARKET.revenue_mult(float(e["fee"]), float(e["bonus"])) * luck
    e["luck"] = luck
    e["day_usd"] = _pm_base_btc_day() * btc_price * float(e["mult"]) / luck
    return e

func _pm_base_btc_day() -> float:
    return super._btc_per_day()

## Your fleet's earnings follow the pool it mines in. Your own pool keeps
## the fee in house, and the books are on the pool desk.
func pm_revenue_mult() -> float:
    if player.is_empty() or not player.has("pool_market") or pool_open():
        return 1.0
    return float(pm_terms(String(player["pool_market"]["joined"]))["mult"])

func _btc_per_day() -> float:
    return super._btc_per_day() * pm_revenue_mult()

func pm_join(id: String) -> String:
    var st := pm_state()
    if pool_open():
        return "Your fleet mines in your own pool, %s." % String(pool_state()["name"])
    var info := PMARKET.info(id)
    if info.is_empty():
        return "No such pool."
    if String(st["joined"]) == id:
        return "Your fleet already mines in %s." % String(info["name"])
    var old := String(PMARKET.info(String(st["joined"]))["name"])
    st["joined"] = id
    st["joined_day"] = elapsed_campaign_days
    st["luck"] = 1.0
    _pm_tally()
    var t := pm_terms(id)
    return "Your fleet now mines in %s (was %s): %s payouts, you pay %.1f%%%s." % [String(info["name"]), old,
        String(POOL.scheme(String(info["scheme"]))["name"]), float(t["fee"]),
        ", plus %.1f%% bonus" % float(t["bonus"]) if float(t["bonus"]) > 0.0 else ""]

## The market, biggest first: every pool, yours, and solo miners.
func pm_rows() -> Array:
    var st := pm_state()
    if st.is_empty():
        return []
    _pm_tally()
    var net := maxf(1.0, network_hashrate_th)
    var out: Array = []
    for p in PMARKET.POOLS:
        var id := String(p["id"])
        var row: Dictionary = (st["pools"] as Dictionary)[id]
        var hist: Array = row["hist"]
        var share := float(row["th"]) / net
        var then := float(hist[maxi(0, hist.size() - 4)]) if not hist.is_empty() else share
        var fleets: Array = []
        for r in rivals:
            if not bool((r as Dictionary).get("merged", false)) and String((r as Dictionary).get("pool", "")) == id:
                fleets.append(String((r as Dictionary)["name"]))
        out.append({"id": id, "name": String(p["name"]), "scheme": String(p["scheme"]), "fee": float(row["fee"]), "tier": String(p["tier"]),
            "rep": float(row["rep"]), "th": float(row["th"]), "share": share, "delta": (share - then) * 100.0, "color": p["color"],
            "incentive": PMARKET.incentive_text(p["incentive"]) + (" + promo: 0.5 pts off for new members" if int(row.get("promo", 0)) > 0 else ""),
            "pitch": String(p["pitch"]), "fleets": fleets, "mine": not pool_open() and String(st["joined"]) == id, "yours": false})
    if pool_open():
        var ps := pool_state()
        var th := _pm_own_pool_th()
        out.append({"id": "yours", "name": String(ps["name"]) + " (yours)", "scheme": String(ps["scheme"]), "fee": float(ps["fee"]), "tier": String(ps["tier"]),
            "rep": float(ps["rep"]), "th": th, "share": th / net, "delta": 0.0, "color": Color("ffd84a"), "incentive": "your pool",
            "pitch": "Your own pool: your fleet mines here and members pay you the fee.", "fleets": [], "mine": true, "yours": true})
    out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["th"]) > float(b["th"]))
    var pooled := 0.0
    for r in out:
        pooled += float(r["th"])
    out.append({"id": "solo", "name": "Solo & tiny pools", "scheme": "", "fee": 0.0, "tier": "", "rep": 0.0, "th": maxf(0.0, net - pooled),
        "share": maxf(0.0, net - pooled) / net, "delta": 0.0, "color": Color("5a636c"), "incentive": "", "pitch": "", "fleets": [], "mine": false, "yours": false})
    return out

func pm_joined_name() -> String:
    if pool_open():
        return String(pool_state()["name"])
    return String(PMARKET.info(String(pm_state().get("joined", PMARKET.DEFAULT)))["name"])

func _shop_pool_entries() -> Array:
    var out: Array = []
    if pm_state().is_empty():
        return out
    for r in pm_rows():
        var id := String(r["id"])
        if id == "solo":
            continue
        var specs: Array = [
            ["Payouts", String(POOL.scheme(String(r["scheme"]))["name"])],
            ["Fee", "%.1f%%" % float(r["fee"])],
            ["Incentive", String(r["incentive"])],
            ["Servers", String(POOL.tier(String(r["tier"]))["name"])],
            ["Hashrate", hr_text(float(r["th"]))],
            ["Market share", "%.1f%%  %s (3 months)" % [float(r["share"]) * 100.0, PMARKET.trend_text(float(r["delta"]))]],
            ["Blocks a month", "about %.0f" % (float(r["share"]) * POOL.BLOCKS_PER_MONTH)],
            ["Reputation", "%d / 100" % int(r["rep"])],
        ]
        var actions: Array = []
        var desc := String(r["pitch"])
        var lock := ""
        if not bool(r["yours"]):
            var t := pm_terms(id, not bool(r["mine"]))
            specs.append(["Your fleet would earn", "%s a day  (%+.1f%% vs a 2%% fee)" % [_v193_short(float(t["day_usd"])), (float(t["mult"]) / float(t["luck"]) - 1.0) * 100.0]])
            if not (r["fleets"] as Array).is_empty():
                specs.append(["Company fleets here", ", ".join(r["fleets"])])
            if bool(r["mine"]):
                actions.append({"label": "YOUR FLEET MINES HERE", "op": "pool_join", "arg": 0, "enabled": false})
            else:
                actions.append({"label": "MOVE MY FLEET HERE", "op": "pool_join", "arg": 0, "enabled": not pool_open()})
                if pool_open():
                    lock = "Your fleet mines in your own pool."
            desc += " " + String(POOL.scheme(String(r["scheme"]))["blurb"])
        actions.append({"label": "MARKET SHARE", "op": "open_pool_market", "arg": 0, "enabled": true})
        out.append({"key": "pool:%s" % id, "kind": "pool", "id": id, "cat": "POOLS", "name": String(r["name"]), "price": 0.0,
            "art": "pool", "color": r["color"], "share": float(r["share"]), "fee": float(r["fee"]),
            "tag": "%s  •  %.1f%% fee  •  %.1f%% of hashrate" % [String(POOL.scheme(String(r["scheme"]))["name"]), float(r["fee"]), float(r["share"]) * 100.0],
            "specs": specs, "desc": desc, "lock": lock, "needs": "", "next": "",
            "owned": "Your fleet mines here." if bool(r["mine"]) else ("" if not bool(r["yours"]) else "Your pool."), "owned_count": 1 if bool(r["mine"]) else 0, "actions": actions})
    return out


# --- v0.227 your miner brand ---------------------------------------------------
# Sell the machines your chips power to the rest of the network. Each month
# the world's miners buy about 2.5% of the installed fleet again; air and
# hydro buyers compare every maker's best machine on value, trust, warranty
# and delivery time. Your share, backlog, warranty claims and trust follow.

const MAKER = preload("res://systems/miner_maker.gd")
## Tests: no bad batches or random buyers.
var maker_events_off := false

func maker_state() -> Dictionary:
    return chip_state().get("brand", {}) as Dictionary

func maker_launched() -> bool:
    return not maker_state().is_empty()

func maker_brand_name() -> String:
    return String(player.get("name", "Your company"))

func maker_launch() -> String:
    if not chip_lab_open() or chip_models().is_empty():
        return "Ship a chip first: you need a machine to sell."
    if maker_launched():
        return "Your miner brand is already selling."
    if float(player.get("cash", 0.0)) < MAKER.LAUNCH_COST:
        return "Launching a brand (sales team, test lab, warranty depot) costs %s; you have %s." % [_rgn_money(MAKER.LAUNCH_COST), _rgn_money(float(player.get("cash", 0.0)))]
    player["cash"] = float(player["cash"]) - MAKER.LAUNCH_COST
    chip_state()["brand"] = {"trust": MAKER.START_TRUST, "listings": {}, "history": [], "news": [], "months": 0, "earned": 0.0,
        "revenue": 0.0, "units": 0, "customers": {}, "last": {}}
    for m in chip_models():
        maker_listing(String((m as Dictionary)["id"]))
    var t := "%s launches its own line of mining machines. Buyers will judge it on price, efficiency, warranty and whether it ships on time." % maker_brand_name()
    _rgn_news(t)
    return t

## A model's sales settings, made on first use with the recommended values.
func maker_listing(id: String) -> Dictionary:
    var b := maker_state()
    if b.is_empty():
        return {}
    var ls: Dictionary = b["listings"]
    if not ls.has(id):
        ls[id] = {"active": true, "price": 0.95, "warranty": "12", "capacity": 3000, "backlog": 0.0, "field": [], "last": {}, "peak_share": 0.0, "warned": false}
    return ls[id]

func maker_set(id: String, key: String, v: Variant) -> String:
    var l := maker_listing(id)
    if l.is_empty():
        return "Launch your brand first."
    match key:
        "price":
            l["price"] = clampf(snappedf(float(v), 0.01), MAKER.PRICE_MIN, MAKER.PRICE_MAX)
            return "Price set to %s (%d%% of what a machine this good usually sells for)." % [_rgn_money(maker_price(id)), int(round(float(l["price"]) * 100.0))]
        "warranty":
            l["warranty"] = String(v)
            return "Warranty set to %s." % String(MAKER.warranty(String(v))["name"])
        "capacity":
            l["capacity"] = int(v)
            return "Production capacity set to %d machines a month (%s a month to reserve the lines)." % [int(v), _rgn_money(float(v) * MAKER.CAPACITY_FEE)]
        "active":
            l["active"] = bool(v)
            return ("%s is on sale." if bool(v) else "%s is off sale; open orders still ship.") % String(chip_model(id).get("name", "?"))
    return ""

func maker_price(id: String) -> float:
    return chip_market_price(id) * float(maker_listing(id).get("price", 1.0))

func _maker_usd_th_day() -> float:
    return 144.0 * (block_subsidy_btc + average_fees_btc) * btc_price / maxf(1.0, network_hashrate_th)

func _maker_lead(l: Dictionary) -> float:
    return 1.0 + float(l.get("backlog", 0.0)) / maxf(1.0, float(l.get("capacity", 1000)))

## Every offer in a market: each maker's best machine, then your models.
## over: {id: {price, warranty, capacity}} to preview settings.
func maker_offers(seg: String, over: Dictionary = {}) -> Array:
    var hp := _maker_usd_th_day()
    var best := {}
    for raw in AsicCatalog.on_sale(_asic_models(), 2):
        var m: Dictionary = raw
        if MAKER.segment(String(m["cooling"])) != seg or bool(m.get("custom", false)):
            continue
        var v := MAKER.value(float(m["th"]), float(m["kw"]), _asic_list_price(m), hp)
        var mk := String(m.get("maker", "Others"))
        if not best.has(mk) or v > float((best[mk] as Dictionary)["value"]):
            best[mk] = {"maker": mk, "model": String(m["name"]), "value": v, "price": _asic_list_price(m), "jth": float(m["kw"]) * 1000.0 / maxf(1.0, float(m["th"])),
                "trust": float(MAKER.BRAND_TRUST.get(mk, 0.8)), "warranty": 1.0, "lead": 1.0, "mine": false}
    var out: Array = best.values()
    if maker_launched():
        for raw in chip_models():
            var m: Dictionary = raw
            var id := String(m["id"])
            if MAKER.segment(String(m["cooling"])) != seg:
                continue
            var l := maker_listing(id).duplicate()
            if over.has(id):
                l.merge(over[id], true)
            if not bool(l["active"]):
                continue
            var price := chip_market_price(id) * float(l["price"])
            out.append({"maker": maker_brand_name(), "model": String(m["name"]), "id": id, "value": MAKER.value(float(m["th"]), float(m["kw"]), price, hp),
                "price": price, "jth": float(m["jth"]), "trust": float(maker_state()["trust"]), "warranty": float(MAKER.warranty(String(l["warranty"]))["appeal"]) * float(m.get("appeal", 1.0)),
                "lead": _maker_lead(l), "mine": true})
    return MAKER.shares(out)

## What a model would sell with these settings: share, orders, profit a month.
func maker_preview(id: String, over: Dictionary = {}) -> Dictionary:
    var m := chip_model(id)
    if m.is_empty() or not maker_launched():
        return {}
    var l := maker_listing(id).duplicate()
    l.merge(over, true)
    var seg := MAKER.segment(String(m["cooling"]))
    var share := 0.0
    for o in maker_offers(seg, {id: over}):
        if bool(o["mine"]) and String(o["id"]) == id:
            share = float(o["share"])
    var orders := MAKER.demand_units(network_hashrate_th, seg) * share
    var ship := minf(orders, float(l["capacity"]))
    var price := chip_market_price(id) * float(l["price"])
    var cost := chip_unit_cost(id)
    var months := float(MAKER.warranty(String(l["warranty"]))["months"])
    var claims_steady := MAKER.claims(ship * months, MAKER.FIELD_FAIL_YEAR, cost)
    var profit := (price - cost) * ship - float(l["capacity"]) * MAKER.CAPACITY_FEE - claims_steady
    return {"share": share, "orders": orders, "ship": ship, "price": price, "cost": cost, "profit": profit, "short": maxf(0.0, orders - ship),
        "margin": (price - cost) / maxf(1.0, price), "lead": 1.0 + maxf(0.0, orders - ship) / maxf(1.0, float(l["capacity"]))}

func _maker_news(line: String) -> void:
    var b := maker_state()
    var news: Array = b["news"]
    news.push_front(line)
    while news.size() > 10:
        news.pop_back()
    _rgn_news(line)

func _maker_month() -> void:
    var b := maker_state()
    if b.is_empty():
        return
    b["months"] = int(b["months"]) + 1
    var units_by := {}
    var total_units := 0.0
    var cash_in := 0.0
    var month_profit := 0.0
    var mine_units := 0.0
    var trust := float(b["trust"])
    var late := false
    var lines: Array = []
    for seg in MAKER.SEGMENTS:
        var demand := MAKER.demand_units(network_hashrate_th, String(seg))
        total_units += demand
        for o in maker_offers(String(seg)):
            var mk := String(o["maker"]) if not bool(o["mine"]) else "You"
            if not bool(o["mine"]) and not MAKER.BRAND_TRUST.has(mk):
                mk = "Others"
            units_by[mk] = float(units_by.get(mk, 0.0)) + demand * float(o["share"])
            if bool(o["mine"]):
                var id := String(o["id"])
                var l := maker_listing(id)
                var orders := demand * float(o["share"])
                l["backlog"] = float(l["backlog"]) + orders
                var cap := float(l["capacity"])
                var wh: Dictionary = chip_state()["warehouse"]
                var stock := float(wh.get(id, 0))
                var ship := minf(float(l["backlog"]), cap + stock)
                var from_stock := minf(stock, ship)
                var built := ship - from_stock
                wh[id] = int(stock - from_stock)
                l["backlog"] = float(l["backlog"]) - ship
                var cost := chip_unit_cost(id)
                var price := maker_price(id)
                var revenue := ship * price
                var spend := built * cost + cap * MAKER.CAPACITY_FEE
                # Field failures on machines still under warranty.
                var field: Array = l["field"]
                var claims := 0.0
                for f in field:
                    claims += MAKER.claims(float(f["units"]), float(f["fail"]), cost)
                    f["months"] = int(f["months"]) - 1
                l["field"] = field.filter(func(f: Dictionary) -> bool: return int(f["months"]) > 0)
                var fail := MAKER.FIELD_FAIL_YEAR
                if not maker_events_off and ship > 0.0 and chip_rng.randf() < MAKER.bad_batch_chance(float(CHIPS.node(String(chip_model(id).get("node", "5nm")))["yield"])):
                    fail += MAKER.BAD_BATCH_FAIL
                    trust = maxf(0.3, trust - 0.12)
                    _maker_news("BAD BATCH: a run of %s machines is failing in the field. Warranty claims are piling up and buyers are wary." % String(o["model"]))
                if ship > 0.0:
                    (l["field"] as Array).append({"units": ship, "months": int(MAKER.warranty(String(l["warranty"]))["months"]), "fail": fail})
                # A long wait loses orders and trust.
                var lead := _maker_lead(l)
                if lead > 2.0:
                    var cancel := float(l["backlog"]) * MAKER.CANCEL_SHARE
                    l["backlog"] = float(l["backlog"]) - cancel
                    late = true
                    lines.append("%d %s orders cancelled: buyers won't wait %.1f months." % [int(cancel), String(o["model"]), lead])
                var profit := revenue - spend - claims
                cash_in += profit
                month_profit += profit
                mine_units += ship
                if ship > 0.0:
                    _maker_customers(chip_model(id), int(ship), price)
                var share := float(o["share"])
                l["peak_share"] = maxf(float(l["peak_share"]), share)
                if not bool(l["warned"]) and int(b["months"]) > 3 and share < float(l["peak_share"]) * 0.5:
                    l["warned"] = true
                    _maker_news("Buyers are moving on from %s: newer machines beat it on value. Time to design its successor (F9)." % String(o["model"]))
                l["last"] = {"orders": orders, "ship": ship, "revenue": revenue, "profit": profit, "claims": claims, "share": share, "lead": lead}
                b["units"] = int(b["units"]) + int(ship)
                b["revenue"] = float(b["revenue"]) + revenue
    # Trust: on-time months build it, late ones cost it.
    if late:
        trust = maxf(0.3, trust - 0.05)
    elif mine_units > 0.0:
        trust = minf(MAKER.MAX_TRUST, trust + 0.03)
    b["trust"] = trust
    player["cash"] = float(player.get("cash", 0.0)) + cash_in
    b["earned"] = float(b["earned"]) + month_profit
    chip_state()["earned"] = float(chip_state().get("earned", 0.0)) + month_profit
    career_state()["year_profit"] = float(career_state()["year_profit"]) + month_profit
    var shares := {}
    for k in units_by:
        shares[k] = float(units_by[k]) / maxf(1.0, total_units)
    var hist: Array = b["history"]
    hist.append(shares)
    while hist.size() > 12:
        hist.pop_front()
    b["last"] = {"units": mine_units, "profit": month_profit, "share": float(shares.get("You", 0.0)), "market": total_units}
    for l2 in lines:
        _maker_news(String(l2))
    if mine_units > 0.0:
        _rgn_news("%s shipped %s miners last month: %.1f%% of all new machines sold." % [maker_brand_name(), _rgn_group(int(mine_units)), float(shares.get("You", 0.0)) * 100.0])

## Some of every month's machines go to rival companies, into their fleets.
func _maker_customers(model: Dictionary, units: int, price: float) -> void:
    if rivals.is_empty() or maker_events_off:
        return
    var b := maker_state()
    var pool := units / 3
    for k in range(2):
        var idx := chip_rng.randi() % rivals.size()
        var r: Dictionary = rivals[idx]
        if bool(r.get("merged", false)) or int(r.get("acquired_by", -1)) == -2:
            continue
        var afford := int(float(r.get("cash", 0.0)) * 0.25 / maxf(1.0, price))
        var n := mini(pool / 2, afford)
        if n <= 0:
            continue
        r["cash"] = float(r.get("cash", 0.0)) - float(n) * price
        _asic_rival_sync(r)
        _asic_add(r["asic_lots"], model, n)
        r["machines"] = int(r.get("machines", 0)) + n
        var cust: Dictionary = b["customers"]
        cust[String(r["name"])] = int(cust.get(String(r["name"]), 0)) + n
        if n >= 200:
            _maker_news("%s buys %s %s machines for its fleet." % [String(r["name"]), _rgn_group(n), String(model["name"])])

## This month's market, combined: [[maker, share]], biggest first.
func maker_market() -> Array:
    var b := maker_state()
    var hist: Array = b.get("history", [])
    var shares: Dictionary = {}
    if not hist.is_empty():
        shares = hist[hist.size() - 1]
    else:
        var total := 0.0
        for seg in MAKER.SEGMENTS:
            var d := MAKER.demand_units(network_hashrate_th, String(seg))
            total += d
            for o in maker_offers(String(seg)):
                var mk := "You" if bool(o["mine"]) else (String(o["maker"]) if MAKER.BRAND_TRUST.has(String(o["maker"])) else "Others")
                shares[mk] = float(shares.get(mk, 0.0)) + d * float(o["share"])
        for k in shares:
            shares[k] = float(shares[k]) / maxf(1.0, total)
    var out: Array = []
    for k in shares:
        out.append([String(k), float(shares[k])])
    out.sort_custom(func(a: Array, c: Array) -> bool: return float(a[1]) > float(c[1]))
    return out

func maker_value() -> float:
    var b := maker_state()
    if b.is_empty() or int(b["months"]) == 0:
        return 0.0
    return maxf(0.0, float((b["last"] as Dictionary).get("profit", 0.0))) * 18.0

func _shop_maker_entries() -> Array:
    var out: Array = []
    if not maker_launched():
        return out
    for raw in chip_models():
        var m: Dictionary = raw
        var id := String(m["id"])
        var l := maker_listing(id)
        var last: Dictionary = l.get("last", {})
        var pv := maker_preview(id)
        var specs: Array = [
            ["Maker", maker_brand_name() + "  (your brand)"],
            ["Hashrate", "%.0f TH/s" % float(m["th"])],
            ["Efficiency", "%.2f J/TH" % float(m["jth"])],
            ["Power", "%.2f kW" % float(m["kw"])],
            ["Your price", "%s  (%d%% of market)" % [_rgn_money(maker_price(id)), int(round(float(l["price"]) * 100.0))]],
            ["Build cost", _rgn_money(chip_unit_cost(id))],
            ["Warranty", String(MAKER.warranty(String(l["warranty"]))["name"])],
            ["Share of its market", "%.1f%%" % (float(last.get("share", pv.get("share", 0.0))) * 100.0)],
            ["Backlog", "%s machines  (%.1f months)" % [_rgn_group(int(l["backlog"])), _maker_lead(l)]],
            ["Status", "on sale" if bool(l["active"]) else "off sale"],
        ]
        out.append({"key": "brand:%s" % id, "kind": "brand", "id": id, "cat": "MINERS", "name": String(m["name"]), "price": maker_price(id),
            "art": "asic_air" if String(m["cooling"]) == "air" else "asic_hydro", "maker": maker_brand_name().substr(0, 14), "color": Color("64ff8c"),
            "tag": "Your brand  •  %.0f TH/s  •  %.2f J/TH" % [float(m["th"]), float(m["jth"])],
            "specs": specs, "desc": "Your own machine, on sale to every miner on the network. Set its price, warranty and production on the MINER SALES tab of the chip lab (F9).",
            "lock": "", "needs": "", "next": "", "owned": "Your brand", "owned_count": 0,
            "actions": [{"label": "MINER SALES", "op": "open_miner_sales", "arg": 0, "enabled": true}]})
    return out


# --- v0.227 build a machine around your chip ---------------------------------
# A shipped chip is a die. Engineer a machine around it (hashboards, clocks,
# power supply, cooling, firmware), name it, and after about two months of
# engineering and certification it joins your product line.

func machine_dies() -> Array:
    var lab := chip_state()
    if not lab.has("dies"):
        lab["dies"] = []
        for raw in chip_models():
            var m: Dictionary = raw
            if bool(m.get("reference", true)) and not m.has("die_cost"):
                (lab["dies"] as Array).append({"id": "die_" + String(m["id"]), "name": String(m["name"]).get_slice(" ", 0) + " chip", "node": String(m.get("node", "5nm")),
                    "cooling": String(m["cooling"]), "th": float(m["th"]), "kw": float(m["kw"]), "jth": float(m["jth"])})
    return lab["dies"] as Array

func machine_die(id: String) -> Dictionary:
    for d in machine_dies():
        if String((d as Dictionary)["id"]) == id:
            return d
    return {}

## The die's build cost on its own reference board: what every machine
## built from it starts from.
func _machine_die_cost(die: Dictionary) -> float:
    var ref := {"id": "probe", "name": "probe", "th": float(die["th"]), "kw": float(die["kw"]), "jth": float(die["jth"]), "cooling": String(die["cooling"]), "custom": true}
    return CHIPS.build_cost(_asic_list_price(ref), String(die["node"]))

func _machine_model(die: Dictionary, choice: Dictionary, name: String, id: String) -> Dictionary:
    var sp := MAKER.machine_spec(die, choice)
    return {"id": id, "name": name.strip_edges(), "maker": maker_brand_name(), "cooling": String(die["cooling"]), "th": float(sp["th"]), "kw": float(sp["kw"]),
        "jth": float(sp["jth"]), "node": String(die["node"]), "projected": false, "custom": true, "reference": false, "die": String(die["id"]),
        "die_cost": _machine_die_cost(die), "cost_mult": float(sp["cost_mult"]), "parts": float(sp["parts"]), "appeal": float(sp["appeal"]), "config": choice.duplicate()}

func machine_suggest_name(die_id: String) -> String:
    var die := machine_die(die_id)
    var dn := String(die.get("name", "HR"))
    var tag := dn.get_slice("-", 0) if dn.contains("-") else dn.get_slice(" ", 0)
    var n := (chip_state().get("chips", []) as Array).size() + (chip_state().get("machine_projects", []) as Array).size() + 1
    return "%s %d%s" % [tag, n * 10 + 100, " Hydro" if String(die.get("cooling", "air")) != "air" else " Pro"]

## Everything the machine screen shows for a set of choices.
func machine_preview(die_id: String, choice: Dictionary) -> Dictionary:
    var die := machine_die(die_id)
    if die.is_empty():
        return {}
    var m := _machine_model(die, choice, "preview", "preview")
    var sp := MAKER.machine_spec(die, choice)
    var market := _asic_list_price(m)
    var cost := float(m["die_cost"]) * float(m["cost_mult"]) + float(m["parts"])
    var best := chip_best_on_sale(String(die["cooling"]))
    var hp := _maker_usd_th_day()
    var day := float(m["th"]) * hp - float(m["kw"]) * 24.0 * _effective_power_cost()
    return {"th": float(m["th"]), "kw": float(m["kw"]), "jth": float(m["jth"]), "cost": cost, "market": market, "margin": (market - cost) / maxf(1.0, market),
        "nre": float(sp["nre"]), "appeal": float(sp["appeal"]), "best": best, "vs_best": (float(best["jth"]) - float(m["jth"])) / maxf(0.1, float(best["jth"])),
        "day": day, "days": MAKER.MACHINE_DAYS / research_design_speed()}

func machine_start(die_id: String, choice: Dictionary, name: String) -> String:
    var die := machine_die(die_id)
    if die.is_empty():
        return "Ship a chip first: a machine needs a working chip."
    if not MAKER.valid_name(name):
        return "Give the machine a name of 2 to 24 characters."
    for m in chip_models():
        if String((m as Dictionary)["name"]).to_lower() == name.strip_edges().to_lower():
            return "You already sell a machine called %s." % name.strip_edges()
    var sp := MAKER.machine_spec(die, choice)
    var nre := float(sp["nre"])
    if float(player.get("cash", 0.0)) < nre:
        return "Engineering this machine costs %s (boards, chassis, firmware, certification); you have %s." % [_rgn_money(nre), _rgn_money(float(player.get("cash", 0.0)))]
    player["cash"] = float(player["cash"]) - nre
    career_state()["year_profit"] = float(career_state()["year_profit"]) - nre
    var lab := chip_state()
    if not lab.has("machine_projects"):
        lab["machine_projects"] = []
    lab["machine_seq"] = int(lab.get("machine_seq", 0)) + 1
    (lab["machine_projects"] as Array).append({"id": "mach_%d" % int(lab["machine_seq"]), "die": die_id, "choice": choice.duplicate(), "name": name.strip_edges(),
        "days": MAKER.MACHINE_DAYS, "nre": nre})
    var t := "Engineering starts on the %s: hashboards, chassis, power supply and firmware around the %s. Ready in about %d days." % [name.strip_edges(), String(die["name"]), int(MAKER.MACHINE_DAYS)]
    _rgn_news(t)
    return t

func machine_projects() -> Array:
    return chip_state().get("machine_projects", []) as Array

func _machine_advance(days: float) -> void:
    var projects := machine_projects()
    for p in projects.duplicate():
        p["days"] = float(p["days"]) - days * research_design_speed()
        if float(p["days"]) <= 0.0:
            projects.erase(p)
            var die := machine_die(String(p["die"]))
            var m := _machine_model(die, p["choice"], String(p["name"]), String(p["id"]))
            (chip_state()["chips"] as Array).append(m)
            if maker_launched():
                maker_listing(String(m["id"]))
            var t := "MACHINE READY: the %s is certified and in production: %.0f TH/s at %.2f J/TH. Build it, install it or sell it (F9)." % [String(m["name"]), float(m["th"]), float(m["jth"])]
            _rgn_news(t)
            _clock_alert(t, "toast")

func machine_rename(id: String, name: String) -> String:
    var m := chip_model(id)
    if m.is_empty():
        return "No such machine."
    if not MAKER.valid_name(name):
        return "Give the machine a name of 2 to 24 characters."
    if float(player.get("cash", 0.0)) < MAKER.RENAME_COST:
        return "Renaming (new labels, packaging and a launch push) costs %s." % _rgn_money(MAKER.RENAME_COST)
    player["cash"] = float(player["cash"]) - MAKER.RENAME_COST
    var old := String(m["name"])
    m["name"] = name.strip_edges()
    for raw in player.get("asic_lots", []):
        if String((raw as Dictionary)["id"]) == id:
            (raw as Dictionary)["name"] = m["name"]
    _rgn_news("%s renames the %s: it now ships as the %s." % [maker_brand_name(), old, String(m["name"])])
    return "Renamed the %s to the %s (%s)." % [old, String(m["name"]), _rgn_money(MAKER.RENAME_COST)]


# --- v0.227 naming your chips ------------------------------------------------
const CHIP_RENAME_COST := 100000.0

func _chip_name_problem(name: String) -> String:
    if not MAKER.valid_name(name):
        return "Give the chip a name of 2 to 24 characters."
    var n := name.strip_edges().to_lower()
    for d in machine_dies():
        if String((d as Dictionary)["name"]).to_lower() == n:
            return "You already have a chip called %s." % name.strip_edges()
    var p := chip_project()
    if not p.is_empty() and String(p["name"]).to_lower() == n:
        return "Your chip in design is already called %s." % name.strip_edges()
    return ""

## Before tape-out the chip's name is only on paper: free to change.
func chip_rename_project(name: String) -> String:
    var p := chip_project()
    if p.is_empty():
        return "No chip in design."
    if String(p["stage"]) != "design" and String(p["stage"]) != "tapeout":
        return "The masks are made: rename it once it ships (%s)." % _rgn_money(CHIP_RENAME_COST)
    var bad := _chip_name_problem(name)
    if bad != "":
        return bad
    var old := String(p["name"])
    p["name"] = name.strip_edges()
    p["custom_name"] = true
    return "The chip project %s is now called %s." % [old, String(p["name"])]

## After it ships, a new name means new markings, datasheets and a launch.
func chip_rename(die_id: String, name: String) -> String:
    var d := machine_die(die_id)
    if d.is_empty():
        return "No such chip."
    var bad := _chip_name_problem(name)
    if bad != "":
        return bad
    if float(player.get("cash", 0.0)) < CHIP_RENAME_COST:
        return "Renaming a chip (new markings, datasheets and a launch) costs %s." % _rgn_money(CHIP_RENAME_COST)
    player["cash"] = float(player["cash"]) - CHIP_RENAME_COST
    var old := String(d["name"])
    d["name"] = name.strip_edges()
    _rgn_news("%s renames its %s chip: it is now the %s." % [maker_brand_name(), old, String(d["name"])])
    return "Renamed the %s chip to %s (%s). Machines keep their own names: rename those on this tab too." % [old, String(d["name"]), _rgn_money(CHIP_RENAME_COST)]


# --- v0.228 fewer, more relevant sales calls; talking to BOLT ------------------
# Hardware suppliers used to ring every few minutes whatever your situation.
# Now (by default, "screened") a supplier only calls when its offer fits:
# you have rack room for the machines, the cash to pay, and that supplier
# hasn't called in the last 45 days (nobody has in the last 20). Talk to BOLT
# to let every call through, screen them, or hold them all.

const CALL_MODES := ["screened", "all", "off"]
const CALL_GAP_DAYS := 20.0
const CALL_SUPPLIER_GAP_DAYS := 45.0
var v228_bolt_assist := false

func bolt_calls_mode() -> String:
    return String(player.get("sales_calls", "screened")) if not player.is_empty() else "screened"

func bolt_calls_label() -> String:
    return {"screened": "screened", "all": "all", "off": "held"}[bolt_calls_mode()]

func bolt_calls_text() -> String:
    match bolt_calls_mode():
        "all":
            return "Sales calls: I'll put every supplier through, boss, even when the deal doesn't fit."
        "off":
            return "Sales calls: holding them all. Ask me to negotiate when you want a deal."
    return "Sales calls: screened. A supplier only gets through when you have room for its machines and the cash to pay."

func bolt_cycle_calls() -> String:
    var i := CALL_MODES.find(bolt_calls_mode())
    player["sales_calls"] = CALL_MODES[(i + 1) % CALL_MODES.size()]
    return bolt_calls_text()

## BOLT or anyone else (a rep, a rival, a partner) is mid-conversation.
## Nothing unsolicited, such as a sales call, cuts in on them.
func someone_talking() -> bool:
    return tutorial_talking() or (is_instance_valid(dialog_panel) and dialog_panel.visible)

var v228_call_waiting := false

func _schedule_next_computer_offer(initial_offer: bool) -> void:
    super._schedule_next_computer_offer(initial_offer)
    if v228_call_waiting:
        # The call waited for a conversation to end: ring back shortly after.
        v228_call_waiting = false
        if bolt_calls_mode() != "off":
            computer_offer_next_seconds = 20.0
            return
    match bolt_calls_mode():
        "screened":
            computer_offer_next_seconds *= 3.0
        "off":
            computer_offer_next_seconds = 1.0e9

func _v228_supplier_cost(supplier: Dictionary) -> float:
    var scale := clampf(0.90 + float(maxi(0, turn - 1)) * 0.015, 0.90, 1.35)
    return roundf(float(supplier["base_cost"]) * scale / 100.0) * 100.0

## The biggest supplier offer that fits right now, or -1.
func _v228_fitting_supplier(check_gaps: bool) -> int:
    var room := rgn_miner_room() if player.has("machine_tier") else 0
    var cash := float(player.get("cash", 0.0))
    var log: Dictionary = player.get("offer_log", {})
    if check_gaps and elapsed_campaign_days - float(player.get("last_offer_day", -999.0)) < CALL_GAP_DAYS:
        return -1
    var best := -1
    for i in range(COMPUTER_DEAL_COMPANIES.size()):
        var sup: Dictionary = COMPUTER_DEAL_COMPANIES[i]
        if room < int(sup["machines"]) or cash < _v228_supplier_cost(sup) * 1.1:
            continue
        if check_gaps and elapsed_campaign_days - float(log.get(String(sup["id"]), -999.0)) < CALL_SUPPLIER_GAP_DAYS:
            continue
        if best < 0 or int(sup["machines"]) > int(COMPUTER_DEAL_COMPANIES[best]["machines"]):
            best = i
    return best

func _v228_busy() -> bool:
    return _v228_desk_open() or (is_instance_valid(fishing) and fishing.active())

func _v228_desk_open() -> bool:
    for desk in [shop_catalog, pool_desk, chip_lab, stock_desk, news_desk, impact_desk, leaderboard, om_desk, career_desk, ops_desk, vehicle_shop]:
        if is_instance_valid(desk) and bool(desk.get("visible")):
            return true
    return tutorial_talking() or build_active or franchise_open() or live_quarter_confirmation_pending

func _launch_computer_company_offer(company_index: int = -1) -> Node:
    if company_index >= 0:
        return _v228_log_offer(super._launch_computer_company_offer(company_index), company_index)
    if someone_talking():
        v228_call_waiting = true
        return null
    match bolt_calls_mode():
        "off":
            return null
        "all":
            return super._launch_computer_company_offer(-1)
    if _v228_busy():
        return null
    var idx := _v228_fitting_supplier(true)
    if idx < 0:
        return null
    var scene := _v228_log_offer(super._launch_computer_company_offer(idx), idx)
    if scene != null:
        var sup: Dictionary = COMPUTER_DEAL_COMPANIES[idx]
        company_news = "%s calls: you have room for %d more machines and the cash for its %s offer." % [String(sup["name"]), rgn_miner_room(), _rgn_money(_v228_supplier_cost(sup))]
        _feedback(company_news)
    return scene

func _v228_log_offer(scene: Node, idx: int) -> Node:
    if scene != null and idx >= 0 and idx < COMPUTER_DEAL_COMPANIES.size():
        var log: Dictionary = player.get("offer_log", {})
        log[String(COMPUTER_DEAL_COMPANIES[idx]["id"])] = elapsed_campaign_days
        player["offer_log"] = log
        player["last_offer_day"] = elapsed_campaign_days
    return scene

## BOLT ran the numbers: better leverage when it sets up the talks.
func _player_offer_profile() -> Dictionary:
    var p := super._player_offer_profile()
    if v228_bolt_assist:
        p["leverage"] = clampi(int(p["leverage"]) + 10, 0, 100)
    return p

## Your own name, from the new-campaign screen ("boss" in older saves).
func person_name() -> String:
    var n := String(player.get("person_name", ""))
    return n if n != "" else "boss"

func bolt_greeting() -> String:
    return "Beep! What can I do for %s today, %s?" % [String(player.get("name", "the company")), person_name()]

func bolt_welcome() -> String:
    return "Beep boop! Hi %s, I'm BOLT, your campus assistant. Welcome to %s, your new Bitcoin mining company!" % [person_name(), String(player.get("name", "HashRace"))]

## Advice from where the company stands right now: a page or two.
func bolt_advice() -> Array:
    var out: Array = []
    if player.is_empty():
        return ["Let's get the company started first, boss."]
    var month := float(_scaled_financial_preview(30.0)["profit"])
    var cash := float(player.get("cash", 0.0))
    if month < 0.0 and cash / maxf(1.0, -month) > 24.0:
        out.append("Slightly in the red, boss: about %s a month, but your %s in cash covers that for years. Grow hashrate or cut power costs to tip it into profit." % [_rgn_money(-month), _rgn_money(cash)])
    elif month < 0.0:
        var runway := cash / maxf(1.0, -month)
        out.append("Red light, boss: you're losing about %s a month, so your cash lasts about %.0f months. Cut power costs, switch off old machines or raise cash before buying more." % [_rgn_money(-month), runway])
    else:
        out.append("Green light: the fleet clears about %s a month after power and costs. Cash on hand: %s." % [_rgn_money(month), _rgn_money(cash)])
    var shop := String(shop_advice().get("text", ""))
    if shop != "":
        out.append("Next step I'd take: " + shop)
    if not pool_open() and bool(pool_requirements().get("ok", false)):
        out.append("You're big enough to run your own mining pool (F8): other miners pay you a fee to mine with you.")
    elif not pool_open() and player.has("pool_market"):
        var best := ""
        var best_m := float(pm_terms(String(pm_state()["joined"]))["mult"]) / maxf(0.01, float(pm_terms(String(pm_state()["joined"]))["luck"]))
        for p in PMARKET.POOLS:
            var t := pm_terms(String(p["id"]), true)
            if String(p["scheme"]) != "pplns" and float(t["mult"]) > best_m + 0.004:
                best_m = float(t["mult"])
                best = String(p["name"])
        if best != "":
            out.append("Your pool could pay better: %s would earn your fleet more right now. CHOOSE YOUR MINING POOL is in the shop." % best)
    if not chip_lab_open() and bool(chip_requirements().get("ok", false)):
        out.append("The company is big enough to design its own mining chip (F9). It's a big bet, but the payoff is machines far cheaper than buying.")
    elif chip_lab_open() and not chip_models().is_empty() and not maker_launched():
        out.append("You have a working chip: launch your own miner brand on MINER SALES (F9) and sell machines to the whole network.")
    var fit := _v228_fitting_supplier(false)
    if om_state().is_empty() and int(player.get("machines", 0)) > 0:
        out.append("You could use an operations manager: someone from your roster, or a robot. They fix faults, pick the run hours and bring you reports. Press F10.")
    if fit >= 0:
        out.append("%s has machines that fit your racks and budget. Ask me to negotiate and I'll get you better leverage." % String(COMPUTER_DEAL_COMPANIES[fit]["name"]))
    if out.size() < 3:
        out.append("Every four years the halving cuts the block reward in half. Keep cash in reserve and keep upgrading to lower J/TH.")
    return out

## BOLT finds the deal that fits you best right now and opens the talks,
## with +10 leverage because it did the homework. Returns what it says.
func bolt_negotiate() -> String:
    if _negotiation_is_active():
        return "You're already in talks, boss."
    var room := rgn_miner_room() if player.has("machine_tier") else 0
    var idx := _v228_fitting_supplier(false)
    if idx >= 0:
        v228_bolt_assist = true
        var scene := _v228_log_offer(super._launch_computer_company_offer(idx), idx)
        v228_bolt_assist = false
        if scene != null:
            return "I called %s: they have %d machines for your empty racks. I've run their numbers, so you go in with +10 leverage." % [String(COMPUTER_DEAL_COMPANIES[idx]["name"]), int(COMPUTER_DEAL_COMPANIES[idx]["machines"])]
    # No supplier fits: try the friendliest rival for power (no room) or a lot of ASICs.
    var best := -1
    var best_rel := 54
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        if bool(r.get("merged", false)) or int(r.get("acquired_by", -1)) == -2:
            continue
        var rel := _v165_rival_relationship(i)
        if rel > best_rel:
            best_rel = rel
            best = i
    if best >= 0 and float(player.get("cash", 0.0)) > 20000.0:
        var kind := "power" if room <= 0 else "asics"
        v228_bolt_assist = true
        var s2 := _v165_start_rival_deal(best, kind)
        v228_bolt_assist = false
        if s2 != null:
            return "%s likes you (relationship %d/100), so I set up %s talks. +10 leverage: I've done the homework." % [String(rivals[best]["name"]), best_rel,
                "a power contract" if kind == "power" else "an ASIC lot"]
    if room <= 0:
        return "Nothing worth negotiating right now, boss: your racks are full and no rival is friendly enough to sell you power. Build more room or power first (U to build)."
    if room < 8:
        return "Nothing worth negotiating right now, boss: you only have room for %d more machines, and suppliers sell in lots of 8 or more. Buy a few in the shop, or build more room first." % room
    return "Nothing worth negotiating right now, boss: no supplier deal fits your cash (%s). Grow the cash pile and ask me again." % _rgn_money(float(player.get("cash", 0.0)))


# --- v0.229 the operations manager and robots ---------------------------------
# BOLT advises; the operations manager (OM) acts. The OM is a person from your
# roster or a robot you own or lease. They follow the rules on the operations
# desk (F10): send crews to faults within a monthly budget, pick the run
# schedule, sell machines that stay switched off, and sign power contracts.
# They walk up to you with a report, but never while anyone is talking.

const OM = preload("res://systems/ops_manager.gd")
const OM_NPC = preload("res://scripts/ops_manager_npc.gd")
const OM_DESK = preload("res://scripts/om_desk.gd")
## Real seconds between two reports the player didn't ask for.
const OM_REPORT_GAP := 240.0
const OM_URGENT_GAP := 90.0
var om_desk: CanvasLayer
var om_npc: Node2D
var om_gap := 0.0
var om_dressed := ""

func open_om_desk(tab: String = "") -> void:
    if not is_instance_valid(om_desk):
        om_desk = OM_DESK.new()
        add_child(om_desk)
        om_desk.call("setup", self)
    om_desk.call("open", tab)

## BOLT and the manager can both be in reach: only the nearer one answers.
func talker_is_nearest(who: Node2D) -> bool:
    for other in [tutorial_bot, om_npc]:
        if is_instance_valid(other) and other != who and other.visible and other.position.distance_to(rep_pos) < who.position.distance_to(rep_pos):
            return false
    return true

func om_talking() -> bool:
    return is_instance_valid(om_npc) and bool(om_npc.call("is_talking"))

func om_state() -> Dictionary:
    return player.get("om", {}) as Dictionary

func om_rules() -> Dictionary:
    var out: Dictionary = OM.DEFAULT_RULES.duplicate()
    out.merge(player.get("om_rules", {}), true)
    return out

func om_set_rule(key: String, id: String) -> String:
    var rules := om_rules()
    rules[key] = id
    player["om_rules"] = rules
    return "Rule changed." if not om_state().is_empty() else "Saved for when you have a manager."

func om_use_recommended() -> String:
    player["om_rules"] = OM.RECOMMENDED.duplicate()
    return "Using the recommended rules."

# -- robots --

func robots_owned() -> Array:
    return player.get("robots", []) as Array

func robot_find(uid: int) -> Dictionary:
    for r in robots_owned():
        if int((r as Dictionary)["uid"]) == uid:
            return r
    return {}

func robot_buy(id: String, lease: bool) -> String:
    var m := OM.robot(id)
    if m.is_empty():
        return "No such robot."
    var cost := OM.lease_month(m) if lease else float(m["price"])
    if float(player.get("cash", 0.0)) < cost:
        return "%s costs %s; you have %s." % ["The first month's lease on a %s" % String(m["name"]) if lease else "A %s" % String(m["name"]), _rgn_money(cost), _rgn_money(float(player.get("cash", 0.0)))]
    # A lease is billed as it runs; the check above only asks for a month's cover.
    if not lease:
        player["cash"] = float(player["cash"]) - cost
    var seq := int(player.get("robot_seq", 0)) + 1
    player["robot_seq"] = seq
    var list := robots_owned()
    list.append({"uid": seq, "model": id, "day": elapsed_campaign_days, "leased": lease, "firmware": 0, "firmware_day": elapsed_campaign_days})
    player["robots"] = list
    _rgn_news("%s %s a %s robot from %s." % [String(player.get("name", "You")), "leases" if lease else "buys", String(m["name"]), String(m["maker"])])
    var msg := "%s %s." % [String(m["name"]), "leased for %s a month, service included" % _rgn_money(cost) if lease else "bought for %s" % _rgn_money(cost)]
    if bool(m["can_lead"]) and om_state().is_empty():
        return msg + " " + om_appoint("robot", seq)
    return msg + (" It starts on site duty now. Make it your operations manager on the operations desk (F10)." if bool(m["can_lead"]) else " It starts patrolling now.")

func robot_sell(uid: int) -> String:
    var r := robot_find(uid)
    if r.is_empty():
        return "No such robot."
    var m := OM.robot(String(r["model"]))
    var msg := "%s returned to %s." % [String(m["name"]), String(m["maker"])]
    if not bool(r["leased"]):
        var value := OM.resale(m, elapsed_campaign_days - float(r["day"]))
        player["cash"] = float(player["cash"]) + value
        msg = "%s sold for %s." % [String(m["name"]), _rgn_money(value)]
    if String(om_state().get("type", "")) == "robot" and int(om_state()["id"]) == uid:
        msg += " " + om_dismiss()
    robots_owned().erase(r)
    _refresh_ui()
    return msg

func robot_update(uid: int) -> String:
    var r := robot_find(uid)
    if r.is_empty():
        return "No such robot."
    var why := _robot_update_blocker(r)
    if why != "":
        return why
    var m := OM.robot(String(r["model"]))
    player["cash"] = float(player["cash"]) - OM.firmware_cost(m)
    r["firmware"] = int(r["firmware"]) + 1
    r["firmware_day"] = elapsed_campaign_days
    return "%s updated: +%d to every rating." % [String(m["name"]), OM.FIRMWARE_GAIN]

func _robot_update_blocker(r: Dictionary) -> String:
    if int(r["firmware"]) >= OM.FIRMWARE_MAX:
        return "Its firmware is as new as it gets."
    if elapsed_campaign_days - float(r["firmware_day"]) < DAYS_PER_YEAR:
        return "The next firmware update comes out on %s." % rgn_date_text(float(r["firmware_day"]) + DAYS_PER_YEAR)
    var cost := OM.firmware_cost(OM.robot(String(r["model"])))
    return "" if float(player.get("cash", 0.0)) >= cost else "The update costs %s." % _rgn_money(cost)

func robot_month_cost(r: Dictionary) -> float:
    var m := OM.robot(String(r["model"]))
    return OM.lease_month(m) if bool(r["leased"]) else float(m["upkeep"])

func robots_value() -> float:
    var v := 0.0
    for r in robots_owned():
        if not bool((r as Dictionary)["leased"]):
            v += OM.resale(OM.robot(String(r["model"])), elapsed_campaign_days - float(r["day"]))
    return v

func robots_fault_mult() -> float:
    var cut := 0.0
    for r in robots_owned():
        cut += float(OM.robot(String((r as Dictionary)["model"])).get("patrol", 0.0))
    return 1.0 - minf(cut, OM.PATROL_CAP)

func robot_rows() -> Array:
    var out: Array = []
    var om := om_state()
    for raw in robots_owned():
        var r: Dictionary = raw
        var m := OM.robot(String(r["model"]))
        var leased := bool(r["leased"])
        out.append({"uid": int(r["uid"]), "model": String(m["id"]), "name": String(m["name"]), "ovr": OM.robot_ovr(m, int(r["firmware"])),
            "om": OM.rating(OM.robot_attrs(m, int(r["firmware"]))), "can_lead": bool(m["can_lead"]), "leased": leased, "firmware": int(r["firmware"]),
            "firmware_cost": OM.firmware_cost(m), "can_update": _robot_update_blocker(r) == "", "resale": OM.resale(m, elapsed_campaign_days - float(r["day"])),
            "is_om": String(om.get("type", "")) == "robot" and int(om["id"]) == int(r["uid"]),
            "terms": "Leased: %s a month" % _rgn_money(robot_month_cost(r)) if leased else "Yours: %s a month upkeep" % _rgn_money(robot_month_cost(r))})
    return out

func _shop_robot_entries() -> Array:
    var out: Array = []
    var cash := float(player.get("cash", 0.0))
    for m in OM.ROBOTS:
        var id := String(m["id"])
        var mine := 0
        for r in robots_owned():
            if String((r as Dictionary)["model"]) == id:
                mine += 1
        var ovr := OM.robot_ovr(m)
        var a: Dictionary = m["attrs"]
        var om_rating := OM.rating(a)
        var specs: Array = [["Rating", "%d  %s   %s" % [ovr, OM.stars(ovr), "OM %d" % om_rating if bool(m["can_lead"]) else "can't manage"]],
            ["Ops / Lead / Fin", "%d / %d / %d" % [int(a["operations"]), int(a["leadership"]), int(a["finance"])]],
            ["Diag / Elec / Mech", "%d / %d / %d" % [int(a["diagnostics"]), int(a["electrical"]), int(a["mechanical"])]],
            ["Network / Security", "%d / %d" % [int(a["networking"]), int(a["security"])]],
            ["On site duty", "%d%% fewer faults" % int(roundf(float(m["patrol"]) * 100.0))]]
        for row in OM.SPEC_ROWS:
            var v: Variant = m[row[0]]
            var t := str(v)
            match String(row[0]):
                "height": t = "%s / %s" % [_robot_height(float(v)), _robot_mass(float(m["weight"]))]
                "speed": t = "%s / %s" % [_robot_speed(float(v)), _robot_mass(float(m["payload"]))]
            specs.append([String(row[1]), t])
        specs.append(["Upkeep", "%s a month" % _rgn_money(float(m["upkeep"]))])
        var actions: Array = [{"label": "BUY  %s" % _v193_short(float(m["price"])), "op": "robot_buy", "arg": 0, "enabled": cash >= float(m["price"])},
            {"label": "LEASE  %s / MONTH" % _v193_short(OM.lease_month(m)), "op": "robot_lease", "arg": 0, "enabled": cash >= OM.lease_month(m)}]
        out.append({"key": "robot:%s" % id, "kind": "robot", "id": id, "cat": "ROBOTS", "name": String(m["name"]), "price": float(m["price"]),
            "art": "robot", "model": id, "color": Color("ffb347"), "tag": "Rating %d  %s" % [ovr, "•  can manage" if bool(m["can_lead"]) else "•  patrol only"],
            "specs": specs, "desc": String(m["desc"]), "lock": "", "needs": "", "next": "", "owned": "You have %d. See YOUR ROBOTS on the operations desk (F10)." % mine if mine > 0 else "",
            "owned_count": mine, "actions": actions})
    return out

func _robot_height(m: float) -> String:
    if not UNITS.imperial():
        return "%.2f m" % m
    var inches := int(roundf(m * 39.3701))
    return "%d ft %d in" % [int(inches / 12.0), inches % 12]

func _robot_mass(kg: float) -> String:
    return "%d lb" % int(roundf(kg * 2.20462)) if UNITS.imperial() else "%d kg" % int(roundf(kg))

func _robot_speed(ms: float) -> String:
    return "%.1f mph" % (ms * 2.23694) if UNITS.imperial() else "%.1f km/h" % (ms * 3.6)

# -- who runs operations --

func _om_person_rating(emp: Dictionary) -> int:
    return OM.rating(emp["attrs"], FStaff.morale_rating_shift(emp))

func _om_allowance_year(emp: Dictionary) -> float:
    return 0.0 if bool(emp.get("founder", false)) else roundf(FStaff.salary_for_rating(float(_om_person_rating(emp))) * OM.ALLOWANCE / 100.0) * 100.0

## The same face every time for the same person.
func _om_cast(emp_id: int) -> int:
    var generic := CharacterVariants.generic_cast_indices()
    return generic[posmod(emp_id * 7 + 3, generic.size())]

## Everything about the current manager, or {} when there is none.
func om_info() -> Dictionary:
    var om := om_state()
    if om.is_empty():
        return {}
    var spent := float(om.get("spent", 0.0))
    if String(om["type"]) == "robot":
        var r := robot_find(int(om["id"]))
        if r.is_empty():
            return {}
        var m := OM.robot(String(r["model"]))
        var rate := OM.rating(OM.robot_attrs(m, int(r["firmware"])))
        return {"type": "robot", "name": String(m["name"]), "job": "Operations manager (robot)", "rating": rate, "perks": OM.perks(rate, true),
            "look": {"robot": String(m["id"])}, "month_cost": robot_month_cost(r), "spent": spent, "note": "%s. Works nights, never quits. Firmware updates raise its ratings." % String(m["type"])}
    var emp := _fr_find(int(om["id"]))
    if emp.is_empty():
        return {}
    var rating := _om_person_rating(emp)
    return {"type": "person", "name": String(emp["name"]), "job": "Operations manager", "rating": rating, "perks": OM.perks(rating, false),
        "look": {"cast": _om_cast(int(emp["id"]))}, "month_cost": _om_allowance_year(emp) / 12.0, "spent": spent,
        "note": "%s on your roster, morale %d. Earns extra experience from the job." % [String(emp["title"]), FStaff.morale(emp)]}

func om_candidates() -> Array:
    var out: Array = []
    var om := om_state()
    for raw in _fr_company("player").get("staff", []):
        var e: Dictionary = raw
        var a: Dictionary = e["attrs"]
        out.append({"type": "person", "id": int(e["id"]), "name": String(e["name"]), "job": String(e["title"]), "rating": _om_person_rating(e),
            "look": {"cast": _om_cast(int(e["id"]))}, "current": String(om.get("type", "")) == "person" and int(om["id"]) == int(e["id"]),
            "detail": "Operations %d, leadership %d, diagnostics %d, finance %d. %s" % [int(a["operations"]), int(a["leadership"]), int(a["diagnostics"]), int(a["finance"]),
                "Founder: no extra pay." if bool(e.get("founder", false)) else "Extra pay %s a year." % _rgn_money(_om_allowance_year(e))]})
    for r in robot_rows():
        if bool(r["can_lead"]):
            out.append({"type": "robot", "id": int(r["uid"]), "name": String(r["name"]), "job": "Robot", "rating": int(r["om"]), "look": {"robot": String(r["model"])},
                "current": bool(r["is_om"]), "detail": String(r["terms"]) + ". Reacts in half the time."})
    out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["rating"]) > int(y["rating"]))
    return out

func om_appoint(type: String, id: int) -> String:
    var who := ""
    if type == "robot":
        var r := robot_find(id)
        if r.is_empty():
            return "No such robot."
        var m := OM.robot(String(r["model"]))
        if not bool(m["can_lead"]):
            return "%s can't manage operations." % String(m["name"])
        who = String(m["name"])
    else:
        var emp := _fr_find(id)
        if emp.is_empty():
            return "They're not on your roster."
        who = String(emp["name"])
        FStaff.shift_morale(emp, 4.0, "made operations manager")
    var old := om_state()
    player["om"] = {"type": type, "id": id, "since": elapsed_campaign_days, "last_report": elapsed_campaign_days, "report_cash": float(player.get("cash", 0.0)),
        "log": [], "reports": old.get("reports", []), "spent": float(old.get("spent", 0.0)), "month_days": float(old.get("month_days", 0.0)),
        "check": 0.0, "idle": old.get("idle", {}), "price_avg": float(old.get("price_avg", 0.0)), "price_days": float(old.get("price_days", 0.0)), "need_told": ""}
    _om_place()
    _rgn_news("%s now runs operations at %s." % [who, String(player.get("name", "your company"))])
    _refresh_ui()
    return "%s is your operations manager. They're by your HQ and will walk up with reports. Set their rules on the RULES tab." % who

func om_dismiss() -> String:
    var info := om_info()
    player["om"] = {}
    if is_instance_valid(om_npc):
        om_npc.queue_free()
        om_npc = null
    om_dressed = ""
    return "%s has stepped down as operations manager." % String(info.get("name", "Your manager"))

func om_uptime_bonus() -> float:
    var info := om_info()
    return 0.0 if info.is_empty() else float(info["perks"]["uptime"])

func om_crew_mult() -> float:
    var info := om_info()
    return 1.0 if info.is_empty() else float(info["perks"]["crew_mult"])

## The manager's extra pay, robot upkeep and leases.
func om_apply_preview(p: Dictionary, days: float) -> void:
    if days <= 0.0 or not p.has("profit"):
        return
    var month := 0.0
    for r in robots_owned():
        month += robot_month_cost(r)
    if String(om_state().get("type", "")) == "person":
        var emp := _fr_find(int(om_state()["id"]))
        if not emp.is_empty():
            month += _om_allowance_year(emp) / 12.0
    if month <= 0.0:
        return
    var cost := month * 12.0 / 365.25 * days
    p["om_cost"] = cost
    p["ops_cost"] = float(p.get("ops_cost", 0.0)) + cost
    p["profit"] = float(p["profit"]) - cost

# -- the day-to-day --

func _om_log(text: String) -> void:
    var log: Array = om_state()["log"]
    log.append({"date": rgn_date_text(elapsed_campaign_days), "text": text})
    while log.size() > 30:
        log.remove_at(0)

func om_pending_log() -> Array:
    var out: Array = (om_state().get("log", []) as Array).duplicate()
    out.reverse()
    return out

func om_reports() -> Array:
    return om_state().get("reports", []) as Array

func _om_after_settle(days: float) -> void:
    var om := om_state()
    if om.is_empty() or not run_ready:
        return
    var info := om_info()
    if info.is_empty():
        # Poached, retired or released.
        om_dismiss()
        _clock_alert("Your operations manager has left the company. Appoint another: F10.", "notify")
        return
    var rules := om_rules()
    var perks: Dictionary = info["perks"]
    om["month_days"] = float(om["month_days"]) + days
    if float(om["month_days"]) >= 30.0:
        om["month_days"] = fmod(float(om["month_days"]), 30.0)
        om["spent"] = 0.0
        if String(info["type"]) == "person":
            var emp := _fr_find(int(om["id"]))
            FStaff.add_xp(emp, 45.0 * franchise_xp_mult("player"))
    _om_faults(rules, perks)
    _om_track(days)
    om["check"] = float(om["check"]) - days
    if float(om["check"]) <= 0.0:
        om["check"] = float(perks["check_days"])
        _om_hours(rules)
        _om_machines(rules)
        _om_power(rules, perks)

func _om_budget_left() -> float:
    return maxf(0.0, float(OM.REPAIR_BUDGET[String(om_rules()["repairs"])]) - float(om_state().get("spent", 0.0)))

## Faults nobody is dealing with yet (not yours to finish, no crew sent).
func _om_unattended() -> Array:
    var out: Array = []
    for raw in runs_jobs():
        var job: Dictionary = raw
        if String(job["type"]) == "fault" and float(job.get("crew_until", -1.0)) < 0.0 and int(job.get("delivered", 0)) == 0 \
                and String(runs_cargo().get("job", "")) != String(job["id"]):
            out.append(job)
    return out

func _om_faults(rules: Dictionary, perks: Dictionary) -> void:
    if String(rules["repairs"]) == "off":
        return
    for job in _om_unattended():
        if elapsed_campaign_days - float(job["day"]) < float(perks["respond_days"]):
            continue
        var cost := float(runs_crew_quote(String(job["id"]))["cost"])
        if cost > _om_budget_left() or cost > float(player.get("cash", 0.0)):
            continue
        runs_dispatch_crew(String(job["id"]))
        om_state()["spent"] = float(om_state()["spent"]) + cost
        _om_log("Sent a crew to fix the %s at %s for %s." % [String(SERVICE_RUNS.fault(String(job["kind"]))["name"]).to_lower(), _runs_place(int(job["site"])), _rgn_money(cost)])

## How long each kind of machine has been off, and the usual power price.
func _om_track(days: float) -> void:
    var om := om_state()
    var idle: Dictionary = om["idle"]
    var seen := {}
    for row in rgn_asic_lots_info():
        var id := String(row["id"])
        if int(row["count"]) > 0 and int(row["running"]) == 0:
            seen[id] = float(idle.get(id, 0.0)) + days
    om["idle"] = seen
    var price := _om_market_price()
    var n := float(om["price_days"])
    om["price_avg"] = price if n <= 0.0 else lerpf(float(om["price_avg"]), price, clampf(days / 180.0, 0.0, 1.0))
    om["price_days"] = n + days

func _om_market_price() -> float:
    return float(rgn_power_board()["market"]) * _econ_effect("power_market")

func _om_hours(rules: Dictionary) -> void:
    if String(rules["hours"]) != "auto" or int(player.get("machines", 0)) <= 0:
        return
    var now := clock_policy()
    var best := now
    var profits := {}
    for policy in Intraday.POLICIES:
        player["run_policy"] = policy
        profits[policy] = float(_scaled_financial_preview(1.0)["profit"])
    for policy in Intraday.POLICIES:
        if float(profits[policy]) > float(profits[best]):
            best = policy
    # Only change for a real gain, so the schedule doesn't flicker.
    if float(profits[best]) - float(profits[now]) < maxf(5.0, absf(float(profits[now])) * 0.01):
        best = now
    player["run_policy"] = best
    if best != now:
        _om_log("Changed the run schedule to %s: about %s a day better." % [String(Intraday.POLICY_NAMES[best]).to_lower(), _rgn_money(float(profits[best]) - float(profits[now]))])
        _clock_refresh_hud()

func _om_machines(rules: Dictionary) -> void:
    if String(rules["machines"]) != "sell":
        return
    var idle: Dictionary = om_state()["idle"]
    for id in idle.keys():
        if float(idle[id]) < 30.0:
            continue
        for row in rgn_asic_lots_info():
            if String(row["id"]) == String(id):
                var msg := rgn_asic_sell(String(id), int(row["count"]))
                if msg.begins_with("Sold"):
                    _om_log(msg + " They'd been switched off for 30 days.")
        idle.erase(id)

func _om_power(rules: Dictionary, perks: Dictionary) -> void:
    if String(rules["power"]) == "off" or rgn_fixed_price > 0.0 or float(player.get("mw", 0.0)) <= 0.0:
        return
    var om := om_state()
    # A month of prices first, then sign when power is no dearer than usual.
    if float(om["price_days"]) < 30.0 or _om_market_price() > float(om["price_avg"]) * 1.002 or _econ_effect("power_market") > 1.0:
        return
    rgn_sign_fixed(int(rules["power"]))
    rgn_fixed_price = maxf(0.012, rgn_fixed_price * (1.0 - float(perks["power_cut"])))
    _om_log("Fixed our power at $%.4f/kWh until %s." % [rgn_fixed_price, rgn_date_text(rgn_fixed_until_day)])

# -- reports --

## What only you can settle, most pressing first. Each: [id, line].
func om_needs() -> Array:
    var out: Array = []
    var stuck: Array = []
    for job in _om_unattended():
        var cost := float(runs_crew_quote(String(job["id"]))["cost"])
        if String(om_rules()["repairs"]) == "off" or cost > _om_budget_left() or cost > float(player.get("cash", 0.0)):
            stuck.append(job)
    if not stuck.is_empty():
        var j: Dictionary = stuck[0]
        var cost := float(runs_crew_quote(String(j["id"]))["cost"])
        var why := "your rules leave faults to you" if String(om_rules()["repairs"]) == "off" else ("we don't have the cash" if cost > float(player.get("cash", 0.0)) else "that's over this month's repair budget")
        out.append(["fault:%s" % String(j["id"]), "The %s at %s has %d%% of the site down. A crew costs %s, and %s. Press J to deal with it.%s" % [
            String(SERVICE_RUNS.fault(String(j["kind"]))["name"]).to_lower(), _runs_place(int(j["site"])), int(float(j["loss"]) * 100.0), _rgn_money(cost), why,
            "" if stuck.size() == 1 else " %d more like it are waiting." % (stuck.size() - 1)]])
    var month := float(_scaled_financial_preview(30.0)["profit"])
    var cash := float(player.get("cash", 0.0))
    if month < 0.0 and cash < -month * 4.0:
        out.append(["cash", "At this rate our cash runs out in about %.1f months. We need to cut costs or raise money." % maxf(0.0, cash / -month)])
    return out

## Useful, but not urgent.
func _om_ideas() -> String:
    var off := 0
    for row in rgn_asic_lots_info():
        off += int(row["count"]) - int(row["running"])
    if off > 0:
        return "%s machines are switched off because they'd lose money at today's prices.%s" % [_rgn_group(off),
            "" if String(om_rules()["machines"]) == "sell" else " I can sell machines like that if you change my rules."]
    var month := float(_scaled_financial_preview(30.0)["profit"])
    if month < 0.0:
        return "We're losing money every month. Our cash covers it for about %d months, but we need more efficient machines, cheaper power or lower costs." % int(float(player.get("cash", 0.0)) / -month)
    var room := rgn_miner_room() if player.has("machine_tier") else 0
    if room >= 10 and float(player.get("cash", 0.0)) > _rgn_unit_price() * 10.0:
        return "We have rack space and power for %s more machines, and the cash to start filling it." % _rgn_group(room)
    if rgn_fixed_price <= 0.0 and String(om_rules()["power"]) == "off" and float(player.get("mw", 0.0)) > 0.0:
        return "We're paying the market price for power. I could sign a fixed contract if you allow it in my rules."
    return "Everything else is running as it should."

func om_report_pages() -> Array:
    var om := om_state()
    if om.is_empty():
        return ["Nothing to report."]
    var days := elapsed_campaign_days - float(om["last_report"])
    var cash := float(player.get("cash", 0.0))
    var change := cash - float(om["report_cash"])
    var month := float(_scaled_financial_preview(30.0)["profit"])
    var hello := "%s, here's your report." % person_name().capitalize() if person_name() == "boss" else "%s, here's your report." % person_name()
    var pages: Array = []
    if days < 1.0:
        pages.append("%s We have %s in cash, and we're on course to %s %s a month." % [hello, _rgn_money(cash), "make" if month >= 0.0 else "lose", _rgn_money(absf(month))])
    else:
        pages.append("%s Cash is %s, %s %s over the last %d day%s. We're on course to %s %s a month." % [hello, _rgn_money(cash), "up" if change >= 0.0 else "down", _rgn_money(absf(change)),
            int(roundf(days)), "" if int(roundf(days)) == 1 else "s", "make" if month >= 0.0 else "lose", _rgn_money(absf(month))])
    var log: Array = om["log"]
    if log.is_empty():
        pages.append("Nothing broke that I had to fix, and I haven't changed anything.")
    else:
        # The newest three in full; the rest are on the operations desk.
        var lines: Array = []
        for i in range(maxi(0, log.size() - 3), log.size()):
            lines.append(String(log[i]["text"]))
        if log.size() > 3:
            pages.append("I've dealt with %d things. The latest are next, and the full list is on the operations desk (F10)." % log.size())
        pages.append_array(lines)
    var needs := om_needs()
    for n in needs:
        pages.append("I need a decision from you. " + String(n[1]))
    if needs.is_empty():
        pages.append(_om_ideas())
    return pages

func om_greeting() -> String:
    var needs := om_needs()
    if not needs.is_empty():
        return "Glad you're here. Something needs your decision: ask me for the report."
    var n: int = (om_state().get("log", []) as Array).size()
    return "Operations are under control. " + ("Nothing new since we last spoke." if n == 0 else "I've dealt with %d thing%s since we last spoke." % [n, "" if n == 1 else "s"])

## They told you: file the report and start the next one.
func om_report_heard(_pages_seen: int) -> void:
    var om := om_state()
    if om.is_empty():
        return
    var needs := om_needs()
    var ids: Array = needs.map(func(n: Array) -> String: return String(n[0]))
    var reports := om_reports()
    reports.push_front({"date": rgn_date_text(elapsed_campaign_days), "who": String(om_info()["name"]), "pages": (om_npc.get("pages") as Array).duplicate() if is_instance_valid(om_npc) else []})
    while reports.size() > 12:
        reports.pop_back()
    om["reports"] = reports
    om["log"] = []
    om["last_report"] = elapsed_campaign_days
    om["report_cash"] = float(player.get("cash", 0.0))
    om["need_told"] = ",".join(ids)
    om_gap = 0.0

## Couldn't catch you, or someone else was talking: try again shortly.
func om_report_missed() -> void:
    om_gap = minf(om_gap, OM_REPORT_GAP - 15.0) if String(om_rules()["reports"]) != "urgent" else OM_URGENT_GAP - 15.0

func om_call_over() -> void:
    _om_place()
    if is_instance_valid(om_npc) and om_can_walk_up() and not bool(om_npc.call("walking_up")):
        om_npc.call("start_report", om_report_pages())

## Never cut in on a conversation, a screen, a build or a drive.
func om_can_walk_up() -> bool:
    return tutorial_can_start() and not someone_talking() and not _v228_busy() and vehicle_riding() == ""

## Why they would walk up now: "need", "due" or "".
func om_report_due() -> String:
    var om := om_state()
    if om.is_empty():
        return ""
    var mode := String(om_rules()["reports"])
    if mode == "off":
        return ""
    if om_gap >= OM_URGENT_GAP:
        var told := String(om["need_told"]).split(",")
        for n in om_needs():
            if not told.has(String(n[0])):
                return "need"
    var every := 7.0 if mode == "weekly" else 30.0
    if mode != "urgent" and om_gap >= OM_REPORT_GAP and elapsed_campaign_days - float(om["last_report"]) >= every:
        return "due"
    return ""

func om_park_spot() -> Vector2:
    var spot := tutorial_park_spot() + Vector2(-100.0, 0.0)
    if grid_nav != null:
        var cell: Vector2i = grid_nav.nearest_open(grid_nav.world_to_cell(spot))
        if cell.x >= 0:
            return grid_nav.cell_to_world(cell)
    return spot

## Put the manager on campus, looking like themselves.
func _om_place() -> void:
    var info := om_info()
    if info.is_empty() or not run_ready:
        return
    var key := "%s:%s" % [String(om_state()["type"]), str(int(om_state()["id"]))]
    if not is_instance_valid(om_npc):
        om_npc = OM_NPC.new()
        om_npc.call("setup", self)
        add_child(om_npc)
        om_npc.call("park", om_park_spot())
        om_dressed = ""
    if om_dressed != key:
        om_dressed = key
        om_npc.call("wear", info["look"], String(info["name"]), String(info["job"]))

var om_tick := 0.0

func _om_process(delta: float) -> void:
    if not run_ready or om_state().is_empty():
        if is_instance_valid(om_npc):
            om_npc.queue_free()
            om_npc = null
        return
    om_gap += delta
    om_tick -= delta
    if om_tick > 0.0:
        return
    om_tick = 1.0
    _om_place()
    if is_instance_valid(om_npc) and not bool(om_npc.call("walking_up")) and om_can_walk_up() and om_report_due() != "":
        om_npc.call("start_report", om_report_pages())


# ==========================================================================
# v0.232 Every purchase counts: department ratings, hands-on skills, the
# research program, the scouting book, live dialogue and HASHWIRE stories
# ==========================================================================

const IMPACT = preload("res://systems/purchase_impact.gd")
const RESEARCH = preload("res://systems/research_program.gd")
const SCOUT_BOOK = preload("res://systems/scouting_book.gd")
const LORE = preload("res://systems/character_lore.gd")
const SCOUT_ROBOTS = preload("res://scripts/robot_art.gd")
const DIALOGUE = preload("res://systems/dialogue_bank.gd")
const STORY_WIRE = preload("res://systems/story_wire.gd")
const IMPACT_DESK = preload("res://scripts/impact_desk.gd")
var impact_desk: CanvasLayer
var impact_ledger_hash := 0
var dialogue_cache: Dictionary = {}
var dialogue_cache_key := ""
var story_rng := RandomNumberGenerator.new()

func open_impact_desk(tab: String = "", person: String = "") -> void:
    if not is_instance_valid(impact_desk):
        impact_desk = IMPACT_DESK.new()
        add_child(impact_desk)
        impact_desk.call("setup", self)
    for layer in [shop_catalog, leaderboard, stock_desk, news_desk]:
        if is_instance_valid(layer) and (layer as CanvasLayer).visible:
            (layer as CanvasLayer).call("close_catalog" if layer == shop_catalog else "close")
    impact_desk.call("open", tab, person)

# -- what you own ---------------------------------------------------------------------

## Everything the company owns, as {key: how many}. Worked out from the
## state of the game, so it covers every way of buying, and old saves.
func purchase_ledger() -> Dictionary:
    var out := {}
    if player.is_empty():
        return out
    if infrastructure_inventory != null:
        for id in infrastructure_inventory.owned:
            var stored := float(infrastructure_inventory.stored_quantity(String(id)))
            # In storage it counts half; what needs no pad counts in full.
            if bool((infrastructure_inventory.item(String(id)) as Dictionary).get("deployable", true)):
                stored *= 0.5
            out["item:%s" % id] = float(infrastructure_inventory.deployed_quantity(String(id))) + stored
    for k in vehicle_owned():
        out["vehicle:%s" % k] = float(vehicle_count(String(k)))
    for r in robots_owned():
        var rk := "robot:%s" % String((r as Dictionary)["model"])
        out[rk] = float(out.get(rk, 0.0)) + 1.0
    var grid := 0.0
    for i in range(rgn_sites.size()):
        var site: Dictionary = rgn_sites[i]
        if not bool(site.get("claimed", false)):
            continue
        out["site:%d" % i] = 1.0
        for m in site.get("modules", []):
            if float((m as Dictionary).get("days_left", 0.0)) <= 0.0:
                out["module"] = float(out.get("module", 0.0)) + 1.0
        grid += maxf(0.0, float(site.get("grid_limit_mw", 0.0)) - float(RGN_REGIONS.site_def(i).get("grid_mw", RGN_SITES.STARTING_GRID_LIMIT_MW)))
    if grid > 0.0:
        out["grid"] = grid
    for id in rgn_lots:
        out["lot:%s" % id] = 1.0
        var level := rgn_lot_running_level(String(id))
        if level > 0:
            out["biz:%s@%s" % [String((rgn_lots[id] as Dictionary)["biz"]), id]] = float(level)
    for id in rgn_landmarks:
        out["landmark:%s" % id] = 1.0
    if int(player.get("machines", 0)) > 0:
        out["fleet"] = float(player["machines"])
    var best := 999.0
    for lot in player.get("asic_lots", []):
        if int((lot as Dictionary).get("count", 0)) > 0 and float(lot["th"]) > 0.0:
            best = minf(best, float(lot["kw"]) * 1000.0 / float(lot["th"]))
    if best < 999.0:
        out["best_jth"] = best
    if int(player.get("cooling_level", 0)) > 0:
        out["cooling"] = float(player["cooling_level"])
    for id in signed_partners:
        out["partner:%s" % id] = 1.0
    for id in rgn_tech:
        out["tech:%s" % id] = 1.0
    for i in range(rivals.size()):
        if int((rivals[i] as Dictionary).get("acquired_by", -1)) == -2:
            out["company:%d" % i] = 1.0
    if player.has("stock"):
        for key in (player["stock"] as Dictionary).get("stakes", {}):
            out["stake:%s" % key] = 1.0
    if pool_open():
        out["pool"] = 1.0
    if chip_lab_open():
        out["chip_lab"] = 1.0
    if maker_launched():
        out["maker"] = 1.0
    for co in fleet_cos():
        out["fleet_co:%s" % String((co as Dictionary)["kind"])] = 1.0
    return out

## Plain name of a ledger line, for people to say out loud.
func impact_name(key: String) -> String:
    var id := key.get_slice(":", 1)
    match key.get_slice(":", 0):
        "item":
            return String((infrastructure_inventory.item(id) as Dictionary).get("name", id.capitalize()))
        "vehicle":
            return String(VEHICLES.info(id).get("name", id.capitalize()))
        "robot":
            return String(OM.robot(id).get("name", id.capitalize()))
        "biz":
            var level := rgn_lot_running_level(id.get_slice("@", 1))
            return String(RGN_LOT_CATALOG.level_spec(id.get_slice("@", 0), maxi(1, level)).get("name", id))
        "site":
            return "the %s site" % String(RGN_REGIONS.site_def(int(id))["name"]).capitalize()
        "lot":
            return String(RGN_LOT_CATALOG.lot(id).get("name", id))
        "landmark":
            return String(RGN_LANDMARKS.landmark(id).get("name", id))
        "partner":
            for p in PARTNERS:
                if String((p as Dictionary)["id"]) == id:
                    return String(p["name"])
            return id.capitalize()
        "tech":
            for p in RGN_CORNER.TECH_PARTNERS:
                if String((p as Dictionary)["id"]) == id:
                    return String(p["name"])
            return id.capitalize()
        "company":
            return String(rivals[int(id)]["name"])
        "stake":
            return "a stake in %s" % String(rivals[int(id.substr(1))]["name"]) if int(id.substr(1)) < rivals.size() else "a stake"
        "fleet_co":
            return String(fleet_co(id).get("name", "a new company"))
    return {"fleet": "Mining fleet", "grid": "Grid connections", "best_jth": "Most efficient miner", "module": "Site containers and halls", "cooling": "Cooling retrofit",
        "pool": "Your mining pool", "chip_lab": "The chip lab", "maker": "Your miner brand"}.get(key, key.capitalize())

## Gear points by department for the player or a rival ("r3").
func impact_gear(key: String = "player") -> Dictionary:
    if key == "player":
        return IMPACT.gear(purchase_ledger())
    var idx := _fr_rival_idx(key)
    return IMPACT.gear(IMPACT.rival_ledger(rivals[idx])) if idx >= 0 and idx < rivals.size() else {}

## Rating points on top of the staff: retired consultants plus gear.
func _fr_rating_bonus(key: String, c: Dictionary) -> Dictionary:
    var out := _fr_alumni_bonus(c)
    var g := impact_gear(key)
    for dept in g:
        out[dept] = float(out.get(dept, 0.0)) + float(g[dept])
    return out

func company_rating() -> float:
    return IMPACT.company_rating(franchise_effects("player")["ratings"])

## The RATINGS tab: one row a department, best evidence first.
func impact_rows() -> Array:
    var led := purchase_ledger()
    var g := IMPACT.gear(led)
    var c := _fr_company("player")
    var staff: Array = c.get("staff", [])
    var alumni := _fr_alumni_bonus(c) if not c.is_empty() else {}
    var ratings: Dictionary = franchise_effects("player")["ratings"]
    var by := {}
    for key in led:
        var pts := IMPACT.line_points(String(key), float(led[key]))
        for dept in pts:
            var parts: Array = by.get(dept, [])
            var n := float(led[key])
            var label := impact_name(String(key)) + ((" x%d" % int(ceil(n))) if n > 1.0 and String(key).get_slice(":", 0) in ["item", "vehicle", "robot", "module", "fleet"] else "")
            parts.append([label, float(pts[dept])])
            by[dept] = parts
    var out: Array = []
    for dept in FStaff.SPECIALTY_ORDER:
        var parts: Array = by.get(dept, [])
        parts.sort_custom(func(a, b) -> bool: return float(a[1]) > float(b[1]))
        var from: Array[String] = []
        for p in parts.slice(0, 4):
            from.append(String(p[0]))
        out.append({"dept": dept, "name": IMPACT.dept_name(dept), "rating": float(ratings[dept]), "gear": float(g[dept]),
            "people": FStaff.specialty_rating(staff, dept, float(alumni.get(dept, 0.0))), "lever": String(IMPACT.LEVERS[dept]),
            "from": ", ".join(from) + (" +%d more" % (parts.size() - 4) if parts.size() > 4 else "")})
    return out

# -- people take over new kit -----------------------------------------------------------

## Compare what you own with what your people have already learned on. New
## kinds of things: +1 skill for whoever runs that department. More of the
## same: hands-on XP. Returns what happened ("" if nothing new). Counts only
## ever go up, so selling and buying again teaches nothing twice.
func impact_sync() -> String:
    if franchise.is_empty() or player.is_empty():
        return ""
    var led := purchase_ledger()
    if led.hash() == impact_ledger_hash and franchise.has("impact_seen"):
        return ""
    impact_ledger_hash = led.hash()
    var fresh := not franchise.has("impact_seen")
    var seen: Dictionary = franchise.get("impact_seen", {})
    var kinds: Dictionary = franchise.get("impact_kinds", {})
    var staff: Array = _fr_company("player").get("staff", [])
    var before := company_rating() if not fresh else 0.0
    var lines: Array[String] = []
    var arrived := ""
    for raw in led:
        var key := String(raw)
        if key in ["grid", "best_jth"]:
            continue
        # The fleet counts by doublings: a hundred orders of one miner are
        # not a hundred lessons.
        var n := int(floor(log(float(led[key]) + 1.0) / log(2.0))) if key == "fleet" else int(ceil(float(led[key]) - 0.001))
        var had := int(seen.get(key, 0))
        if n <= had:
            continue
        seen[key] = n
        var kind := key.get_slice("@", 0) if key.get_slice(":", 0) in ["item", "vehicle", "robot", "biz", "partner"] else key.get_slice(":", 0)
        if fresh:
            kinds[kind] = true
            continue
        if key.get_slice(":", 0) not in ["fleet", "module", "lot", "partner", "tech", "stake", "company"]:
            arrived = impact_name(key)
        var dept := IMPACT.home(key)
        var who := IMPACT.operator(staff, dept)
        if who.is_empty():
            continue
        var attr := IMPACT.skill_for(dept)
        var attrs: Dictionary = who["attrs"]
        if not kinds.has(kind) and int(attrs[attr]) < FStaff.MAX_RATING:
            attrs[attr] = int(attrs[attr]) + 1
            who["peak_ovr"] = maxi(int(who.get("peak_ovr", 0)), FStaff.overall(who))
            lines.append("%s takes on %s: %s %d ▸ %d." % [String(who["name"]), impact_name(key), String(FStaff.ATTRIBUTE_NAMES[attr]), int(attrs[attr]) - 1, int(attrs[attr])])
        else:
            var xp := FStaff.add_xp(who, IMPACT.REPEAT_XP * float(mini(3, n - had)))
            lines.append("%s gets hands-on with %s (+%d XP)." % [String(who["name"]), impact_name(key), xp])
        kinds[kind] = true
    franchise["impact_seen"] = seen
    franchise["impact_kinds"] = kinds
    _fr_refresh_fx()
    if fresh:
        return ""
    if arrived != "":
        player["last_buy"] = {"name": arrived, "day": elapsed_campaign_days}
        dialogue_cache_key = ""
    var after := company_rating()
    if int(after / 5.0) > int(before / 5.0) and after >= 50.0:
        _v193_post("%s's company rating climbs to %d (%s)" % [String(player.get("name", "You")), int(after), IMPACT.company_grade(after)], "MARKETS")
    if lines.is_empty():
        return ""
    var text := " ".join(lines.slice(0, 2)) + (" +%d more." % (lines.size() - 2) if lines.size() > 2 else "")
    _fr_log(text)
    return text

## What a purchase did, for the line under the button that made it.
func impact_after(before: Dictionary) -> String:
    var after := impact_gear()
    var up := {}
    for dept in after:
        var d := float(after[dept]) - float(before.get(dept, 0.0))
        if d > 0.0005:
            up[dept] = d
    var learned := impact_sync()
    return ("" if up.is_empty() else "  RATINGS: %s." % IMPACT.gain_text(up)) + ("" if learned == "" else "  " + learned)

func shop_buy(key: String, op: String, arg: int = 1) -> String:
    impact_sync()  # what was owned before this purchase
    var before := impact_gear() if not player.is_empty() else {}
    var msg := _shop_buy_now(key, op, arg)
    if msg == "" or player.is_empty():
        return msg
    if msg.begins_with("Ordered") and key.begins_with("item:"):
        var g := IMPACT.gain(purchase_ledger(), key)
        return msg + "  RATINGS on arrival: %s." % IMPACT.gain_text(g)
    return msg + impact_after(before)

## Runs a map action (buy land, build, sign...) and says what it did for the
## company's ratings.
func impact_run(method: String, args: Array = []) -> String:
    impact_sync()
    var before := impact_gear()
    var msg := String(callv(method, args))
    return msg + impact_after(before) if msg != "" else msg

## The ledger line a shop entry would add to: [[key, amount]...].
func _impact_entry_keys(e: Dictionary) -> Array:
    var id := String(e.get("id", ""))
    match String(e.get("kind", "")):
        "asic":
            return [["fleet", 10.0], ["best_jth", float(AsicCatalog.find(_asic_models(), id).get("jth", 999.0))]]
        "used":
            for o in shop_used_offers():
                if String((o as Dictionary)["oid"]) == id:
                    return [["fleet", 10.0], ["best_jth", float((o["model"] as Dictionary)["jth"])]]
        "upgrade":
            return [["cooling", 1.0]]
        "item", "vehicle", "robot":
            return [["%s:%s" % [String(e["kind"]), id], 1.0]]
        "land":
            return [["site:" + id, 1.0]]
        "lot":
            return [["lot:" + id, 1.0]]
        "landmark":
            return [["landmark:" + id, 1.0]]
        "company":
            return [["company:" + id, 1.0]]
    return []

func _impact_annotate(entries: Array) -> void:
    if franchise.is_empty():
        return
    var led := purchase_ledger()
    for raw in entries:
        var e: Dictionary = raw
        var keys := _impact_entry_keys(e)
        if keys.is_empty() or (String(e["kind"]) in ["land", "lot", "landmark", "company"] and int(e.get("owned_count", 0)) > 0):
            continue
        var next := led.duplicate()
        for k in keys:
            next[k[0]] = minf(float(next.get(k[0], 999.0)), float(k[1])) if String(k[0]) == "best_jth" else float(next.get(k[0], 0.0)) + float(k[1])
        var before := IMPACT.gear(led)
        var after := IMPACT.gear(next)
        var up := {}
        for dept in after:
            if float(after[dept]) - float(before[dept]) > 0.0005:
                up[dept] = float(after[dept]) - float(before[dept])
        if up.is_empty():
            continue
        (e["specs"] as Array).append(["Company rating", IMPACT.gain_text(up, 2) + ("  (per 10)" if String(e["kind"]) in ["asic", "used"] else "")])
        var kind := String(keys[0][0])
        var first := not (franchise.get("impact_kinds", {}) as Dictionary).has(kind if String(e["kind"]) in ["item", "vehicle", "robot"] else kind.get_slice(":", 0))
        var who := IMPACT.operator(_fr_company("player").get("staff", []), IMPACT.home(kind))
        if first and not who.is_empty():
            (e["specs"] as Array).append(["Your people", "%s: %s +1" % [String(who["name"]), String(FStaff.ATTRIBUTE_NAMES[IMPACT.skill_for(IMPACT.home(kind))])]])

# -- the research program ------------------------------------------------------------------

func rnd_lab_lot() -> String:
    for id in rgn_lots:
        if String((rgn_lots[id] as Dictionary).get("biz", "")) == "rnd":
            return String(id)
    return ""

## The level that is open now (an upgrade under way doesn't count yet).
func rnd_lab_level() -> int:
    return rgn_lot_running_level(rnd_lab_lot()) if rnd_lab_lot() != "" else 0

func research_state() -> Dictionary:
    if player.is_empty():
        return RESEARCH.new_state()
    if not player.has("research_program"):
        player["research_program"] = RESEARCH.new_state()
    return player["research_program"]

## Who leads the program: your pick, or your best researcher.
func research_lead() -> Dictionary:
    var staff: Array = _fr_company("player").get("staff", [])
    var best: Dictionary = {}
    for raw in staff:
        var emp: Dictionary = raw
        if int(emp["id"]) == int(research_state().get("lead", -1)):
            return emp
        if best.is_empty() or int(emp["attrs"]["research"]) > int(best["attrs"]["research"]):
            best = emp
    return best

func research_set_lead(emp_id: int) -> String:
    var emp := _fr_find(emp_id)
    if emp.is_empty():
        return "They don't work for you."
    research_state()["lead"] = emp_id
    dialogue_cache_key = ""
    return "%s leads research now (research %d)." % [String(emp["name"]), int(emp["attrs"]["research"])]

func _research_lead_skill() -> float:
    return RESEARCH.lead_skill(research_lead())

func research_points_mult() -> float:
    return RESEARCH.points_mult(rnd_lab_level(), _research_lead_skill()) * research_place_mult()

## The region your R&D building works in (region_traits.gd "research") and
## the Heights Spire.
func research_place_mult() -> float:
    var here := RGN_TRAITS.value(String(RGN_LOT_CATALOG.lot(rnd_lab_lot()).get("region", "")), "research") if rnd_lab_level() > 0 else 1.0
    return here * rgn_landmark_perk("research", 1.0)

func research_design_speed() -> float:
    return RESEARCH.design_speed(rnd_lab_level(), _research_lead_skill())

## Research points a day now, with the training facility and the program.
func research_rate() -> float:
    var c := _fr_company("player")
    return float(franchise_effects("player")["research_per_day"]) * float(FStaff.facility(int(c.get("facility", 0)))["mult"]) * research_points_mult()

func _research_advance(pts: float) -> void:
    for raw in RESEARCH.advance(research_state(), pts, rnd_lab_level()):
        var b: Dictionary = raw
        player["last_breakthrough"] = {"name": String(b["name"]), "day": elapsed_campaign_days}
        dialogue_cache_key = ""
        var lead := research_lead()
        if not lead.is_empty():
            FStaff.add_xp(lead, 80.0)
            FStaff.shift_morale(lead, 6.0, "led a breakthrough")
        var m := RESEARCH.chip_mult(research_state())
        _v193_post("BREAKTHROUGH: %s's lab cracks %s" % [String(player.get("name", "You")), String(b["name"]).to_lower()], "MARKETS")
        var t := "BREAKTHROUGH: %s. Every chip you design from now on: %.1f%% less power per terahash, %.1f%% more hashrate." % [String(b["name"]), (1.0 - float(m["jth"])) * 100.0, (float(m["th"]) - 1.0) * 100.0]
        _rgn_news(t)
        _clock_alert(t, "toast")

func _rnd_build_block(id: String, biz_id: String) -> String:
    var at := rnd_lab_lot()
    if biz_id == "rnd" and at != "" and at != id:
        return "Your R&D building is at %s. Upgrade it there, or demolish it first." % String(RGN_LOT_CATALOG.lot(at)["name"])
    return ""

# -- one day of all this ----------------------------------------------------------------------

func _impact_day(days: float) -> void:
    if player.is_empty() or franchise.is_empty():
        return
    var learned := impact_sync()
    if learned != "":
        _rgn_news(learned)
    var marks: Array = player.get("btc_marks", [])
    marks.append([elapsed_campaign_days, btc_price])
    while marks.size() > 2 and float(marks[1][0]) < elapsed_campaign_days - 30.0:
        marks.remove_at(0)
    while marks.size() > 45:
        marks.remove_at(1)
    player["btc_marks"] = marks
    if not run_ready:
        return
    var state: Dictionary = player.get("story_wire", {})
    if state.is_empty():
        state = STORY_WIRE.new_state(elapsed_campaign_days)
        player["story_wire"] = state
        story_rng.seed = hash("wire-%s" % String(player.get("name", "")))
    elif state.has("rng"):
        story_rng.state = int(state["rng"])
    for story in STORY_WIRE.update(state, elapsed_campaign_days, dialogue_context(), story_rng):
        _v193_post(String(story["text"]), String(story["cat"]))
    state["rng"] = story_rng.state

# -- what is true today: the facts behind dialogue and stories -----------------------------------

func _btc_move() -> float:
    var marks: Array = player.get("btc_marks", [])
    if marks.is_empty() or elapsed_campaign_days - float(marks[0][0]) < 20.0:
        return 0.0
    return btc_price / maxf(1.0, float(marks[0][1])) - 1.0

func dialogue_context() -> Dictionary:
    var key := "%d:%d:%s" % [int(elapsed_campaign_days), rivals.size(), String(player.get("name", ""))]
    if key == dialogue_cache_key:
        return dialogue_cache
    var f := {}
    var ctx := {"flags": f, "you": String(player.get("name", "your company")), "btc": _rgn_money(btc_price), "machines": _rgn_group(int(player.get("machines", 0))), "sector": "engineering"}
    var buy: Dictionary = player.get("last_buy", {})
    if not buy.is_empty() and elapsed_campaign_days - float(buy["day"]) <= 21.0:
        f["bought"] = true
        ctx["bought"] = _spoken(String(buy["name"]))
        ctx["bought_name"] = String(buy["name"]).trim_prefix("the ").trim_prefix("Your ")
    var lab := rnd_lab_level()
    f["lab"] = lab > 0
    f["no_lab"] = lab == 0
    f["rich_enough"] = float(player.get("cash", 0.0)) > 1000000.0
    var nx := RESEARCH.next(research_state())
    ctx["next"] = String(nx.get("name", "the next idea")).to_lower()
    var lead := research_lead()
    f["lab_lead"] = lab > 0 and not lead.is_empty() and not nx.is_empty()
    ctx["lead"] = String(lead.get("name", "The lead"))
    var bt: Dictionary = player.get("last_breakthrough", {})
    if not bt.is_empty() and elapsed_campaign_days - float(bt["day"]) <= 45.0:
        f["breakthrough"] = true
        ctx["breakthrough"] = String(bt["name"]).to_lower()
    var move := _btc_move()
    ctx["move"] = "%d" % roundi(absf(move) * 100.0)
    f["price_up"] = move >= 0.08
    f["price_down"] = move <= -0.08
    f["price_flat"] = absf(move) <= 0.02 and (player.get("btc_marks", []) as Array).size() > 10
    var to_halving := next_halving_day - elapsed_campaign_days
    ctx["halving_days"] = "%d" % maxi(1, int(to_halving))
    f["halving_near"] = to_halving > 0.0 and to_halving <= 180.0
    f["halving_fresh"] = run_halvings > 0 and elapsed_campaign_days - run_last_halving <= 90.0
    var cash := float(player.get("cash", 0.0))
    var debt := float(player.get("debt", 0.0))
    f["debt"] = debt > maxf(50000.0, cash)
    f["cash"] = cash > 1000000.0 and debt < cash * 0.25
    f["famous"] = brand_rep() >= 55.0
    f["big_fleet"] = int(player.get("machines", 0)) >= 500
    f["robots"] = not robots_owned().is_empty()
    f["hyper"] = vehicle_owned().has("hyper")
    f["chip"] = not chip_models().is_empty()
    var c := _fr_company("player")
    var staff: Array = c.get("staff", [])
    var pats := int(c.get("patents", 0))
    f["patents"] = pats > 0
    ctx["patents"] = "%d patent%s" % [pats, "" if pats == 1 else "s"]
    f["people"] = staff.size() >= 6
    ctx["people"] = str(staff.size())
    var mood := FStaff.average_morale(staff)
    f["low_morale"] = not staff.is_empty() and mood < 50.0
    f["high_morale"] = not staff.is_empty() and mood >= 82.0
    var ratings: Dictionary = franchise_effects("player")["ratings"]
    var hi := ""
    var lo := ""
    for dept in FStaff.SPECIALTY_ORDER:
        if hi == "" or float(ratings[dept]) > float(ratings[hi]):
            hi = dept
        if lo == "" or float(ratings[dept]) < float(ratings[lo]):
            lo = dept
    f["strong_dept"] = float(ratings[hi]) >= 62.0
    f["weak_dept"] = float(ratings[lo]) < 52.0 and float(ratings[hi]) >= 62.0
    ctx["strong"] = IMPACT.dept_name(hi).to_lower()
    ctx["strong_rating"] = str(int(ratings[hi]))
    ctx["weak"] = IMPACT.dept_name(lo).to_lower()
    _context_rivals(f, ctx)
    var star: Dictionary = {}
    for e in staff:
        if star.is_empty() or FStaff.overall(e) > FStaff.overall(star):
            star = e
    if not star.is_empty():
        ctx["star"] = String(star["name"])
        ctx["star_job"] = String(star.get("title", "engineer")).to_lower()
        ctx["star_quote"] = DIALOGUE.pick("crew", String(star["name"]), int(elapsed_campaign_days), ctx)
        f["star"] = true
    dialogue_cache = ctx
    dialogue_cache_key = key
    return ctx

func _context_rivals(f: Dictionary, ctx: Dictionary) -> void:
    var live: Array = []
    for row in val_table():
        if not bool((row as Dictionary).get("merged", false)):
            live.append(row)
    if live.size() >= 2:
        f["first"] = int(live[0]["idx"]) == -1
        f["last"] = int(live[-1]["idx"]) == -1
        if not bool(f["first"]):
            var r: Dictionary = rivals[int(live[0]["idx"])]
            f["rival_leads"] = true
            ctx["leader"] = String(r["name"])
            ctx["leader_founder"] = String(_founder(r)["name"])
            ctx["leader_quote"] = RivalFounders.line(_founder_kind(r), "dominant")
    var worst := 20.0
    for raw in rivals:
        var r: Dictionary = raw
        if bool(r.get("merged", false)):
            continue
        var mem := _founder_memory(r)
        var mood := RivalFounders.mood(mem)
        if mood == "grudge" and float(mem["grudge"]) >= worst:
            worst = float(mem["grudge"])
            f["grudge"] = true
            ctx["grudge_company"] = String(r["name"])
            ctx["grudge_founder"] = String(_founder(r)["name"])
            ctx["grudge_quote"] = RivalFounders.line(_founder_kind(r), "grudge")
        elif mood == "ally" and not bool(f.get("ally", false)):
            f["ally"] = true
            ctx["ally_company"] = String(r["name"])
            ctx["ally_founder"] = String(_founder(r)["name"])
            ctx["ally_quote"] = RivalFounders.line(_founder_kind(r), "ally")
        if not bool(f.get("rival_weak", false)) and String(_v193_rival_position(r)["band"]) == "DISTRESSED":
            f["rival_weak"] = true
            ctx["weak_company"] = String(r["name"])

## "Solar Array" -> "a Solar Array"; names that already read well stay.
func _spoken(n: String) -> String:
    if n.begins_with("the ") or n.begins_with("The ") or n.begins_with("a ") or n.begins_with("Your "):
        return n
    return ("an " if n.begins_with("R&D") or n.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + n

## Reps' opening lines: the usual ones, plus what is true today (twice, so
## you mostly hear about the day you are having).
func _dialogue_bank_for(entity: Dictionary, base: Array) -> Array:
    if player.is_empty() or not run_ready:
        return base
    var ctx := dialogue_context()
    var live := DIALOGUE.lines("rival" if String(entity.get("kind", "")) == "rival_rep" else "partner", ctx, false)
    return base + live + live

# -- the scouting book: a report on everyone ---------------------------------------------------------

## Everyone in the game: [{id, group, name, role, org}].
func scouting_people() -> Array:
    var out: Array = []
    if player.is_empty():
        return out
    out.append({"id": "you", "group": "YOUR TEAM", "name": _person_label(), "role": "Founder", "org": String(player["name"])})
    var c := _fr_company("player")
    for e in c.get("staff", []):
        out.append(_scout_row(e, "YOUR TEAM", String(player["name"])))
    out.append({"id": "bolt", "group": "YOUR TEAM", "name": "BOLT", "role": "Campus assistant", "org": String(player["name"])})
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        out.append({"id": "founder:%d" % i, "group": "FOUNDERS", "name": String(_founder(r)["name"]), "role": "Founder", "org": String(r["name"])})
    for raw in entities:
        var e: Dictionary = raw
        if String(e.get("kind", "")) == "rival_rep":
            out.append({"id": "rep:%d" % int(e["rival_idx"]), "group": "REPRESENTATIVES", "name": String(COMPANY_REPS[int(e["profile_idx"])]["name"]),
                "role": String(COMPANY_REPS[int(e["profile_idx"])]["title"]), "org": String(rivals[int(e["rival_idx"])]["name"])})
    for i in range(PARTNERS.size()):
        out.append({"id": "partner:%d" % i, "group": "REPRESENTATIVES", "name": String(PARTNER_REPS[i]["name"]), "role": "%s partner" % String(PARTNERS[i]["sector"]).capitalize(), "org": String(PARTNERS[i]["name"])})
    for i in range(COMPUTER_DEAL_COMPANIES.size()):
        out.append({"id": "supplier:%d" % i, "group": "REPRESENTATIVES", "name": String(COMPUTER_DEAL_COMPANIES[i]["rep"]), "role": "Supplier", "org": String(COMPUTER_DEAL_COMPANIES[i]["name"])})
    for i in range(rivals.size()):
        for e in _fr_company("r%d" % i).get("staff", []):
            out.append(_scout_row(e, "RIVAL STAFF", String(rivals[i]["name"])))
    for e in franchise.get("prospects", []):
        out.append(_scout_row(e, "MARKET + DRAFT", "Free agent"))
    for e in (franchise.get("draft", {}) as Dictionary).get("class", []):
        out.append(_scout_row(e, "MARKET + DRAFT", String((e as Dictionary).get("school", "Draft class"))))
    for i in range(Palettes.NPC_CAST.size()):
        out.append({"id": "cast:%d" % i, "group": "LOCALS", "name": String(Palettes.NPC_CAST[i]["name"]), "role": "Around the maps", "org": ""})
    for m in OM.ROBOTS:
        out.append({"id": "robot:%s" % String((m as Dictionary)["id"]), "group": "ROBOTS", "name": String(m["name"]), "role": String(m["type"]), "org": String(m["maker"])})
    var hof: Array = franchise.get("hof", [])
    for i in range(hof.size()):
        out.append({"id": "hof:%d" % i, "group": "HALL OF FAME", "name": String(hof[i]["name"]), "role": String(hof[i]["title"]), "org": String(hof[i]["company"])})
    return out

func _person_label() -> String:
    var n := person_name()
    return "You" if n == "boss" else n

func _scout_row(raw: Variant, group: String, org: String) -> Dictionary:
    var e: Dictionary = raw
    return {"id": "emp:%d" % int(e["id"]), "group": group, "name": String(e["name"]), "org": org,
        "role": "%s  •  %d OVR" % [String(FStaff.SPECIALTIES[String(e["specialty"])]["name"]), FStaff.overall(e)]}

## The report on one person: {name, role, org, ratings: [[label, value]],
## lines, quote, cast (portrait, -1 none)}, plus their background when they
## have one: {from, story, wants, ties: [[id, name, how they know them]]}.
## Every id scouting_people() lists has a report.
func scouting_report(id: String) -> Dictionary:
    var out := _scouting_file(id)
    if out.is_empty():
        return out
    var life: Dictionary = player_origin() if id == "you" else LORE.dossier(String(out["name"]))
    if life.is_empty() or id.begins_with("emp:") or id.begins_with("hof:"):
        return out
    out["from"] = String(life["from"])
    out["story"] = String(life["story"])
    out["wants"] = String(life["wants"])
    # Only people who are around: your own company's founder and
    # representative are never in your campaign.
    var ids := {}
    for row in scouting_people():
        var group := String(row["group"])
        if group in ["FOUNDERS", "REPRESENTATIVES", "LOCALS"] and not ids.has(String(row["name"])):
            ids[String(row["name"])] = String(row["id"])
    var ties: Array = []
    if id != "you":
        for tie in LORE.ties(String(out["name"]), ids):
            ties.append([String(ids[tie[0]]), String(tie[0]), String(tie[1])])
    out["ties"] = ties
    return out

## The past you picked on the new-campaign screen, or {} in a campaign saved
## before there was a choice. It is a story: it changes no numbers.
func player_origin() -> Dictionary:
    return LORE.origin(int(get_tree().get_meta("hashrace_character_origin", -1)))

## The colour a person is shown in: their company's, or their own suit's.
func scouting_accent(id: String) -> Color:
    var arg := id.get_slice(":", 1)
    match id.get_slice(":", 0):
        "you":
            return Color(CharacterCustomization.suit_color(int(player.get("suit_color_idx", CharacterCustomization.DEFAULT_SUIT_COLOR)))["color"])
        "bolt":
            return Color("ff7a1a")
        "founder", "rep":
            return COMPANY_ACCENTS[posmod(int(rivals[int(arg)].get("profile_idx", 0)), COMPANY_ACCENTS.size())]
        "partner":
            return PARTNER_ACCENTS[posmod(int(arg), PARTNER_ACCENTS.size())]
        "supplier":
            return Color(LORE.look(String(COMPUTER_DEAL_COMPANIES[int(arg)]["rep"])).get("accent", Color("ffd36e")))
        "cast":
            return Color(Palettes.NPC_CAST[posmod(int(arg), Palettes.NPC_CAST.size())]["accent"])
        "emp":
            return Color(Palettes.NPC_CAST[_om_cast(int(arg))]["accent"])
        "robot":
            return Color((SCOUT_ROBOTS.LOOKS.get(arg, {}) as Dictionary).get("light", Color("e4c23a")))
    return Color("ffcf72")

## Which cast member plays this person, or -1 when they have their own look.
func scouting_cast(id: String) -> int:
    var arg := id.get_slice(":", 1)
    match id.get_slice(":", 0):
        "emp":
            return _om_cast(int(arg))
        "cast":
            return int(arg)
        "rep", "partner":
            var kind := "rival_rep" if id.begins_with("rep:") else "partner_rep"
            var key := "rival_idx" if kind == "rival_rep" else "partner_idx"
            for raw in entities:
                if String((raw as Dictionary).get("kind", "")) == kind and int(raw[key]) == int(arg):
                    return _npc_cast_index(raw)
    return -1

var scouting_portraits: Dictionary = {}

## Head and shoulders for the report, or null (the frame shows initials).
func scouting_portrait(id: String, cast: int = -1) -> Texture2D:
    if cast >= 0:
        return _v191_portrait_texture(cast)
    var look: Dictionary = {}
    var key := id
    match id.get_slice(":", 0):
        "you":
            look = CharacterCustomization.look_for(player)
            key = "you:" + CharacterCustomization.look_key(player)
        "founder":
            key = String(_founder(rivals[int(id.get_slice(":", 1))])["name"])
            look = LORE.look(key)
        "supplier":
            key = String(COMPUTER_DEAL_COMPANIES[int(id.get_slice(":", 1))]["rep"])
            look = LORE.look(key)
        "bolt", "robot":
            if not scouting_portraits.has(key):
                var sheet: Texture2D = load(SCOUT_ROBOTS.SHEET_PATH) if key == "bolt" else SCOUT_ROBOTS.sheet(id.get_slice(":", 1))
                var head := AtlasTexture.new()
                head.atlas = sheet
                head.region = Rect2(6.0, 0.0, 36.0, 40.0)
                scouting_portraits[key] = head if sheet != null else null
            return scouting_portraits[key]
    if look.is_empty():
        return null
    if not scouting_portraits.has(key):
        var image := CharacterVariants.build_portrait_image(look)
        scouting_portraits[key] = ImageTexture.create_from_image(image) if image != null else null
    return scouting_portraits[key]

func _scouting_file(id: String) -> Dictionary:
    var arg := id.get_slice(":", 1)
    var day := int(elapsed_campaign_days)
    match id.get_slice(":", 0):
        "you":
            var led := legacy_scorecard()
            var c := _fr_company("player")
            return {"name": _person_label(), "role": "Founder", "org": String(player["name"]), "cast": -1,
                "ratings": [["Company rating", int(company_rating())], ["Brand", int(brand_rep())], ["Team morale", int(FStaff.average_morale(c.get("staff", [])))],
                    ["Staff average", int(FStaff.average_ovr(c.get("staff", [])))]],
                "lines": ["Started %s and has kept it running for %d days." % [String(player["name"]), day], "Career grade: %s." % String(led.get("grade", "?")),
                    "Runs %s machines with %d people and %s in the bank." % [_rgn_group(int(player.get("machines", 0))), (c.get("staff", []) as Array).size(), _rgn_money(float(player.get("cash", 0.0)))],
                    "Brand: %s." % brand_rep_tier().to_lower()], "quote": "One more site. Then I'll sleep."}
        "emp":
            return _scout_employee(int(arg))
        "bolt":
            return _scout_note("BOLT", "Campus assistant", String(player["name"]), SCOUT_BOOK.BOLT, SCOUT_BOOK.traits("BOLT", ["Know-how", "Patience"]), -1)
        "founder":
            var r: Dictionary = rivals[int(arg)]
            var fd := _founder(r)
            var a := RivalFounders.archetype(String(fd["archetype"]))
            var out := _scout_note(String(fd["name"]), "Founder  •  %s" % String(a["label"]), String(r["name"]), SCOUT_BOOK.note(SCOUT_BOOK.FOUNDERS, String(fd["name"])), SCOUT_BOOK.founder_traits(a), -1)
            var mem := _founder_memory(r)
            var mood := RivalFounders.mood(mem)
            (out["lines"] as Array).append("Handling: %s" % SCOUT_BOOK.founder_advice(a))
            (out["lines"] as Array).append({"ally": "With you: an ally.", "grudge": "With you: holds a grudge (%d of 100)." % int(mem["grudge"]), "neutral": "With you: neutral."}[mood])
            if not (mem.get("log", []) as Array).is_empty():
                (out["lines"] as Array).append("Remembers: %s" % String(mem["log"][0]))
            (out["lines"] as Array).append(_scout_company_line(r))
            return out
        "rep":
            var r2: Dictionary = rivals[int(arg)]
            var rep: Dictionary = {}
            var cast := -1
            for raw in entities:
                var e: Dictionary = raw
                if String(e.get("kind", "")) == "rival_rep" and int(e["rival_idx"]) == int(arg):
                    rep = COMPANY_REPS[int(e["profile_idx"])]
                    cast = _npc_cast_index(e)
            if rep.is_empty():
                return {}
            var o2 := _scout_note(String(rep["name"]), String(rep["title"]), String(r2["name"]), SCOUT_BOOK.note(SCOUT_BOOK.REPS, String(rep["name"])), SCOUT_BOOK.traits(String(rep["name"]), ["Know-how", "Network"]), cast)
            (o2["lines"] as Array).append(_scout_company_line(r2))
            return o2
        "partner":
            var p: Dictionary = PARTNERS[int(arg)]
            var pcast := -1
            for raw in entities:
                if String((raw as Dictionary).get("kind", "")) == "partner_rep" and int(raw["partner_idx"]) == int(arg):
                    pcast = _npc_cast_index(raw)
            var o3 := _scout_note(String(PARTNER_REPS[int(arg)]["name"]), "%s partner" % String(p["sector"]).capitalize(), String(p["name"]), SCOUT_BOOK.note(SCOUT_BOOK.PARTNER_REPS, String(PARTNER_REPS[int(arg)]["name"])),
                SCOUT_BOOK.traits(String(PARTNER_REPS[int(arg)]["name"]), ["Dealmaking", "Network"]), pcast)
            (o3["lines"] as Array).append("Signed with you." if signed_partners.has(String(p["id"])) else "On the table: %s. Signing also lifts %s." % [String(p["boost"]), IMPACT.gain_text(IMPACT.gain(purchase_ledger(), "partner:" + String(p["id"])))])
            return o3
        "supplier":
            var s: Dictionary = COMPUTER_DEAL_COMPANIES[int(arg)]
            return _scout_note(String(s["rep"]), "Supplier", String(s["name"]), SCOUT_BOOK.note(SCOUT_BOOK.SUPPLIERS, String(s["rep"])),
                [["Bargaining power", int(s["power"])], ["Greed", int(s["greed"])]] + SCOUT_BOOK.traits(String(s["rep"]), ["Dealmaking"]).slice(0, 3), -1)
        "cast":
            var n := String(Palettes.NPC_CAST[int(arg)]["name"])
            var o4 := _scout_note(n, "Around the maps", "", SCOUT_BOOK.note(SCOUT_BOOK.CAST, n), SCOUT_BOOK.traits(n, ["Know-how"]), int(arg))
            (o4["lines"] as Array).append("Talk of the day: \u201c%s\u201d" % local_says(int(arg)))
            return o4
        "robot":
            var m := OM.robot(arg)
            var rows: Array = []
            for attr in FStaff.ATTRIBUTES:
                rows.append([String(FStaff.ATTRIBUTE_NAMES[attr]), int((m["attrs"] as Dictionary)[attr])])
            rows.sort_custom(func(x, y) -> bool: return int(x[1]) > int(y[1]))
            return {"name": String(m["name"]), "role": String(m["type"]), "org": String(m["maker"]), "cast": -1, "ratings": rows.slice(0, 6),
                "lines": [String(m["desc"]), "Best tool: %s (%d)." % [String(rows[0][0]), int(rows[0][1])], "Needs work: %s (%d)." % [String(rows[-1][0]), int(rows[-1][1])],
                    "Can run your operations." if bool(m["can_lead"]) else "Patrols and inspects; can't manage people.",
                    "Owning one lifts %s." % IMPACT.gain_text(IMPACT.gain(purchase_ledger(), "robot:" + arg))], "quote": "Task complete. Awaiting next task."}
        "hof":
            var h: Dictionary = (franchise.get("hof", []) as Array)[int(arg)]
            return {"name": String(h["name"]), "role": String(h["title"]), "org": String(h["company"]), "cast": -1, "ratings": [["Peak rating", int(h["peak"])]],
                "lines": ["Retired in %d and entered the Hall of Fame." % int(h["year"]), "%s, with %d award%s." % [String(FStaff.SPECIALTIES[String(h["specialty"])]["name"]), int(h["awards"]), "" if int(h["awards"]) == 1 else "s"],
                    "Now: %s." % String(h["role"]).to_lower()], "quote": "The machines got faster. The questions didn't change."}
    return {}

func _scout_note(n: String, role: String, org: String, note: Array, ratings: Array, cast: int) -> Dictionary:
    return {"name": n, "role": role, "org": org, "cast": cast, "ratings": ratings, "lines": SCOUT_BOOK.note_lines(note), "quote": String(note[3])}

func _scout_company_line(r: Dictionary) -> String:
    if bool(r.get("merged", false)):
        return "The company: absorbed, no longer independent."
    return "The company: %s, %s machines, %.1f MW." % [String(_v193_rival_position(r)["band"]).to_lower(), _rgn_group(int(r.get("machines", 0))), float(r.get("mw", 0.0))]

func _scout_employee(emp_id: int) -> Dictionary:
    var who := franchise_person(emp_id)
    if who.is_empty():
        return {}
    var emp: Dictionary = who["emp"]
    var rows: Array = []
    for attr in FStaff.ATTRIBUTES:
        rows.append([String(FStaff.ATTRIBUTE_NAMES[attr]), int((emp["attrs"] as Dictionary)[attr])])
    rows.sort_custom(func(x, y) -> bool: return int(x[1]) > int(y[1]))
    var where := String(who["where"])
    var mine := where == "roster"
    # What a contract would take only matters while they don't have yours.
    var lines := franchise_report(emp_id).filter(func(l: String) -> bool: return not mine or not l.begins_with("Looking for"))
    if mine or where == "rival":
        lines.append("Mood: %s." % FStaff.mood(FStaff.morale(emp)).to_lower())
    if mine and int(research_lead().get("id", -1)) == emp_id and rnd_lab_level() > 0:
        lines.append("Leads your research program.")
    var org: String = {"roster": String(player["name"]), "market": "Free agent", "draft": String(emp.get("school", "Draft class")), "rival": String(_fr_company(String(who.get("key", ""))).get("name", ""))}[where]
    return {"name": String(emp["name"]), "role": "%s  •  %d OVR" % [String(emp.get("title", FStaff.SPECIALTIES[String(emp["specialty"])]["name"])), FStaff.overall(emp)], "org": org,
        "cast": _om_cast(emp_id), "ratings": rows.slice(0, 6), "lines": lines,
        "quote": DIALOGUE.pick("crew", String(emp["name"]), int(elapsed_campaign_days), dialogue_context()) if mine else ""}

func local_says(cast: int) -> String:
    return DIALOGUE.pick("local", String(Palettes.NPC_CAST[cast]["name"]), int(elapsed_campaign_days), dialogue_context())

## The maps' hover card, for a person.
func rgn_codex(ref: Dictionary) -> Dictionary:
    if String(ref.get("type", "")) != "person":
        return super.rgn_codex(ref)
    var cast := posmod(int(ref.get("cast", 0)), Palettes.NPC_CAST.size())
    var rep := scouting_report("cast:%d" % cast)
    var card := _rgn_card(String(rep["name"]).to_upper(), "SCOUTING REPORT", Color("ffcf72"))
    _rgn_row(card, "WHO", String((rep["lines"] as Array)[0]))
    if rep.has("from"):
        _rgn_row(card, "FROM", String(rep["from"]))
        _rgn_row(card, "WANTS", String(rep["wants"]), Color("8fd3ff"))
    _rgn_row(card, "BEST AT", String((rep["lines"] as Array)[1]).trim_prefix("Best at: "), Color("64ff8c"))
    _rgn_row(card, "WATCH", String((rep["lines"] as Array)[2]).trim_prefix("Watch out: "), Color("ff9f43"))
    _rgn_row(card, "SAYS", "\u201c%s\u201d" % local_says(cast), Color("b8dce5"))
    return card

# -- journal offers about your people -----------------------------------------------------------------

func _story_choice(choice: String) -> void:
    var staff: Array = _fr_company("player").get("staff", [])
    var cost: float = {"class_one": 40000.0, "class_all": 90000.0, "university": 120000.0}.get(choice, 0.0)
    if staff.is_empty() or String((campaign_story.state["pending"] as Dictionary).get("kind", "")) != "choice":
        return
    if float(player.get("cash", 0.0)) < cost:
        _rgn_toast("That costs %s." % _rgn_money(cost))
        return
    player["cash"] = float(player["cash"]) - cost
    var note := ""
    match choice:
        "profile":
            var star: Dictionary = staff[0]
            for e in staff:
                if FStaff.overall(e) > FStaff.overall(star):
                    star = e
            FStaff.shift_morale(star, 12.0, "featured in HASHWIRE")
            for e in staff:
                FStaff.shift_morale(e, 3.0)
            brand_state()["rep"] = clampf(brand_rep() + 3.0, 0.0, 100.0)
            note = "%s's profile runs: morale up across the team, brand reputation +3." % String(star["name"])
            _v193_post("A DAY WITH %s of %s: \"%s\"" % [String(star["name"]), String(player["name"]), DIALOGUE.pick("crew", String(star["name"]), int(elapsed_campaign_days), dialogue_context())], "STAFF")
        "class_one":
            var ratings: Dictionary = franchise_effects("player")["ratings"]
            var low := "mining_ops"
            for dept in FStaff.SPECIALTY_ORDER:
                if float(ratings[dept]) < float(ratings[low]):
                    low = dept
            var who := IMPACT.operator(staff, low)
            var attr := IMPACT.skill_for(low)
            who["attrs"][attr] = mini(FStaff.MAX_RATING, int(who["attrs"][attr]) + 2)
            note = "%s comes back with %s at %d." % [String(who["name"]), String(FStaff.ATTRIBUTE_NAMES[attr]), int(who["attrs"][attr])]
        "class_all":
            for e in staff:
                FStaff.add_xp(e, 60.0)
            note = "All %d of your people trained for a week." % staff.size()
        "university":
            _research_advance(25.0)
            note = "The students arrive. Research jumps ahead by 25 points."
    _fr_refresh_fx()
    dialogue_cache_key = ""
    campaign_story.finish(elapsed_campaign_days, note)
    _run_save()
    _refresh_ui()
    _story_present("HASHWIRE • YOUR PEOPLE", note, [{"label": "BACK TO JOURNAL", "call": Callable(self, "_story_open")}])

# ==========================================================================
# Fishing: a quiet hour by the water (systems/fishing.gd has the rules,
# scripts/fishing_spot.gd plays it, on this map and on the region maps)
# ==========================================================================

const FISHING = preload("res://systems/fishing.gd")
const FISHING_SPOT = preload("res://scripts/fishing_spot.gd")
const FISHING_DESK = preload("res://scripts/fishing_desk.gd")
var fishing: Node
var fishing_desk: CanvasLayer
var fishing_steer := false

## Rods, bait and the fish log, kept with the player's record in the save.
func fishing_state() -> Dictionary:
    return FISHING.state_of(player)

func fishing_buy_rod(id: String) -> String:
    var r := FISHING.rod(id)
    if r.is_empty():
        return "No such rod."
    var s := fishing_state()
    if id in s["rods"]:
        return "You already own the %s." % String(r["name"])
    var price := float(r["price"])
    if float(player.get("cash", 0.0)) < price:
        return "The %s costs $%d." % [String(r["name"]), int(price)]
    player["cash"] = float(player["cash"]) - price
    (s["rods"] as Array).append(id)
    s["rod"] = id
    _refresh_ui()
    return "Bought the %s for $%d. Walk up to any water and press F." % [String(r["name"]), int(price)]

func fishing_use_rod(id: String) -> String:
    var s := fishing_state()
    if not id in s["rods"]:
        return "You don't own that rod."
    s["rod"] = id
    return "The %s is in your hands." % String(FISHING.rod(id)["name"])

func fishing_use_bait(id: String) -> String:
    fishing_state()["bait"] = String(FISHING.bait(id)["id"])
    return "%s on the hook." % String(FISHING.bait(id)["name"])

func fishing_hour() -> float:
    return GameClock.hour_of(clock_now())

## Writes a catch in the log. A legend makes the news the first time.
func fishing_log_catch(caught: Dictionary, water: String) -> Dictionary:
    var out := FISHING.record(fishing_state(), caught, elapsed_campaign_days, water)
    var sp := FISHING.species(String(caught["id"]))
    if bool(out["first"]) and int(sp["rarity"]) == FISHING.LEGEND:
        _rgn_news("GONE FISHING: %s of %s landed the %s at %s, and let it go again." % [String(player.get("person_name", "The boss")), String(player["name"]),
            String(sp["name"]), String(FISHING.WATERS[water]["name"]).replace("The ", "the ")])
    return out

func _shop_rod_entries() -> Array:
    var out: Array = []
    var s := fishing_state()
    var cash := float(player.get("cash", 0.0))
    for r in FISHING.RODS:
        var id := String(r["id"])
        var own: bool = id in s["rods"]
        var using := own and String(s["rod"]) == id
        var actions: Array = []
        if not own:
            actions.append({"label": "BUY", "op": "rod_buy", "arg": 0, "enabled": cash >= float(r["price"])})
        elif not using:
            actions.append({"label": "USE THIS ROD", "op": "rod_use", "arg": 0, "enabled": true})
        out.append({"key": "rod:" + id, "kind": "rod", "id": id, "cat": "LEISURE", "name": String(r["name"]), "price": float(r["price"]),
            "art": "rod_" + id, "tag": "For fishing: press F by any water", "specs": [
                ["Line takes", "%d%% pull" % roundi(float(r["forgive"]) * 100.0)], ["Reel speed", "%d%%" % roundi(float(r["reel"]) * 100.0)],
                ["Time to answer a bite", "%.1f seconds" % float(r["hook"])], ["Rare fish", "%.1f× as likely" % float(r["luck"])]],
            "desc": String(r["blurb"]) + " Fishing is a pastime: every fish goes back, and the company never notices.", "lock": "", "needs": "",
            "next": "Six waters to try: the beaches here, the harbour, the lake, the river, the reservoir and the ice.",
            "owned": ("Yours, and in your hands." if using else "Yours.") if own else "Not owned.", "owned_count": 1 if own else 0, "actions": actions})
    return out

func fishing_open_box(tab: String = "") -> void:
    if not is_instance_valid(fishing_desk):
        fishing_desk = FISHING_DESK.new()
        add_child(fishing_desk)
        fishing_desk.call("setup", self)
        fishing_desk.visibility_changed.connect(func() -> void:
            if is_instance_valid(fishing):
                fishing.retackle())
    fishing_desk.call("open", tab)

# -- this map as the host of scripts/fishing_spot.gd ------------------------

const FISHING_FEET := Vector2(0.0, 43.0)

func fishing_world() -> Node:
    return self

func fishing_foot() -> Vector2:
    return rep_pos + FISHING_FEET

func fishing_facing() -> String:
    return rep_facing

func fishing_place(foot: Vector2, facing: String) -> void:
    _stop_walking()
    _cancel_pending_interaction()
    rep_pos = foot - FISHING_FEET
    rep_facing = facing

func fishing_water_at(point: Vector2) -> String:
    if not Rect2(Vector2.ZERO, WORLD_SIZE).has_point(point):
        return ""
    return "sea" if int(art_cells.get(Vector2i((point / ART_TILE_SIZE).floor()), TILE_GRASS)) == TILE_WATER else ""

func fishing_can_stand(foot: Vector2) -> bool:
    # Within the walker's own bounds (_walk). The grid goes by the middle of the
    # body; south of the sea the seat puts that over the water, on dry feet.
    var bounds := Rect2(Vector2(70.0, 120.0), WORLD_SIZE - Vector2(140.0, 190.0))
    return grid_nav != null and bounds.has_point(foot - FISHING_FEET) \
        and (grid_nav.world_is_walkable(foot - FISHING_FEET) or grid_nav.world_is_walkable(foot))

func fishing_free() -> bool:
    return run_ready and not _v228_desk_open() and not someone_talking() and not _negotiation_is_active() \
        and not (is_instance_valid(fishing_desk) and fishing_desk.visible and not (is_instance_valid(fishing) and fishing.active())) \
        and not (is_instance_valid(rgn_world_map) and rgn_world_map.visible) and not SceneManager.is_transitioning()

func fishing_atlas() -> Texture2D:
    return v165_player_display

func fishing_say(text: String) -> void:
    _rgn_toast(text)

func _fishing_process(delta: float) -> void:
    if not run_ready:
        return
    if fishing == null:
        fishing = FISHING_SPOT.new()
        add_child(fishing)
        fishing.setup(self)
    if is_instance_valid(fishing_desk) and fishing_desk.visible:
        return
    fishing.advance(delta, fishing_steer)
