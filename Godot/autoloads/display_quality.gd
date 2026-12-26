extends Node

# Display quality. The project renders at the window's own resolution
# (project.godot: canvas_items stretch), up to 4K and 8K. This autoload gives
# every sprite the HD filter, opens the game maximized and handles fullscreen
# (F11 or Alt+Enter), remembering the choice.

const HD_SPRITE := preload("res://shaders/hd_sprite.gdshader")
const SETTINGS_PATH := "user://display.cfg"

var sprite_material: ShaderMaterial

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    sprite_material = ShaderMaterial.new()
    sprite_material.shader = HD_SPRITE
    get_tree().node_added.connect(_on_node_added)
    _filter_tree(get_tree().root)
    if _is_player_launch():
        _open_window()

func _filter_tree(node: Node) -> void:
    _on_node_added(node)
    for child in node.get_children():
        _filter_tree(child)

## Anything that brings its own material (terrain, glows, palette swaps) keeps it.
func _on_node_added(node: Node) -> void:
    # Plain Controls with a script draw their own pictures (character preview,
    # shop cards, maps); labels and buttons are left to the font renderer.
    if node is Node2D or node is TextureRect or (node.get_class() == "Control" and node.get_script() != null):
        var item := node as CanvasItem
        if item.material == null and not item.use_parent_material:
            item.material = sprite_material

## Proof and test runs pass --script, --resolution or user arguments; those
## keep the window size they asked for.
func _is_player_launch() -> bool:
    if DisplayServer.get_name() == "headless" or OS.has_feature("editor"):
        return false
    return OS.get_cmdline_args().is_empty() and OS.get_cmdline_user_args().is_empty()

func _open_window() -> void:
    var config := ConfigFile.new()
    var fullscreen := config.load(SETTINGS_PATH) == OK and bool(config.get_value("display", "fullscreen", false))
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED)

func is_fullscreen() -> bool:
    return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func toggle_fullscreen() -> void:
    var on := not is_fullscreen()
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_MAXIMIZED)
    var config := ConfigFile.new()
    config.set_value("display", "fullscreen", on)
    config.save(SETTINGS_PATH)

func _input(event: InputEvent) -> void:
    var key := event as InputEventKey
    if key == null or not key.pressed or key.echo:
        return
    if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
        toggle_fullscreen()
        get_viewport().set_input_as_handled()
