extends "res://scripts/world_v140.gd"

# Hash Race v0.141: player-control polish.
# Keep the approved 32-pose binary and make its runtime behavior calmer:
# tiny analog drift is ignored and every stop settles back to the authored idle.
const V141_PLAYER_CONTROL_REVISION := 1

func _ready() -> void:
    super._ready()
    set_meta("hashrace_v141_input_deadzone", PlayerWalker.DEADZONE > 0.0)
    set_meta("hashrace_v141_idle_reset", PlayerWalker.debug_idle_reset())

func debug_v141_ready() -> bool:
    return V141_PLAYER_CONTROL_REVISION == 1 \
        and bool(get_meta("hashrace_v141_input_deadzone", false)) \
        and bool(get_meta("hashrace_v141_idle_reset", false)) \
        and PlayerWalker.debug_equal_speed() \
        and PlayerWalker.debug_stride_follows_distance() \
        and debug_v140_ready()
