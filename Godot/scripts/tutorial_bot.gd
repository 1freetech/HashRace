extends Node2D
class_name HashRaceTutorialBot

# BOLT, the campus assistant humanoid. On a new campaign it walks up to the
# player and talks them through the game one page at a time: SPACE, Enter or
# a click finishes the line or turns the page, and Esc skips. The clock and
# walking hold still while it talks. Afterwards BOLT parks beside the HQ;
# walk up and press E (or SPACE) to talk: advice, a deal negotiated for you,
# how many sales calls get through, or the tutorial again.
#
# The world owns this node and asks it three things: is_talking() (holds the
# clock and walking), start() and park().

const SHEET_PATH := "res://art/characters/tutorial_bot.png"
const FRAME := Vector2i(48, 80)
const F_IDLE := 0
const F_BLINK := 1
const F_TALK_A := 2
const F_TALK_B := 3
const F_WALK_A := 4
const F_WALK_PASS := 5
const F_WAVE := 6
const F_WALK_C := 7
# Four-beat walk: right foot up, pass, left foot up, pass.
const WALK_CYCLE := [F_WALK_A, F_WALK_PASS, F_WALK_C, F_WALK_PASS]
const SPEED := 150.0
# World size: the same 4/3 pixel scale as the characters, so BOLT (76 art px)
# stands about 101 px, a head taller than the player's 90.
const DRAW_SCALE := 4.0 / 3.0
const SOLE_ROW := 78
const FOOT_DROP := 43.0
const TALK_GAP := 58.0
const REPLAY_RANGE := 76.0
const CHARS_PER_SECOND := 55.0

const PAGES := [
    "Beep boop! Hi boss, I'm BOLT, your campus assistant. Welcome to your new Bitcoin mining company!",
    "Walk with WASD or the arrow keys. Walk up to a building or a person and press E to talk to them.",
    "The job is simple: turn electricity into bitcoin. Miners (ASICs) do the hashing, power runs them, and more hashrate wins a bigger share of every block.",
    "Buy miners at the HashWorks ASIC Exchange. Newer machines burn fewer joules per terahash, so they stay profitable for longer.",
    "Power comes from the Gridline Power Office. Lock a fixed rate to dodge price spikes, or ride the market and mine when power is cheap.",
    "Real Bitcoin blocks arrive about every 10 minutes. To keep the game moving we've scaled that down: here a new block lands about every 10 seconds at live speed.",
    "Time is live! Press P to pause, and comma or period to slow down or speed up, all the way to a week per second.",
    "Your books settle at midnight. Power costs the most in the evening peak, 16:00 to 21:00. The RUN button on the clock can skip the peak or run smart.",
    "Every four years the halving cuts the block subsidy in half. Weak miners go broke, so keep cash in reserve and upgrade your fleet before it hits.",
    "Rival companies are run by founders who remember you. Outbid one at auction and they hold a grudge. Rescue one and you gain an ally.",
    "The fenced yards hold your site equipment. Press E to inspect a unit. If something faults, walk over and press R to repair it before uptime suffers.",
    "Press G for the world map: build sites, the supply port and the other regions. NAV at the top left opens every menu.",
    "F5 saves and F6 shows your goals and economics. That's it, boss! I'll park by the HQ. Press E near me any time: I give advice, negotiate deals for you, screen sales calls, or replay this. Happy hashing!",
]

enum State { HIDDEN, APPROACH, TALK, LEAVE, PARKED, MENU }

var state := State.HIDDEN
var world: Node2D
var path: Array[Vector2] = []
var page := 0
var shown := 0.0
var facing_left := false
var anim := 0.0
var blink_timer := 2.5
var park_spot := Vector2.ZERO
var frames: Array[Texture2D] = []
var talk_layer: CanvasLayer
var talk_panel: Panel
var talk_text: Label
var talk_page_label: Label
var talk_hint: Label
var portrait: TextureRect
var pages_seen := 0
## What BOLT is saying: the tutorial, or a short script (draft class, front
## office tour) with its id so the world knows which one finished.
var pages: Array = PAGES
var script_id := ""
## The operations manager (scripts/ops_manager_npc.gd) shares this walk-up
## and dialog; these are what it changes.
var state_meta := "hashrace_tutorial_state"
var name_label: Label
var prompt := "[E] TALK TO BOLT"

func setup(owner_world: Node2D) -> void:
    world = owner_world
    name = "TutorialBot"
    z_index = 40
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _load_frames()
    _build_dialog()

func _load_frames() -> void:
    var sheet: Texture2D = null
    if ResourceLoader.exists(SHEET_PATH):
        sheet = load(SHEET_PATH) as Texture2D
    if sheet == null:
        var image := Image.load_from_file(ProjectSettings.globalize_path(SHEET_PATH))
        if image != null and not image.is_empty():
            sheet = ImageTexture.create_from_image(image)
    if sheet == null:
        push_error("HashRaceTutorialBot: missing %s" % SHEET_PATH)
        return
    for i in range(int(sheet.get_width() / FRAME.x)):
        var part := AtlasTexture.new()
        part.atlas = sheet
        part.region = Rect2(Vector2(i * FRAME.x, 0), FRAME)
        frames.append(part)

func _build_dialog() -> void:
    talk_layer = CanvasLayer.new()
    talk_layer.name = "TutorialDialog"
    talk_layer.layer = 60
    add_child(talk_layer)
    talk_panel = Panel.new()
    talk_panel.position = Vector2(220.0, 690.0)
    talk_panel.size = Vector2(1000.0, 176.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.03, 0.06, 0.08, 0.94)
    style.border_color = Color("39dc75")
    style.set_border_width_all(3)
    style.set_corner_radius_all(6)
    talk_panel.add_theme_stylebox_override("panel", style)
    talk_layer.add_child(talk_panel)
    var frame_box := Panel.new()
    frame_box.position = Vector2(16.0, 16.0)
    frame_box.size = Vector2(144.0, 144.0)
    var frame_style := StyleBoxFlat.new()
    frame_style.bg_color = Color(0.10, 0.18, 0.22, 1.0)
    frame_style.border_color = Color("2b6f80")
    frame_style.set_border_width_all(2)
    frame_box.add_theme_stylebox_override("panel", frame_style)
    talk_panel.add_child(frame_box)
    portrait = TextureRect.new()
    portrait.position = Vector2(28.0, 14.0)
    portrait.size = Vector2(88.0, 116.0)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    frame_box.add_child(portrait)
    name_label = Label.new()
    name_label.text = "BOLT  •  CAMPUS ASSISTANT"
    name_label.position = Vector2(180.0, 14.0)
    name_label.add_theme_font_size_override("font_size", 18)
    name_label.add_theme_color_override("font_color", Color("64ff8c"))
    talk_panel.add_child(name_label)
    talk_page_label = Label.new()
    talk_page_label.position = Vector2(880.0, 14.0)
    talk_page_label.size = Vector2(100.0, 24.0)
    talk_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    talk_page_label.add_theme_color_override("font_color", Color("8fb6c2"))
    talk_panel.add_child(talk_page_label)
    talk_text = Label.new()
    talk_text.position = Vector2(180.0, 46.0)
    talk_text.size = Vector2(800.0, 92.0)
    talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    talk_text.add_theme_font_size_override("font_size", 20)
    talk_text.add_theme_color_override("font_color", Color("eef8fb"))
    talk_panel.add_child(talk_text)
    talk_hint = Label.new()
    talk_hint.position = Vector2(180.0, 144.0)
    talk_hint.size = Vector2(800.0, 22.0)
    talk_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    talk_hint.add_theme_font_size_override("font_size", 14)
    talk_hint.add_theme_color_override("font_color", Color("ffd36e"))
    talk_panel.add_child(talk_hint)
    talk_layer.visible = false

# -- control -------------------------------------------------------------------

func is_talking() -> bool:
    return state == State.APPROACH or state == State.TALK or state == State.MENU

# -- the talk menu (v0.228) ---------------------------------------------------------
# Walk up to BOLT and press E: ask for advice, have it negotiate a deal for
# you, replay the tutorial, or choose how many sales calls get through.

var menu_box: HBoxContainer
const MENU_ITEMS := [["advice", "1  WHAT SHOULD I DO?"], ["negotiate", "2  NEGOTIATE FOR ME"], ["calls", "3  SALES CALLS"], ["tutorial", "4  TUTORIAL"], ["bye", "5  BYE"]]

func open_menu() -> void:
    if menu_box == null:
        menu_box = HBoxContainer.new()
        menu_box.position = Vector2(180.0, 100.0)
        menu_box.size = Vector2(800.0, 38.0)
        menu_box.add_theme_constant_override("separation", 8)
        talk_panel.add_child(menu_box)
    for c in menu_box.get_children():
        c.queue_free()
    for item in MENU_ITEMS:
        var b := Button.new()
        var id := String(item[0])
        b.text = String(item[1]) if id != "calls" else "3  CALLS: %s" % String(world.call("bolt_calls_label")).to_upper()
        b.focus_mode = Control.FOCUS_NONE
        b.custom_minimum_size = Vector2(150.0, 36.0)
        b.add_theme_font_size_override("font_size", 13)
        b.pressed.connect(choose.bind(id))
        menu_box.add_child(b)
    state = State.MENU
    talk_layer.visible = true
    menu_box.visible = true
    talk_text.size = Vector2(800.0, 50.0)
    talk_text.text = String(world.call("bolt_greeting"))
    talk_text.visible_characters = -1
    talk_page_label.text = ""
    talk_hint.text = "1-5 or click  •  ESC  close"
    portrait.texture = frames[F_WAVE] if not frames.is_empty() else null
    facing_left = _player_pos().x < position.x
    world.set_meta(state_meta, "menu")

func _close_menu() -> void:
    if menu_box != null:
        menu_box.visible = false
    talk_text.size = Vector2(800.0, 92.0)

func choose(id: String) -> void:
    if state != State.MENU:
        return
    match id:
        "advice":
            _close_menu()
            state = State.PARKED
            start_script("advice", world.call("bolt_advice"))
        "negotiate":
            _close_menu()
            state = State.PARKED
            talk_layer.visible = false
            var msg := String(world.call("bolt_negotiate"))
            if bool(world.call("_negotiation_is_active")):
                world.call("_feedback", "BOLT: " + msg)
            else:
                start_script("broker", [msg])
        "calls":
            world.call("bolt_cycle_calls")
            open_menu()
            talk_text.text = String(world.call("bolt_calls_text"))
        "tutorial":
            _close_menu()
            state = State.PARKED
            start()
        _:
            _close_menu()
            talk_layer.visible = false
            park(park_spot)

## Walk up and say a short script instead of the tutorial.
func start_script(id: String, lines: Array) -> void:
    script_id = id
    pages = lines.duplicate()
    _begin()

## Walk in from off to one side and walk up to the player.
func start() -> void:
    script_id = ""
    pages = PAGES.duplicate()
    pages[0] = String(world.call("bolt_welcome"))
    _begin()

func _begin() -> void:
    if menu_box != null:
        _close_menu()
    var target := _talk_spot()
    var from := _entry_point(target)
    position = from if state == State.HIDDEN else position
    path = _route(position, target)
    page = 0
    shown = 0.0
    pages_seen = 0
    state = State.APPROACH
    visible = true
    world.set_meta(state_meta, "approach")

## Stand by the HQ, ready to replay the tutorial.
func park(spot: Vector2) -> void:
    park_spot = spot
    position = spot
    path.clear()
    state = State.PARKED
    visible = true
    talk_layer.visible = false
    facing_left = true
    world.set_meta(state_meta, "parked")

## Finish the current line, or turn the page; past the last page, leave.
func advance() -> void:
    if state != State.TALK:
        return
    var text: String = pages[page]
    if shown < float(text.length()):
        shown = float(text.length())
        _refresh_text()
        return
    if page + 1 < pages.size():
        page += 1
        shown = 0.0
        _refresh_text()
        return
    finish()

func finish() -> void:
    talk_layer.visible = false
    if script_id != "":
        world.call("tutorial_script_finished", script_id)
    else:
        world.call("tutorial_finished", pages_seen)
    state = State.LEAVE
    path = _route(position, park_spot)
    world.set_meta(state_meta, "leave")

func near_player() -> bool:
    # Two of them in reach: the nearer one answers.
    return position.distance_to(_player_pos()) <= REPLAY_RANGE and bool(world.call("talker_is_nearest", self))

# -- movement ----------------------------------------------------------------------

func _player_pos() -> Vector2:
    return Vector2(world.get("rep_pos"))

func _walkable(p: Vector2) -> bool:
    var nav: Variant = world.get("grid_nav")
    return nav != null and bool(nav.call("world_is_walkable", p))

func _talk_spot() -> Vector2:
    var player := _player_pos()
    for offset in [Vector2(TALK_GAP, 0.0), Vector2(-TALK_GAP, 0.0), Vector2(0.0, TALK_GAP), Vector2(0.0, -TALK_GAP)]:
        if _walkable(player + offset):
            return player + offset
    return player + Vector2(TALK_GAP, 0.0)

func _entry_point(target: Vector2) -> Vector2:
    # Far enough to watch it walk in, close enough to stay on screen.
    for dist in [360.0, 300.0, 240.0, 180.0]:
        for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
            var p: Vector2 = target + dir * dist
            if _walkable(p) and not _route(p, target).is_empty():
                return p
    return target + Vector2(160.0, 0.0)

func _route(from: Vector2, to: Vector2) -> Array[Vector2]:
    var nav: Variant = world.get("grid_nav")
    var result: Array[Vector2] = []
    if nav != null:
        for p in nav.call("find_path", from, to):
            result.append(p)
    if result.is_empty() or result[result.size() - 1].distance_to(to) > 2.0:
        result.append(to)
    return result

func _process(delta: float) -> void:
    if world == null:
        return
    visible = state != State.HIDDEN and not bool(world.get_meta("hashrace_whole_map_capture_camera", false))
    anim += delta
    blink_timer -= delta
    if blink_timer < -0.14:
        blink_timer = randf_range(2.0, 4.5)
    match state:
        State.APPROACH:
            if _walk(delta):
                state = State.TALK
                facing_left = _player_pos().x < position.x
                talk_layer.visible = true
                _refresh_text()
                world.set_meta(state_meta, "talk")
        State.TALK:
            var text: String = pages[page]
            if shown < float(text.length()):
                shown = minf(float(text.length()), shown + CHARS_PER_SECOND * delta)
                _refresh_text()
            facing_left = _player_pos().x < position.x
        State.LEAVE:
            if _walk(delta):
                park(park_spot)
        State.PARKED:
            facing_left = _player_pos().x < position.x
    queue_redraw()

## Move along the path; true once arrived.
func _walk(delta: float) -> bool:
    var budget := SPEED * delta
    while budget > 0.0 and not path.is_empty():
        var next: Vector2 = path[0]
        var step := next - position
        if absf(step.x) > 0.5:
            facing_left = step.x < 0.0
        if step.length() <= budget:
            position = next
            budget -= step.length()
            path.remove_at(0)
        else:
            position += step.normalized() * budget
            budget = 0.0
    return path.is_empty()

func _refresh_text() -> void:
    var text: String = pages[page]
    talk_text.text = text
    talk_text.visible_characters = int(shown)
    talk_page_label.text = "%d / %d" % [page + 1, pages.size()]
    var done := shown >= float(text.length())
    if done:
        pages_seen = maxi(pages_seen, page + 1)
    talk_hint.text = ("SPACE  ▸  %s      ESC  skip" % ("finish" if page + 1 == pages.size() else "next")) if done else "SPACE  ▸  show all      ESC  skip"

# -- input -------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
    if world == null:
        return
    if state == State.MENU:
        if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
            var mk := event as InputEventKey
            var n := mk.keycode - KEY_1
            if mk.keycode == KEY_ESCAPE:
                choose("bye")
            elif n >= 0 and n < MENU_ITEMS.size():
                choose(String(MENU_ITEMS[n][0]))
            get_viewport().set_input_as_handled()
        return
    if state == State.TALK or state == State.APPROACH:
        if event is InputEventKey and (event as InputEventKey).pressed:
            var key := event as InputEventKey
            if not key.echo:
                if key.keycode == KEY_ESCAPE:
                    finish()
                elif state == State.TALK and key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
                    advance()
            # The robot has the floor: no other shortcuts while it talks.
            get_viewport().set_input_as_handled()
        elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
            if state == State.TALK and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
                advance()
            get_viewport().set_input_as_handled()
        return
    if state == State.PARKED and event is InputEventKey:
        var key := event as InputEventKey
        if key.pressed and not key.echo and key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER] and near_player() \
                and get_viewport().gui_get_focus_owner() == null and bool(world.call("tutorial_can_start")):
            open_menu()
            get_viewport().set_input_as_handled()

# -- drawing -----------------------------------------------------------------------

func _current_frame() -> int:
    match state:
        State.APPROACH, State.LEAVE:
            return WALK_CYCLE[int(anim * 8.0) % WALK_CYCLE.size()]
        State.TALK:
            if shown < float(String(pages[page]).length()):
                return F_TALK_A if int(anim * 9.0) % 2 == 0 else F_TALK_B
            if page == 0 or page + 1 == pages.size():
                return F_WAVE if int(anim * 2.0) % 2 == 0 else F_IDLE
    return F_BLINK if blink_timer < 0.0 else F_IDLE

func _draw() -> void:
    if frames.is_empty() or state == State.HIDDEN:
        return
    # A humanoid stands on its feet, level with the player's: characters draw
    # their feet FOOT_DROP below their walk point. No hover bob; the walk
    # frames carry the motion.
    var foot := Vector2(0.0, FOOT_DROP)
    var pts := PackedVector2Array()
    for i in range(16):
        var a := TAU * float(i) / 16.0
        pts.append(foot + Vector2(cos(a) * 17.0, sin(a) * 5.0 - 1.0))
    draw_colored_polygon(pts, Color(0.02, 0.06, 0.04, 0.32))
    var tex := frames[_current_frame()]
    var size := Vector2(FRAME) * DRAW_SCALE
    var dest := Rect2((foot - Vector2(size.x * 0.5, float(SOLE_ROW + 1) * DRAW_SCALE)).round(), size)
    if facing_left:
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
    draw_texture_rect(tex, dest, false)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    _draw_prompt(dest.position.y)
    if state == State.TALK and portrait != null:
        portrait.texture = frames[_current_frame()]

## "[E] TALK TO ..." above the head while you can.
func _draw_prompt(top: float) -> void:
    if state == State.PARKED and near_player():
        var font := ThemeDB.fallback_font
        var label := prompt
        var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
        var box := Rect2(Vector2(-w * 0.5 - 6.0, top - 18.0), Vector2(w + 12.0, 20.0))
        draw_rect(box, Color(0.0, 0.0, 0.0, 0.92), true)
        draw_rect(box, Color("39ff14"), false, 1.0)
        draw_string(font, Vector2(-w * 0.5, top - 3.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ff7a1a"))
