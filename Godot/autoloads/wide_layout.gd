extends Node

# Widescreen layout. The screens are laid out on a 1440 x 900 canvas. On a
# window wider than that shape the canvas grows sideways instead of leaving
# bars, the map fills the extra room, and every panel on a CanvasLayer is moved
# from its place on the 1440 canvas: pieces at the left edge stay left, pieces
# at the right edge follow the right edge, and the rest stays centred.
#
# Panels move with Control.offset_transform_position, which carries clicks with
# it and leaves `position` alone, so game code keeps working in 1440 x 900.
#
# set_meta("wide_layout", ...) on a control, or on its layer, overrides the
# rule: "left", "center", "right", "stretch" (grows with the screen) or "free"
# (places itself).

signal changed

const BASE := Vector2(1440.0, 900.0)
const META := &"wide_layout"

var tracked: Array[Control] = []
var _was_extra := 0.0
var _dirty := false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().node_added.connect(_on_node_added)
    get_tree().root.size_changed.connect(_on_window_resized)
    _on_window_resized()

## Canvas units beyond 1440. 0 on 16:10 and on narrower windows, which keep
## bars above and below.
func extra() -> float:
    var root := get_tree().root
    if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT:
        return 0.0
    return maxf(0.0, root.get_visible_rect().size.x - BASE.x)

func _on_window_resized() -> void:
    var root := get_tree().root
    var wide := float(root.size.x) * BASE.y > float(root.size.y) * BASE.x + BASE.y
    var aspect := Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT if wide else Window.CONTENT_SCALE_ASPECT_KEEP
    if root.content_scale_aspect != aspect:
        root.content_scale_aspect = aspect
    if not is_equal_approx(extra(), _was_extra):
        _was_extra = extra()
        _place_all()
        changed.emit()

func _on_node_added(node: Node) -> void:
    if node is Control and node.get_parent() is CanvasLayer:
        track(node as Control)

## Also for panels that sit on a full-screen Control instead of a layer.
func track(control: Control, dock: String = "") -> void:
    if dock != "":
        control.set_meta(META, dock)
    if tracked.has(control):
        return
    tracked.append(control)
    control.item_rect_changed.connect(_queue)
    control.tree_exiting.connect(_forget.bind(control))
    _queue()

func _forget(control: Control) -> void:
    tracked.erase(control)
    if control.item_rect_changed.is_connected(_queue):
        control.item_rect_changed.disconnect(_queue)
    var gone := _forget.bind(control)
    if control.tree_exiting.is_connected(gone):
        control.tree_exiting.disconnect(gone)

## Panels get their place and size after they are added, so look at them once
## the frame's code has run.
func _queue() -> void:
    if _dirty:
        return
    _dirty = true
    _place_all.call_deferred()

func _place_all() -> void:
    for control in tracked:
        _place(control)
    _dirty = false

func dock_of(control: Control) -> String:
    if control.has_meta(META):
        return String(control.get_meta(META))
    # Anchored to the screen already.
    if control.anchor_left != 0.0 or control.anchor_right != 0.0:
        return "free"
    var layer := control.get_parent()
    if layer != null and layer.has_meta(META):
        return String(layer.get_meta(META))
    var left := control.position.x
    var width := control.size.x
    if left <= 0.0 and width >= BASE.x:
        return "stretch"
    if left >= 1000.0 or (left >= 700.0 and left + width >= 1360.0):
        return "right"
    if left <= 60.0 and width <= 700.0:
        return "left"
    return "center"

func _place(control: Control) -> void:
    var room := extra()
    var shift := 0.0
    match dock_of(control):
        "right":
            shift = room
        "center":
            shift = roundf(room * 0.5)
        "stretch":
            if not control.has_meta(&"wide_base_width"):
                control.set_meta(&"wide_base_width", control.size.x)
            var width := float(control.get_meta(&"wide_base_width")) + room
            if not is_equal_approx(control.size.x, width):
                control.size.x = width
    if shift == 0.0 and not control.offset_transform_enabled:
        return
    control.offset_transform_enabled = shift != 0.0
    control.offset_transform_visual_only = false
    control.offset_transform_position = Vector2(shift, 0.0)
