extends CanvasLayer

# The all-maps view: every region on one 7 x 3 board (the Westlands are the
# three columns west, Neon Bay the middle column, then the old 3 x 3 map), from real pictures of
# the maps. It opens when the camera steps back past its widest view, or from
# ALL under the minimap. Zoom between one region, a 2 x 2 block and the whole
# game map; drag or WASD to pan; click a region to travel there.
#
# Regions are separate scenes, so each one is built off-screen once, frozen,
# drawn into a picture and freed. The game is paused while the view is open.

const REGION_SCENE := "res://scenes/region.tscn"
const HQ_SIZE := Vector2(3300.0, 2000.0)
## Board units per region. 1.6 : 1, the same shape as the 1440 x 900 view.
const CELL := Vector2(1600.0, 1000.0)
const GAP := 40.0
const PICTURE_WIDTH := 1920.0
## How many regions fit across the view at each step: one, a 2 x 2 block,
## the whole 7 x 3 board.
const SPANS: Array[float] = [1.1, 2.06, 7.2]
## The title strip; the maps are centred in the space under it.
const HEADER := 62.0
const REFRESH_MS := 120000

## Loaded when the game starts, not preloaded: autoloads compile before a fresh
## checkout has imported the art these scripts refer to.
var Catalog: GDScript
var board: Control
var pictures: Dictionary = {}
var taken_at: Dictionary = {}
var step := 1
var span := 2.06
var center := Vector2.ZERO
var center_goal := Vector2.ZERO
var current_region := "center"
var scene: Node
var scene_mode := Node.PROCESS_MODE_INHERIT
var dragging := false
var drag_distance := 0.0
var filling := false
var run_id := 0

func _ready() -> void:
    Catalog = load("res://scripts/region_catalog.gd")
    layer = 3000
    process_mode = Node.PROCESS_MODE_ALWAYS
    visible = false
    board = Control.new()
    board.name = "Board"
    board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    board.mouse_filter = Control.MOUSE_FILTER_STOP
    board.clip_contents = true
    board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    board.draw.connect(_draw_board)
    board.gui_input.connect(_on_board_input)
    add_child(board)
    _tool("-", 1192.0, 44.0, "Zoom out", func() -> void: set_step(step + 1))
    _tool("+", 1242.0, 44.0, "Zoom in", func() -> void: set_step(step - 1))
    _tool("CLOSE", 1296.0, 120.0, "Back to the game (Esc)", close)

func _tool(text: String, x: float, width: float, tip: String, action: Callable) -> void:
    var b := Button.new()
    b.text = text
    b.tooltip_text = tip
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 16)
    b.position = Vector2(x, 14.0)
    b.size = Vector2(width, 34.0)
    b.pressed.connect(action)
    board.add_child(b)
    WideLayout.track(b, "right")

func _cell_center(id: String) -> Vector2:
    return (Vector2(Catalog.GRID_CELL[id]) + Vector2(0.5, 0.5)) * (CELL + Vector2.ONE * GAP)

func _board_size() -> Vector2:
    return (CELL + Vector2.ONE * GAP) * Vector2(float(Catalog.GRID_COLS), float(Catalog.GRID_ROWS))

func _company() -> Node:
    if not is_instance_valid(scene):
        return null
    return scene if current_region == "center" else scene.get("world") as Node

func can_open() -> bool:
    var tree := get_tree()
    if visible or SceneManager.is_transitioning() or tree.current_scene == null:
        return false
    var now := tree.current_scene
    if now.scene_file_path == REGION_SCENE:
        return now.get("world") != null
    return now.has_method("rgn_can_travel") and bool(now.call("rgn_can_travel"))

func open() -> void:
    if not can_open():
        return
    scene = get_tree().current_scene
    current_region = String(scene.get("region_id")) if scene.scene_file_path == REGION_SCENE else "center"
    step = 1
    span = SPANS[0]
    center = _cell_center(current_region)
    center_goal = _clamped(center, SPANS[step])
    dragging = false
    visible = true
    run_id += 1
    var run := run_id
    if current_region == "center":
        await _picture_hq(scene)
        if run != run_id or not visible:
            return
    scene_mode = scene.process_mode
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    _fill(run)

func close() -> void:
    if not visible:
        return
    visible = false
    run_id += 1
    if is_instance_valid(scene) and scene.process_mode == Node.PROCESS_MODE_DISABLED:
        scene.process_mode = scene_mode
    scene = null

func set_step(value: int) -> void:
    if value < 0:
        close()
        return
    step = mini(value, SPANS.size() - 1)
    center_goal = _clamped(center_goal, SPANS[step])

func _clamped(point: Vector2, across: float) -> Vector2:
    var half := (CELL + Vector2.ONE * GAP) * across * 0.5
    # A widescreen sees further to the sides.
    half.x *= maxf(1.0, board.size.x / (board.size.y * 1.6))
    var full := _board_size()
    var out := full * 0.5
    for axis in range(2):
        if half[axis] * 2.0 < full[axis]:
            out[axis] = clampf(point[axis], half[axis] - GAP, full[axis] - half[axis] + GAP)
    return out

func _travel(id: String) -> void:
    var from := scene
    close()
    if id == current_region or not is_instance_valid(from):
        return
    from.call("rgn_travel_to" if current_region == "center" else "travel_to", id)

# ---------------------------------------------------------------------------
# Pictures
# ---------------------------------------------------------------------------

func _store(id: String, view: SubViewport) -> void:
    if DisplayServer.get_name() == "headless":
        return
    var image := view.get_texture().get_image()
    if image == null or image.is_empty():
        return
    image.generate_mipmaps()
    pictures[id] = ImageTexture.create_from_image(image)
    taken_at[id] = Time.get_ticks_msec()

func _new_view(map: Vector2) -> SubViewport:
    var view := SubViewport.new()
    view.size = Vector2i((map * (PICTURE_WIDTH / map.x)).round())
    view.gui_disable_input = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
    return view

## Nothing is ever drawn headless, so there is no frame to wait for.
func _drawn() -> void:
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw

func _frames(count: int) -> void:
    for i in range(count):
        await get_tree().process_frame

## HQ City keeps its picture from when you last left it.
func before_leaving(leaving: Node) -> void:
    if DisplayServer.get_name() == "headless" or not leaving.has_method("rgn_can_travel"):
        return
    await _picture_hq(leaving)

## The live HQ scene, seen by a second camera. HQ only draws what its own
## camera can see, so that camera steps back to the whole map meanwhile.
func _picture_hq(world: Node) -> void:
    var main := world.get("camera") as Camera2D
    if main == null or DisplayServer.get_name() == "headless":
        return
    var was := main.zoom
    var view := _new_view(HQ_SIZE)
    view.world_2d = get_viewport().find_world_2d()
    var eye := Camera2D.new()
    eye.position = HQ_SIZE * 0.5
    eye.zoom = Vector2.ONE * (PICTURE_WIDTH / HQ_SIZE.x)
    view.add_child(eye)
    add_child(view)
    eye.make_current()
    main.zoom = Vector2.ONE * 0.4
    (world as Node2D).queue_redraw()
    await _frames(3)
    await _drawn()
    _store("center", view)
    view.queue_free()
    if is_instance_valid(main):
        # Not the zoom read above: the camera may have been mid-glide.
        var controller: Node = world.get("camera_proportion_controller")
        main.zoom = Vector2.ONE * float(controller.call("current_zoom")) if is_instance_valid(controller) else was

func _picture_region(id: String, world: Node) -> void:
    var tree := get_tree()
    var map: Vector2 = Catalog.map_size(id)
    var view := _new_view(map)
    add_child(view)
    # region_map.gd reads its region and company from these; put them back after.
    var kept := {}
    for key in ["hashrace_region_id", "hashrace_region_world", "hashrace_region_from"]:
        if tree.has_meta(key):
            kept[key] = tree.get_meta(key)
            tree.remove_meta(key)
    tree.set_meta("hashrace_region_id", id)
    tree.set_meta("hashrace_region_world", world)
    var region := (load(REGION_SCENE) as PackedScene).instantiate() as Node2D
    region.process_mode = Node.PROCESS_MODE_DISABLED
    region.set("picture_only", true)
    view.add_child(region)
    for key in ["hashrace_region_id", "hashrace_region_world"]:
        tree.remove_meta(key)
    for key in kept:
        tree.set_meta(key, kept[key])
    for child in region.get_children():
        if child is CanvasLayer:
            (child as CanvasLayer).visible = false
    # The board marks where you are; keep the walking figure out of the picture.
    region.set("rep_pos", Vector2(-4000.0, -4000.0))
    var eye := region.get("camera") as Camera2D
    eye.limit_enabled = false
    eye.position = map * 0.5
    eye.zoom = Vector2.ONE * (PICTURE_WIDTH / map.x)
    eye.reset_smoothing()
    eye.force_update_scroll()
    region.queue_redraw()
    await _frames(2)
    await _drawn()
    _store(id, view)
    view.queue_free()

## Fills in missing and old pictures, nearest regions first, one at a time.
func _fill(run: int) -> void:
    if filling or DisplayServer.get_name() == "headless":
        return
    filling = true
    var ids: Array = Catalog.GRID_CELL.keys()
    ids.erase("center")
    var here := _cell_center(current_region)
    ids.sort_custom(func(a: String, b: String) -> bool: return _cell_center(a).distance_to(here) < _cell_center(b).distance_to(here))
    for id: String in ids:
        if run != run_id:
            break
        if id != current_region and pictures.has(id) and Time.get_ticks_msec() - int(taken_at[id]) < REFRESH_MS:
            continue
        var world := _company()
        if world == null:
            break
        await _picture_region(id, world)
    filling = false
    if visible and run != run_id:
        _fill(run_id)

# ---------------------------------------------------------------------------
# Drawing and input
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
    if not visible:
        return
    var pan := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if pan != Vector2.ZERO:
        center_goal = _clamped(center_goal + pan * CELL.x * SPANS[step] * 0.6 * delta, SPANS[step])
    var ease_by := 1.0 - exp(-12.0 * delta)
    span = lerpf(span, SPANS[step], ease_by)
    center = center.lerp(center_goal, ease_by)
    board.queue_redraw()

func _scale() -> float:
    return minf(board.size.x, board.size.y * 1.6) / ((CELL.x + GAP) * span)

func _cell_rect(id: String) -> Rect2:
    var s := _scale()
    return Rect2((_cell_center(id) - CELL * 0.5 - center) * s + Vector2(board.size.x, board.size.y + HEADER) * 0.5, CELL * s)

func _region_at(point: Vector2) -> String:
    for id: String in Catalog.GRID_CELL:
        if _cell_rect(id).has_point(point):
            return id
    return ""

func _draw_board() -> void:
    var font := ThemeDB.fallback_font
    var s := _scale()
    board.draw_rect(Rect2(Vector2.ZERO, board.size), Color("050b0e"), true)
    for link in Catalog.LINKS:
        var a := _cell_rect(link[0]).get_center()
        var b := _cell_rect(link[1]).get_center()
        board.draw_line(a, b, Color("3e474d"), 64.0 * s)
        board.draw_dashed_line(a, b, Color("e0b12a"), 4.0 * s, 24.0 * s)
    var mouse := board.get_local_mouse_position()
    var hovered := _region_at(mouse) if not dragging and mouse.y > HEADER else ""
    var company := _company()
    for id: String in Catalog.GRID_CELL:
        var cell := _cell_rect(id)
        if not cell.intersects(Rect2(Vector2.ZERO, board.size)):
            continue
        var region: Dictionary = Catalog.region(id)
        var accent: Color = region["accent"]
        board.draw_rect(cell, (region["ground"] as Color).darkened(0.35), true)
        var map: Vector2 = HQ_SIZE if id == "center" else Catalog.map_size(id)
        var fit := minf(cell.size.x / map.x, cell.size.y / map.y)
        var shown := Rect2(cell.get_center() - map * fit * 0.5, map * fit)
        if pictures.has(id):
            board.draw_texture_rect(pictures[id], shown, false)
        else:
            board.draw_string(font, cell.get_center() + Vector2(-cell.size.x * 0.5, 6.0), "Drawing map..." if filling else String(region["subtitle"]),
                HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 16, Color("dffaff"))
        board.draw_rect(cell, Color.WHITE if id == hovered else accent, false, 4.0 if id == hovered else 2.0)
        var title := String(region["name"])
        var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
        var plate := Rect2(cell.position + Vector2(8.0, 8.0), Vector2(width + 20.0, 28.0))
        board.draw_rect(plate, Color(0.0, 0.0, 0.0, 0.85), true)
        board.draw_string(font, plate.position + Vector2(10.0, 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, accent)
        var status := String(company.call("rgn_region_status", id)) if is_instance_valid(company) else ""
        var foot := Rect2(cell.position + Vector2(8.0, cell.size.y - 32.0), Vector2(cell.size.x - 16.0, 24.0))
        board.draw_rect(foot, Color(0.0, 0.0, 0.0, 0.8), true)
        board.draw_string(font, foot.position + Vector2(8.0, 17.0), "Click to travel here" if id == hovered and id != current_region else status,
            HORIZONTAL_ALIGNMENT_LEFT, foot.size.x - 16.0, 12, Color.WHITE)
        if id == current_region and is_instance_valid(scene):
            var at := shown.position + Vector2(scene.get("rep_pos")) * fit
            var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 220.0)
            board.draw_circle(at, 9.0 + 7.0 * pulse, Color(1.0, 0.3, 0.3, 0.35))
            board.draw_circle(at, 7.0, Color.WHITE)
            board.draw_circle(at, 5.0, Color("ff3b3b"))
            board.draw_string_outline(font, at + Vector2(-60.0, -16.0), "YOU", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, 6, Color.BLACK)
            board.draw_string(font, at + Vector2(-60.0, -16.0), "YOU", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, Color.WHITE)
    board.draw_rect(Rect2(0.0, 0.0, board.size.x, HEADER), Color(0.0, 0.0, 0.0, 0.9), true)
    var views: Array[String] = ["ONE REGION", "NEARBY REGIONS", "WHOLE GAME MAP"]
    board.draw_string(font, Vector2(20.0, 39.0), views[step], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ff7a1a"))
    board.draw_string(font, Vector2(270.0, 37.0), "Wheel or - / = to zoom  •  drag or WASD to move  •  click a region to travel  •  game is paused",
        HORIZONTAL_ALIGNMENT_LEFT, 900.0, 15, Color("39ff14"))

func _on_board_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        board.accept_event()
        if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
            set_step(step - 1)
        elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
            set_step(step + 1)
        elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
            dragging = true
            drag_distance = 0.0
        elif mb.button_index == MOUSE_BUTTON_LEFT and dragging:
            dragging = false
            var id := _region_at(mb.position)
            if drag_distance < 8.0 and mb.position.y > HEADER and id != "":
                _travel(id)
    elif event is InputEventMouseMotion and dragging:
        var mm := event as InputEventMouseMotion
        drag_distance += mm.relative.length()
        center_goal = _clamped(center_goal - mm.relative / _scale(), SPANS[step])
        center = center_goal

## While the view is open every key belongs to it.
func _input(event: InputEvent) -> void:
    var key := event as InputEventKey
    if not visible or key == null or key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
        return
    if key.pressed and not key.echo:
        match key.keycode:
            KEY_ESCAPE, KEY_G:
                close()
            KEY_MINUS, KEY_KP_SUBTRACT:
                set_step(step + 1)
            KEY_EQUAL, KEY_KP_ADD:
                set_step(step - 1)
    get_viewport().set_input_as_handled()
