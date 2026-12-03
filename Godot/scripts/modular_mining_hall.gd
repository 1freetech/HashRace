extends RefCounted

const ITEM_ID := "modular_dc"
const BASE_MACHINE_SLOTS := 1200
const SLOTS_PER_EXPANSION_ACRE := 400
const ATLAS_PATH := "res://art/buildings/modular_mining_hall_atlas.png"
static var _atlas: Texture2D

static func atlas() -> Texture2D:
    if _atlas == null and ResourceLoader.exists(ATLAS_PATH):
        _atlas = load(ATLAS_PATH) as Texture2D
    return _atlas
const FRAME_SIZE := Vector2(295.0, 250.0)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]

static func machine_slots(company: Dictionary) -> int:
    # Land expansion remains a path to GW-scale growth. The Hall adds space
    # immediately, independent of later land/company acquisitions.
    var additional_acres := maxi(0, floori(float(company.get("acres", 0.75)) - 1.0))
    return BASE_MACHINE_SLOTS + additional_acres * SLOTS_PER_EXPANSION_ACRE + int(company.get("machine_capacity", 0))

static func frame(index: int) -> Rect2:
    var safe := clampi(index, 0, FACINGS.size() - 1)
    return Rect2(Vector2(safe % 2, safe >> 1) * FRAME_SIZE, FRAME_SIZE)

static func destination(center: Vector2, container_size: Vector2) -> Rect2:
    # Reuse the C-01 pad/collision. Extra visible height rises above that pad
    # rather than pushing into the road or changing the navigable footprint.
    var width := container_size.x
    var height := width * FRAME_SIZE.y / FRAME_SIZE.x
    return Rect2(Vector2(center.x - width * 0.5, center.y + container_size.y * 0.45 - height), Vector2(width, height))
