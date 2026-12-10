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
const OwnerModuleArt = preload("res://scripts/owner_campus_module_art.gd")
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
# Every person on the campus is drawn in the player's chibi build from the
# supporting-cast atlas. Named leads and partner roles have fixed cast members
# (names from tools/generate_character_variants.py); everyone else is dealt the
# remaining cast in turn.
const CAST_FOR_ROLE := [
    "Kofi Asante", "Dana Cruz", "Theo Lindqvist", "Sofia Reyes",
    "Arjun Mehta", "Priya Raman", "Medic Tomas Reyes", "Diego Alvarez",
]
const CAST_FOR_ROOK := "Rex Okoro"
const CAST_FOR_IMANI := "Zuri Adeyemi"
const CAST_FOR_JUNO := "Dr. Ada Quinn"
const CAST_FOR_OPERATOR := "Ivo Marsh"
const CAST_DIRECTIONS := ["down", "left", "right", "up"]

const CAMPUS_ROLES_BY_PARTNER := {
    "energy": 0, "infra": 1, "treasury": 2,
    "land": 3, "finance": 4, "semi": 5,
    "food": 6, "sports": 7
}
var campus_roles_drawn: Dictionary = {}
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
    _block_hydro_river()
    call_deferred("_settle_blocked_npcs")
    for role in range(CampusNpcArt.ROLE_COUNT):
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
    for kind in [CampusScenery.KIND_OAK, CampusScenery.KIND_PINE, CampusScenery.KIND_BIRCH, CampusScenery.KIND_SHRUB, CampusScenery.KIND_ROCK, CampusScenery.KIND_BUSH]:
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
            var tree_chance := 0.13 + maxf(grove, 0.0) * 0.9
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
                _add_campus_tree(tree_kind, base, tex_list[h % tex_list.size()])
                # Groves read as tight clumps of overlapping crowns, edged
                # with round bushes, rather than single evenly spaced trees.
                if grove > 0.12 or edge < 140.0:
                    var clump := [Vector2(-18.0, -8.0), Vector2(17.0, -10.0), Vector2(3.0, 11.0), Vector2(-14.0, 14.0)]
                    var extra := 1 + h % 3
                    for k in range(extra):
                        var spot: Vector2 = (base + clump[(h + k) % clump.size()]).round()
                        if _campus_spot_clear(spot, avoid):
                            var kind_k := tree_kind if (h + k) % 3 != 0 else CampusScenery.KIND_OAK
                            var list_k: Array = textures[kind_k]
                            _add_campus_tree(kind_k, spot, list_k[(h + k) % list_k.size()])
                    var bush_spot: Vector2 = (base + Vector2(22.0 if h % 2 == 0 else -24.0, 16.0)).round()
                    if h % 3 != 1 and _campus_spot_clear(bush_spot, avoid):
                        var bush_list: Array = textures[CampusScenery.KIND_BUSH]
                        campus_ground_scenery.append({"kind": CampusScenery.KIND_BUSH, "base": bush_spot, "texture": bush_list[h % bush_list.size()]})
            elif float(h % 97) / 97.0 < 0.20:
                var small_kind := CampusScenery.KIND_BUSH
                if h % 5 == 0:
                    small_kind = CampusScenery.KIND_ROCK
                elif h % 5 == 1:
                    small_kind = CampusScenery.KIND_SHRUB
                var small_list: Array = textures[small_kind]
                campus_ground_scenery.append({"kind": small_kind, "base": base, "texture": small_list[h % small_list.size()]})
    _place_campus_street_lights(avoid)
    _clear_hydro_scenery()
    campus_trees.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a["base"]).y < Vector2(b["base"]).y)
    set_meta("hashrace_campus_scenery_trees", campus_trees.size())
    queue_redraw()

func _add_campus_tree(kind: int, base: Vector2, texture: Texture2D) -> void:
    campus_trees.append({"kind": kind, "base": base, "texture": texture})
    var trunk: Vector2i = grid_nav.world_to_cell(base - Vector2(0.0, 6.0))
    if grid_nav.is_walkable(trunk):
        grid_nav.set_blocked(trunk, true)
        campus_tree_blocked_cells.append(trunk)

# A clump member may only stand on open lawn, off any path, away from the
# places the main pass keeps clear.
func _campus_spot_clear(spot: Vector2, avoid: Array[Vector3]) -> bool:
    if spot.x < 24.0 or spot.y < 24.0 or spot.x > WORLD_SIZE.x - 24.0 or spot.y > WORLD_SIZE.y - 24.0:
        return false
    for dy in [-20.0, 0.0, 12.0]:
        for dx in [-16.0, 0.0, 16.0]:
            var tile := int(art_cells.get(Vector2i(int((spot.x + dx) / ART_TILE_SIZE), int((spot.y + dy) / ART_TILE_SIZE)), TILE_GRASS))
            if tile != TILE_GRASS and tile != TILE_GRASS_DARK:
                return false
    if not grid_nav.world_is_walkable(spot - Vector2(0.0, 6.0)):
        return false
    for a in avoid:
        if spot.distance_to(Vector2(a.x, a.y)) < a.z:
            return false
    return true

# Street lights stand on the sidewalk every few tiles along straight road
# runs, alternating sides. They are thin, so they do not block navigation.
func _place_campus_street_lights(avoid: Array[Vector3]) -> void:
    var lamp_tex := CampusScenery.make_texture(CampusScenery.KIND_LAMP, 1)
    var spacing := 5
    var lamps := 0
    var benches := 0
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
            # Every other light gets a park bench beside it on the same verge.
            if lamps % 2 == 0:
                var along := Vector2(30.0, -2.0) if (l and r) else Vector2(0.0, 30.0)
                var bench_base := (base + along).round()
                var bench_clear := true
                for a in avoid:
                    if bench_base.distance_to(Vector2(a.x, a.y)) < minf(a.z, 70.0):
                        bench_clear = false
                        break
                if bench_clear:
                    campus_trees.append({"kind": CampusScenery.KIND_BENCH, "base": bench_base, "texture": CampusScenery.prop_texture(CampusScenery.KIND_BENCH)})
                    benches += 1
    set_meta("hashrace_campus_street_lights", lamps)
    set_meta("hashrace_campus_benches", benches)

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
        var shadow_kind := int(item["kind"])
        if shadow_kind != CampusScenery.KIND_LAMP and shadow_kind != CampusScenery.KIND_BENCH and _campus_scenery_visible(base):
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

# Gas Turbine, Hydro Turbine and Nuclear SMR: dedicated plant sprites from
# tools/generate_power_plant_sprites.py replace their blurry 64 px atlas cells.
const CAMPUS_PLANT_SPRITES := {
    "gas_turbine": "res://art/energy/gas_turbine.png",
    "hydro_turbine": "res://art/energy/hydro_turbine.png",
    "nuclear_smr": "res://art/energy/nuclear_smr.png",
}
var _campus_plant_tex := {}

func _campus_plant_texture(asset_id: String) -> Texture2D:
    if not CAMPUS_PLANT_SPRITES.has(asset_id):
        return null
    if not _campus_plant_tex.has(asset_id):
        var path: String = CAMPUS_PLANT_SPRITES[asset_id]
        _campus_plant_tex[asset_id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
    return _campus_plant_tex[asset_id]

func _draw_campus_plant(asset_id: String, pos: Vector2, width: float, ground_y: float) -> Rect2:
    var tex := _campus_plant_texture(asset_id)
    var size_value := Vector2(width, width * tex.get_height() / float(tex.get_width()))
    var dest := Rect2(VisualStack.snap_to_pixel(Vector2(pos.x - size_value.x * 0.5, ground_y - size_value.y)), size_value)
    draw_ellipse_shadow(Vector2(pos.x + 8.0, ground_y - 4.0), size_value.x * 0.50, 10.0)
    draw_texture_rect(tex, dest, false)
    var drawn: Dictionary = get_meta("hashrace_campus_plant_sprites", {})
    drawn[asset_id] = true
    set_meta("hashrace_campus_plant_sprites", drawn)
    return dest

# Hydro River: a two-tile river carved from the north-east lake down to the
# south lake, crossing the east road under a bridge. The lake's south-west
# corner is widened into the dam's reservoir, and the Hydro Dam stands where
# the river leaves the lake, so water runs lake -> dam -> river -> lake.
const HYDRO_RIVER_FIRST_ROW := 16
const HYDRO_RIVER_LAST_ROW := 36
const HYDRO_DAM_WIDTH := 220.0
# A plank footbridge continues the dead-end east road over the river, so the
# lawn east of it (cut off by the bank building) stays reachable on foot.
const HYDRO_FOOTBRIDGE_ROW := 29
var hydro_river_col := -1
var hydro_river_bridge_rows: Array[int] = []

func _build_art_tilemap() -> void:
    super._build_art_tilemap()
    _carve_hydro_river()

func _hydro_dam_rect_for_col(col: int) -> Rect2:
    var ground := Vector2(float(col + 1) * ART_TILE_SIZE, float(_hydro_river_bridge_row_guess(col)) * ART_TILE_SIZE)
    return Rect2(ground - Vector2(HYDRO_DAM_WIDTH * 0.5, HYDRO_DAM_WIDTH * 0.8), Vector2(HYDRO_DAM_WIDTH, HYDRO_DAM_WIDTH * 0.8))

# The dam's outflow meets the first road below the lake (it becomes the bridge).
func _hydro_river_bridge_row_guess(col: int) -> int:
    for row in range(HYDRO_RIVER_FIRST_ROW, HYDRO_RIVER_LAST_ROW + 1):
        if int(art_cells.get(Vector2i(col, row), TILE_GRASS)) == TILE_ROAD:
            return row
    return HYDRO_RIVER_FIRST_ROW + 3

func _carve_hydro_river() -> void:
    hydro_river_col = -1
    hydro_river_bridge_rows.clear()
    if art_columns <= 0:
        return
    var buildings: Array[Rect2] = []
    for raw in entities:
        var entity: Dictionary = raw
        if WorldScale.is_building_kind(String(entity.get("kind", ""))):
            buildings.append(WorldScale.visual_rect(entity["kind"], entity["pos"]).grow(10.0))
    for col in [54, 53, 55, 52, 56]:
        if int(art_cells.get(Vector2i(col, HYDRO_RIVER_FIRST_ROW - 1), TILE_GRASS)) != TILE_WATER \
            and int(art_cells.get(Vector2i(col + 1, HYDRO_RIVER_FIRST_ROW - 1), TILE_GRASS)) != TILE_WATER:
            continue
        if int(art_cells.get(Vector2i(col, HYDRO_RIVER_LAST_ROW + 1), TILE_GRASS)) != TILE_WATER:
            continue
        var ok := true
        var roads: Array[int] = []
        for row in range(HYDRO_RIVER_FIRST_ROW, HYDRO_RIVER_LAST_ROW + 1):
            for dx in range(2):
                var tile := int(art_cells.get(Vector2i(col + dx, row), TILE_WATER))
                if tile == TILE_ROAD:
                    if row not in roads:
                        roads.append(row)
                elif tile != TILE_GRASS and tile != TILE_GRASS_DARK:
                    ok = false
        if not ok or roads.size() > 2:
            continue
        var river_rect := Rect2(float(col) * ART_TILE_SIZE, float(HYDRO_RIVER_FIRST_ROW) * ART_TILE_SIZE, ART_TILE_SIZE * 2.0, float(HYDRO_RIVER_LAST_ROW - HYDRO_RIVER_FIRST_ROW + 1) * ART_TILE_SIZE)
        var dam_rect := _hydro_dam_rect_for_col(col)
        for b in buildings:
            if b.intersects(river_rect) or b.intersects(dam_rect):
                ok = false
                break
        if not ok:
            continue
        hydro_river_col = col
        hydro_river_bridge_rows = roads
        break
    if hydro_river_col < 0:
        return
    for row in range(HYDRO_RIVER_FIRST_ROW, HYDRO_RIVER_LAST_ROW + 1):
        for dx in range(2):
            var cell := Vector2i(hydro_river_col + dx, row)
            if int(art_cells.get(cell, TILE_GRASS)) != TILE_ROAD:
                art_cells[cell] = TILE_WATER
    # Reservoir: widen the lake's corner under the whole dam crest.
    for row in range(HYDRO_RIVER_FIRST_ROW - 2, HYDRO_RIVER_FIRST_ROW):
        for col in range(hydro_river_col - 2, hydro_river_col + 4):
            var cell := Vector2i(col, row)
            if int(art_cells.get(cell, TILE_ROAD)) in [TILE_GRASS, TILE_GRASS_DARK]:
                art_cells[cell] = TILE_WATER
    set_meta("hashrace_hydro_river_col", hydro_river_col)

# Lamps, benches and trees never stand in the river, on its bridge, or under the dam.
func _clear_hydro_scenery() -> void:
    if not campus_scenery_built:
        return
    if hydro_river_col >= 0:
        var top := float(HYDRO_RIVER_FIRST_ROW - 2) * ART_TILE_SIZE
        _clear_campus_scenery(Rect2(float(hydro_river_col) * ART_TILE_SIZE, top, ART_TILE_SIZE * 2.0, float(HYDRO_RIVER_LAST_ROW + 1) * ART_TILE_SIZE - top).grow(14.0))
    if _hydro_dam_ground != Vector2.INF:
        var w := _hydro_dam_width(_v114_capacity_mw_for_site(_player_hq_center()))
        _clear_campus_scenery(Rect2(_hydro_dam_ground - Vector2(w * 0.5, w * 0.8), Vector2(w, w * 0.8 + 12.0)).grow(16.0))

func _hydro_river_water_cells() -> Array[Vector2i]:
    var cells: Array[Vector2i] = []
    if hydro_river_col < 0:
        return cells
    for row in range(HYDRO_RIVER_FIRST_ROW - 2, HYDRO_RIVER_LAST_ROW + 1):
        for col in range(hydro_river_col - 2, hydro_river_col + 4):
            var cell := Vector2i(col, row)
            if int(art_cells.get(cell, TILE_GRASS)) == TILE_WATER:
                cells.append(cell)
    return cells

func _rebuild_navigation_grid() -> void:
    super._rebuild_navigation_grid()
    _block_hydro_river()

func _block_hydro_river() -> void:
    if grid_nav == null:
        return
    for cell in _hydro_river_water_cells():
        grid_nav.set_blocked(cell, cell.y != HYDRO_FOOTBRIDGE_ROW or cell.x < hydro_river_col or cell.x > hydro_river_col + 1)

# Concrete parapets carry the road over the river.
func _draw_hydro_river_bridges() -> void:
    if hydro_river_col < 0:
        return
    var fx := float(hydro_river_col) * ART_TILE_SIZE - 10.0
    var fy := float(HYDRO_FOOTBRIDGE_ROW) * ART_TILE_SIZE + 6.0
    var fw := ART_TILE_SIZE * 2.0 + 20.0
    draw_rect(Rect2(fx + 4.0, fy + 34.0, fw - 8.0, 6.0), Color(0.0, 0.0, 0.0, 0.25), true)
    draw_rect(Rect2(fx - 1.0, fy - 1.0, fw + 2.0, 38.0), Color("141a20"), true)
    var plank := fx
    var i := 0
    while plank < fx + fw:
        draw_rect(Rect2(plank, fy, minf(6.0, fx + fw - plank), 36.0), Color("9a6b3f") if i % 2 == 0 else Color("8a5d35"), true)
        draw_rect(Rect2(plank, fy, 1.0, 36.0), Color("6e4728"), true)
        plank += 6.0
        i += 1
    for rail_y in [fy - 4.0, fy + 32.0]:
        draw_rect(Rect2(fx - 1.0, rail_y - 1.0, fw + 2.0, 6.0), Color("141a20"), true)
        draw_rect(Rect2(fx, rail_y, fw, 4.0), Color("b07d4a"), true)
        draw_rect(Rect2(fx, rail_y, fw, 1.0), Color("d4a46c"), true)
    var x0 := float(hydro_river_col) * ART_TILE_SIZE - 6.0
    var w := ART_TILE_SIZE * 2.0 + 12.0
    for row in hydro_river_bridge_rows:
        var top := float(row) * ART_TILE_SIZE
        for y in [top - 3.0, top + ART_TILE_SIZE - 3.0]:
            draw_rect(Rect2(x0, y - 1.0, w, 7.0), Color("141a20"), true)
            draw_rect(Rect2(x0 + 1.0, y, w - 2.0, 5.0), Color("b8bbb2"), true)
            draw_rect(Rect2(x0 + 1.0, y, w - 2.0, 1.0), Color("dcded6"), true)
            var post := x0 + 2.0
            while post < x0 + w - 4.0:
                draw_rect(Rect2(post, y + 1.0, 2.0, 4.0), Color("8a8d84"), true)
                post += 12.0

# The Hydro Dam belongs on the water. Find the stretch of shoreline anywhere on
# the map, nearest the power site, where a five-tile run of lawn meets open water, clear of roads and
# buildings, and stand the dam there with its outflow channel in the lake.
var _hydro_shore_ground := Vector2.INF
var v165_hydro_dest := Rect2()

var _hydro_shore_key := ""

func _hydro_plant_width(capacity_mw: float) -> float:
    return clampf(_v114_sprite_size(capacity_mw, 300.0).x * 1.7, 220.0, 280.0)

# Live-site equipment and every dedicated pad the dam must not cover.
func _hydro_reserved_rects() -> Array[Rect2]:
    var reserved: Array[Rect2] = []
    for key in ["hashrace_v157_container_pos", "hashrace_v157_transformer_pos", "hashrace_v157_command_pos"]:
        if has_meta(key):
            reserved.append(Rect2(Vector2(get_meta(key)) - Vector2(100, 90), Vector2(200, 150)))
    var pads := {
        OilPumpjack: pumpjack_pad, GeothermalPlant: geothermal_pad, LpgGeneratorArt: lpg_pad,
        MethaneGeneratorArt: methane_pad, CoalPlantArt: coal_pad, DryCoolerArt: cooler_pad,
        AiRackArt: ai_rack_pad, HydroLoopArt: hydro_loop_pad, SubstationArt: substation_pad,
        BackupArt: backup_pad, TransformerArt: kva_transformer_pad, FuelTankArt: fuel_tank_pad,
    }
    for art in pads:
        if pads[art] != Vector2.ZERO:
            reserved.append(art.destination(pads[art]).grow(12.0))
    return reserved

func _hydro_shore_point(near: Vector2, width: float) -> Vector2:
    var reserved := _hydro_reserved_rects()
    var key := "%s|%s|%s" % [near, width, reserved]
    if _hydro_shore_key == key:
        return _hydro_shore_ground
    _hydro_shore_key = key
    _hydro_shore_ground = Vector2.INF
    var height := width * 0.8
    var best := INF
    var half_cells := int(ceil(width * 0.5 / ART_TILE_SIZE))
    var rows_above := int(ceil(height / ART_TILE_SIZE)) - 1
    for cy in range(0, art_rows - 1):
        for cx in range(half_cells, art_columns - half_cells):
            var ok := true
            for dx in range(-half_cells + 1, half_cells):
                if int(art_cells.get(Vector2i(cx + dx, cy + 1), TILE_GRASS)) != TILE_WATER:
                    ok = false
                    break
                for dy in range(0, rows_above):
                    var tile := int(art_cells.get(Vector2i(cx + dx, cy - dy), TILE_WATER))
                    if tile != TILE_GRASS and tile != TILE_GRASS_DARK:
                        ok = false
                        break
                if not ok:
                    break
            if not ok:
                continue
            # Sink the channel past the rocky bank so it opens onto the lake.
            var ground := Vector2((float(cx) + 0.5) * ART_TILE_SIZE, float(cy + 1) * ART_TILE_SIZE + 34.0)
            var dest := Rect2(ground - Vector2(width * 0.5, height), Vector2(width, height))
            var blocked := false
            for rect in reserved:
                if dest.intersects(rect):
                    blocked = true
                    break
            for raw in entities:
                var entity: Dictionary = raw
                if WorldScale.is_building_kind(entity["kind"]) and dest.intersects(WorldScale.visual_rect(entity["kind"], entity["pos"])):
                    blocked = true
                    break
            if blocked:
                continue
            var score := ground.distance_to(near)
            if score < best:
                best = score
                _hydro_shore_ground = ground
    if _hydro_shore_ground != Vector2.INF and campus_scenery_built:
        _clear_campus_scenery(Rect2(_hydro_shore_ground - Vector2(width * 0.5, height), Vector2(width, height)).grow(24.0))
    return _hydro_shore_ground

var _hydro_dam_ground := Vector2.INF
var hydro_dam_owned_cells: Array[Vector2i] = []

# Keeps the shore dam in step with the HQ's power source: placed (and solid)
# while Hydro is the contracted or deployed primary source, gone otherwise.
func _sync_shore_hydro_dam() -> void:
    var hq := _player_hq_center()
    var wanted := Vector2.INF
    var capacity_mw := _v114_capacity_mw_for_site(hq)
    if grid_nav != null and _campus_plant_texture("hydro_turbine") != null \
        and _v114_primary_energy_id(hq) == "hydro_turbine":
        if hydro_river_col >= 0:
            wanted = _hydro_dam_rect_for_col(hydro_river_col).end - Vector2(HYDRO_DAM_WIDTH * 0.5, 0.0)
        else:
            wanted = _hydro_shore_point(_energy_campus_origin() + Vector2(205.0, -165.0), _hydro_plant_width(capacity_mw))
    if wanted == _hydro_dam_ground:
        return
    for cell in hydro_dam_owned_cells:
        grid_nav.set_blocked(cell, false)
    hydro_dam_owned_cells.clear()
    _hydro_dam_ground = wanted
    v165_hydro_dest = Rect2()
    if wanted == Vector2.INF:
        return
    _clear_hydro_scenery()
    var w := _hydro_dam_width(capacity_mw)
    # Dam wall and powerhouses are solid; the outflow lies over water anyway.
    for cell in _v165_cells_for_rect(Rect2(wanted + Vector2(-w * 0.46, -w * 0.62), Vector2(w * 0.92, w * 0.46))):
        if grid_nav.is_walkable(cell):
            hydro_dam_owned_cells.append(cell)
            grid_nav.set_blocked(cell, true)

func _hydro_dam_width(capacity_mw: float) -> float:
    return HYDRO_DAM_WIDTH if hydro_river_col >= 0 else _hydro_plant_width(capacity_mw)

func _draw_shore_hydro_dam() -> void:
    if _hydro_dam_ground == Vector2.INF or rep_pos.distance_to(_hydro_dam_ground) > 700.0:
        return
    var w := _hydro_dam_width(_v114_capacity_mw_for_site(_player_hq_center()))
    v165_hydro_dest = _draw_campus_plant("hydro_turbine", _hydro_dam_ground, w, _hydro_dam_ground.y)

func _v117_draw_energy_module(asset_id: String, pos: Vector2, capacity_mw: float, bus_pos: Vector2, compact: bool = false) -> void:
    if _campus_plant_texture(asset_id) == null:
        super._v117_draw_energy_module(asset_id, pos, capacity_mw, bus_pos, compact)
        return
    var profile := InfrastructureVisualCatalog.capacity_profile(capacity_mw)
    var footprint := Vector2i(profile.get("footprint", Vector2i(2, 2)))
    var side := clampf(66.0 + float(footprint.x) * 10.0, 80.0, 146.0) * (0.78 if compact else 1.0)
    var line_end := pos.move_toward(bus_pos, side * 0.34)
    draw_line(line_end, bus_pos, Color(0.27, 0.86, 0.93, 0.36), 3.0)
    draw_circle(bus_pos, 4.0, Color("45dff2"))
    _draw_campus_plant(asset_id, pos, clampf(side * 1.6, 128.0, 220.0), pos.y + side * 0.40)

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

func _owner_module_art_selected(item_id: String) -> bool:
    var choices: Dictionary = player.get("campus_module_art", {})
    return bool(choices.get(item_id, false)) and OwnerModuleArt.frame(item_id) != null

func _owner_module_art_actions(item_id: String, actions: Array, reopening: Callable) -> void:
    if OwnerModuleArt.frame(item_id) == null:
        return
    var uploaded := _owner_module_art_selected(item_id)
    dialog_text.text += "\nDesign: " + ("Original upload (fixed view)" if uploaded else "Directional (four views)")
    actions.append({"label":"FOUR-VIEW DESIGN" if uploaded else "ORIGINAL DESIGN",
        "call":Callable(self, "_toggle_owner_module_art").bind(item_id, reopening)})

func _toggle_owner_module_art(item_id: String, reopening: Callable) -> void:
    if infrastructure_inventory.deployed_quantity(item_id) == 0 or OwnerModuleArt.frame(item_id) == null:
        return
    var choices: Dictionary = player.get("campus_module_art", {})
    choices[item_id] = not _owner_module_art_selected(item_id)
    player["campus_module_art"] = choices
    queue_redraw()
    reopening.call()

func _rendered_module_frame(item_id: String, standard: Texture2D) -> Texture2D:
    if _owner_module_art_selected(item_id):
        return OwnerModuleArt.frame(item_id)
    return standard

func _rendered_module_destination(item_id: String, frame: Texture2D, standard: Rect2, foot: Rect2) -> Rect2:
    if _owner_module_art_selected(item_id):
        return OwnerModuleArt.destination(frame, standard, foot)
    return standard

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
        if not _owner_module_art_selected(DryCoolerArt.ITEM_ID):
            actions.append({"label":"TURN " + DryCoolerArt.FACINGS[(cooler_facing + 1) % 4], "call":Callable(self, "_turn_dry_cooler")})
        _owner_module_art_actions(DryCoolerArt.ITEM_ID, actions, Callable(self, "_open_dry_cooler"))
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
        if not _owner_module_art_selected(TransformerArt.ITEM_ID):
            actions.append({"label":"TURN " + TransformerArt.FACINGS[(kva_transformer_facing + 1) % 4], "call":Callable(self, "_turn_kva_transformer")})
        _owner_module_art_actions(TransformerArt.ITEM_ID, actions, Callable(self, "_open_kva_transformer"))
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
            if not _owner_module_art_selected(item_id):
                actions.append({"label":"TURN " + facings[(facing + 1) % 4], "call":Callable(self, "_turn_dedicated_power").bind(item_id)})
            if item_id == MethaneGeneratorArt.ITEM_ID:
                _owner_module_art_actions(item_id, actions, Callable(self, "_open_campus_power_item").bind(item_id))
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
    if asset_id == "hydro_turbine" and _hydro_dam_ground != Vector2.INF:
        # The dam stands on the lake shore; _draw_shore_hydro_dam() draws it.
        _v165_clear_legacy_energy_collision()
        return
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
    elif _campus_plant_texture(asset_id) != null:
        var base := _v114_sprite_size(capacity_mw, 300.0)
        _draw_campus_plant(asset_id, pos, _hydro_plant_width(capacity_mw), pos.y + base.y * 0.38)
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
    if _hydro_dam_ground != Vector2.INF:
        var dam_w := _hydro_dam_width(_v114_capacity_mw_for_site(_player_hq_center()))
        campus_exclusions.append(Rect2(_hydro_dam_ground - Vector2(dam_w * 0.5, dam_w * 0.8), Vector2(dam_w, dam_w * 0.8)).grow(10.0))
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
            # A tree trunk is scenery, not equipment: the pad clears it.
            if (not grid_nav.is_walkable(cell) and cell not in campus_tree_blocked_cells) or tile in [TILE_WATER, TILE_ROAD]:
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
        # Every pad needs open, reachable ground beside it so the owner can walk
        # up to the plant; without the old equipment yard filling the lawn,
        # the first free spot can otherwise hug the mining hall.
        var utility := item_id in [HydroLoopArt.ITEM_ID, SubstationArt.ITEM_ID, BackupArt.ITEM_ID, FuelTankArt.ITEM_ID, TransformerArt.ITEM_ID]
        if clear and _dedicated_equipment_approach(art.destination(base), base, campus_exclusions, [] if utility else PLANT_VIEW_OFFSETS) != Vector2.INF:
            _clear_campus_scenery(art.destination(base).grow(96.0))
            return base
    return Vector2.ZERO

# Grove trees and bushes are decoration laid down before any purchase. A new
# equipment pad clears them from its footprint and the ground around it, so the
# plant stays visible and reachable on foot.
func _clear_campus_scenery(area: Rect2) -> void:
    var kept: Array[Dictionary] = []
    for tree in campus_trees:
        var base: Vector2 = tree["base"]
        if area.has_point(base):
            var trunk: Vector2i = grid_nav.world_to_cell(base - Vector2(0.0, 6.0))
            if trunk in campus_tree_blocked_cells:
                campus_tree_blocked_cells.erase(trunk)
                grid_nav.set_blocked(trunk, false)
        else:
            kept.append(tree)
    campus_trees.assign(kept)
    var ground: Array[Dictionary] = []
    for item in campus_ground_scenery:
        if not area.has_point(Vector2(item["base"])):
            ground.append(item)
    campus_ground_scenery.assign(ground)
    queue_redraw()

func _hydro_loop_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(HydroLoopArt.destination(base), base, existing)

func _substation_approach(base: Vector2, existing: Array[Rect2]) -> Vector2:
    return _dedicated_equipment_approach(SubstationArt.destination(base), base, existing)

# Generation plants keep a standing spot within arm's reach, not just nearby.
const PLANT_VIEW_OFFSETS := [Vector2(75, 42), Vector2(-75, 42), Vector2(56, 68), Vector2(-56, 68), Vector2(0, 78), Vector2(112, 15), Vector2(-112, 15), Vector2(88, -32), Vector2(-88, -32)]

func _dedicated_equipment_approach(destination: Rect2, base: Vector2, existing: Array[Rect2], offsets: Array = []) -> Vector2:
    var bounds: Array[Rect2] = existing.duplicate()
    bounds.append(destination)
    for nearby in entities:
        if WorldScale.is_building_kind(nearby["kind"]):
            bounds.append(WorldScale.visual_rect(nearby["kind"], nearby["pos"]))
    if offsets.is_empty():
        offsets = [Vector2(105, 60), Vector2(-105, 60), Vector2(56, 105), Vector2(-56, 105), Vector2(0, 115), Vector2(135, 10), Vector2(-135, 10), Vector2(115, -45), Vector2(-115, -45), Vector2(155, 55), Vector2(-155, 55), Vector2(95, 125), Vector2(-95, 125), Vector2(142, -78), Vector2(-142, -78)]
    for offset in offsets:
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
    var frame := _rendered_module_frame(MethaneGeneratorArt.ITEM_ID, MethaneGeneratorArt.texture(methane_facing))
    if frame == null:
        return
    methane_rect = _rendered_module_destination(MethaneGeneratorArt.ITEM_ID, frame, MethaneGeneratorArt.destination(methane_pad), MethaneGeneratorArt.ground(methane_pad))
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
    var frame := _rendered_module_frame(DryCoolerArt.ITEM_ID, DryCoolerArt.texture(cooler_facing))
    if frame == null:
        return
    cooler_rect = _rendered_module_destination(DryCoolerArt.ITEM_ID, frame, DryCoolerArt.destination(cooler_pad), DryCoolerArt.ground(cooler_pad))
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
    var frame := _rendered_module_frame(TransformerArt.ITEM_ID, TransformerArt.texture(kva_transformer_facing))
    if frame == null:
        return
    kva_transformer_rect = _rendered_module_destination(TransformerArt.ITEM_ID, frame, TransformerArt.destination(kva_transformer_pad), TransformerArt.ground(kva_transformer_pad))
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
    _sync_shore_hydro_dam()
    _draw_hydro_river_bridges()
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
    _draw_shore_hydro_dam()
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
    if _campus_plant_texture(asset_id) != null:
        # Solid plant body above the front pad strip, which stays walkable.
        var base := _v114_sprite_size(capacity_mw, 300.0)
        var w := clampf(base.x * 1.7, 168.0, 260.0)
        var ground_y := pos.y + base.y * 0.38
        return Rect2(Vector2(pos.x - w * 0.44, ground_y - w * 0.42), Vector2(w * 0.88, w * 0.22))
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
        super._draw_tech_rep(pos, accent, scanner, true)
        return
    _v165_draw_npc_rep(pos, accent, scanner)

# Representatives without authored art are drawn as members of the supporting
# cast: the same chibi build as the player with their own skin, hair and outfit.
# Each one keeps a stable identity and turns to face the player nearby.
var npc_cast_current: Dictionary = {}
var npc_cast_assignment: Dictionary = {}

static func _cast_named(cast_name: String) -> int:
    for i in range(Palettes.NPC_CAST.size()):
        if String(Palettes.NPC_CAST[i]["name"]) == cast_name:
            return i
    return 0

# The fixed cast member for a named lead or partner role, or -1.
func _reserved_cast_index(entity: Dictionary) -> int:
    if JunoArt.matches(entity):
        return _cast_named(CAST_FOR_JUNO)
    if ImaniArt.matches(entity):
        return _cast_named(CAST_FOR_IMANI)
    if RookArt.matches(entity):
        return _cast_named(CAST_FOR_ROOK)
    if _is_utility_field_operator(entity):
        return _cast_named(CAST_FOR_OPERATOR)
    var role := _campus_role_for(entity)
    if role >= 0 and role < CAST_FOR_ROLE.size():
        return _cast_named(String(CAST_FOR_ROLE[role]))
    return -1

func _npc_cast_index(entity: Dictionary) -> int:
    if npc_cast_assignment.is_empty():
        var reserved := {}
        for raw in entities:
            var r := _reserved_cast_index(raw)
            if r >= 0:
                reserved[r] = true
        var free: Array[int] = []
        for i in range(CharacterVariants.cast_size()):
            if not reserved.has(i):
                free.append(i)
        if free.is_empty():
            free.append(0)
        var next := 0
        for raw in entities:
            var e: Dictionary = raw
            var kind := String(e.get("kind", ""))
            if kind != "partner_rep" and kind != "rival_rep":
                continue
            var fixed := _reserved_cast_index(e)
            npc_cast_assignment[String(e.get("name", ""))] = fixed if fixed >= 0 else free[next % free.size()]
            if fixed < 0:
                next += 1
    var key := String(entity.get("name", ""))
    if not npc_cast_assignment.has(key):
        npc_cast_assignment[key] = absi(key.hash()) % CharacterVariants.cast_size()
    return int(npc_cast_assignment[key])

# Draws a walking campus person from the cast atlas and returns the drawn
# cell as (pose, facing row): pose 0 is idle, 1..4 the walk cycle.
func _draw_cast_walker(entity: Dictionary, person: int, motion: CampusNpcMotion) -> Vector2i:
    var anchor: Vector2 = entity["pos"]
    var facing := motion.draw_facing
    var pose := 1 + posmod(motion.walk_pose(), 4) if motion.walking else 0
    var tex := CharacterVariants.cast_texture()
    var foot := VisualStack.snap_to_pixel(anchor + Vector2(0.0, 43.0) + motion.offset)
    draw_ellipse_shadow(foot + Vector2(0.0, 1.0), 22.0, 6.5)
    if tex != null:
        var source := CharacterVariants.cast_region(person, facing, pose)
        var scale_value := 0.94
        draw_texture_rect_region(tex, Rect2(foot - Vector2(Palettes.CAST_FOOT) * scale_value, source.size * scale_value), source)
    _draw_neon_character_name(anchor, String(entity["name"]))
    set_meta("hashrace_npc_cast_drawn", true)
    return Vector2i(pose, maxi(0, CAST_DIRECTIONS.find(facing)))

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
    var scale_value := 0.94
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

# The generated equipment-yard props (and their inspect/fault/repair layer) were
# removed. Saves from before that can still hold an open fault that nothing in
# the world can repair any more, so drop those fields once the player exists.
const STALE_EQUIPMENT_FAULT_KEYS := [
    "equipment_uptime_penalty", "equipment_fault_key", "equipment_fault_repair_cost",
    "equipment_fault_severity",
]

func _clear_stale_equipment_faults() -> void:
    if player.is_empty() or not player.has("equipment_uptime_penalty"):
        return
    for key in STALE_EQUIPMENT_FAULT_KEYS:
        player.erase(key)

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
        "clean_equipment_uptime": not player.has("equipment_uptime_penalty"),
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
    _clear_stale_equipment_faults()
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
    if JunoArt.matches(entity):
        juno_frame_drawn = _draw_cast_walker(entity, _npc_cast_index(entity), juno_motion)
        return
    if ImaniArt.matches(entity):
        imani_frame_drawn = _draw_cast_walker(entity, _npc_cast_index(entity), imani_motion)
        return
    if RookArt.matches(entity):
        rook_frame_drawn = _draw_cast_walker(entity, _npc_cast_index(entity), rook_motion)
        return
    var role := _campus_role_for(entity)
    if campus_role_motion.has(role):
        var motion: CampusNpcMotion = campus_role_motion[role]
        _draw_cast_walker(entity, _npc_cast_index(entity), motion)
        campus_roles_drawn[role] = motion.draw_facing
        return
    if _is_utility_field_operator(entity):
        field_operator_frame_drawn = _draw_cast_walker(entity, _npc_cast_index(entity), field_operator_motion)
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

# Cast cell for the operator: (pose, facing row); pose 0 idle, 1..4 walking.
func _field_operator_frame(motion: CampusNpcMotion) -> Vector2i:
    var pose := 1 + posmod(motion.walk_pose(), 4) if motion.walking else 0
    return Vector2i(pose, maxi(0, CAST_DIRECTIONS.find(motion.draw_facing)))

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
