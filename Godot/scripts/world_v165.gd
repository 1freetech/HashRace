extends "res://scripts/world_v164.gd"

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
const GasTurbineArt = preload("res://scripts/gas_turbine_art.gd")
const NuclearSmrArt = preload("res://scripts/nuclear_smr_art.gd")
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
    GasTurbineArt.ITEM_ID: GasTurbineArt,
    NuclearSmrArt.ITEM_ID: NuclearSmrArt,
}
# Generation blocks with their own campus pad. These are never also drawn as the
# HQ contract visual, so a deployed unit cannot appear twice.
const PAD_GENERATION_IDS := ["coal_plant", "gas_turbine", "nuclear_smr"]
# Modules placed by the even-spread finder instead of the clustered campus offsets.
const SPREAD_ENERGY_IDS := ["gas_turbine", "nuclear_smr"]
const SPREAD_GRID_STEP := 96.0
# Open ground kept walkable around every spread unit so the character can
# always circle it and nothing seals off a lane.
const SPREAD_WALK_RING := 48.0
# Spacing beyond this no longer counts as "more even"; nearer the campus wins.
const SPREAD_TARGET_GAP := 640.0
var gas_turbine_facing := 1
var gas_turbine_pad := Vector2.ZERO
var gas_turbine_rect := Rect2()
var gas_turbine_owned_cells: Array[Vector2i] = []

var nuclear_smr_facing := 1
var nuclear_smr_pad := Vector2.ZERO
var nuclear_smr_rect := Rect2()
var nuclear_smr_owned_cells: Array[Vector2i] = []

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
const V165_FIELD_OPERATOR_COLUMNS := 5
# Every crew member is the player model, drawn at the player's own scale so
# the cast reads as one consistent set of people (160x240 cells, feet at 232).
const CREW_DRAW_SIZE := Vector2(160.0, 240.0) * 0.44
const CREW_DRAW_ANCHOR := Vector2(80.0, 232.0) * 0.44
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
const CampusScenery = preload("res://scripts/campus_scenery.gd")
const CharacterVariants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
var v165_player_look_key := ""
const CampusAtmosphere = preload("res://scripts/campus_atmosphere.gd")
var campus_atmosphere: CanvasLayer
const SCENERY_CAMPUS_CLEARANCE := 700.0
var campus_terrain_layer: Node2D
var campus_scenery_built := false
# Each item: {"kind": int, "base": Vector2, "texture": Texture2D}
var campus_trees: Array[Dictionary] = []
var campus_ground_scenery: Array[Dictionary] = []
var campus_tree_blocked_cells: Array[Vector2i] = []
const CampusNpcMotion = preload("res://scripts/campus_npc_motion.gd")
const CampusNpcPlacement = preload("res://scripts/campus_npc_placement.gd")
const DatacenterAudit = preload("res://scripts/datacenter_audit.gd")
# v0.190 site safety: per-quarter passes for sites entered without full PPE.
var v190_site_passes: Dictionary = {}
var v190_safety_citations := 0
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
    for role in range(CampusNpcArt.ROLE_COUNT):
        var directions := {}
        var walk_directions := {}
        for facing in CampusNpcMotion.DIRECTIONS:
            directions[facing] = CampusNpcArt.make_texture(role, facing)
            # The player model's own four-pose walk cycle.
            var poses: Array[Texture2D] = [
                CampusNpcArt.make_texture(role, facing, 1),
                CampusNpcArt.make_texture(role, facing, 2),
                CampusNpcArt.make_texture(role, facing, 3),
                CampusNpcArt.make_texture(role, facing, 4),
            ]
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
    var texture := CharacterVariants.build_texture(CharacterCustomization.look_for(player))
    if texture == null:
        super._refresh_v144_player_texture()
        return
    v144_player_texture = texture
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
    set_meta("hashrace_campus_battery_sprite", true)

# The v0.157 campus anchor drew a short orphan road strip that led nowhere.
# Facilities already sit on aprons and the terrain shader draws real roads.
func _v157_draw_campus_ground(_origin: Vector2) -> void:
    pass

# Command Center: the authored ops-center frame at kiosk scale instead of a
# dark rectangle with a text label.
func _v128_draw_command_hut(pos: Vector2, accent: Color) -> void:
    var source := FacilityBuildingSheet.frame_rect(FacilityBuildingSheet.FRAME_COMMAND_CENTER)
    var size_value := Vector2(130.0, 104.0)
    var ground := pos.y + 34.0
    var dest := Rect2(VisualStack.snap_to_pixel(Vector2(pos.x - size_value.x * 0.5, ground - size_value.y)), size_value)
    draw_ellipse_shadow(Vector2(pos.x + 6.0, ground), 54.0, 7.0)
    draw_rect(Rect2(Vector2(dest.position.x + 8.0, ground - 6.0), Vector2(size_value.x - 16.0, 9.0)), Color("8d918a"), true)
    draw_rect(Rect2(Vector2(dest.position.x + 8.0, ground - 6.0), Vector2(size_value.x - 16.0, 2.0)), Color("b4b8ae"), true)
    draw_texture_rect_region(V166_FACILITY_SHEET, dest, source)
    draw_rect(Rect2(Vector2(dest.position.x + 20.0, ground + 3.0), Vector2(size_value.x - 40.0, 3.0)), accent, true)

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
    dialog_text.text = "$%d per unit  |  %.0f kW heat removal\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %.1f C  |  Facing %s\n" % [
        int(item.price), item.cooling_capacity_mw * 1000.0, int(player["cash"]), deployed, stored,
        _facility_temperature_c(), DryCoolerArt.FACINGS[cooler_facing]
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
    dialog_text.text = "$%d per unit  |  %.0f kW heat removal\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %.1f C  |  Facing %s\n" % [
        int(item.price), item.cooling_capacity_mw * 1000.0, int(player["cash"]), deployed, stored,
        _facility_temperature_c(), HydroLoopArt.FACINGS[hydro_loop_facing]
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
    dialog_text.text = "$%d per unit  |  %.0f kW load / %.0f kW heat\nCash $%d  |  Deployed %d  |  Stored %d\nFacility temperature %.1f C  |  Facing %s\n" % [
        int(item.price), item.power_draw_mw * 1000.0, item.heat_generated_mw * 1000.0, int(player["cash"]), deployed, stored,
        _facility_temperature_c(), AiRackArt.FACINGS[ai_rack_facing]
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
    if item_id == GasTurbineArt.ITEM_ID:
        return "GAS TURBINE %.0f MW" % mw
    if item_id == NuclearSmrArt.ITEM_ID:
        return "NUCLEAR SMR %.0f MW" % mw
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
    if item_id in [LpgGeneratorArt.ITEM_ID, GasTurbineArt.ITEM_ID]:
        previous_menu = "_open_energy_market"
    elif item_id in [CoalPlantArt.ITEM_ID, NuclearSmrArt.ITEM_ID]:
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
        GasTurbineArt.ITEM_ID: return gas_turbine_facing
        NuclearSmrArt.ITEM_ID: return nuclear_smr_facing
        _: return pumpjack_facing

func _turn_dedicated_power(item_id: String) -> void:
    var facing := (_dedicated_power_facing(item_id) + 1) % 4
    match item_id:
        GeothermalPlant.ITEM_ID: geothermal_facing = facing
        LpgGeneratorArt.ITEM_ID: lpg_facing = facing
        MethaneGeneratorArt.ITEM_ID: methane_facing = facing
        CoalPlantArt.ITEM_ID: coal_facing = facing
        BackupArt.ITEM_ID: backup_facing = facing
        GasTurbineArt.ITEM_ID: gas_turbine_facing = facing
        NuclearSmrArt.ITEM_ID: nuclear_smr_facing = facing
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
    _sync_gas_turbine_pad()
    _sync_nuclear_smr_pad()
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
    if center.distance_to(_player_hq_center()) <= 8.0 and primary in PAD_GENERATION_IDS \
        and infrastructure_inventory.deployed_quantity(primary) > 0:
        # Coal, gas turbine and SMR units already have their own pad; do not draw them twice.
        for id in ["solar_array", "wind_farm", OilPumpjack.ITEM_ID, "battery"]:
            if infrastructure_inventory.deployed_quantity(id) > 0:
                return id
        var contract := String(ENERGIES[int(player.get("energy_idx", 0))]["name"])
        var contract_visual: String = {"Natural Gas":"gas_turbine", "Hydro":"hydro_turbine", "Solar + Storage":"solar_array", "Nuclear PPA":"nuclear_smr"}.get(contract, "battery")
        if contract_visual in PAD_GENERATION_IDS and infrastructure_inventory.deployed_quantity(contract_visual) > 0:
            return "battery"
        return contract_visual
    return primary

func _v117_deployed_energy_ids() -> Array[String]:
    var ids := super._v117_deployed_energy_ids()
    for pad_id in PAD_GENERATION_IDS:
        ids.erase(pad_id)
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
    if item_id != GasTurbineArt.ITEM_ID and gas_turbine_pad != Vector2.ZERO:
        campus_exclusions.append(GasTurbineArt.destination(gas_turbine_pad).grow(10.0))
    if item_id != NuclearSmrArt.ITEM_ID and nuclear_smr_pad != Vector2.ZERO:
        campus_exclusions.append(NuclearSmrArt.destination(nuclear_smr_pad).grow(10.0))
    # Archive equipment is depth-sorted separately from ordinary entities.
    # Reserve its visible pixels too, including small non-blocking equipment.
    campus_exclusions.append_array(_archive_prop_visual_bounds())
    if item_id in SPREAD_ENERGY_IDS:
        return _find_spread_energy_pad(item_id, campus_exclusions)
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
        if not clear or not _dedicated_has_standing_room(art.destination(base), base, campus_exclusions):
            continue
        if item_id not in [HydroLoopArt.ITEM_ID, SubstationArt.ITEM_ID, BackupArt.ITEM_ID, FuelTankArt.ITEM_ID, TransformerArt.ITEM_ID] or _dedicated_equipment_approach(art.destination(base), base, campus_exclusions) != Vector2.INF:
            return base
    return Vector2.ZERO

# Even-spread placement for the gas turbine and SMR. Candidates come from a
# regular grid over the whole map. A candidate must sit on clear grass (no road,
# water, building, NPC or other equipment under the sprite), keep a walkable
# ring around its plinth, and be reachable on foot. Among those, the pad that
# is farthest from every existing power source wins (capped at
# SPREAD_TARGET_GAP), so units fan out evenly instead of clustering.
func _find_spread_energy_pad(item_id: String, exclusions: Array[Rect2]) -> Vector2:
    var art: GDScript = DEDICATED_POWER_ART[item_id]
    var origin := _energy_campus_origin()
    var others: Array[Vector2] = [origin]
    for pad in [pumpjack_pad, geothermal_pad, lpg_pad, methane_pad, coal_pad, cooler_pad, ai_rack_pad,
            hydro_loop_pad, substation_pad, backup_pad, kva_transformer_pad, fuel_tank_pad]:
        if pad != Vector2.ZERO:
            others.append(pad)
    if item_id != GasTurbineArt.ITEM_ID and gas_turbine_pad != Vector2.ZERO:
        others.append(gas_turbine_pad)
    if item_id != NuclearSmrArt.ITEM_ID and nuclear_smr_pad != Vector2.ZERO:
        others.append(nuclear_smr_pad)
    var bounds := Rect2(Vector2(64.0, 64.0), WORLD_SIZE - Vector2(128.0, 128.0))
    var candidates: Array = []
    var y := SPREAD_GRID_STEP
    while y < WORLD_SIZE.y:
        var x := SPREAD_GRID_STEP
        while x < WORLD_SIZE.x:
            var base: Vector2 = grid_nav.cell_to_world(grid_nav.world_to_cell(Vector2(x, y))) + Vector2(0.0, 8.0)
            x += SPREAD_GRID_STEP
            var dest: Rect2 = art.destination(base)
            if not bounds.encloses(dest) or not _spread_pad_clear(art, base, dest, exclusions):
                continue
            var gap := INF
            for other in others:
                gap = minf(gap, base.distance_to(other))
            var score := minf(gap, SPREAD_TARGET_GAP) - 0.12 * base.distance_to(origin)
            candidates.append([score, base])
        y += SPREAD_GRID_STEP
    candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
    var tried := 0
    for entry in candidates:
        var base: Vector2 = entry[1]
        var approach: Vector2 = base + Vector2(0.0, SPREAD_WALK_RING * 0.75)
        if not grid_nav.find_path(rep_pos, approach).is_empty():
            return base
        tried += 1
        if tried >= 160:
            break
    return Vector2.ZERO

func _spread_pad_clear(art: GDScript, base: Vector2, dest: Rect2, exclusions: Array[Rect2]) -> bool:
    var padded := dest.grow(24.0)
    for existing in exclusions:
        if padded.intersects(existing):
            return false
    # Half a tile of grass between the sprite and any road, lamp row or shore.
    for cell in _v165_cells_for_rect(dest.grow(grid_nav.cell_size * 0.5)):
        var tile := int(art_cells.get(_world_to_art_cell(grid_nav.cell_to_world(cell)), TILE_WATER))
        if tile == TILE_WATER or tile == TILE_ROAD:
            return false
    var foot: Rect2 = art.ground(base)
    if foot.grow(12.0).has_point(rep_pos + Vector2(0, 43)):
        return false
    var foot_cells := _v165_cells_for_rect(foot)
    for cell in foot_cells:
        var foot_tile := int(art_cells.get(_world_to_art_cell(grid_nav.cell_to_world(cell)), TILE_WATER))
        if not grid_nav.is_walkable(cell) or foot_tile == TILE_WATER or foot_tile == TILE_ROAD:
            return false
    # Walking ring: every side of the plinth must stay passable and most of the
    # ring open, so the unit never seals a lane or traps the character.
    var ring := foot.grow(SPREAD_WALK_RING)
    var ring_cells := _v165_cells_for_rect(ring)
    var open := 0
    var total := 0
    for cell in ring_cells:
        if cell in foot_cells:
            continue
        total += 1
        if grid_nav.is_walkable(cell):
            open += 1
    if total == 0 or float(open) / float(total) < 0.8:
        return false
    var half_ring := SPREAD_WALK_RING * 0.5
    for side in [Vector2(foot.get_center().x, foot.position.y - half_ring), Vector2(foot.get_center().x, foot.end.y + half_ring),
            Vector2(foot.position.x - half_ring, foot.get_center().y), Vector2(foot.end.x + half_ring, foot.get_center().y)]:
        if not grid_nav.world_is_walkable(side):
            return false
    for raw_entity in entities:
        var entity: Dictionary = raw_entity
        var kind := String(entity.get("kind", ""))
        var at := Vector2(entity.get("pos", Vector2.ZERO))
        var half := Vector2(70.0, 65.0)
        if WorldScale.is_building_kind(kind):
            half = WorldScale.size_for_kind(kind) * 0.5 + Vector2(24.0, 26.0)
        if padded.intersects(Rect2(at - half, half * 2.0)):
            return false
    return true

func _hydro_loop_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(HydroLoopArt.destination(base), base, existing)

func _substation_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(SubstationArt.destination(base), base, existing)

# Every dedicated unit needs a spot of open, reachable grass right beside it so
# the character can walk up to it (and so it never hugs a road with no verge).
const STANDING_OFFSETS := [Vector2(75, 42), Vector2(-75, 42), Vector2(56, 68), Vector2(-56, 68), Vector2(0, 78),
    Vector2(112, 15), Vector2(-112, 15), Vector2(88, -32), Vector2(-88, -32)]

func _dedicated_has_standing_room(destination: Rect2, base: Vector2, existing: Array[Rect2]) -> bool:
    var cover: Array[Rect2] = existing.duplicate()
    cover.append(destination)
    cover.append(Rect2(_energy_campus_origin() + Vector2(-384, -332), Vector2(316, 272)))
    for nearby in entities:
        if WorldScale.is_building_kind(nearby["kind"]):
            cover.append(WorldScale.visual_rect(nearby["kind"], nearby["pos"]))
    for offset in STANDING_OFFSETS:
        var at: Vector2 = base + offset
        if not CampusNpcPlacement.on_land(self, at):
            continue
        var figure := Rect2(at - Vector2(24, 28), Vector2(48, 72))
        var clear := true
        for b in cover:
            if figure.intersects(b):
                clear = false
                break
        if clear and not grid_nav.find_path(rep_pos, at).is_empty():
            return true
    return false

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
    if geothermal_pad == Vector2.ZERO or rep_pos.distance_to(geothermal_pad) > 560.0:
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
    if lpg_pad == Vector2.ZERO or rep_pos.distance_to(lpg_pad) > 560.0:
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
    if methane_pad == Vector2.ZERO or rep_pos.distance_to(methane_pad) > 560.0:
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
    if coal_pad == Vector2.ZERO or rep_pos.distance_to(coal_pad) > 560.0:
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
    if cooler_pad == Vector2.ZERO or rep_pos.distance_to(cooler_pad) > 560.0:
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
    if hydro_loop_pad == Vector2.ZERO or rep_pos.distance_to(hydro_loop_pad) > 560.0:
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
    if substation_pad == Vector2.ZERO or rep_pos.distance_to(substation_pad) > 560.0:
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
    if backup_pad == Vector2.ZERO or rep_pos.distance_to(backup_pad) > 560.0:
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
    if fuel_tank_pad == Vector2.ZERO or rep_pos.distance_to(fuel_tank_pad) > 560.0:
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
    if kva_transformer_pad == Vector2.ZERO or rep_pos.distance_to(kva_transformer_pad) > 560.0:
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

func _sync_gas_turbine_pad() -> void:
    if infrastructure_inventory.deployed_quantity(GasTurbineArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in gas_turbine_owned_cells:
                grid_nav.set_blocked(cell, false)
        gas_turbine_owned_cells.clear()
        gas_turbine_pad = Vector2.ZERO
        gas_turbine_rect = Rect2()
        return
    if gas_turbine_pad != Vector2.ZERO:
        return
    gas_turbine_pad = _find_dedicated_power_pad(GasTurbineArt.ITEM_ID)
    if gas_turbine_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(GasTurbineArt.ground(gas_turbine_pad)):
        if grid_nav.is_walkable(cell):
            gas_turbine_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_gas_turbine_plant() -> void:
    gas_turbine_rect = Rect2()
    if gas_turbine_pad == Vector2.ZERO or not _campus_rect_visible(GasTurbineArt.destination(gas_turbine_pad)):
        return
    var frame := GasTurbineArt.texture(gas_turbine_facing)
    if frame == null:
        return
    gas_turbine_rect = GasTurbineArt.destination(gas_turbine_pad)
    draw_ellipse_shadow(gas_turbine_pad, 52.0, 8.0)
    _draw_grounded_approved_energy(frame, gas_turbine_rect, GasTurbineArt.ground(gas_turbine_pad))

func _sync_nuclear_smr_pad() -> void:
    if infrastructure_inventory.deployed_quantity(NuclearSmrArt.ITEM_ID) == 0:
        if grid_nav != null:
            for cell in nuclear_smr_owned_cells:
                grid_nav.set_blocked(cell, false)
        nuclear_smr_owned_cells.clear()
        nuclear_smr_pad = Vector2.ZERO
        nuclear_smr_rect = Rect2()
        return
    if nuclear_smr_pad != Vector2.ZERO:
        return
    nuclear_smr_pad = _find_dedicated_power_pad(NuclearSmrArt.ITEM_ID)
    if nuclear_smr_pad == Vector2.ZERO:
        return
    for cell in _v165_cells_for_rect(NuclearSmrArt.ground(nuclear_smr_pad)):
        if grid_nav.is_walkable(cell):
            nuclear_smr_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _draw_nuclear_smr_plant() -> void:
    nuclear_smr_rect = Rect2()
    if nuclear_smr_pad == Vector2.ZERO or not _campus_rect_visible(NuclearSmrArt.destination(nuclear_smr_pad)):
        return
    var frame := NuclearSmrArt.texture(nuclear_smr_facing)
    if frame == null:
        return
    nuclear_smr_rect = NuclearSmrArt.destination(nuclear_smr_pad)
    draw_ellipse_shadow(nuclear_smr_pad, 72.0, 10.0)
    _draw_grounded_approved_energy(frame, nuclear_smr_rect, NuclearSmrArt.ground(nuclear_smr_pad))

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
    if ai_rack_pad == Vector2.ZERO or rep_pos.distance_to(ai_rack_pad) > 560.0:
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
    _draw_gas_turbine_plant()
    _draw_nuclear_smr_plant()
    pumpjack_rect = Rect2()
    if pumpjack_pad == Vector2.ZERO or rep_pos.distance_to(pumpjack_pad) > 560.0:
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

# v0.189 player presentation: same approved sheet, poses and walk timing, drawn
# at the supporting cast's scale, centred on the torso (no side-walk jitter or
# jump when turning) and grounded by a shadow directly under the feet.
const PLAYER_DRAW_SCALE := 0.44

func _draw_player_figure(pos: Vector2) -> void:
    _refresh_v144_player_texture()
    if v144_player_texture == null:
        return
    var moving := not rep_animation_state.ends_with("_idle")
    var frame := DefaultPlayerSheetV144.walk_frame(moving, rep_step_phase)
    var region := DefaultPlayerSheetV144.frame_region(rep_facing, frame)
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0))
    var anchor := Vector2(DefaultPlayerSheetV144.body_anchor_x(region), float(region.size.y))
    var dest := Rect2(VisualStack.snap_to_pixel(foot - anchor * PLAYER_DRAW_SCALE), Vector2(region.size) * PLAYER_DRAW_SCALE)
    # draw_ellipse_shadow() adds the campus sun offset meant for buildings;
    # a standing figure's shadow belongs under its feet.
    draw_ellipse_shadow(foot - V157_SHADOW_OFFSET + Vector2(1.0, -2.0), 21.0, 6.0)
    draw_texture_rect_region(v144_player_texture, dest, Rect2(region))
    set_meta("hashrace_player_torso_anchored", true)

# The RPG layer's debug facing arrow (a green line and dot) was still drawn
# through the player's face, chest or hair. The sprite already shows facing.
func _draw_direction_state() -> void:
    pass

# Representatives without authored art are drawn as members of the supporting
# cast: the same chibi build as the player with their own skin, hair and outfit.
# Each one keeps a stable identity and turns to face the player nearby.
var npc_cast_current: Dictionary = {}
var npc_cast_assignment: Dictionary = {}

func _npc_cast_index(entity: Dictionary) -> int:
    if npc_cast_assignment.is_empty():
        var next := 0
        for raw in entities:
            var e: Dictionary = raw
            var kind := String(e.get("kind", ""))
            if kind == "partner_rep" or kind == "rival_rep":
                npc_cast_assignment[String(e.get("name", ""))] = next % CharacterVariants.cast_size()
                next += 1
    var key := String(entity.get("name", ""))
    if not npc_cast_assignment.has(key):
        npc_cast_assignment[key] = absi(key.hash()) % CharacterVariants.cast_size()
    return int(npc_cast_assignment[key])

func _npc_cast_facing(pos: Vector2) -> String:
    var to_player := rep_pos - pos
    if to_player.length() > 240.0:
        return "down"
    if absf(to_player.x) > absf(to_player.y) * 1.2:
        return "right" if to_player.x > 0.0 else "left"
    return "down" if to_player.y > 0.0 else "up"

func _draw_npc_cast_member(pos: Vector2, entity: Dictionary) -> void:
    var tex := CharacterVariants.cast_texture()
    var person := _npc_cast_index(entity)
    var facing := _npc_cast_facing(pos)
    var source := CharacterVariants.cast_region(person, facing, 0)
    var scale_value := 0.88  # half-res cast cells at the player's 0.44 scale
    var size_value := source.size * scale_value
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0))
    var anchor := Vector2(Palettes.CAST_FOOT) * scale_value
    draw_ellipse_shadow(foot + Vector2(0.0, 1.0), 24.0, 7.0)
    draw_texture_rect_region(tex, Rect2(foot - anchor, size_value), source)
    set_meta("hashrace_npc_cast_drawn", true)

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

    # v0.190: work clothes, no scanner lens (glasses and scouters are optional gear).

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
    dialog_text.text = "%s represents %s. Contract: %s. Listed value $%d. Relationship %d/100. Status: %s." % [
        String(rep["name"]), String(partner["sector"]), String(partner["boost"]), int(partner["cost"]),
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
    company_news = "CONTRACT CLOSED with %s for $%d • relationship %d/100 • %s" % [
        String(partner["name"]), int(roundf(final_cost)), _v165_partner_relationship(partner_id), String(partner["boost"])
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
        return
    var relationship := _v165_rival_relationship(rival_idx)
    super._open_rival_rep(entity)
    var contract_count := _v165_rival_contract_count(rival_idx)
    dialog_text.text += "\n\nRELATIONSHIP %d/100 • ACTIVE CONTRACTS %d\nBetter history improves deal leverage and merger positioning. Choose the resource you actually need." % [relationship, contract_count]
    if PpeCatalog.is_equipped(player, "scouter"):
        dialog_text.text += "\nSCOUTER SCAN: %d machines • %.2f MW • %.1f acres • cash $%s." % [int(rival.get("machines", 0)), float(rival.get("mw", 0.0)), float(rival.get("acres", 0.0)), PpeCatalog._money(float(rival.get("cash", 0.0)))]
    var actions: Array = [
        {"label":"HOSTING CONTRACT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "hosting")},
        {"label":"POWER CONTRACT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "power")},
        {"label":"BUY ASIC LOT", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "asics")},
        {"label":"CAPACITY SWAP", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "capacity")},
        {"label":"VIEW COMPANY", "call":Callable(self, "_open_rival").bind(entity)}
    ]
    if not merger_used:
        actions.append({"label":"PROPOSE MERGER", "call":Callable(self, "_merge_rival").bind(rival_idx)})
    _set_actions(actions)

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
        "opponent_name":String(rival.get("name", "Rival Miner")),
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
    company_news = "%s opened %s talks. Relationship %d/100." % [String(rival.get("name", "Rival")), String(context["deal_label"]), relationship]
    _feedback(company_news)
    return negotiation_manager.call("launch", self, context) as Node

func _on_negotiation_resolved(result: Dictionary) -> void:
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
    player["cash"] = float(player.get("cash", 0.0)) - cost
    player["mw"] = float(player.get("mw", 0.0)) + reward_mw
    player["machines"] = int(player.get("machines", 0)) + reward_machines
    var rival: Dictionary = rivals[rival_idx]
    rival["cash"] = float(rival.get("cash", 0.0)) + cost
    if deal_type == "rival_asics" and reward_machines > 0:
        rival["machines"] = maxi(0, int(rival.get("machines", 0)) - reward_machines)
    rivals[rival_idx] = rival
    _v165_set_rival_relationship(rival_idx, relationship + 7)
    _v165_record_rival_contract(result)
    company_news = "DEAL CLOSED with %s: %s for $%d • relationship %d/100." % [String(rival.get("name", "rival")), String(result.get("target_asset_label", "contract")), int(roundf(cost)), _v165_rival_relationship(rival_idx)]
    _feedback(company_news)
    _refresh_ui()

func _merger_acceptance_chance(rival: Dictionary, offer_price: float) -> float:
    var base := super._merger_acceptance_chance(rival, offer_price)
    var rival_idx := rivals.find(rival)
    if rival_idx < 0:
        return base
    var relationship := _v165_rival_relationship(rival_idx)
    return clampf(base + (float(relationship) - 50.0) * 0.20, 1.0, 99.0)

func debug_v165_rival_relationship_ready() -> bool:
    return V165_RIVAL_RELATIONSHIP_REVISION == 1 \
        and has_method("_v165_start_rival_deal") \
        and has_method("_v165_rival_relationship") \
        and is_instance_valid(negotiation_manager)

# The archive equipment-fault layer (hydrant, truck scale, cable reel props and
# their survey) was removed. Older saves can still carry a fault that no longer
# has anything on the map to repair, so clear it instead of applying it.
func _equipment_uptime_penalty() -> float:
    if not player.is_empty():
        player.erase("equipment_uptime_penalty")
        player.erase("equipment_fault_repair_cost")
    return 0.0

func _uptime_without_grid_penalty() -> float:
    var base := super._uptime_without_grid_penalty()
    return clampf(base - _equipment_uptime_penalty() + _ppe_uptime_adjustment(), 0.60, 0.999)

# v0.190: you lead the crew by example. Every missing piece of mining-site PPE
# costs 1% uptime (stop-work orders and near-miss stand-downs, capped at 3%);
# a worn HashScan Scouter adds 0.5% from predictive fault scanning.
func _ppe_uptime_adjustment() -> float:
    if player.is_empty():
        return 0.0
    var missing := PpeCatalog.missing_for(player, "mining").size()
    var adjustment := -minf(0.03, 0.01 * float(missing))
    if PpeCatalog.is_equipped(player, "scouter"):
        adjustment += 0.005
    return adjustment

# ------------------------------------------------------------------
# v0.190 site safety check, institution equipment and Site Supply
# ------------------------------------------------------------------
func _open_entity(idx: int) -> void:
    if idx < 0 or idx >= entities.size():
        super._open_entity(idx)
        return
    var entity: Dictionary = entities[idx]
    var profile := PpeCatalog.profile_for(entity, PARTNERS)
    if profile != "" and profile != "office" and not PpeCatalog.missing_for(player, profile).is_empty() \
        and int(v190_site_passes.get(idx, -1)) != turn:
        _open_site_safety_check(idx, profile)
        return
    super._open_entity(idx)
    _v190_annotate_site(entity, profile)

func _open_site_safety_check(idx: int, profile: String) -> void:
    selected_entity_idx = idx
    var entity: Dictionary = entities[idx]
    var info: Dictionary = PpeCatalog.SITE_PROFILES[profile]
    var missing := PpeCatalog.missing_for(player, profile)
    var cost := PpeCatalog.gear_up_cost(player, profile)
    dialog_title.text = "SITE SAFETY CHECK // %s" % String(entity["name"])
    dialog_text.text = "%s. %s\nRequired PPE: %s.\nYou are missing: %s.\nGearing up costs about $%s at Site Supply. Walking in without it is a $%s citation." % [
        String(info["label"]), String(info["why"]), PpeCatalog.describe_tags(info["require"]), PpeCatalog.describe_tags(missing),
        PpeCatalog._money(cost), PpeCatalog._money(float(info["fine"]))]
    _set_actions([
        {"label":"GEAR UP $%s" % PpeCatalog._money(cost), "call":Callable(self, "_v190_gear_up_and_enter").bind(idx, profile)},
        {"label":"SITE SUPPLY", "call":Callable(self, "_v190_open_site_supply").bind(profile)},
        {"label":"ENTER ANYWAY (-$%s)" % PpeCatalog._money(float(info["fine"])), "call":Callable(self, "_v190_enter_without_ppe").bind(idx, profile)},
    ])
    if navigation_installed:
        _activate_workspace("dialog")
    set_meta("hashrace_v190_last_safety_check", profile)

func _v190_gear_up_and_enter(idx: int, profile: String) -> void:
    var result := PpeCatalog.gear_up(player, profile)
    queue_redraw()
    _refresh_ui()
    if not Array(result["missing"]).is_empty():
        _feedback("Not enough cash to gear up. Still missing: %s." % PpeCatalog.describe_tags(result["missing"]))
        _open_site_safety_check(idx, profile)
        return
    _feedback("Geared up: %s ($%s)." % [", ".join(result["items"]), PpeCatalog._money(float(result["spent"]))])
    _open_entity(idx)

func _v190_open_site_supply(profile: String = "mining") -> void:
    _show_gear_locker(profile)

func _v190_enter_without_ppe(idx: int, profile: String) -> void:
    var fine := float(Dictionary(PpeCatalog.SITE_PROFILES[profile])["fine"])
    player["cash"] = float(player["cash"]) - fine
    v190_safety_citations += 1
    player["safety_citations"] = v190_safety_citations
    v190_site_passes[idx] = turn
    _feedback("Safety citation: $%s for entering a %s without PPE (%d this campaign)." % [PpeCatalog._money(fine), String(PpeCatalog.SITE_PROFILES[profile]["label"]).to_lower(), v190_safety_citations])
    _refresh_ui()
    _open_entity(idx)

func _v190_annotate_site(entity: Dictionary, profile: String) -> void:
    if not is_instance_valid(dialog_text):
        return
    var kind := String(entity.get("kind", ""))
    var lines: Array = []
    if profile != "":
        var info: Dictionary = PpeCatalog.SITE_PROFILES[profile]
        if Array(info["require"]).is_empty():
            lines.append("SITE SAFETY // %s: no site PPE needed." % String(info["label"]))
        else:
            var missing := PpeCatalog.missing_for(player, profile)
            lines.append("SITE SAFETY // %s: %s" % [String(info["label"]), "PPE compliant." if missing.is_empty() else "WORKING WITHOUT " + PpeCatalog.describe_tags(missing).to_upper()])
    if kind == "hq":
        var audit := DatacenterAudit.report(infrastructure_inventory, player)
        var ppe_adjust := _ppe_uptime_adjustment()
        lines[0] = "SITE // PPE %s  •  DATA CENTER %d/%d systems%s" % [
            "OK" if PpeCatalog.missing_for(player, "mining").is_empty() else "MISSING (%.1f%% uptime)" % (-minf(ppe_adjust, 0.0) * 100.0),
            Array(audit["ready"]).size(), int(audit["total"]), "  •  SITE AUDIT for details" if not Array(audit["missing"]).is_empty() else ""]
        _v190_add_action("SITE AUDIT", Callable(self, "_v190_open_site_audit"))
    else:
        var key := PpeCatalog.equipment_key(entity, PARTNERS)
        if PpeCatalog.INSTITUTION_EQUIPMENT.has(key):
            lines.append("ON SITE: " + ", ".join(PpeCatalog.INSTITUTION_EQUIPMENT[key]) + ".")
    if kind == "machines":
        _v190_add_action("SITE SUPPLY (PPE)", Callable(self, "_v190_open_site_supply").bind("mining"))
    if not lines.is_empty():
        if kind == "hq":
            dialog_text.text = "\n".join(lines) + "\n\n" + dialog_text.text
        else:
            dialog_text.text += "\n\n" + "\n".join(lines)

func _v190_open_site_audit() -> void:
    var rows: Array = []
    var ready := 0
    for raw in DatacenterAudit.SYSTEMS:
        var system: Dictionary = raw
        var ok := DatacenterAudit.system_ready(system, infrastructure_inventory, player)
        if ok:
            ready += 1
        var names: Array = []
        for id in system["items"]:
            var info: Dictionary = infrastructure_inventory.item(String(id))
            if not info.is_empty():
                names.append(String(info["name"]))
        rows.append({"ok":ok, "text":"%s  %s\n      %s" % ["[OK]" if ok else "[  ]", String(system["name"]).to_upper(), ", ".join(names)]})
    var ppe_missing := PpeCatalog.missing_for(player, "mining")
    rows.append({"ok":ppe_missing.is_empty(), "text":"%s  CREW PPE\n      %s" % ["[OK]" if ppe_missing.is_empty() else "[  ]", "Hard hat, safety glasses, hearing protection, safety-toe boots" if ppe_missing.is_empty() else "Missing " + PpeCatalog.describe_tags(ppe_missing)]})
    _show_report_panel("DATA CENTER AUDIT // %d OF %d SYSTEMS" % [ready, DatacenterAudit.SYSTEMS.size()], rows)
    dialog_title.text = "DATA CENTER AUDIT // EVERY SYSTEM ON SITE"
    dialog_text.text = "%d of %d data center systems are in place. Green rows are done; amber rows list the equipment that completes them." % [ready, DatacenterAudit.SYSTEMS.size()]
    _set_actions([
        {"label":"INFRASTRUCTURE", "call":Callable(self, "_v190_open_infrastructure")},
        {"label":"SITE SUPPLY (PPE)", "call":Callable(self, "_v190_open_site_supply").bind("mining")},
    ])
    if navigation_installed:
        _activate_workspace("dialog")

func _v190_open_infrastructure() -> void:
    _open_infrastructure_inventory()

func _v190_add_action(label: String, callback: Callable) -> void:
    if not is_instance_valid(action_row):
        return
    var button := Button.new()
    button.custom_minimum_size = Vector2(190.0, 42.0)
    button.text = label
    button.add_theme_font_size_override("font_size", 12)
    button.add_theme_color_override("font_color", Color("c6f03a"))
    button.pressed.connect(callback)
    action_row.add_child(button)

const CAST_PORTRAITS_PATH := "res://art/characters/npc_cast_portraits.png"

# v0.190 negotiation table: full-resolution portrait frames of the player model
# and the counterparty. Each portrait gives an idle frame and an "action"
# frame (mid-stride, leaning in) that the scene shows when that side moves.
func negotiation_portraits(context: Dictionary) -> Dictionary:
    _refresh_v144_player_texture()
    var out := {}
    if v144_player_texture != null:
        out["player_portrait"] = {"texture":v144_player_texture,
            "idle":Rect2(DefaultPlayerSheetV144.frame_region("down", 0)),
            "action":Rect2(DefaultPlayerSheetV144.frame_region("down", 2))}
    var entity := {}
    var rival_idx := int(context.get("rival_idx", -1))
    var partner_idx := int(context.get("partner_idx", -1))
    for raw in entities:
        var e: Dictionary = raw
        var kind := String(e.get("kind", ""))
        if rival_idx >= 0 and kind == "rival_rep" and int(e.get("rival_idx", -1)) == rival_idx:
            entity = e
        elif partner_idx >= 0 and kind == "partner_rep" and int(e.get("partner_idx", -1)) == partner_idx:
            entity = e
    if not entity.is_empty():
        # Sit across from the actual representative, not just a company name.
        if String(entity.get("kind", "")) == "rival_rep":
            out["opponent_name"] = String(entity.get("name", context.get("opponent_name", "")))
            out["counterparty_role"] = String(entity.get("subtitle", "RIVAL MINER")).to_upper()
        var portrait := _v190_crew_portrait(entity)
        if not portrait.is_empty():
            out["opponent_portrait"] = portrait
    return out

func _v190_crew_portrait(entity: Dictionary) -> Dictionary:
    var cell := Vector2(160, 240)
    for art in [JunoArt, ImaniArt, RookArt]:
        if art.matches(entity) and art.sheet() != null:
            return {"texture":art.sheet(), "idle":Rect2(Vector2.ZERO, cell), "action":Rect2(Vector2(cell.x * 2, 0), cell)}
    if _is_utility_field_operator(entity):
        return {"texture":V165_FIELD_OPERATOR_SHEET, "idle":Rect2(Vector2.ZERO, cell), "action":Rect2(Vector2(cell.x * 2, 0), cell)}
    var role := _campus_role_for(entity)
    if role >= 0 and ResourceLoader.exists(CampusNpcArt.ATLAS_PATH):
        return {"texture":load(CampusNpcArt.ATLAS_PATH), "idle":Rect2(CampusNpcArt.region(role, "down", 0)), "action":Rect2(CampusNpcArt.region(role, "down", 2))}
    if ResourceLoader.exists(CAST_PORTRAITS_PATH):
        var person := _npc_cast_index(entity)
        return {"texture":load(CAST_PORTRAITS_PATH), "idle":Rect2(Vector2(0, cell.y * person), cell), "action":Rect2(Vector2(cell.x * 2, cell.y * person), cell)}
    return {}

func debug_v190_ppe_ready() -> bool:
    return PpeCatalog.ITEMS.size() >= 18 and DatacenterAudit.SYSTEMS.size() >= 12 \
        and CharacterVariants.gear_ready() and debug_gear_locker_ready()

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
    super._process(delta)
    if not campus_scenery_built:
        _build_campus_scenery()
    _update_campus_role_motion(delta)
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
    if JunoArt.matches(entity) and JunoArt.sheet() != null:
        var anchor: Vector2 = entity["pos"]
        var foot := VisualStack.snap_to_pixel(anchor + Vector2(0, 43) + juno_motion.offset)
        var cell := JunoArt.frame(juno_motion.draw_facing, juno_motion.walking, juno_motion.walk_pose())
        draw_ellipse_shadow(foot + Vector2(0, 2), 16.0, 5.0)
        draw_texture_rect_region(JunoArt.sheet(), Rect2(foot - CREW_DRAW_ANCHOR, CREW_DRAW_SIZE), JunoArt.region(cell))
        _draw_neon_character_name(anchor, String(entity["name"]))
        juno_frame_drawn = cell
        return
    if ImaniArt.matches(entity) and ImaniArt.sheet() != null:
        var anchor: Vector2 = entity["pos"]
        var foot := VisualStack.snap_to_pixel(anchor + Vector2(0, 43) + imani_motion.offset)
        var cell := ImaniArt.frame(imani_motion.draw_facing, imani_motion.walking, imani_motion.walk_pose())
        draw_ellipse_shadow(foot + Vector2(0, 2), 16.0, 5.0)
        draw_texture_rect_region(ImaniArt.sheet(), Rect2(foot - CREW_DRAW_ANCHOR, CREW_DRAW_SIZE), ImaniArt.region(cell))
        _draw_neon_character_name(anchor, String(entity["name"]))
        imani_frame_drawn = cell
        return
    if RookArt.matches(entity) and RookArt.sheet() != null:
        var anchor: Vector2 = entity["pos"]
        var foot := VisualStack.snap_to_pixel(anchor + Vector2(0, 43) + rook_motion.offset)
        var cell := RookArt.frame(rook_motion.draw_facing, rook_motion.walking, rook_motion.walk_pose())
        draw_ellipse_shadow(foot + Vector2(0, 2), 16.0, 5.0)
        draw_texture_rect_region(RookArt.sheet(), Rect2(foot - CREW_DRAW_ANCHOR, CREW_DRAW_SIZE), RookArt.region(cell))
        _draw_neon_character_name(anchor, String(entity["name"]))
        rook_frame_drawn = cell
        return
    var role := _campus_role_for(entity)
    if campus_role_textures.has(role):
        var position_on_map: Vector2 = entity["pos"]
        var motion: CampusNpcMotion = campus_role_motion[role]
        var facing := motion.draw_facing
        var role_frames: Dictionary = campus_role_textures[role]
        var texture: Texture2D = role_frames.get(facing, role_frames["down"])
        if motion.walking:
            texture = campus_walk_textures[role][facing][motion.walk_pose()]
        # Keep the existing sorted entity pass and the original hit target.
        var foot := VisualStack.snap_to_pixel(position_on_map + Vector2(0.0, 43.0) + motion.offset)
        draw_ellipse_shadow(foot + Vector2(0.0, 2.0), 18.0, 6.0)
        draw_texture_rect(texture, Rect2(foot - CREW_DRAW_ANCHOR, CREW_DRAW_SIZE), false)
        _draw_neon_character_name(position_on_map, String(entity["name"]))
        campus_roles_drawn[role] = facing
        return
    # The utility operator uses its own authored sheet, now with the same
    # obstacle-aware greeting movement as the other campus representatives.
    if _is_utility_field_operator(entity):
        var pos: Vector2 = entity["pos"]
        _v165_draw_field_operator(pos, field_operator_motion)
        _draw_neon_character_name(pos, String(entity["name"]))
        return
    npc_visual_seed_anchor = entity.get("npc_visual_seed_anchor", Vector2.INF)
    npc_cast_current = entity
    super._draw_stationary_rep(entity)
    npc_cast_current = {}
    npc_visual_seed_anchor = Vector2.INF

func _is_utility_field_operator(entity: Dictionary) -> bool:
    if String(entity.get("kind", "")) != "partner_rep":
        return false
    var index := int(entity.get("partner_idx", -1))
    return index >= 0 and index < PARTNERS.size() and String(PARTNERS[index]["id"]) == "utility"

func _field_operator_frame(motion: CampusNpcMotion) -> Vector2i:
    var row: int = V165_FIELD_OPERATOR_ROWS_BY_FACING.get(motion.draw_facing, 0)
    # Player-model crew sheet: column 0 is idle, 1-4 the four-pose walk cycle.
    var column: int = 1 + motion.walk_pose() if motion.walking else 0
    return Vector2i(column, row)

func _v165_draw_field_operator(pos: Vector2, motion: CampusNpcMotion) -> void:
    var frame_size := Vector2(
        float(V165_FIELD_OPERATOR_SHEET.get_width()) / V165_FIELD_OPERATOR_COLUMNS,
        float(V165_FIELD_OPERATOR_SHEET.get_height()) / V165_FIELD_OPERATOR_ROWS
    )
    var frame := _field_operator_frame(motion)
    var source := Rect2(Vector2(frame) * frame_size, frame_size)
    var foot := VisualStack.snap_to_pixel(pos + Vector2(0.0, 43.0) + motion.offset)
    var destination := Rect2(foot - CREW_DRAW_ANCHOR, CREW_DRAW_SIZE)
    draw_ellipse_shadow(foot + Vector2(0.0, 2.0), 16.0, 5.0)
    draw_texture_rect_region(V165_FIELD_OPERATOR_SHEET, destination, source, Color.WHITE, false, true)
    field_operator_frame_drawn = frame

func debug_v165_field_operator_ready() -> bool:
    return V165_WHOLE_MAP_RENDER_REVISION == 1         and V165_FIELD_OPERATOR_SHEET != null         and V165_FIELD_OPERATOR_SHEET.get_width() == 800         and V165_FIELD_OPERATOR_SHEET.get_height() == 960         and bool(get_meta("hashrace_v165_whole_map_camera_aware", false))         and bool(get_meta("hashrace_v165_field_operator_sheet", false))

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
    return preview

func _end_quarter() -> void:
    var previous_days := elapsed_campaign_days
    var days := minf(turn_length_days(), maxf(0.0, float(campaign_years) * DAYS_PER_YEAR - elapsed_campaign_days))
    var spent := float(_period_dispatch(days)["fuel_draw_mwh"]) if live_quarter_confirmation_pending and not campaign_complete else 0.0
    super._end_quarter()
    if elapsed_campaign_days > previous_days and spent > 0.0:
        player["reserved_diesel_mwh"] = maxf(0.0, _reserved_fuel_mwh() - spent)
        _refresh_ui()
        if not campaign_complete:
            dialog_text.text += "\nDiesel reserve used %.2f MWh • %.2f MWh remaining." % [spent, _reserved_fuel_mwh()]
