extends "res://scripts/world_v139.gd"

# Hash Race v0.140: character-motion quality + release-proof pass.
# The approved 32-pose binary remains unchanged; this layer verifies that the
# live representative now advances walk frames from actual resolved travel.
const V140_CHARACTER_MOTION_REVISION := 1

func _ready() -> void:
    super._ready()
    set_meta("hashrace_v140_distance_synced_walk", PlayerWalker.debug_stride_follows_distance())

func debug_v140_ready() -> bool:
    return V140_CHARACTER_MOTION_REVISION == 1 \
        and bool(get_meta("hashrace_v140_distance_synced_walk", false)) \
        and PlayerWalker.debug_stride_follows_distance() \
        and debug_v139_ready()
