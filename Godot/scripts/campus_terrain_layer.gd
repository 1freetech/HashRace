extends Node2D
class_name HashRaceCampusTerrainLayer

# Full-map terrain renderer for the live campaign. It draws behind the world
# canvas (show_behind_parent) with one shader pass driven by the same logical
# tile map that navigation uses, so the visuals and walkability never diverge.
const TERRAIN_SHADER := preload("res://shaders/campus_terrain.gdshader")
const OUTSIDE_MARGIN := 1400.0

var tile_size := 48.0
var columns := 0
var rows := 0
var tile_texture: ImageTexture

func setup(cells: Dictionary, column_count: int, row_count: int, size_px: float) -> void:
	columns = column_count
	rows = row_count
	tile_size = size_px
	show_behind_parent = true
	z_as_relative = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var image := Image.create(columns, rows, false, Image.FORMAT_R8)
	for y in range(rows):
		for x in range(columns):
			var id := int(cells.get(Vector2i(x, y), 0))
			image.set_pixel(x, y, Color(float(id) / 255.0, 0.0, 0.0))
	tile_texture = ImageTexture.create_from_image(image)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = TERRAIN_SHADER
	shader_material.set_shader_parameter("tile_map", tile_texture)
	shader_material.set_shader_parameter("map_cells", Vector2(columns, rows))
	shader_material.set_shader_parameter("tile_size", tile_size)
	material = shader_material
	queue_redraw()

func ready_for_render() -> bool:
	return tile_texture != null and material != null and columns > 0 and rows > 0

func _draw() -> void:
	if not ready_for_render():
		return
	var world := Vector2(columns, rows) * tile_size
	draw_rect(Rect2(Vector2(-OUTSIDE_MARGIN, -OUTSIDE_MARGIN), world + Vector2.ONE * OUTSIDE_MARGIN * 2.0), Color.WHITE, true)
