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
const CampusScenery = preload("res://scripts/campus_scenery.gd")
const CharacterVariants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
var v165_player_look_key := ""
var v165_player_display: Texture2D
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
        var person := CharacterVariants.cast_index_for_key("role%d" % role)
        for facing in CampusNpcMotion.DIRECTIONS:
            directions[facing] = _cast_frame_texture(person, facing, 0) if person >= 0 else CampusNpcArt.make_texture(role, facing)
            var poses: Array[Texture2D] = []
            for pose in range(4):
                poses.append(_cast_frame_texture(person, facing, pose + 1) if person >= 0 else directions[facing])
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

# Player presentation: the approved sheet recoloured for the chosen look and
# drawn from on-screen-size frames (the same build, size and torso-centred
# anchoring as every cast member), grounded by a shadow under the feet.
const PLAYER_DRAW_SCALE := 0.44

func _draw_player_figure(pos: Vector2) -> void:
    _refresh_v144_player_texture()
    var moving := not rep_animation_state.ends_with("_idle")
    var frame := DefaultPlayerSheetV144.walk_frame(moving, rep_step_phase)
    var foot := _screen_grid(pos + Vector2(0.0, 43.0))
    # draw_ellipse_shadow() adds the campus sun offset meant for buildings;
    # a standing figure's shadow belongs under its feet.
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
    var region := DefaultPlayerSheetV144.frame_region(rep_facing, frame)
    var anchor := Vector2(DefaultPlayerSheetV144.body_anchor_x(region), float(region.size.y))
    var dest := Rect2(VisualStack.snap_to_pixel(foot - anchor * PLAYER_DRAW_SCALE), Vector2(region.size) * PLAYER_DRAW_SCALE)
    draw_texture_rect_region(v144_player_texture, dest, Rect2(region))
    set_meta("hashrace_player_torso_anchored", true)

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
    var looks := {"player_look": CharacterCustomization.look_for(player)}
    var pos_info := _v193_context_position(context)
    looks["position_score"] = float(pos_info["score"])
    looks["position_band"] = String(pos_info["band"])
    looks["position_reason"] = String(pos_info["reason"])
    looks.merge(_v197_terms(context), true)
    v194_active_key = _v194_key_for_context(context)
    var remembered := _v194_memory_context(v194_active_key)
    var bloc := _v195_bloc_context(context)
    if not bloc.is_empty():
        remembered["memory_ask"] = float(remembered["memory_ask"]) + float(bloc["bloc_ask"])
        remembered["memory_line"] = (String(remembered["memory_line"]) + " " + String(bloc["bloc_line"])).strip_edges()
    looks.merge(remembered, true)
    looks.merge(_v194_gear_context(), true)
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
# one screen-pixel grid, and the passing poses (2 and 4 of stride, pass,
# stride, pass) lift the figure one screen pixel: the usual sprite walk bob.
const WALK_BOB_SCREEN_PX := 1.0

func _screen_zoom() -> Vector2:
    return camera.zoom if is_instance_valid(camera) and camera.zoom.x > 0.0 and camera.zoom.y > 0.0 else Vector2.ONE

func _screen_grid(world_pos: Vector2) -> Vector2:
    var z := _screen_zoom()
    return (world_pos * z).round() / z

func _walker_rect(foot: Vector2, pose: int) -> Rect2:
    var s := CharacterVariants.WORLD_SCALE
    var top_left := _screen_grid(foot - Vector2(Palettes.CAST_FOOT) * s)
    if pose == 2 or pose == 4:
        top_left.y -= WALK_BOB_SCREEN_PX / _screen_zoom().y
    return Rect2(top_left, Vector2(Palettes.CAST_CELL) * s)

func _cast_pose(motion: CampusNpcMotion) -> int:
    return 1 + motion.walk_pose() if motion.walking else 0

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
        return
    var relationship := _v165_rival_relationship(rival_idx)
    super._open_rival_rep(entity)
    var contract_count := _v165_rival_contract_count(rival_idx)
    dialog_text.text += "\n\nRELATIONSHIP %d/100 • ACTIVE CONTRACTS %d\nBetter history improves deal leverage and merger positioning. Choose the resource you actually need." % [relationship, contract_count]
    var actions: Array = [
        {"label":"BUY FROM THEM", "call":Callable(self, "_v197_trade_menu").bind(rival_idx, entity, "buy")},
        {"label":"SELL TO THEM", "call":Callable(self, "_v197_trade_menu").bind(rival_idx, entity, "sell")},
        {"label":"VIEW COMPANY", "call":Callable(self, "_open_rival").bind(entity)}
    ]
    if not merger_used:
        actions.append({"label":"PROPOSE MERGER", "call":Callable(self, "_merge_rival").bind(rival_idx)})
    _v193_decorate_rival_rep(rival_idx, actions)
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
        "sell_asics":
            var lot := clampi(int(int(player.get("machines", 0)) * 0.2), 2, 40)
            if int(player.get("machines", 0)) < 2:
                _feedback("You need at least 2 miners to sell.")
                return null
            context["direction"] = "sell"
            context["deal_value_usd"] = float(lot) * 820.0
            context["sell_qty"] = float(lot)
            context["deal_label"] = "SELL MINERS"
            context["target_asset_label"] = "%d OF YOUR MINERS" % lot
        "sell_power":
            var spare := snappedf(minf(0.10, float(player.get("mw", 0.0)) * 0.2), 0.01)
            if spare < 0.02:
                _feedback("You need more than 0.10 MW to sell power.")
                return null
            context["direction"] = "sell"
            context["deal_value_usd"] = spare * 130000.0
            context["sell_qty"] = spare
            context["deal_label"] = "SELL POWER"
            context["target_asset_label"] = "%.2f MW OF YOUR POWER" % spare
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
    _v193_post_player_deal(result)
    var deal_type := String(result.get("deal_type", ""))
    if deal_type.begins_with("rival_sell_"):
        _v197_apply_sale(result)
        return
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
    super._process(delta)
    if is_instance_valid(camera) and not bool(get_meta("hashrace_whole_map_capture_camera", false)) \
            and camera.position.distance_to(rep_pos) < 2.0:
        # Follow on the same screen-pixel grid the walkers are drawn on.
        camera.position = _screen_grid(rep_pos)
    if not campus_scenery_built:
        _build_campus_scenery()
    _update_campus_role_motion(delta)
    _v192_update_hails(delta)
    _v193_update_ticker(delta)
    _v196_frame()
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

# ---------------------------------------------------------------------------
# v0.191 polish: speaker portraits in the dialog box, and readable amounts.
# ---------------------------------------------------------------------------

var v191_portrait_frame: Panel
var v191_portrait: TextureRect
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
    if person >= 0 and is_instance_valid(dialog_text):
        var e2: Dictionary = entities[idx]
        var pitch := _v192_pitch_for(e2)
        var remembered := String(_v194_memory_context(_v194_key_for_entity(e2)).get("memory_line", ""))
        if remembered != "":
            pitch = remembered
        v192_hails.erase(String(e2.get("name", "")))
        dialog_text.text = "\u201c%s\u201d\n\n%s" % [pitch, dialog_text.text]

func _open_message(title_text: String, body_text: String) -> void:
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
        v191_portrait_frame.add_child(v191_portrait)
        dialog_panel.add_child(v191_portrait_frame)
    v191_portrait_person = person
    var texture := _v191_portrait_texture(person) if person >= 0 else null
    var shown := texture != null
    v191_portrait_frame.visible = shown
    if shown:
        v191_portrait.texture = texture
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

func _v191_portrait_texture(person: int) -> Texture2D:
    if v191_portrait_cache.has(person):
        return v191_portrait_cache[person]
    if person < 0 or person >= Palettes.NPC_CAST.size():
        return null
    var cast: Dictionary = Palettes.NPC_CAST[person]
    var look := {"skin": cast["skin"], "hair_style": cast["hair_style"], "hair_color": cast["hair_color"],
        "armor": cast["armor"], "accent": cast["accent"], "lens": cast["lens"], "hat": cast["hat"]}
    var image := CharacterVariants.build_compact_image(look)
    if image == null:
        return null
    var atlas := AtlasTexture.new()
    atlas.atlas = ImageTexture.create_from_image(image)
    # Head and shoulders of the front-facing standing frame.
    atlas.region = Rect2(20.0, 4.0, 120.0, 144.0)
    v191_portrait_cache[person] = atlas
    return atlas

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
            _v194_note_ignored(String(h.get("mkey", "")))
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
    v192_hails[String(pick.get("name", ""))] = {"text": text, "left": V192_HAIL_SECONDS, "mkey": _v194_key_for_entity(pick)}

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
    var cash := float(rival.get("cash", 0.0))
    if not rival.has("v193_start_cash"):
        rival["v193_start_cash"] = maxf(cash, 50000.0)
    var start := float(rival["v193_start_cash"])
    var cash_term := clampf(log(maxf(cash, 1000.0) / start) / log(2.0), -1.5, 1.0)
    var personality: Dictionary = rival.get("personality", {}) if rival.get("personality", {}) is Dictionary else {}
    var last := float(personality.get("last_cash", cash))
    var trend := clampf((cash - last) / maxf(last, 1000.0) * 4.0, -1.0, 1.0)
    var rival_assets := cash + float(rival.get("machines", 0)) * 700.0 + float(rival.get("mw", 0.0)) * 90000.0
    var size_term := clampf(log(maxf(rival_assets, 1000.0) / maxf(_asset_value(), 1000.0)) / log(2.0), -1.0, 1.0)
    var score := clampf(0.5 * cash_term + 0.2 * trend + 0.3 * size_term, -1.0, 1.0)
    var reasons: Array[String] = []
    var change := cash / start - 1.0
    if absf(change) >= 0.15:
        reasons.append("cash %s %d%% since launch" % ["down" if change < 0.0 else "up", int(absf(change) * 100.0)])
    if trend <= -0.3:
        reasons.append("losing money this month")
    elif trend >= 0.3:
        reasons.append("strong month")
    if size_term >= 0.4:
        reasons.append("bigger than you")
    elif size_term <= -0.4:
        reasons.append("smaller than you")
    return {"score": score, "band": _v193_band(score), "reason": ", ".join(reasons) if not reasons.is_empty() else "steady books"}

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
    super._merge_rival(rival_idx)
    v193_merge_target = -1
    if not was_merged and rival_idx >= 0 and rival_idx < rivals.size() and bool(rivals[rival_idx].get("merged", false)):
        var paid := maxf(0.0, cash_before - float(player.get("cash", 0.0)))
        var how := "in a fire sale" if factor < 1.0 else "in a blockbuster merger"
        _v193_post("%s ACQUIRES %s %s for %s" % [String(player.get("name", "You")).to_upper(), String(rivals[rival_idx]["name"]), how, _v193_short(paid)])
        for i in range(rivals.size()):
            if i != rival_idx:
                _v194_remember("rival:%d" % i, "you_merged", {"target": String(rivals[rival_idx]["name"])})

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

func _run_rival_month(rival: Dictionary) -> void:
    var before := {
        "cash": float(rival.get("cash", 0.0)), "machines": int(rival.get("machines", 0)),
        "mw": float(rival.get("mw", 0.0)), "acres": float(rival.get("acres", 0.0)),
        "tech": int(rival.get("tech_level", 0)), "partner": String(rival.get("partner", "None")),
        "news": company_news,
    }
    super._run_rival_month(rival)
    if bool(rival.get("merged", false)):
        return
    _v193_report_rival_month(rival, before)
    _v195_rival_month(rival, before)
    _v193_ai_deal(rival)
    var band := String(_v193_rival_position(rival)["band"])
    if band == "DISTRESSED" and String(rival.get("v193_band", "")) != "DISTRESSED":
        _v193_post("%s explores strategic alternatives amid cash crunch" % String(rival["name"]))
    elif band == "DOMINANT" and String(rival.get("v193_band", "")) != "DOMINANT":
        _v193_post("%s now the one to beat; analysts call it the hashrate leader" % String(rival["name"]))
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
        if other != rival and not bool(other.get("merged", false)) and _v195_can_trade(rival, other):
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
            _v195_note_ai_deal(rival, buyer, "fire_sale")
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
            _v195_note_ai_deal(rival, buyer, "power")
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
    _v194_remember_deal(result)
    _v195_note_player_deal(result)
    var you := String(player.get("name", "You"))
    var them := String(result.get("opponent_company", "a counterparty"))
    var outcome := String(result.get("outcome", ""))
    if bool(result.get("success", false)):
        _v193_post("%s closes %s with %s for %s" % [you, String(result.get("target_asset_label", "a deal")).to_lower(), them, _v193_short(float(result.get("final_cost_usd", 0.0)))])
    elif outcome == "they_walked":
        _v193_post("Talks between %s and %s collapse; %s walks out" % [you, them, String(result.get("opponent_name", them))])
    elif outcome == "walked_away":
        _v193_post("%s walks away from %s talks" % [you, them])

func _v193_post(text: String) -> void:
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        if not bool(rival.get("merged", false)) and text.contains(String(rival["name"])) and not text.to_lower().contains(String(player.get("name", "\u0000")).to_lower()):
            _v194_remember("rival:%d" % i, "news", {"headline": text})
    v193_news.push_front({"text": text, "turn": turn})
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
    v193_ticker_tag.mouse_filter = Control.MOUSE_FILTER_STOP
    v193_ticker_tag.tooltip_text = "Click or press N: in-game HASHWIRE or live news"
    v193_ticker_tag.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
            v194_toggle_news())
    bar.add_child(v193_ticker_tag)
    _v194_load_news_mode()
    v193_ticker_clip = Control.new()
    v193_ticker_clip.position = Vector2(122.0, 0.0)
    v193_ticker_clip.size = Vector2(1148.0, 32.0)
    v193_ticker_clip.clip_contents = true
    v193_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_child(v193_ticker_clip)
    v193_ticker_label = Label.new()
    v193_ticker_label.position = Vector2(1148.0, 5.0)
    v193_ticker_label.add_theme_font_size_override("font_size", 16)
    v193_ticker_label.add_theme_color_override("font_color", Color("e8f2ea"))
    v193_ticker_clip.add_child(v193_ticker_label)
    v193_ticker_x = 1148.0
    if v193_news.is_empty():
        _v193_post("Markets open: every company on the map is now dealing live")

func _v193_ticker_text() -> String:
    if v194_news_mode == "live":
        if not v194_live_items.is_empty():
            return "     \u25c6     ".join(v194_live_items)
        var note := "LIVE NEWS LOADING FROM BITCOINVERSUS.TECH" if v194_live_status == "loading" else "LIVE NEWS OFFLINE, SHOWING HASHWIRE"
        return note + "     \u25c6     " + _v194_hashwire_text()
    return _v194_hashwire_text()

func _v194_hashwire_text() -> String:
    var parts: Array[String] = []
    for i in range(mini(8, v193_news.size())):
        parts.append(String(Dictionary(v193_news[i])["text"]))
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
    _v194_live_tick(delta)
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

# ---------------------------------------------------------------------------
# v0.193 reps remember you. Deals (fair or squeezed), lowballs, walkouts on
# either side, pitches you walked past, headlines about their company and
# your acquisitions all become memories that change what they say, how
# patient they are and where they open.
# ---------------------------------------------------------------------------

const V194_MEMORY_LIMIT := 8

var v194_memory: Dictionary = {}
var v194_active_key: String = ""

func _v194_key_for_context(context: Dictionary) -> String:
    var rival_idx := int(context.get("rival_idx", -1))
    if rival_idx >= 0:
        return "rival:%d" % rival_idx
    var supplier := String(context.get("computer_company_id", ""))
    if supplier != "":
        return "supplier:" + supplier
    var partner_idx := int(context.get("partner_idx", -1))
    if partner_idx >= 0 and partner_idx < PARTNERS.size():
        return "partner:" + String(PARTNERS[partner_idx]["id"])
    return ""

func _v194_key_for_entity(entity: Dictionary) -> String:
    var kind := String(entity.get("kind", ""))
    if kind == "rival_rep":
        return "rival:%d" % int(entity.get("rival_idx", -1))
    if kind == "partner_rep":
        var idx := int(entity.get("partner_idx", -1))
        if idx >= 0 and idx < PARTNERS.size():
            return "partner:" + String(PARTNERS[idx]["id"])
    return ""

func _v194_remember(key: String, type: String, extra: Dictionary = {}) -> void:
    if key == "":
        return
    var events: Array = v194_memory.get(key, [])
    var event := extra.duplicate()
    event["type"] = type
    event["turn"] = turn
    events.push_front(event)
    while events.size() > V194_MEMORY_LIMIT:
        events.pop_back()
    v194_memory[key] = events

func _v194_shift_relationship(key: String, delta: int) -> void:
    if key.begins_with("rival:"):
        var idx := int(key.get_slice(":", 1))
        _v165_set_rival_relationship(idx, _v165_rival_relationship(idx) + delta)
    elif key.begins_with("partner:"):
        var id := key.get_slice(":", 1)
        _v165_set_partner_relationship(id, _v165_partner_relationship(id) + delta)

func _v194_relationship(key: String) -> int:
    if key.begins_with("rival:"):
        return _v165_rival_relationship(int(key.get_slice(":", 1)))
    if key.begins_with("partner:"):
        return _v165_partner_relationship(key.get_slice(":", 1))
    return 50

func _v194_remember_deal(result: Dictionary) -> void:
    var key := v194_active_key
    if key == "":
        return
    var outcome := String(result.get("outcome", ""))
    var price := float(result.get("final_cost_usd", 0.0))
    var ask := float(result.get("opening_ask", 0.0))
    if int(result.get("lowballs", 0)) > 0:
        _v194_remember(key, "lowballed")
        _v194_shift_relationship(key, -2)
    if bool(result.get("success", false)):
        if ask > 0.0 and price < ask * 0.88:
            # A closed deal still builds the relationship; being squeezed only
            # makes them warier next time (higher ask, less patience).
            _v194_remember(key, "squeezed", {"price": price})
        else:
            # Deal outcomes already move the relationship; memory only adds
            # what nothing else tracks (lowballs, pitches you walked past).
            _v194_remember(key, "fair", {"price": price})
    elif outcome == "they_walked":
        _v194_remember(key, "they_walked")
    elif outcome == "walked_away":
        _v194_remember(key, "you_walked")

func _v194_note_ignored(key: String) -> void:
    if key == "":
        return
    var events: Array = v194_memory.get(key, [])
    for raw in events:
        var e: Dictionary = raw
        if String(e["type"]) == "ignored" and int(e["turn"]) == turn:
            return
    _v194_remember(key, "ignored")
    _v194_shift_relationship(key, -1)

## The newest memory decides the line; grudges cost patience and push their
## opening ask up, goodwill does the opposite.
func _v194_memory_context(key: String) -> Dictionary:
    var out := {"memory_line": "", "memory_patience": 0, "memory_ask": 0.0}
    if key == "":
        return out
    var events: Array = v194_memory.get(key, [])
    var rel := _v194_relationship(key)
    if events.is_empty():
        if key.begins_with("rival:"):
            var me := int(key.get_slice(":", 1))
            var foes := _v195_enemies_of(me)
            var friends := _v195_allies_of(me)
            if not foes.is_empty():
                out["memory_line"] = "You've seen the news about us and %s. Pick your side carefully." % _v195_rname(foes[0])
                return out
            if not friends.is_empty():
                out["memory_line"] = "Our alliance with %s is strong. Cross one of us, you cross both." % _v195_rname(friends[0])
                return out
        if rel >= 75:
            out["memory_line"] = "Always good to see you. Our team still talks about working with you."
            out["memory_patience"] = 1
        elif rel <= 30:
            out["memory_line"] = "Let's keep this strictly professional."
            out["memory_patience"] = -1
        return out
    var e: Dictionary = events[0]
    var you := String(player.get("name", "you"))
    match String(e["type"]):
        "fair":
            out["memory_line"] = "Last deal went smooth. Let's keep the streak going."
            out["memory_patience"] = 1
            out["memory_ask"] = -0.02
        "squeezed":
            out["memory_line"] = "You squeezed us hard on the last deal (%s). I haven't forgotten." % _v191_money(float(e.get("price", 0.0)))
            out["memory_patience"] = -1
            out["memory_ask"] = 0.04
        "lowballed":
            out["memory_line"] = "No insulting numbers this time, okay? My board still brings it up."
            out["memory_patience"] = -1
            out["memory_ask"] = 0.02
        "they_walked":
            out["memory_line"] = "Last time I walked out. I hope %s brought a better number." % you
            out["memory_ask"] = 0.02
        "you_walked":
            out["memory_line"] = "You walked away from the table last time. What's changed?"
        "ignored":
            out["memory_line"] = "You walked right past me last time. Busy day, or busy ignoring us?"
            out["memory_patience"] = -1
        "news":
            var headline := String(e.get("headline", ""))
            if headline.contains("cash crunch") or headline.contains("cash-strapped") or headline.contains("misses"):
                out["memory_line"] = "Yes, I saw HASHWIRE too: \u201c%s.\u201d We could use a win, honestly." % headline
                out["memory_patience"] = 1
            else:
                out["memory_line"] = "You saw the headline: \u201c%s.\u201d It doesn't change our price." % headline
                out["memory_ask"] = 0.02
        "declined":
            out["memory_line"] = "You turned down our %s offer. We took note." % String(e.get("kind", "last")).replace("_", " ")
            out["memory_ask"] = 0.02
        "favor":
            out["memory_line"] = "We haven't forgotten your deposit. As promised, this one's on better terms."
            out["memory_ask"] = -0.10
            out["memory_patience"] = 1
        "kept_word":
            out["memory_line"] = "You kept your word. In this business, that's rare. Let's talk."
            out["memory_patience"] = 2
            out["memory_ask"] = -0.04
        "broke_word":
            out["memory_line"] = "You made us a promise and broke it. Give me one reason to trust this number."
            out["memory_patience"] = -2
            out["memory_ask"] = 0.06
        "dealt_with_enemy":
            out["memory_line"] = "Heard you've been doing business with %s. Interesting choice of friends." % String(e.get("target", "our rivals"))
            out["memory_ask"] = 0.03
        "you_merged":
            out["memory_line"] = "Everyone's talking about your %s acquisition. Impressive, and a little scary." % String(e.get("target", "rival"))
            out["memory_patience"] = 1
            out["memory_ask"] = -0.02
    return out

func debug_v194_memory(key: String) -> Array:
    return Array(v194_memory.get(key, [])).duplicate(true)

# ---------------------------------------------------------------------------
# v0.193 gear. Buy and upgrade in the wardrobe; it changes how you negotiate.
# ---------------------------------------------------------------------------

const V194_GEAR := {
    "scouter": [
        {"name": "Stock Scouter", "cost": 0.0, "note": "No bonus"},
        {"name": "Pro Scouter", "cost": 8000.0, "leverage": 5, "note": "+5 leverage in deals"},
        {"name": "Elite Scouter", "cost": 20000.0, "leverage": 10, "note": "+10 leverage in deals"},
        {"name": "Quantum Scouter", "cost": 45000.0, "leverage": 15, "reads_floor": true, "note": "+15 leverage, reads their real floor price"},
    ],
    "tablet": [
        {"name": "No Deal Tablet", "cost": 0.0, "note": "No bonus"},
        {"name": "Ledger Tablet", "cost": 6000.0, "reputation": 5, "note": "+5 reputation in deals"},
        {"name": "Executive Tablet", "cost": 15000.0, "reputation": 10, "note": "+10 reputation in deals"},
        {"name": "Oracle Tablet", "cost": 35000.0, "reputation": 15, "patience": 1, "note": "+15 reputation, +1 counterparty patience"},
    ],
}
const V194_GEAR_SLOTS := ["scouter", "tablet"]

var v194_gear_panel: Panel
var v194_gear_buttons: Dictionary = {}
var v194_gear_labels: Dictionary = {}
var v194_gear_feedback: Label

func _v194_gear_tier(slot: String) -> int:
    var gear: Dictionary = player.get("gear", {})
    return clampi(int(gear.get(slot, 0)), 0, Array(V194_GEAR[slot]).size() - 1)

func _v194_gear_item(slot: String) -> Dictionary:
    return Array(V194_GEAR[slot])[_v194_gear_tier(slot)]

func v194_upgrade_gear(slot: String) -> bool:
    var tier := _v194_gear_tier(slot)
    var tiers: Array = V194_GEAR[slot]
    if tier >= tiers.size() - 1:
        _v194_gear_say("%s is fully upgraded." % String(tiers[tier]["name"]))
        return false
    var next: Dictionary = tiers[tier + 1]
    var cost := float(next["cost"])
    if float(player.get("cash", 0.0)) < cost:
        _v194_gear_say("Need %s game cash for the %s." % [_v191_money(cost), String(next["name"])])
        return false
    player["cash"] = float(player["cash"]) - cost
    var gear: Dictionary = player.get("gear", {}).duplicate()
    gear[slot] = tier + 1
    player["gear"] = gear
    _v194_gear_say("Upgraded to the %s for %s. %s." % [String(next["name"]), _v191_money(cost), String(next["note"])])
    if has_method("_refresh_ui"):
        call("_refresh_ui")
    _v194_refresh_gear()
    return true

func _v194_gear_context() -> Dictionary:
    var scouter := _v194_gear_item("scouter")
    var tablet := _v194_gear_item("tablet")
    var outfit_cost := CharacterCustomization.outfit_cost(int(player.get("outfit_idx", CharacterCustomization.DEFAULT_OUTFIT)))
    var presence := 1 if outfit_cost >= 35000.0 else 0
    var parts: Array[String] = []
    for item in [scouter, tablet]:
        if float(Dictionary(item)["cost"]) > 0.0:
            parts.append(String(Dictionary(item)["name"]).to_upper())
    if presence > 0:
        parts.append("PRESENCE +1")
    return {
        "gear_leverage": int(scouter.get("leverage", 0)),
        "gear_reputation": int(tablet.get("reputation", 0)),
        "gear_patience": int(tablet.get("patience", 0)) + presence,
        "gear_reads_floor": bool(scouter.get("reads_floor", false)),
        "gear_label": " + ".join(parts),
    }

func _show_wardrobe() -> void:
    super._show_wardrobe()
    _v194_build_gear_panel()
    _v194_refresh_gear()

func _v194_build_gear_panel() -> void:
    if v194_gear_panel != null or not is_instance_valid(wardrobe_layer):
        return
    v194_gear_panel = Panel.new()
    v194_gear_panel.name = "GearPanel"
    v194_gear_panel.position = Vector2(420.0, 110.0)
    v194_gear_panel.size = Vector2(466.0, 330.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("06141df5")
    style.border_color = Color("6ff0a8")
    style.set_border_width_all(3)
    style.set_corner_radius_all(8)
    v194_gear_panel.add_theme_stylebox_override("panel", style)
    wardrobe_layer.add_child(v194_gear_panel)
    var title := Label.new()
    title.text = "GEAR // UPGRADES THAT CHANGE DEALS"
    title.position = Vector2(16.0, 12.0)
    title.size = Vector2(434.0, 28.0)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("6ff0a8"))
    v194_gear_panel.add_child(title)
    var y := 50.0
    for slot in V194_GEAR_SLOTS:
        var label := Label.new()
        label.position = Vector2(16.0, y)
        label.size = Vector2(434.0, 44.0)
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_font_size_override("font_size", 13)
        label.add_theme_color_override("font_color", Color("d8e8e0"))
        v194_gear_panel.add_child(label)
        v194_gear_labels[slot] = label
        var button := Button.new()
        button.position = Vector2(16.0, y + 48.0)
        button.size = Vector2(434.0, 40.0)
        button.add_theme_font_size_override("font_size", 14)
        button.pressed.connect(func() -> void: v194_upgrade_gear(slot))
        v194_gear_panel.add_child(button)
        v194_gear_buttons[slot] = button
        y += 106.0
    v194_gear_feedback = Label.new()
    v194_gear_feedback.position = Vector2(16.0, y + 2.0)
    v194_gear_feedback.size = Vector2(434.0, 60.0)
    v194_gear_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    v194_gear_feedback.add_theme_font_size_override("font_size", 13)
    v194_gear_feedback.add_theme_color_override("font_color", Color("ffd36e"))
    v194_gear_feedback.text = "Outfits worth $35,000 or more add +1 presence: counterparties start one point more patient."
    v194_gear_panel.add_child(v194_gear_feedback)

func _v194_refresh_gear() -> void:
    if v194_gear_panel == null:
        return
    for slot in V194_GEAR_SLOTS:
        var tiers: Array = V194_GEAR[slot]
        var tier := _v194_gear_tier(slot)
        var item: Dictionary = tiers[tier]
        (v194_gear_labels[slot] as Label).text = "%s  (tier %d/%d)\n%s" % [String(item["name"]).to_upper(), tier, tiers.size() - 1, String(item["note"])]
        var button := v194_gear_buttons[slot] as Button
        if tier >= tiers.size() - 1:
            button.text = "FULLY UPGRADED"
            button.disabled = true
        else:
            var next: Dictionary = tiers[tier + 1]
            button.text = "UPGRADE TO %s  //  %s" % [String(next["name"]).to_upper(), _v191_money(float(next["cost"]))]
            button.disabled = false

func _v194_gear_say(text: String) -> void:
    if is_instance_valid(v194_gear_feedback):
        v194_gear_feedback.text = text
    _feedback(text)

# ---------------------------------------------------------------------------
# v0.193 news mode: HASHWIRE (this game's own market) or LIVE (real headlines
# from bitcoinversus.tech). Click the tag or press N; the choice is saved.
# ---------------------------------------------------------------------------

const V194_LIVE_URL := "https://bitcoinversus.tech/wp-json/wp/v2/posts?per_page=40&_fields=title,date,link"
const V194_SETTINGS := "user://hashrace_settings.cfg"
const V194_LIVE_REFRESH := 300.0

var v194_news_mode: String = "hashwire"
var v194_live_items: Array[String] = []
var v194_live_status: String = ""
var v194_live_timer: float = 0.0
var v194_http: HTTPRequest

func _v194_load_news_mode() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(V194_SETTINGS) == OK:
        v194_news_mode = String(cfg.get_value("news", "mode", "hashwire"))
    _v194_apply_news_mode()

func v194_toggle_news() -> String:
    v194_news_mode = "live" if v194_news_mode == "hashwire" else "hashwire"
    var cfg := ConfigFile.new()
    cfg.load(V194_SETTINGS)
    cfg.set_value("news", "mode", v194_news_mode)
    cfg.save(V194_SETTINGS)
    _v194_apply_news_mode()
    return v194_news_mode

func _v194_apply_news_mode() -> void:
    if is_instance_valid(v193_ticker_tag):
        var live := v194_news_mode == "live"
        v193_ticker_tag.text = " LIVE NEWS " if live else " HASHWIRE "
        var tag_style := StyleBoxFlat.new()
        tag_style.bg_color = Color("ff5c68") if live else Color("6ff0a8")
        tag_style.set_corner_radius_all(4)
        v193_ticker_tag.add_theme_stylebox_override("normal", tag_style)
    if v194_news_mode == "live" and v194_live_items.is_empty():
        v194_live_timer = 0.0
    if is_instance_valid(v193_ticker_label):
        v193_ticker_label.text = _v193_ticker_text()
        v193_ticker_x = v193_ticker_clip.size.x if is_instance_valid(v193_ticker_clip) else 0.0
        v193_ticker_dirty = false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_N:
        if not (is_instance_valid(dialog_panel) and dialog_panel.visible):
            v194_toggle_news()
            get_viewport().set_input_as_handled()
            return
    super._unhandled_input(event)

func _v194_live_tick(delta: float) -> void:
    if v194_news_mode != "live":
        return
    v194_live_timer -= delta
    if v194_live_timer > 0.0 or v194_live_status == "loading":
        return
    v194_live_timer = V194_LIVE_REFRESH
    if v194_http == null:
        v194_http = HTTPRequest.new()
        v194_http.timeout = 12.0
        add_child(v194_http)
        v194_http.request_completed.connect(_v194_live_done)
    v194_live_status = "loading"
    if v194_http.request(V194_LIVE_URL, ["Accept: application/json", "User-Agent: HashRace"]) != OK:
        v194_live_status = "offline"
        v194_live_timer = 60.0

func _v194_live_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or code != 200:
        v194_live_status = "offline"
        v194_live_timer = 60.0
        v193_ticker_dirty = true
        return
    var items := v194_parse_live(body.get_string_from_utf8())
    if items.is_empty():
        v194_live_status = "offline"
        v194_live_timer = 60.0
        return
    v194_live_items = items
    v194_live_status = "ok"
    v193_ticker_dirty = true
    v193_ticker_flash = 1.0

## Keeps news headlines and drops the site's "OS..." coding tutorials.
func v194_parse_live(json_text: String) -> Array[String]:
    var out: Array[String] = []
    var parsed: Variant = JSON.parse_string(json_text)
    if not parsed is Array:
        return out
    var tutorial := RegEx.new()
    tutorial.compile("^OS[^\\s:]*\\.\\d+")
    for raw in parsed:
        if not raw is Dictionary:
            continue
        var title_v: Variant = Dictionary(raw).get("title", {})
        var title := String(Dictionary(title_v).get("rendered", "")) if title_v is Dictionary else String(title_v)
        title = _v194_decode(title).strip_edges()
        if title == "" or tutorial.search(title) != null:
            continue
        out.append("BITCOIN VERSUS: " + title)
        if out.size() >= 12:
            break
    return out

func _v194_decode(text: String) -> String:
    var tags := RegEx.new()
    tags.compile("<[^>]*>")
    text = tags.sub(text, "", true)
    for pair in [["&amp;", "&"], ["&quot;", "\""], ["&#039;", "'"], ["&nbsp;", " "], ["&lt;", "<"], ["&gt;", ">"]]:
        text = text.replace(pair[0], pair[1])
    var numeric := RegEx.new()
    numeric.compile("&#(\\d+);")
    var m := numeric.search(text)
    while m != null:
        text = text.substr(0, m.get_start()) + char(int(m.get_string(1))) + text.substr(m.get_end())
        m = numeric.search(text)
    return text

# ===========================================================================
# v0.194 RIVAL STORYLINES
# Rivals have ties with each other (feuds and alliances that form from what
# they actually do), they come to you with buyout bids, joint ventures,
# partner poaching and alliance invitations, and their reps ask you for
# favours with deadlines. Every choice, and every choice you don't make, is
# remembered and reported on HASHWIRE.
# ===========================================================================

const V195_FEUD := -40
const V195_ALLIANCE := 40
const V195_OFFER_TURNS := 2
const V195_MAX_REQUESTS := 2

var v195_ties: Dictionary = {}
var v195_tie_bands: Dictionary = {}
var v195_offers: Array = []
var v195_requests: Array = []
var v195_story_log: Array = []
var v195_player_bloc: Array = []
var v195_last_turn: int = -1
var v195_next_id: int = 1
var v195_last_assets: Dictionary = {}
var v195_prev_assets: Dictionary = {}
var v195_queue: Array = []
var v195_rng := RandomNumberGenerator.new()

func _v195_tie_key(a: int, b: int) -> String:
    return "%d:%d" % [mini(a, b), maxi(a, b)]

func _v195_tie(a: int, b: int) -> int:
    if a == b:
        return 100
    var key := _v195_tie_key(a, b)
    if not v195_ties.has(key):
        v195_ties[key] = v195_rng.randi_range(-12, 12)
    return int(v195_ties[key])

func _v195_live_rivals() -> Array[int]:
    var out: Array[int] = []
    for i in range(rivals.size()):
        if not bool(Dictionary(rivals[i]).get("merged", false)):
            out.append(i)
    return out

func _v195_rname(idx: int) -> String:
    return String(Dictionary(rivals[idx]).get("name", "a rival"))

func _v195_story(text: String, headline: bool = true) -> void:
    v195_story_log.push_front({"turn": turn, "text": text})
    while v195_story_log.size() > 40:
        v195_story_log.pop_back()
    if headline:
        _v193_post(text)

## Ties move with what rivals actually do; crossing a threshold is news.
func _v195_shift_tie(a: int, b: int, delta: int, reason: String = "") -> void:
    if a == b or a < 0 or b < 0:
        return
    var key := _v195_tie_key(a, b)
    var value := clampi(_v195_tie(a, b) + delta, -100, 100)
    v195_ties[key] = value
    var band := "feud" if value <= V195_FEUD else ("alliance" if value >= V195_ALLIANCE else "neutral")
    var before := String(v195_tie_bands.get(key, "neutral"))
    if band == before:
        return
    v195_tie_bands[key] = band
    var an := _v195_rname(a)
    var bn := _v195_rname(b)
    if band == "feud":
        _v195_story("FEUD: %s and %s turn on each other%s" % [an, bn, (" over " + reason) if reason != "" else ""])
    elif band == "alliance":
        _v195_story("ALLIANCE: %s and %s announce a mining alliance%s" % [an, bn, (" after " + reason) if reason != "" else ""])
    elif before == "feud":
        _v195_story("%s and %s bury the hatchet" % [an, bn])
    elif before == "alliance":
        _v195_story("%s and %s quietly end their alliance" % [an, bn])

func _v195_allies_of(idx: int) -> Array[int]:
    var out: Array[int] = []
    for other in _v195_live_rivals():
        if other != idx and _v195_tie(idx, other) >= V195_ALLIANCE:
            out.append(other)
    return out

func _v195_enemies_of(idx: int) -> Array[int]:
    var out: Array[int] = []
    for other in _v195_live_rivals():
        if other != idx and _v195_tie(idx, other) <= V195_FEUD:
            out.append(other)
    return out

func _v195_rival_index(rival: Dictionary) -> int:
    for i in range(rivals.size()):
        if rivals[i] == rival:
            return i
    return -1

## Monthly: rivals that chase the same things grow apart, rivals that trade
## grow closer, and feuds and alliances act.
func _v195_rival_month(rival: Dictionary, before: Dictionary) -> void:
    var me := _v195_rival_index(rival)
    if me < 0:
        return
    var my_partner := String(rival.get("partner", "None"))
    var bought_power := float(rival.get("mw", 0.0)) > float(before["mw"]) + 0.01
    for other in _v195_live_rivals():
        if other == me:
            continue
        var o: Dictionary = rivals[other]
        if my_partner != "None" and my_partner == String(o.get("partner", "None")):
            _v195_shift_tie(me, other, -3, "the same %s partners" % my_partner.to_lower())
        if bought_power and bool(o.get("v195_bought_power", false)):
            _v195_shift_tie(me, other, -4, "scarce grid power")
        if v195_rng.randf() < 0.15:
            _v195_shift_tie(me, other, v195_rng.randi_range(-3, 3))
    rival["v195_bought_power"] = bought_power
    # Feuds bite: undercut or poach a partner.
    var enemies := _v195_enemies_of(me)
    if not enemies.is_empty() and v195_rng.randf() < 0.18:
        var target: int = enemies[v195_rng.randi_range(0, enemies.size() - 1)]
        var t: Dictionary = rivals[target]
        if String(t.get("partner", "None")) != "None" and v195_rng.randf() < 0.5:
            rival["partner"] = String(t["partner"])
            t["partner"] = "None"
            _v195_story("%s poaches %s's %s partner in escalating feud" % [_v195_rname(me), _v195_rname(target), String(rival["partner"]).to_lower()])
        else:
            var hit := roundf(float(t.get("cash", 0.0)) * 0.04 / 100.0) * 100.0
            t["cash"] = float(t["cash"]) - hit
            _v195_story("%s undercuts %s on hosting rates; %s takes a %s hit" % [_v195_rname(me), _v195_rname(target), _v195_rname(target), _v193_short(hit)])
    # Alliances bite too: a strong ally bails out a struggling one.
    for ally in _v195_allies_of(me):
        var a: Dictionary = rivals[ally]
        var mine := float(_v193_rival_position(rival)["score"])
        var theirs := float(_v193_rival_position(a)["score"])
        if mine > 0.1 and theirs <= -0.3 and float(rival.get("cash", 0.0)) > 60000.0 and v195_rng.randf() < 0.35:
            var rescue := roundf(float(rival["cash"]) * 0.12 / 100.0) * 100.0
            rival["cash"] = float(rival["cash"]) - rescue
            a["cash"] = float(a["cash"]) + rescue
            _v195_shift_tie(me, ally, 6)
            _v195_story("%s throws ally %s a %s lifeline" % [_v195_rname(me), _v195_rname(ally), _v193_short(rescue)])
            break

func _v195_note_ai_deal(seller: Dictionary, buyer: Dictionary, kind: String) -> void:
    var s := _v195_rival_index(seller)
    var b := _v195_rival_index(buyer)
    if kind == "fire_sale":
        _v195_shift_tie(s, b, -6, "a fire sale")
    elif kind == "power":
        _v195_shift_tie(s, b, 8, "a power deal")

func _v195_can_trade(a: Dictionary, b: Dictionary) -> bool:
    var ai := _v195_rival_index(a)
    var bi := _v195_rival_index(b)
    return ai < 0 or bi < 0 or _v195_tie(ai, bi) > V195_FEUD

# -- quarter tick: offers and requests -------------------------------------------

func _v195_turn_tick() -> void:
    if v195_last_turn < 0:
        v195_last_turn = turn
        _v195_snapshot_assets()
        return
    if turn == v195_last_turn:
        return
    v195_last_turn = turn
    v195_prev_assets = v195_last_assets.duplicate()
    _v195_snapshot_assets()
    _v195_expire()
    _v195_check_requests()
    if v195_rng.randf() < 0.7:
        _v195_make_offer()
    if v195_requests.size() < V195_MAX_REQUESTS and v195_rng.randf() < 0.45:
        _v195_make_request()
    _v195_autosave()

func _v195_snapshot_assets() -> void:
    v195_last_assets = {"YOU": _asset_value()}
    for i in range(rivals.size()):
        v195_last_assets[_v195_rname(i)] = _rival_asset_value(rivals[i])

func _v195_new_id() -> int:
    v195_next_id += 1
    return v195_next_id

func _v195_make_offer() -> void:
    var live := _v195_live_rivals()
    if live.is_empty():
        return
    var rank := _player_league_rank()
    var choices: Array[String] = []
    if rank >= 6 or float(player.get("cash", 0.0)) < 40000.0:
        choices.append("buyout")
    if rank <= 4:
        choices.append("joint_venture")
    if not signed_partners.is_empty():
        choices.append("poach")
    for i in live:
        if not _v195_allies_of(i).is_empty() and not v195_player_bloc.has(i):
            choices.append("alliance_invite")
            break
    choices.append("joint_venture")
    var kind := choices[v195_rng.randi_range(0, choices.size() - 1)]
    var who: int = live[v195_rng.randi_range(0, live.size() - 1)]
    var offer := {"id": _v195_new_id(), "kind": kind, "rival": who, "made": turn, "expires": turn + V195_OFFER_TURNS}
    var rn := _v195_rname(who)
    match kind:
        "buyout":
            var lot := clampi(int(int(player.get("machines", 0)) * 0.25), 2, 60)
            if int(player.get("machines", 0)) < 4:
                return
            offer["machines"] = lot
            offer["price"] = roundf(float(lot) * 700.0 * v195_rng.randf_range(0.85, 1.15) / 100.0) * 100.0
            offer["pitch"] = "We see an opportunity to optimize your footprint. %s will take %d of your miners off your hands for %s, cash today." % [rn, lot, _v191_money(float(offer["price"]))]
        "joint_venture":
            offer["cost"] = roundf(v195_rng.randf_range(25000.0, 60000.0) / 1000.0) * 1000.0
            offer["mw"] = 0.5 if float(offer["cost"]) >= 45000.0 else 0.25
            offer["pitch"] = "Let's build something bigger than either of us. Put in %s and %s co-develops %.2f MW with you this quarter." % [_v191_money(float(offer["cost"])), rn, float(offer["mw"])]
        "poach":
            var ids: Array = signed_partners.keys()
            var pid := String(ids[v195_rng.randi_range(0, ids.size() - 1)])
            var pname := pid
            for raw in PARTNERS:
                if String(Dictionary(raw)["id"]) == pid:
                    pname = String(Dictionary(raw)["name"])
            offer["partner_id"] = pid
            offer["partner_name"] = pname
            offer["cost"] = roundf(v195_rng.randf_range(6000.0, 18000.0) / 500.0) * 500.0
            offer["pitch"] = "Heads up: %s is courting %s with a richer contract. Match it with a %s retention bonus or they walk." % [rn, pname, _v191_money(float(offer["cost"]))]
        "alliance_invite":
            var bloc: Array[int] = [who]
            bloc.append_array(_v195_allies_of(who))
            if bloc.size() < 2:
                for i in live:
                    if not _v195_allies_of(i).is_empty():
                        who = i
                        bloc = [i]
                        bloc.append_array(_v195_allies_of(i))
                        break
            offer["rival"] = who
            offer["bloc"] = bloc
            var names: Array[String] = []
            for i in bloc:
                names.append(_v195_rname(i))
            offer["pitch"] = "Our alliance (%s) wants you in. Members get friendly pricing; our enemies become yours." % ", ".join(names)
    v195_offers.append(offer)
    v195_queue.append(int(offer["id"]))
    _v195_story("%s makes %s a %s offer" % [_v195_rname(int(offer["rival"])), String(player.get("name", "you")), kind.replace("_", " ")], false)

func _v195_rep_entity_for(rival_idx: int) -> Dictionary:
    for raw in entities:
        var e: Dictionary = raw
        if String(e.get("kind", "")) == "rival_rep" and int(e.get("rival_idx", -2)) == rival_idx:
            return e
    return {}

func _v195_open_offer(offer_id: int) -> void:
    var offer := _v195_find(v195_offers, offer_id)
    if offer.is_empty():
        return
    var who := int(offer["rival"])
    var rep_name := _v193_rival_rep_name(rivals[who])
    _open_message("INCOMING // %s" % _v195_rname(who).to_upper(), "%s, %s:\n\u201c%s\u201d\nExpires after quarter %d. Ignoring it is an answer too." % [rep_name, _v195_rname(who), String(offer["pitch"]), int(offer["expires"])])
    if navigation_installed:
        _activate_workspace("dialog")
    if is_instance_valid(toast_label):
        toast_label.visible = false
    var rep := _v195_rep_entity_for(who)
    if not rep.is_empty():
        _v191_set_portrait(_npc_cast_index(rep))
    _set_actions([
        {"label": "ACCEPT", "call": Callable(self, "v195_answer_offer").bind(offer_id, true)},
        {"label": "DECLINE", "call": Callable(self, "v195_answer_offer").bind(offer_id, false)},
        {"label": "THINK ABOUT IT", "call": Callable(self, "_v195_close_dialog")},
    ])

func _v195_close_dialog() -> void:
    if is_instance_valid(dialog_panel):
        dialog_panel.visible = false

func _v195_find(list: Array, id: int) -> Dictionary:
    for raw in list:
        var d: Dictionary = raw
        if int(d.get("id", -1)) == id:
            return d
    return {}

func v195_answer_offer(offer_id: int, accept: bool) -> String:
    var offer := _v195_find(v195_offers, offer_id)
    if offer.is_empty():
        return "gone"
    var who := int(offer["rival"])
    var rn := _v195_rname(who)
    var key := "rival:%d" % who
    var you := String(player.get("name", "You"))
    var result := ""
    if accept:
        match String(offer["kind"]):
            "buyout":
                var lot := mini(int(offer["machines"]), int(player.get("machines", 0)))
                player["machines"] = int(player["machines"]) - lot
                player["cash"] = float(player["cash"]) + float(offer["price"])
                rivals[who]["machines"] = int(rivals[who].get("machines", 0)) + lot
                rivals[who]["cash"] = float(rivals[who]["cash"]) - float(offer["price"])
                _v194_shift_relationship(key, 6)
                _v195_story("%s sells %d miners to %s for %s" % [you, lot, rn, _v193_short(float(offer["price"]))])
            "joint_venture":
                if float(player.get("cash", 0.0)) < float(offer["cost"]):
                    _feedback("Need %s cash for the joint venture." % _v191_money(float(offer["cost"])))
                    return "cash"
                player["cash"] = float(player["cash"]) - float(offer["cost"])
                player["mw"] = float(player.get("mw", 0.0)) + float(offer["mw"])
                rivals[who]["mw"] = float(rivals[who].get("mw", 0.0)) + float(offer["mw"]) * 0.5
                _v194_shift_relationship(key, 10)
                _v194_remember(key, "fair", {"price": float(offer["cost"])})
                _v195_story("%s and %s launch %.2f MW joint venture" % [you, rn, float(offer["mw"])])
            "poach":
                if float(player.get("cash", 0.0)) < float(offer["cost"]):
                    _feedback("Need %s cash to keep %s." % [_v191_money(float(offer["cost"])), String(offer["partner_name"])])
                    return "cash"
                player["cash"] = float(player["cash"]) - float(offer["cost"])
                _v165_set_partner_relationship(String(offer["partner_id"]), _v165_partner_relationship(String(offer["partner_id"])) + 6)
                _v194_shift_relationship(key, -4)
                _v195_story("%s keeps %s out of %s's hands" % [you, String(offer["partner_name"]), rn])
            "alliance_invite":
                v195_player_bloc.clear()
                for raw in Array(offer.get("bloc", [who])):
                    var member := int(raw)
                    v195_player_bloc.append(member)
                    _v194_shift_relationship("rival:%d" % member, 10)
                    for enemy in _v195_enemies_of(member):
                        _v194_shift_relationship("rival:%d" % enemy, -8)
                _v195_story("%s joins the %s alliance" % [you, rn])
        result = "accepted"
    else:
        match String(offer["kind"]):
            "poach":
                _v165_set_partner_relationship(String(offer["partner_id"]), _v165_partner_relationship(String(offer["partner_id"])) - 15)
                rivals[who]["partner"] = "Infrastructure"
                _v195_story("%s lures %s away from %s" % [rn, String(offer["partner_name"]), you])
            _:
                _v194_shift_relationship(key, -2)
        _v194_remember(key, "declined", {"kind": String(offer["kind"])})
        result = "declined"
    v195_offers.erase(offer)
    _v195_close_dialog()
    if has_method("_refresh_ui"):
        call("_refresh_ui")
    return result

func _v195_expire() -> void:
    for raw in v195_offers.duplicate():
        var offer: Dictionary = raw
        if turn > int(offer["expires"]):
            var who := int(offer["rival"])
            _v194_note_ignored("rival:%d" % who)
            _v194_shift_relationship("rival:%d" % who, -1)
            if String(offer["kind"]) == "poach":
                _v165_set_partner_relationship(String(offer["partner_id"]), _v165_partner_relationship(String(offer["partner_id"])) - 15)
                _v195_story("%s lures %s away while %s stays silent" % [_v195_rname(who), String(offer["partner_name"]), String(player.get("name", "you"))])
            else:
                _v195_story("%s's %s offer to %s expires unanswered" % [_v195_rname(who), String(offer["kind"]).replace("_", " "), String(player.get("name", "you"))], false)
            v195_offers.erase(offer)

# -- rep requests ---------------------------------------------------------------

func _v195_make_request() -> void:
    var candidates: Array = []
    for raw in entities:
        var e: Dictionary = raw
        var k := _v194_key_for_entity(e)
        if k != "" and _v194_relationship(k) >= 35:
            var busy := false
            for r in v195_requests:
                if String(Dictionary(r)["key"]) == k:
                    busy = true
            if not busy:
                candidates.append(e)
    if candidates.is_empty():
        return
    var rep: Dictionary = candidates[v195_rng.randi_range(0, candidates.size() - 1)]
    var k := _v194_key_for_entity(rep)
    var req := {"id": _v195_new_id(), "key": k, "rep": String(rep.get("name", "A rep")), "made": turn, "due": turn + 2, "status": "offered"}
    var kinds: Array[String] = ["capacity", "deposit"]
    var live := _v195_live_rivals()
    var my_rival := int(rep.get("rival_idx", -1))
    var enemy := -1
    if my_rival >= 0:
        var enemies := _v195_enemies_of(my_rival)
        if not enemies.is_empty():
            enemy = enemies[0]
    if enemy < 0 and not live.is_empty():
        enemy = live[v195_rng.randi_range(0, live.size() - 1)]
        if enemy == my_rival:
            enemy = -1
    if enemy >= 0:
        kinds.append("exclusive")
    var kind := kinds[v195_rng.randi_range(0, kinds.size() - 1)]
    req["kind"] = kind
    match kind:
        "capacity":
            req["target_mw"] = snappedf(float(player.get("mw", 0.0)) + 0.25, 0.01)
            req["reward"] = roundf(v195_rng.randf_range(6000.0, 14000.0) / 500.0) * 500.0
            req["ask"] = "We need a partner with real capacity. Get to %.2f MW by quarter %d and there's a %s referral fee in it for you." % [float(req["target_mw"]), int(req["due"]), _v191_money(float(req["reward"]))]
        "deposit":
            req["cost"] = roundf(v195_rng.randf_range(4000.0, 10000.0) / 500.0) * 500.0
            req["ask"] = "Show of faith: put down %s now and your next deal with us comes in 10%% lower." % _v191_money(float(req["cost"]))
        "exclusive":
            req["enemy"] = enemy
            req["reward"] = roundf(v195_rng.randf_range(5000.0, 12000.0) / 500.0) * 500.0
            req["ask"] = "Do us a favour: no deals with %s until quarter %d. Keep your word and we'll make it worth %s." % [_v195_rname(enemy), int(req["due"]), _v191_money(float(req["reward"]))]
    v195_requests.append(req)
    v195_queue.append(int(req["id"]))

func _v195_open_request(req_id: int) -> void:
    var req := _v195_find(v195_requests, req_id)
    if req.is_empty():
        return
    _open_message("FAVOUR // %s" % String(req["rep"]).to_upper(), "\u201c%s\u201d" % String(req["ask"]))
    if navigation_installed:
        _activate_workspace("dialog")
    if is_instance_valid(toast_label):
        toast_label.visible = false
    for raw in entities:
        var e: Dictionary = raw
        if String(e.get("name", "")) == String(req["rep"]):
            _v191_set_portrait(_npc_cast_index(e))
    if String(req["status"]) == "offered":
        _set_actions([
            {"label": "YOU HAVE A DEAL", "call": Callable(self, "v195_answer_request").bind(req_id, true)},
            {"label": "NOT THIS TIME", "call": Callable(self, "v195_answer_request").bind(req_id, false)},
        ])
    else:
        _set_actions([{"label": "CLOSE", "call": Callable(self, "_v195_close_dialog")}])

func v195_answer_request(req_id: int, accept: bool) -> String:
    var req := _v195_find(v195_requests, req_id)
    if req.is_empty():
        return "gone"
    var k := String(req["key"])
    if not accept:
        _v194_remember(k, "declined", {"kind": String(req["kind"])})
        _v194_shift_relationship(k, -1)
        v195_requests.erase(req)
        _v195_close_dialog()
        return "declined"
    if String(req["kind"]) == "deposit":
        if float(player.get("cash", 0.0)) < float(req["cost"]):
            _feedback("Need %s cash for the deposit." % _v191_money(float(req["cost"])))
            return "cash"
        player["cash"] = float(player["cash"]) - float(req["cost"])
        _v194_remember(k, "favor")
        _v194_shift_relationship(k, 5)
        _v195_story("%s puts down a deposit with %s" % [String(player.get("name", "You")), String(req["rep"])], false)
        v195_requests.erase(req)
        _v195_close_dialog()
        return "paid"
    req["status"] = "active"
    _v195_story("%s promises %s: %s" % [String(player.get("name", "You")), String(req["rep"]), String(req["kind"])], false)
    _v195_close_dialog()
    return "active"

func _v195_check_requests() -> void:
    for raw in v195_requests.duplicate():
        var req: Dictionary = raw
        if String(req["status"]) == "offered":
            if turn > int(req["due"]):
                _v194_note_ignored(String(req["key"]))
                v195_requests.erase(req)
            continue
        var k := String(req["key"])
        var kind := String(req["kind"])
        var done := false
        var failed := false
        if kind == "capacity" and float(player.get("mw", 0.0)) >= float(req["target_mw"]) - 0.001:
            done = true
        if kind == "exclusive" and bool(req.get("broken", false)):
            failed = true
        if not done and not failed and turn >= int(req["due"]):
            if kind == "exclusive":
                done = true
            else:
                failed = true
        if done:
            player["cash"] = float(player.get("cash", 0.0)) + float(req.get("reward", 0.0))
            _v194_remember(k, "kept_word")
            _v194_shift_relationship(k, 12)
            _v195_story("%s keeps its word to %s and collects %s" % [String(player.get("name", "You")), String(req["rep"]), _v193_short(float(req.get("reward", 0.0)))])
            v195_requests.erase(req)
        elif failed:
            _v194_remember(k, "broke_word")
            _v194_shift_relationship(k, -12)
            _v195_story("%s breaks its promise to %s" % [String(player.get("name", "You")), String(req["rep"])])
            v195_requests.erase(req)

## Closing a deal with a rival you promised to avoid breaks that promise.
func _v195_note_player_deal(result: Dictionary) -> void:
    if not bool(result.get("success", false)):
        return
    var with_rival := int(result.get("rival_idx", -1))
    if with_rival < 0:
        return
    for raw in v195_requests:
        var req: Dictionary = raw
        if String(req["kind"]) == "exclusive" and String(req["status"]) == "active" and int(req.get("enemy", -2)) == with_rival:
            req["broken"] = true
    # Doing business with someone's enemy is noticed.
    for enemy in _v195_enemies_of(with_rival):
        _v194_remember("rival:%d" % enemy, "dealt_with_enemy", {"target": _v195_rname(with_rival)})

## Bloc pricing: members are friendlier, their enemies tougher.
func _v195_bloc_context(context: Dictionary) -> Dictionary:
    var idx := int(context.get("rival_idx", -1))
    if idx < 0 or v195_player_bloc.is_empty():
        return {}
    if v195_player_bloc.has(idx):
        return {"bloc_ask": -0.04, "bloc_line": "Alliance pricing, as promised."}
    for member in v195_player_bloc:
        if _v195_tie(int(member), idx) <= V195_FEUD:
            return {"bloc_ask": 0.05, "bloc_line": "You run with %s's crowd now. That costs extra here." % _v195_rname(int(member))}
    return {}

## Delivers queued offers and favours one at a time, when nothing else is open.
func _v195_deliver() -> void:
    if v195_queue.is_empty():
        return
    if is_instance_valid(dialog_panel) and dialog_panel.visible:
        return
    if has_method("_negotiation_is_active") and bool(call("_negotiation_is_active")):
        return
    var id := int(v195_queue.pop_front())
    if not _v195_find(v195_offers, id).is_empty():
        _v195_open_offer(id)
    elif not _v195_find(v195_requests, id).is_empty():
        _v195_open_request(id)

func debug_v195_force_tick() -> void:
    v195_last_turn = turn - 1
    _v195_turn_tick()

# ===========================================================================
# v0.194 SAVE / LOAD, LEAGUE STANDINGS and STORYLINES JOURNAL
# ===========================================================================

const V196_SAVE_DIR := "user://saves"
const V196_SLOTS := ["auto", "1", "2", "3"]
const V196_SKIP := "(cache|_key$|texture|image|tween|timer|_anim|scan|flash|hover|drag|pending|ticker|portrait|http|live_|hails|capture|probe|debug|_rng$|queue|(^|_)(layer|panel|button|label|widget|overlay|popup|menu)s?($|_)|installed|active_workspace|boot|v196_)"

var v196_layer: CanvasLayer
var v196_panel: Panel
var v196_title: Label
var v196_body: RichTextLabel
var v196_mode: String = ""
var v196_profile: int = -2
var v196_boot_frames: int = 0
var v196_boot_done: bool = false
var v196_nav_done: bool = false
var v196_skip_re: RegEx

func _v196_plain(value: Variant) -> bool:
    match typeof(value):
        TYPE_OBJECT:
            return value == null
        TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
            return false
        TYPE_ARRAY:
            for item in value:
                if not _v196_plain(item):
                    return false
            return true
        TYPE_DICTIONARY:
            for k in value:
                if not _v196_plain(k) or not _v196_plain(value[k]):
                    return false
            return true
    return true

func _v196_skipped(var_name: String) -> bool:
    if v196_skip_re == null:
        v196_skip_re = RegEx.new()
        v196_skip_re.compile(V196_SKIP)
    return v196_skip_re.search(var_name) != null

func _v196_path(slot: String) -> String:
    return "%s/%s.save" % [V196_SAVE_DIR, slot]

## Saves every plain game variable (company, rivals, relationships, memories,
## storylines, market, news, gear) to a slot.
func v196_save(slot: String) -> bool:
    DirAccess.make_dir_recursive_absolute(V196_SAVE_DIR)
    var state := {}
    for prop in get_property_list():
        if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
            continue
        var var_name := String(prop["name"])
        if _v196_skipped(var_name):
            continue
        var value: Variant = get(var_name)
        if value is Array and (value as Array).is_typed() and (value as Array).get_typed_builtin() == TYPE_OBJECT:
            continue
        if _v196_plain(value):
            state[var_name] = value
    var save := {
        "format": 1,
        "version": ProjectSettings.get_setting("application/config/version", ""),
        "saved_at": Time.get_datetime_string_from_system(false, true),
        "summary": "Turn %d  //  %s  //  assets %s  //  #%d in league" % [turn, String(player.get("name", "?")), _v191_money(_asset_value()), _player_league_rank()],
        "state": state,
    }
    var file := FileAccess.open(_v196_path(slot), FileAccess.WRITE)
    if file == null:
        _feedback("Could not save to slot %s." % slot)
        return false
    file.store_var(save, false)
    file.close()
    return true

func v196_slot_info(slot: String) -> Dictionary:
    if not FileAccess.file_exists(_v196_path(slot)):
        return {}
    var file := FileAccess.open(_v196_path(slot), FileAccess.READ)
    if file == null:
        return {}
    var data: Variant = file.get_var(false)
    file.close()
    if not data is Dictionary:
        return {}
    var d: Dictionary = data
    return {"saved_at": String(d.get("saved_at", "")), "summary": String(d.get("summary", "")), "state": d.get("state", {})}

func v196_load(slot: String) -> bool:
    var info := v196_slot_info(slot)
    if info.is_empty():
        _feedback("No save in slot %s." % slot)
        return false
    var state: Dictionary = info["state"]
    var current := {}
    for prop in get_property_list():
        if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
            current[String(prop["name"])] = true
    for var_name in state:
        if not current.has(var_name) or _v196_skipped(String(var_name)):
            continue
        var saved: Variant = state[var_name]
        var now: Variant = get(var_name)
        var numeric := (typeof(now) == TYPE_INT or typeof(now) == TYPE_FLOAT) and (typeof(saved) == TYPE_INT or typeof(saved) == TYPE_FLOAT)
        if typeof(now) != typeof(saved) and not numeric and now != null:
            continue
        if now is Array and (now as Array).is_typed():
            if (now as Array).get_typed_builtin() == TYPE_OBJECT:
                continue
            (now as Array).assign(saved)
        elif now is Dictionary and (now as Dictionary).is_typed():
            (now as Dictionary).assign(saved)
        else:
            set(var_name, saved)
    v192_hails.clear()
    v195_queue.clear()
    v193_ticker_dirty = true
    if is_instance_valid(v193_ticker_label):
        v193_ticker_label.text = _v193_ticker_text()
    if has_method("_refresh_ui"):
        call("_refresh_ui")
    queue_redraw()
    _feedback("Loaded %s." % String(info["summary"]))
    return true

func _v195_autosave() -> void:
    if bool(get_meta("hashrace_whole_map_capture_camera", false)):
        return
    v196_save("auto")

## Newest save across slots, for CONTINUE on the start screen.
static func v196_newest_slot() -> String:
    var best := ""
    var best_time := 0
    for slot in V196_SLOTS:
        var path := "%s/%s.save" % [V196_SAVE_DIR, slot]
        if FileAccess.file_exists(path):
            var t := FileAccess.get_modified_time(path)
            if t > best_time:
                best_time = t
                best = slot
    return best

# -- boot, navigation, per-frame --------------------------------------------------

func _v196_frame() -> void:
    if not v196_boot_done:
        v196_boot_frames += 1
        if v196_boot_frames >= 4:
            v196_boot_done = true
            var tree := get_tree()
            if tree != null and tree.has_meta("hashrace_load_slot"):
                var slot := String(tree.get_meta("hashrace_load_slot"))
                tree.remove_meta("hashrace_load_slot")
                v196_load(slot)
    if not v196_nav_done and navigation_installed and is_instance_valid(navigation_panel):
        v196_nav_done = true
        _add_navigation_button("STORYLINES", "storylines", 7, 0)
        _add_navigation_button("SAVE / LOAD", "saves", 7, 1)
        navigation_panel.size.y += 42.0
        if is_instance_valid(navigation_turn_button):
            navigation_turn_button.position.y += 42.0
    _v195_turn_tick()
    _v195_deliver()

func _activate_workspace(workspace: String) -> void:
    if workspace == "league" or workspace == "storylines" or workspace == "saves":
        _hide_workspace_panels()
        active_workspace = workspace
        _v196_show(workspace)
        if is_instance_valid(navigation_panel):
            navigation_panel.visible = false
        _refresh_navigation_status()
        return
    _v196_hide()
    super._activate_workspace(workspace)

func _hide_workspace_panels() -> void:
    super._hide_workspace_panels()
    _v196_hide()

func _v196_hide() -> void:
    if is_instance_valid(v196_layer):
        v196_layer.visible = false
    v196_mode = ""

func _v196_build() -> void:
    if v196_layer != null:
        return
    v196_layer = CanvasLayer.new()
    v196_layer.name = "StoryLayer"
    v196_layer.layer = 26
    add_child(v196_layer)
    v196_panel = Panel.new()
    v196_panel.position = Vector2(318.0, 58.0)
    v196_panel.size = Vector2(1100.0, 780.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("06141df7")
    style.border_color = Color("6ff0a8")
    style.set_border_width_all(3)
    style.set_corner_radius_all(10)
    v196_panel.add_theme_stylebox_override("panel", style)
    v196_layer.add_child(v196_panel)
    v196_title = Label.new()
    v196_title.position = Vector2(22.0, 14.0)
    v196_title.size = Vector2(900.0, 30.0)
    v196_title.add_theme_font_size_override("font_size", 22)
    v196_title.add_theme_color_override("font_color", Color("6ff0a8"))
    v196_panel.add_child(v196_title)
    var close := Button.new()
    close.text = "CLOSE"
    close.position = Vector2(984.0, 12.0)
    close.size = Vector2(96.0, 32.0)
    close.pressed.connect(func() -> void: _v196_hide())
    v196_panel.add_child(close)
    v196_body = RichTextLabel.new()
    v196_body.position = Vector2(22.0, 56.0)
    v196_body.size = Vector2(1056.0, 704.0)
    v196_body.bbcode_enabled = true
    v196_body.scroll_active = true
    v196_body.add_theme_font_size_override("normal_font_size", 15)
    v196_body.add_theme_font_size_override("bold_font_size", 15)
    v196_body.add_theme_font_size_override("mono_font_size", 14)
    v196_body.add_theme_color_override("default_color", Color("d8e8e0"))
    v196_body.add_theme_constant_override("table_h_separation", 14)
    v196_body.add_theme_constant_override("table_v_separation", 4)
    v196_body.meta_clicked.connect(_v196_link)
    v196_panel.add_child(v196_body)

func _v196_show(mode: String) -> void:
    _v196_build()
    v196_mode = mode
    v196_layer.visible = true
    _v196_render()

func _v196_render() -> void:
    match v196_mode:
        "league":
            v196_title.text = "BITCOIN MINING LEAGUE // STANDINGS"
            v196_body.text = _v196_league_text()
        "storylines":
            v196_title.text = "STORYLINES // WHAT'S HAPPENING BETWEEN THE COMPANIES"
            v196_body.text = _v196_journal_text()
        "saves":
            v196_title.text = "SAVE / LOAD"
            v196_body.text = _v196_saves_text()

func _v196_link(meta: Variant) -> void:
    var m := String(meta)
    var kind := m.get_slice(":", 0)
    var arg := m.get_slice(":", 1)
    match kind:
        "co":
            v196_profile = int(arg)
            _v196_render()
        "offer":
            _v196_hide()
            _v195_open_offer(int(arg))
        "req":
            _v196_hide()
            _v195_open_request(int(arg))
        "save":
            if v196_save(arg):
                _feedback("Saved to slot %s." % arg)
            _v196_render()
        "load":
            if v196_load(arg):
                _v196_hide()

func _v196_trend(company: String, now_value: float) -> String:
    if not v195_prev_assets.has(company):
        return "[color=#7f9a90]--[/color]"
    var prev := float(v195_prev_assets[company])
    if prev <= 0.0:
        return "--"
    var change := (now_value - prev) / prev * 100.0
    if absf(change) < 0.5:
        return "[color=#9fb4ac]=[/color]"
    return ("[color=#6ff0a8]+%.0f%%[/color]" if change > 0.0 else "[color=#ff7a6b]%.0f%%[/color]") % change

func _v196_league_text() -> String:
    var rows: Array = []
    rows.append({"idx": -1, "name": String(player.get("name", "You")), "assets": _asset_value(), "cash": float(player.get("cash", 0.0)), "mw": float(player.get("mw", 0.0)), "machines": int(player.get("machines", 0)), "merged": false})
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        rows.append({"idx": i, "name": String(r["name"]), "assets": _rival_asset_value(r), "cash": float(r.get("cash", 0.0)), "mw": float(r.get("mw", 0.0)), "machines": int(r.get("machines", 0)), "merged": bool(r.get("merged", false))})
    rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["assets"]) > float(b["assets"]))
    var t := "[table=10]"
    for h in ["#", "COMPANY", "ASSETS", "QTR", "CASH", "MW", "MINERS", "POSITION", "WITH YOU", "TIES"]:
        t += "[cell][b][color=#6ff0a8]%s[/color][/b][/cell]" % h
    for n in range(rows.size()):
        var row: Dictionary = rows[n]
        var idx := int(row["idx"])
        var is_you := idx < 0
        var label := "[b]%s (YOU)[/b]" % String(row["name"]) if is_you else "[url=co:%d]%s[/url]" % [idx, String(row["name"])]
        var band_text := "--" if is_you else String(_v193_rival_position(rivals[idx])["band"])
        var with_you := "--" if is_you else ("%d/100" % _v165_rival_relationship(idx))
        var ties := "--"
        if bool(row["merged"]):
            band_text = "MERGED"
        elif not is_you:
            var bits: Array[String] = []
            for a in _v195_allies_of(idx):
                bits.append("[color=#6ff0a8]ALLY %s[/color]" % _v195_rname(a))
            for f in _v195_enemies_of(idx):
                bits.append("[color=#ff7a6b]FEUD %s[/color]" % _v195_rname(f))
            if v195_player_bloc.has(idx):
                bits.append("[color=#ffd36e]YOUR BLOC[/color]")
            ties = ", ".join(bits) if not bits.is_empty() else "--"
        var key_name := "YOU" if is_you else String(row["name"])
        t += "[cell]%d[/cell][cell]%s[/cell][cell]%s[/cell][cell]%s[/cell][cell]%s[/cell][cell]%.2f[/cell][cell]%d[/cell][cell]%s[/cell][cell]%s[/cell][cell]%s[/cell]" % [n + 1, label, _v193_short(float(row["assets"])), _v196_trend(key_name, float(row["assets"])), _v193_short(float(row["cash"])), float(row["mw"]), int(row["machines"]), band_text, with_you, ties]
    t += "[/table]\n\n[color=#9fb4ac]Click a company for its profile. QTR is the change in assets since last quarter.[/color]\n"
    if v196_profile >= 0 and v196_profile < rivals.size():
        t += _v196_profile_text(v196_profile)
    return t

func _v196_profile_text(idx: int) -> String:
    var r: Dictionary = rivals[idx]
    var pos := _v193_rival_position(r)
    var key := "rival:%d" % idx
    var t := "\n[b][color=#ffd36e]%s[/color][/b]  //  rep %s  //  %s (%s)  //  relationship %d/100\n" % [String(r["name"]).to_upper(), _v193_rival_rep_name(r), String(pos["band"]), String(pos["reason"]), _v165_rival_relationship(idx)]
    var remembered := String(_v194_memory_context(key)["memory_line"])
    if remembered != "":
        t += "On you: “%s”\n" % remembered
    var allies: Array[String] = []
    for a in _v195_allies_of(idx):
        allies.append(_v195_rname(a))
    var foes: Array[String] = []
    for f in _v195_enemies_of(idx):
        foes.append(_v195_rname(f))
    t += "Allies: %s   //   Feuds: %s\n" % [", ".join(allies) if not allies.is_empty() else "none", ", ".join(foes) if not foes.is_empty() else "none"]
    t += "[b]Recent moves[/b]\n"
    var shown := 0
    for raw in v193_news:
        var text := String(Dictionary(raw)["text"])
        if text.contains(String(r["name"])):
            t += "  • %s\n" % text
            shown += 1
            if shown >= 6:
                break
    if shown == 0:
        t += "  • Quiet so far.\n"
    return t

func _v196_journal_text() -> String:
    var t := "[b][color=#ffd36e]OFFERS ON THE TABLE[/color][/b]\n"
    if v195_offers.is_empty():
        t += "  None right now. Rivals come to you as the quarters turn.\n"
    for raw in v195_offers:
        var o: Dictionary = raw
        t += "  [url=offer:%d][b]OPEN[/b][/url]  %s: %s  [color=#9fb4ac](expires after Q%d)[/color]\n" % [int(o["id"]), _v195_rname(int(o["rival"])), String(o["pitch"]), int(o["expires"])]
    t += "\n[b][color=#ffd36e]FAVOURS[/color][/b]\n"
    if v195_requests.is_empty():
        t += "  No one has asked you for anything yet.\n"
    for raw in v195_requests:
        var q: Dictionary = raw
        var status := "WAITING FOR YOUR ANSWER" if String(q["status"]) == "offered" else "PROMISED"
        var progress := ""
        if String(q["kind"]) == "capacity":
            progress = "  [%.2f / %.2f MW]" % [float(player.get("mw", 0.0)), float(q["target_mw"])]
        t += "  [url=req:%d][b]%s[/b][/url]  %s: %s%s  [color=#9fb4ac](due Q%d)[/color]\n" % [int(q["id"]), status, String(q["rep"]), String(q["ask"]), progress, int(q["due"])]
    t += "\n[b][color=#ffd36e]ALLIANCES AND FEUDS[/color][/b]\n"
    var any := false
    var live := _v195_live_rivals()
    for a in range(live.size()):
        for b in range(a + 1, live.size()):
            var v := _v195_tie(live[a], live[b])
            if v >= V195_ALLIANCE:
                t += "  [color=#6ff0a8]ALLIANCE[/color]  %s + %s  (%d)\n" % [_v195_rname(live[a]), _v195_rname(live[b]), v]
                any = true
            elif v <= V195_FEUD:
                t += "  [color=#ff7a6b]FEUD[/color]  %s vs %s  (%d)\n" % [_v195_rname(live[a]), _v195_rname(live[b]), v]
                any = true
    if not any:
        t += "  No open alliances or feuds yet. Watch HASHWIRE.\n"
    if not v195_player_bloc.is_empty():
        var names: Array[String] = []
        for m in v195_player_bloc:
            names.append(_v195_rname(int(m)))
        t += "  [color=#ffd36e]YOUR ALLIANCE[/color]  %s\n" % ", ".join(names)
    t += "\n[b][color=#ffd36e]THE STORY SO FAR[/color][/b]\n"
    if v195_story_log.is_empty():
        t += "  Nothing yet.\n"
    for i in range(mini(14, v195_story_log.size())):
        var e: Dictionary = v195_story_log[i]
        t += "  [color=#9fb4ac]Q%d[/color]  %s\n" % [int(e["turn"]), String(e["text"])]
    return t

func _v196_saves_text() -> String:
    var t := "[b]Your campaign autosaves every quarter.[/b] Use the slots to keep a checkpoint before a big decision.\n\n"
    for slot in V196_SLOTS:
        var info := v196_slot_info(slot)
        var label_text := "AUTOSAVE" if slot == "auto" else "SLOT %s" % slot
        var desc := "[color=#7f9a90]empty[/color]" if info.is_empty() else "%s  [color=#9fb4ac](%s)[/color]" % [String(info["summary"]), String(info["saved_at"])]
        var actions := ""
        if slot != "auto":
            actions += "[url=save:%s][b]SAVE HERE[/b][/url]   " % slot
        if not info.is_empty():
            actions += "[url=load:%s][b]LOAD[/b][/url]" % slot
        t += "[b][color=#ffd36e]%s[/color][/b]\n  %s\n  %s\n\n" % [label_text, desc, actions]
    return t

# ===========================================================================
# v0.196 DEAL SHEETS: every negotiation says exactly what changes hands, how
# much of it, at what unit price, and what the other side wants out of it.
# Quantities are adjustable at the table, and you can sell as well as buy.
# ===========================================================================

func _v197_trade_menu(rival_idx: int, entity: Dictionary, direction: String) -> void:
    var rival: Dictionary = rivals[rival_idx]
    var rn := String(rival["name"])
    var tech := maxi(0, int(rival.get("tech_level", 0)))
    var lines: Array[String] = []
    var actions: Array = []
    if direction == "buy":
        lines.append("What %s can offer you right now:" % rn)
        lines.append("• HOSTING: rack slots in their facility for your miners, 12-month term (about $1,150 per slot)")
        lines.append("• POWER: contract power from their grid connection, 24-month term (about $150,000 per MW)")
        lines.append("• USED ASICs: miners from their fleet, delivered now (about $1,150 each; they have %d)" % int(rival.get("machines", 0)))
        lines.append("• CAPACITY SWAP: short-term flex capacity (about $130,000 per MW)")
        actions = [
            {"label":"HOSTING SLOTS", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "hosting")},
            {"label":"CONTRACT POWER", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "power")},
            {"label":"USED ASICs", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "asics")},
            {"label":"CAPACITY SWAP", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "capacity")},
        ]
    else:
        lines.append("What %s would buy from you:" % rn)
        lines.append("• MINERS: they pay cash for part of your fleet (you have %d; about $820 each)" % int(player.get("machines", 0)))
        lines.append("• POWER: they take some of your grid capacity (you have %.2f MW; about $130,000 per MW)" % float(player.get("mw", 0.0)))
        var pos := String(_v193_rival_position(rival)["band"])
        lines.append("Their position: %s. %s" % [pos, "Strong buyers can pay more but bargain harder." if pos == "STRONG" or pos == "DOMINANT" else "Struggling buyers can't pay much." if pos == "DISTRESSED" or pos == "STRETCHED" else "A steady buyer."])
        actions = [
            {"label":"SELL MINERS", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "sell_asics")},
            {"label":"SELL POWER", "call":Callable(self, "_v165_start_rival_deal").bind(rival_idx, "sell_power")},
        ]
    lines.append("You set the quantity at the table.")
    dialog_text.text = "\n".join(lines)
    actions.append({"label":"BACK", "call":Callable(self, "_open_rival_rep").bind(entity)})
    _set_actions(actions)

## Structured terms for the battle screen's deal sheet.
func _v197_terms(context: Dictionary) -> Dictionary:
    var deal_type := String(context.get("deal_type", "rival_capacity"))
    var company := String(context.get("opponent_company", "They"))
    var value := float(context.get("deal_value_usd", 1.0))
    var pos_info := _v193_context_position(context)
    var band := String(pos_info["band"])
    var weak := band == "DISTRESSED" or band == "STRETCHED"
    var strong := band == "STRONG" or band == "DOMINANT"
    var t := {"direction": String(context.get("direction", "buy")), "unit": "", "qty": 0.0, "qty_min": 0.0, "qty_max": 0.0, "qty_step": 1.0}
    match deal_type:
        "computer_supply":
            var n := float(context.get("reward_machines", 10))
            t.merge({"unit": "miner", "qty": n, "qty_min": maxf(2.0, roundf(n * 0.5)), "qty_max": n * 3.0, "qty_step": maxf(1.0, roundf(n / 4.0)),
                "you_get": "{qty} from %s (new current-gen, installed this quarter) plus a %.1f%% efficiency tune-up" % [company, float(context.get("reward_efficiency_bonus", 0.0)) * 100.0],
                "you_give": "Cash",
                "they_want": "to clear inventory before quarter-end" if weak else ("premium prices: allocation is tight" if strong else "a repeat customer for their next-gen rigs")}, true)
        "rival_hosting":
            var n := float(context.get("reward_machines", 8))
            t.merge({"unit": "hosted slot", "qty": n, "qty_min": 2.0, "qty_max": 32.0, "qty_step": 2.0,
                "you_get": "{qty} at %s's facility for 12 months; each slot runs one of your miners" % company,
                "you_give": "Cash up front for the term",
                "they_want": "cash fast: empty racks are burning money" if weak else ("top dollar for scarce rack space" if strong else "to fill empty rack space with a reliable tenant")}, true)
        "rival_power", "rival_capacity", "":
            var mw := float(context.get("reward_mw", 0.05))
            var power := deal_type == "rival_power"
            t.merge({"unit": "MW", "qty": mw, "qty_min": 0.02, "qty_max": 0.30, "qty_step": 0.01,
                "you_get": ("{qty} of contract power from %s's grid connection for 24 months" if power else "{qty} of flex capacity swapped from %s this season") % company,
                "you_give": "Cash",
                "they_want": "to turn surplus power into cash now" if weak else ("a premium: grid power is scarce and they know it" if strong else "a steady buyer for their surplus power")}, true)
        "rival_asics":
            var n := float(context.get("reward_machines", 6))
            var cap := maxf(4.0, float(int(Dictionary(rivals[int(context.get("rival_idx", 0))]).get("machines", 20))) * 0.15) if int(context.get("rival_idx", -1)) >= 0 else 30.0
            t.merge({"unit": "used ASIC", "qty": n, "qty_min": 2.0, "qty_max": roundf(cap), "qty_step": 2.0,
                "you_get": "{qty} from %s's fleet, delivered now" % company,
                "you_give": "Cash",
                "they_want": "cash to stay afloat" if weak else ("to fund their next upgrade cycle at a good price" if strong else "cash for an upgrade cycle")}, true)
        "rival_sell_asics":
            var n := float(context.get("sell_qty", 4))
            t.merge({"unit": "miner", "qty": n, "qty_min": 2.0, "qty_max": float(int(player.get("machines", 2))), "qty_step": 2.0,
                "you_get": "Cash from %s" % company,
                "you_give": "{qty} from your fleet, shipped to their site",
                "they_want": "machines to scale before the next difficulty jump" if strong else ("cheap machines: they can barely pay" if weak else "a fair price on proven hardware")}, true)
        "rival_sell_power":
            var mw := float(context.get("sell_qty", 0.05))
            t.merge({"unit": "MW", "qty": mw, "qty_min": 0.02, "qty_max": snappedf(float(player.get("mw", 0.0)) * 0.5, 0.01), "qty_step": 0.01,
                "you_get": "Cash from %s" % company,
                "you_give": "{qty} of your grid capacity, transferred this quarter",
                "they_want": "power for an expansion they've already announced" if strong else ("power they can barely afford" if weak else "extra capacity for their next phase")}, true)
        "partner_contract":
            t.merge({"you_get": String(context.get("target_asset_label", "the partner's boost")) + " for the rest of the campaign",
                "you_give": "A one-time contract payment",
                "they_want": "a flagship mining client to show their investors" if strong else ("signed revenue this quarter" if weak else "a long-term anchor client")}, true)
        _:
            t.merge({"you_get": String(context.get("target_asset_label", "the deal")), "you_give": "Cash", "they_want": "a fair deal"}, true)
    if float(t["qty"]) > 0.0:
        t["unit_price"] = value / float(t["qty"])
    var want := String(t.get("they_want", ""))
    t["want_quote"] = want.replace("their ", "our ").replace("they know it", "we know it").replace("they can barely", "we can barely").replace("they've already", "we've already")
    var out := {}
    for k in t:
        out["sheet_" + String(k)] = t[k]
    return out

func _v197_apply_sale(result: Dictionary) -> void:
    var rival_idx := int(result.get("rival_idx", -1))
    if rival_idx < 0 or rival_idx >= rivals.size() or not bool(result.get("success", false)):
        _feedback("No sale. %s" % String(result.get("outcome", "")).replace("_", " "))
        return
    var price := float(result.get("final_cost_usd", 0.0))
    var qty := float(result.get("sell_qty", 0.0))
    var rival: Dictionary = rivals[rival_idx]
    if String(result.get("deal_type", "")) == "rival_sell_asics":
        var n := mini(int(qty), int(player.get("machines", 0)))
        player["machines"] = int(player["machines"]) - n
        rival["machines"] = int(rival.get("machines", 0)) + n
        company_news = "SOLD %d miners to %s for %s." % [n, String(rival["name"]), _v191_money(price)]
    else:
        var mw := minf(qty, float(player.get("mw", 0.0)))
        player["mw"] = float(player["mw"]) - mw
        rival["mw"] = float(rival.get("mw", 0.0)) + mw
        company_news = "SOLD %.2f MW to %s for %s." % [mw, String(rival["name"]), _v191_money(price)]
    player["cash"] = float(player.get("cash", 0.0)) + price
    rival["cash"] = float(rival.get("cash", 0.0)) - price
    _v165_set_rival_relationship(rival_idx, _v165_rival_relationship(rival_idx) + 5)
    _feedback(company_news)
    _refresh_ui()
