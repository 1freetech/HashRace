extends Node2D

# The grounds of HQ City's buildings: forecourts, hedges, flower beds, parked
# cars, machine yards. They fill the land around each building that nobody can
# walk on, so the city has real properties instead of houses on an empty lawn.
# Painted by tools/generate_city_grounds.py; one picture a building, drawn
# between the grass and the buildings. This node only draws: it changes no
# collision.

const Data = preload("res://scripts/city_grounds_data.gd")
const DAY: Texture2D = preload("res://art/terrain/city_grounds.png")
const NIGHT: Texture2D = preload("res://art/terrain/city_grounds_night.png")

## For each plot its land in the world, then its parts by day and its lamps,
## each part as [where in the world, where on the sheet].
var _plots: Array = []
var _lamps := Color(1.0, 1.0, 1.0, 0.0)

## entities: the world's list of buildings and people.
func setup(entities: Array) -> void:
    name = "CityGrounds"
    show_behind_parent = true
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _plots.clear()
    for raw in entities:
        var key := plot_of(raw)
        if key == "":
            continue
        var land := land_of(raw)
        _plots.append([land, _parts(Data.DAY_PARTS[key], key, land), _parts(Data.NIGHT_PARTS[key], key, land)])
    queue_redraw()

static func _parts(numbers: Array, key: String, land: Rect2) -> Array:
    var corner := Vector2(float(Data.PLOTS[key][1]), float(Data.PLOTS[key][2]))
    var out := []
    for i in range(0, numbers.size(), 4):
        var at := Vector2(float(numbers[i]), float(numbers[i + 1]))
        var size := Vector2(float(numbers[i + 2]), float(numbers[i + 3]))
        out.append([Rect2(land.position + at * Data.SCALE, size * Data.SCALE), Rect2(corner + at, size)])
    return out

static func plot_of(entity: Dictionary) -> String:
    var kind := String(entity.get("kind", ""))
    match kind:
        "rival":
            kind += str(posmod(int(entity.get("rival_idx", 0)), 9))
        "partner":
            kind += str(posmod(int(entity.get("partner_idx", 0)), 9))
    return kind if Data.PLOTS.has(kind) else ""

## The land of a building, in world pixels.
static func land_of(entity: Dictionary) -> Rect2:
    var area: Rect2 = Data.AREA[Data.PLOTS[plot_of(entity)][0]]
    return Rect2(area.position + Vector2(entity.get("pos", Vector2.ZERO)), area.size)

## How the lamps shine: the world's night_bright() white, clear by day.
func set_lamps(color: Color) -> void:
    if color != _lamps:
        _lamps = color
        queue_redraw()

func _draw() -> void:
    for plot in _plots:
        for part in plot[1]:
            draw_texture_rect_region(DAY, part[0], part[1])
    if _lamps.a > 0.01:
        for plot in _plots:
            for part in plot[2]:
                draw_texture_rect_region(NIGHT, part[0], part[1], _lamps)
