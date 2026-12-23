extends "res://scripts/tutorial_bot.gd"
## v0.229 The operations manager on campus: someone from your roster (drawn
## from the campus cast) or a robot you own. They wait beside the HQ, walk up
## to you with reports, and answer [E] with a short menu. You can keep
## walking while they come over; the clock only holds once they talk.

const RobotArt = preload("res://scripts/robot_art.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Pal = preload("res://scripts/character_palettes.gd")
const OM_ITEMS := [["report", "1  REPORT NOW"], ["rules", "2  CHANGE THE RULES"], ["bye", "3  THANKS, CARRY ON"]]
## Give up following a player who keeps moving, and try again later.
const CHASE_SECONDS := 14.0

var person := -1          # cast index for a human, -1 for a robot
var facing := "down"
var chase := 0.0
var walk_speed_mult := 1.35
var portrait_atlas: AtlasTexture

func setup(owner_world: Node2D) -> void:
    state_meta = "hashrace_om_state"
    super.setup(owner_world)
    name = "OperationsManager"
    talk_layer.name = "OperationsDialog"
    ((talk_panel.get_theme_stylebox("panel")) as StyleBoxFlat).border_color = Color("ffb347")

func _load_frames() -> void:
    pass  # wear() picks the look

## Dress as this manager: {"robot": model id} or {"cast": index}, a name and
## the job line under it.
func wear(look: Dictionary, who: String, job: String) -> void:
    frames.clear()
    person = -1
    if look.has("robot"):
        frames = RobotArt.frames(String(look["robot"]))
    else:
        person = int(look["cast"])
    name_label.text = "%s  •  %s" % [who.to_upper(), job.to_upper()]
    prompt = "[E] TALK TO %s" % who.to_upper()
    if person >= 0:
        portrait_atlas = AtlasTexture.new()
        portrait_atlas.atlas = Variants.cast_texture()
        portrait_atlas.region = Variants.cast_region(person, "down", 0)
        portrait.texture = portrait_atlas
    queue_redraw()

func is_talking() -> bool:
    return state == State.TALK or state == State.MENU

func walking_up() -> bool:
    return state == State.APPROACH

func start_report(lines: Array) -> void:
    chase = 0.0
    start_script("report", lines)

func finish() -> void:
    talk_layer.visible = false
    world.call("om_report_heard", pages_seen)
    _walk_home()

func _walk_home() -> void:
    state = State.LEAVE
    path = _route(position, park_spot)
    if position.distance_to(park_spot) > 1500.0:
        # Too far to walk (another map): step out of view, then be back at the HQ.
        path = _route(position, _entry_point(_player_pos()))
    world.set_meta(state_meta, "leave")

func open_menu() -> void:
    if menu_box == null:
        menu_box = HBoxContainer.new()
        menu_box.position = Vector2(180.0, 100.0)
        menu_box.size = Vector2(800.0, 38.0)
        menu_box.add_theme_constant_override("separation", 8)
        talk_panel.add_child(menu_box)
    for c in menu_box.get_children():
        c.queue_free()
    for item in OM_ITEMS:
        var b := Button.new()
        b.text = String(item[1])
        b.focus_mode = Control.FOCUS_NONE
        b.custom_minimum_size = Vector2(220.0, 36.0)
        b.add_theme_font_size_override("font_size", 13)
        b.pressed.connect(choose.bind(String(item[0])))
        menu_box.add_child(b)
    state = State.MENU
    talk_layer.visible = true
    menu_box.visible = true
    talk_text.size = Vector2(800.0, 50.0)
    talk_text.text = String(world.call("om_greeting"))
    talk_text.visible_characters = -1
    talk_page_label.text = ""
    talk_hint.text = "1-3 or click  •  ESC  close"
    if person < 0 and not frames.is_empty():
        portrait.texture = frames[F_WAVE]
    world.set_meta(state_meta, "menu")

func choose(id: String) -> void:
    if state != State.MENU:
        return
    _close_menu()
    talk_layer.visible = false
    park(position if id == "report" else park_spot)
    match id:
        "report":
            park_spot = world.call("om_park_spot")
            start_report(world.call("om_report_pages"))
        "rules":
            world.call("open_om_desk", "rules")

func _process(delta: float) -> void:
    var before := position
    if state == State.APPROACH:
        chase += delta
        # Someone else has the floor, a screen opened, or you keep moving.
        if chase > CHASE_SECONDS or not bool(world.call("om_can_walk_up")):
            world.call("om_report_missed")
            _walk_home()
        elif path.is_empty() or (path[path.size() - 1] as Vector2).distance_to(_player_pos()) > TALK_GAP * 1.7:
            path = _route(position, _talk_spot())
    super._process(delta * (walk_speed_mult if state in [State.APPROACH, State.LEAVE] else 1.0))
    var step := position - before
    if step.length() > 0.05:
        if absf(step.x) >= absf(step.y):
            facing = "right" if step.x > 0.0 else "left"
        else:
            facing = "down" if step.y > 0.0 else "up"
    elif state in [State.TALK, State.MENU] or (state == State.PARKED and near_player()):
        var to := _player_pos() - position
        if absf(to.x) >= absf(to.y):
            facing = "right" if to.x > 0.0 else "left"
        else:
            facing = "down" if to.y > 0.0 else "up"
    elif state == State.PARKED:
        facing = "down"

func _input(event: InputEvent) -> void:
    if world == null or state == State.APPROACH:
        return  # the player has the controls until the talking starts
    if state == State.MENU and event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
        var key := (event as InputEventKey).keycode
        if key == KEY_ESCAPE:
            choose("bye")
        elif key - KEY_1 >= 0 and key - KEY_1 < OM_ITEMS.size():
            choose(String(OM_ITEMS[key - KEY_1][0]))
        get_viewport().set_input_as_handled()
        return
    super._input(event)

func _draw() -> void:
    if person < 0:
        super._draw()
        return
    if state == State.HIDDEN or Variants.cast_texture() == null:
        return
    var foot := Vector2(0.0, FOOT_DROP)
    var pts := PackedVector2Array()
    for i in range(16):
        var a := TAU * float(i) / 16.0
        pts.append(foot + Vector2(cos(a) * 17.0, sin(a) * 5.0 - 1.0))
    draw_colored_polygon(pts, Color(0.02, 0.06, 0.04, 0.32))
    var walking := state in [State.APPROACH, State.LEAVE]
    var pose: int = Variants.walk_pose(facing, 1 + int(anim * 8.0) % 4) if walking else 0
    var s: float = Variants.WORLD_SCALE
    var rect := Rect2(foot - Vector2(Pal.CAST_FOOT) * s, Vector2(Pal.CAST_CELL) * s)
    draw_texture_rect_region(Variants.cast_texture(), rect, Variants.cast_region(person, facing, pose))
    _draw_prompt(rect.position.y)
