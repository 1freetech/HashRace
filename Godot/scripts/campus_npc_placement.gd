extends RefCounted
## Only relocate unreachable seeded NPC anchors, never their owning buildings.

const FOOT_OFFSET := Vector2(0, 43)
const CELL_RADIUS := 6
const SEPARATION := 72.0
const WorldScale := preload("res://scripts/world_scale_rules.gd")

static func settle(world) -> Dictionary:
    var moves := {}
    var origin: Vector2 = world.rep_pos
    for idx in range(world.entities.size()):
        var entity: Dictionary = world.entities[idx]
        var kind := String(entity.get("kind", ""))
        if kind not in ["partner_rep", "rival_rep"]:
            continue
        var base: Vector2 = entity["pos"]
        if on_land(world, base) and not world.grid_nav.find_path(origin, base).is_empty():
            continue
        var replacement := _nearby_position(world, idx, base, origin)
        if replacement == Vector2.INF:
            continue
        entity["npc_visual_seed_anchor"] = base
        entity["pos"] = replacement
        world.entities[idx] = entity
        moves[idx] = base
    return moves

static func on_land(world, anchor: Vector2) -> bool:
    var contact := anchor + FOOT_OFFSET
    if not Rect2(Vector2(30, 45), world.WORLD_SIZE - Vector2(60, 65)).has_point(contact):
        return false
    for point in [anchor, contact, contact - Vector2(12, 0), contact + Vector2(12, 0)]:
        var tile := int(world.art_cells.get(world._world_to_art_cell(point), world.TILE_WATER))
        if tile == world.TILE_WATER or not world.grid_nav.world_is_walkable(point):
            return false
    return true

static func _nearby_position(world, idx: int, base: Vector2, origin: Vector2) -> Vector2:
    var start: Vector2i = world.grid_nav.world_to_cell(base)
    var best_score := INF
    var best := Vector2.INF
    var campus: Vector2 = world._energy_campus_origin()
    var installed_equipment: Array[Rect2] = [
        Rect2(campus + Vector2(-380, -325), Vector2(286, 237)),
        Rect2(campus + Vector2(5, -326), Vector2(300, 235)),
        Rect2(campus + Vector2(110, 107), Vector2(195, 171)),
        Rect2(campus + Vector2(-300, 115), Vector2(190, 166)),
    ]
    for dy in range(-CELL_RADIUS, CELL_RADIUS + 1):
        for dx in range(-CELL_RADIUS, CELL_RADIUS + 1):
            var cell := start + Vector2i(dx, dy)
            if not world.grid_nav.is_walkable(cell):
                continue
            var foot: Vector2 = world.grid_nav.cell_to_world(cell) + Vector2(0, 10)
            var pos := foot - FOOT_OFFSET
            var score := pos.distance_squared_to(base) + absf(pos.x - base.x) * 22.0
            if score >= best_score or not on_land(world, pos) or not _clear_of_targets(world, idx, pos, installed_equipment):
                continue
            if world.grid_nav.find_path(origin, pos).is_empty():
                continue
            best = pos
            best_score = score
    return best

static func _clear_of_targets(world, idx: int, pos: Vector2, equipment: Array[Rect2]) -> bool:
    var silhouette := Rect2(pos + Vector2(-28, -43), Vector2(56, 87))
    for equipment_rect in equipment:
        if silhouette.intersects(equipment_rect):
            return false
    for other in range(world.entities.size()):
        if other == idx:
            continue
        if pos.distance_to(world._entity_interaction_point(other)) < SEPARATION:
            return false
        var target: Dictionary = world.entities[other]
        var kind := String(target["kind"])
        if WorldScale.is_building_kind(kind) and silhouette.intersects(WorldScale.visual_rect(kind, target["pos"]).grow(6.0)):
            return false
    return true
