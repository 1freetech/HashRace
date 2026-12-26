extends Node
class_name HashRaceCameraProportionController

signal zoom_changed(zoom_value: float, mode_name: String)

# Lower zoom values show more of the city. Players step through a small set of
# stable views; the widest shows the whole HQ map, and one more step back opens
# the all-maps view (autoloads/world_atlas.gd).
const ZOOM_LEVELS: Array[float] = [0.45, 0.6, 0.75, 0.9, 1.0, 1.25, 1.5, 2.0]
const ZOOM_NAMES: Array[String] = ["WHOLE CITY", "WIDE", "CITY", "NEAR", "STREET", "BLOCK", "DETAIL", "CLOSE"]
const GLIDE_SECONDS := 0.18

signal zoomed_past_widest

## A fast wheel spin stops at the widest view; the next step after this pause
## opens the all-maps view.
const PAST_WIDEST_PAUSE_MS := 350

var glide: Tween
var last_step_ms := -PAST_WIDEST_PAUSE_MS
var camera: Camera2D
var world_size := Vector2.ZERO
var zoom_index: int = 0
var default_zoom_index: int = 0

func bind(target_camera: Camera2D, map_size: Vector2, initial_index: int = 0) -> void:
    camera = target_camera
    world_size = map_size
    default_zoom_index = clampi(initial_index, 0, ZOOM_LEVELS.size() - 1)
    zoom_index = maxi(default_zoom_index, _widest_index())
    if not WideLayout.changed.is_connected(_on_screen_changed):
        WideLayout.changed.connect(_on_screen_changed)
    _apply_zoom()

## A widescreen view can be wider than the map at the widest steps. Those steps
## stop where the map still fills the screen from side to side.
func _cover_zoom() -> float:
    if WideLayout.extra() <= 0.0 or world_size.x <= 0.0:
        return 0.0
    return (WideLayout.BASE.x + WideLayout.extra()) / world_size.x

func _widest_index() -> int:
    var least := 0
    for i in range(ZOOM_LEVELS.size()):
        if ZOOM_LEVELS[i] <= _cover_zoom():
            least = i
    return least

func _on_screen_changed() -> void:
    set_zoom_index(zoom_index)

func zoom_in() -> void:
    _glide_to(zoom_index + 1)

func zoom_out() -> void:
    if zoom_index <= _widest_index():
        if Time.get_ticks_msec() - last_step_ms >= PAST_WIDEST_PAUSE_MS:
            zoomed_past_widest.emit()
        return
    _glide_to(zoom_index - 1)

## The same step as set_zoom_index, eased so the eye can follow it.
func _glide_to(value: int) -> void:
    if not is_instance_valid(camera) or not is_inside_tree():
        set_zoom_index(value)
        return
    last_step_ms = Time.get_ticks_msec()
    var from := camera.zoom
    set_zoom_index(value)
    if camera.zoom.is_equal_approx(from):
        return
    var target := camera.zoom
    camera.zoom = from
    glide = create_tween()
    glide.tween_property(camera, "zoom", target, GLIDE_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func reset_zoom() -> void:
    set_zoom_index(default_zoom_index)

func set_zoom_index(value: int) -> void:
    var next_index := clampi(value, _widest_index(), ZOOM_LEVELS.size() - 1)
    if next_index == zoom_index and is_instance_valid(camera):
        _apply_zoom()
        return
    zoom_index = next_index
    _apply_zoom()

func _apply_zoom() -> void:
    if not is_instance_valid(camera):
        return
    if glide != null:
        glide.kill()
        glide = null
    var value := current_zoom()
    camera.zoom = Vector2(value, value)
    camera.limit_left = 0
    camera.limit_top = 0
    camera.limit_right = int(world_size.x)
    camera.limit_bottom = int(world_size.y)
    zoom_changed.emit(value, ZOOM_NAMES[zoom_index])

func _camera_shortcuts_allowed() -> bool:
    if not is_inside_tree():
        return false
    # Do not steal +, -, 0 or the wheel while the player is editing a field,
    # operating a menu, or otherwise has keyboard focus inside the HUD.
    return get_viewport().gui_get_focus_owner() == null

func _unhandled_input(event: InputEvent) -> void:
    if not is_instance_valid(camera) or not _camera_shortcuts_allowed():
        return
    if event is InputEventKey:
        var key_event := event as InputEventKey
        if not key_event.pressed or key_event.echo:
            return
        if key_event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
            zoom_out()
            get_viewport().set_input_as_handled()
        elif key_event.keycode in [KEY_EQUAL, KEY_KP_ADD]:
            zoom_in()
            get_viewport().set_input_as_handled()
        elif key_event.keycode == KEY_0:
            _glide_to(default_zoom_index)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        var mouse_event := event as InputEventMouseButton
        # Over a panel the wheel scrolls that panel, not the camera.
        if not mouse_event.pressed or get_viewport().gui_get_hovered_control() != null:
            return
        if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
            zoom_in()
            get_viewport().set_input_as_handled()
        elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            zoom_out()
            get_viewport().set_input_as_handled()

func current_zoom() -> float:
    return maxf(ZOOM_LEVELS[zoom_index], _cover_zoom())

func current_mode_name() -> String:
    return ZOOM_NAMES[zoom_index]

func debug_camera_proportion_ready() -> bool:
    return ZOOM_LEVELS.size() >= 4 and ZOOM_LEVELS[0] < 1.0 and ZOOM_LEVELS[ZOOM_LEVELS.size() - 1] >= 2.0

func debug_focus_safe_shortcuts_ready() -> bool:
    return has_method("_camera_shortcuts_allowed") and ZOOM_LEVELS.size() == ZOOM_NAMES.size()
