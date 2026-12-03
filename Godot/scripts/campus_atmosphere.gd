extends CanvasLayer
class_name HashRaceCampusAtmosphere

# Screen-space vignette between the world and the HUD. It lives on canvas
# layer 1 and is moved to the front of the world's children so any HUD layer
# that shares layer 1 (and every higher HUD layer) still draws above it.
const ATMOSPHERE_SHADER := preload("res://shaders/campus_atmosphere.gdshader")

func setup(_camera: Camera2D = null) -> void:
	layer = 1
	var rect := ColorRect.new()
	rect.name = "Vignette"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = Color.WHITE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = ATMOSPHERE_SHADER
	rect.material = shader_material
	add_child(rect)
