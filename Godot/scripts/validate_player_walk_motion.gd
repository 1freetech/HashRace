extends SceneTree

# Test the LIVE walking settings, not a separately tuned animation preview.
# v0.234: an eight-pose cycle (contact, down, passing, up per leg) spanning
# 60 walked pixels, 7.5 px per displayed pose (19.2 poses a second at 144 px/s).
const Sheet = preload("res://scripts/default_player_sprite_sheet.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Walker = preload("res://scripts/player_walker.gd")
const Grid = preload("res://scripts/grid_navigation.gd")
const World = preload("res://scripts/world_overworld.gd")

var failures: Array[String] = []

func _require(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)
        push_error("HASH RACE WALK MOTION FAIL: " + message)

func _initialize() -> void:
    call_deferred("_validate")

func _validate() -> void:
    _require(is_equal_approx(World.WALK_SPEED, 144.0), "live overworld must walk at 144 px/s")
    _require(Variants.WALK_FRAME_COUNT == 8 and Walker.WALK_FRAMES == 8, "eight walk poses per direction")
    _require(is_equal_approx(Walker.STRIDE_DISTANCE, 60.0), "walking cycle must span 60 traveled pixels")
    var palettes = load("res://scripts/character_palettes.gd")
    _require(int(palettes.POSES) == 10 and int(palettes.RIDE_POSE) == 9, "sheet holds idle, eight walk poses and the ride pose")
    var travel_per_pose: float = Walker.STRIDE_DISTANCE / float(Variants.WALK_FRAME_COUNT)

    for facing in ["down", "left", "right", "up"]:
        # Drive the real walker in a straight line and sample the pose at the
        # middle of each 7.5 px stretch: the pose must follow distance walked,
        # starting on a passing pose and visiting all eight.
        var walker = Walker.new()
        var pos := Vector2.ZERO
        walker.velocity = Vector2(Walker.SPEED, 0.0)
        pos = walker.tick(1.0 / 240.0, pos, Vector2.RIGHT, null)
        var first: int = Variants.walk_frame(true, walker.phase)
        _require(first == 3, facing + ": a walk starts on the passing pose (got %d)" % first)
        var visited: Dictionary = {}
        var walked := pos.length()
        for step in range(8):
            var goal := travel_per_pose * (step + 0.5) + 0.0001
            while walked < goal - 0.0001:
                var dt := minf(1.0 / 240.0, (goal - walked) / Walker.SPEED)
                var next: Vector2 = walker.tick(dt, pos, Vector2.RIGHT, null)
                walked += next.distance_to(pos)
                pos = next
            var selected: int = Variants.walk_frame(true, walker.phase)
            _require(selected == ((first - 1 + step) % 8) + 1, facing + ": walk image must follow actual displacement (step %d got %d)" % [step, selected])
            _require(Variants.walk_pose(facing, selected) == selected, facing + ": sheet column order")
            visited[selected] = true
        _require(visited.size() == 8, facing + ": every walk pose must be reached")
        for _i in range(30):
            pos = walker.tick(1.0 / 60.0, pos, Vector2.ZERO, null)
        _require(is_zero_approx(walker.phase) and not walker.moving and Variants.walk_frame(false, walker.phase) == 0, facing + ": stopping must settle to idle, never slide")
    _require(Walker.debug_settle_and_start(), "stops mid-stride settle on a passing pose; starts alternate feet")
    _require(Walker.debug_stride_follows_distance(), "stride phase follows distance walked")
    _require(Walker.debug_idle_reset(), "idle phase must reset")
    _require(Walker.debug_equal_speed(), "diagonal movement must remain normalized")
    _validate_walker_rules()

    if not failures.is_empty():
        quit(1)
        return
    print("HASH RACE WALK MOTION PASS: live 144 px/s; 8 walk poses per direction; 60 px cycle; passing-pose starts and settling stops; real-distance phases; 4-direction idle reset; walls slide; corners slip; never stuck in blocked ground; routes finish or give up")
    quit(0)

func _run(walker, nav, pos: Vector2, input: Vector2, seconds: float) -> Vector2:
    var t := 0.0
    while t < seconds:
        pos = walker.tick(1.0 / 60.0, pos, input, nav)
        t += 1.0 / 60.0
    return pos

func _validate_walker_rules() -> void:
    var nav = Grid.new()
    nav.configure(Vector2(960.0, 960.0), 48.0)
    # A solid wall column at x 480..528, y 0..480.
    nav.block_rect(Rect2(480.0, 0.0, 48.0, 480.0))

    # Top speed is 144 px/s in straight lines and on diagonals.
    var w = Walker.new()
    var a: Vector2 = _run(w, null, Vector2(100, 600), Vector2.RIGHT, 1.0)
    _require(absf((a.x - 100.0) - 144.0) < 8.0, "straight walk covers ~144 px per second (got %.1f)" % (a.x - 100.0))
    w = Walker.new()
    var d: Vector2 = _run(w, null, Vector2(100, 600), Vector2(1, 1), 1.0)
    _require(absf(d.distance_to(Vector2(100, 600)) - (a.x - 100.0)) < 1.0, "diagonal speed equals straight speed")

    # Releasing the keys stops within a few pixels.
    w = Walker.new()
    var p: Vector2 = _run(w, null, Vector2(100, 600), Vector2.RIGHT, 0.5)
    var released: Vector2 = _run(w, null, p, Vector2.ZERO, 0.5)
    _require(released.distance_to(p) < 6.0 and not w.moving, "player stops promptly when keys are released")

    # Walking into a wall stops at the wall, never inside it.
    w = Walker.new()
    var at_wall: Vector2 = _run(w, nav, Vector2(400, 200), Vector2.RIGHT, 1.5)
    _require(nav.world_is_walkable(at_wall) and at_wall.x > 470.0, "wall stops the player on open ground beside it")

    # Diagonal into the wall slides along it.
    w = Walker.new()
    var slid: Vector2 = _run(w, nav, Vector2(400, 200), Vector2(1, 1), 1.0)
    _require(slid.y > 280.0 and nav.world_is_walkable(slid), "diagonal into a wall slides along it")

    # Walking straight at the wall a few pixels above its bottom end slips
    # around the corner instead of stopping dead.
    w = Walker.new()
    var slipped: Vector2 = _run(w, nav, Vector2(440, 470), Vector2.RIGHT, 1.5)
    _require(slipped.x > 540.0, "walking at the very edge of a wall slips around the corner (x %.1f)" % slipped.x)

    # Standing inside blocked ground: every direction can walk out.
    for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
        w = Walker.new()
        var start := Vector2(500, 300)
        var out: Vector2 = _run(w, nav, start, dir, 0.8)
        _require(out.distance_to(start) > 40.0, "player inside blocked ground can walk out %s" % str(dir))

    # Click routes reach their goal around the wall.
    w = Walker.new()
    var path: Array[Vector2] = nav.find_path(Vector2(400, 200), Vector2(640, 200))
    w.set_route(path)
    var routed := Vector2(400, 200)
    for _i in range(60 * 8):
        routed = w.tick(1.0 / 60.0, routed, Vector2.ZERO, nav)
        if not w.has_route():
            break
    _require(not w.has_route() and routed.distance_to(path[path.size() - 1]) < 3.0, "click route walks around the wall to its goal")

    # A route straight into a wall gives up instead of pushing forever.
    w = Walker.new()
    var blocked: Array[Vector2] = [Vector2(504, 200)]
    w.set_route(blocked)
    var pushed: Vector2 = _run(w, nav, Vector2(400, 200), Vector2.ZERO, 2.0)
    _require(not w.has_route() and nav.world_is_walkable(pushed), "a blocked route stops on open ground")

    # Keys always override a route.
    w = Walker.new()
    w.set_route(path)
    _run(w, nav, Vector2(400, 200), Vector2.LEFT, 0.2)
    _require(not w.has_route() and w.facing == "left", "keys cancel a click route")

    # Exact diagonals keep one facing instead of flickering.
    w = Walker.new()
    w.facing = "right"
    var flips := 0
    var last: String = w.facing
    var q := Vector2(100, 600)
    for _i in range(120):
        q = w.tick(1.0 / 60.0, q, Vector2(1, 1), null)
        if w.facing != last:
            flips += 1
            last = w.facing
    _require(flips == 0, "diagonal walking holds one facing (flips %d)" % flips)
