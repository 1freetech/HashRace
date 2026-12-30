#!/usr/bin/env python3
"""Prevent the full Hash Race gameplay chain from reverting the approved walk fix."""
import re
from pathlib import Path

from world_script_contract import active_world_scripts

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "Godot/scripts"

def read(path):
    return (SCRIPTS / path).read_text(encoding="utf-8")

def main():
    overworld = read("world_overworld.gd")
    movement = read("player_walker.gd")
    sheet = read("default_player_sprite_sheet.gd")
    rpg = read("world_rpg_strategy.gd")
    world_player = read("world_v121.gd")
    palette_player = read("world_v144.gd")
    visual = read("default_player_visual.gd")
    validator = read("validate_player_walk_motion.gd")
    assert "const WALK_SPEED: float = PlayerWalker.SPEED" in overworld
    assert "const SPEED: float = 144.0" in movement
    assert "const STRIDE_DISTANCE: float = 60.0" in movement
    assert "const WALK_FRAME_COUNT := 8" in read("character_variants.gd")
    assert "const SETTLE_SECONDS" in movement and "PASSING_FRAMES" in movement
    assert "rep_pos = walker.tick(delta, rep_pos, _walk_input(), _walk_grid())" in overworld
    assert not (SCRIPTS / "rpg_movement.gd").exists(), "old walk helper must stay deleted"
    assert "WALK_FRAME_COUNT := 4" in sheet
    assert "WALK_FPS := 8.0" in sheet
    assert "EFFECTIVE_FRAME_COUNT := 20" in sheet
    # Stride, pass, stride, pass per facing (two steps per 72 px cycle).
    for facing, order in {"down": [1, 3, 2, 4], "left": [2, 3, 5, 4], "right": [5, 2, 6, 4], "up": [1, 4, 3, 5]}.items():
        assert f'"{facing}": {order}' in sheet
    assert "for source_index in WALK_SOURCE_ORDER[facing]:" in sheet
    # Only the walker moves the player; no layer may push rep_pos per frame.
    assert "func _on_player_walked(moved: Vector2)" in rpg
    assert "resolve_axis_motion" not in rpg
    assert "phase = fposmod(phase + moved.length() * TAU / STRIDE_DISTANCE, TAU)" in movement
    assert "DefaultPlayerSheet.walk_frame(moving, rep_step_phase)" in world_player
    assert "DefaultPlayerSheetV144.walk_frame(moving, rep_step_phase)" in palette_player
    assert "var built: SpriteFrames = DefaultPlayerSheet.build_frames()" in visual
    assert "HASH RACE WALK MOTION PASS" in validator
    live_scripts = active_world_scripts()
    for required in ["res://scripts/world_v121.gd", "res://scripts/world_v144.gd", "res://scripts/world_v165.gd"]:
        assert required in live_scripts, f"walk/render gameplay layer is not live: {required}"
    assert 'res://scripts/world_v165.gd' in (ROOT / "Godot/scenes/world.tscn").read_text()
    print("HASH RACE WALK CONTRACT PASS: full gameplay chain retains 144 px/s and the eight-pose, 60 px distance-synced cycle")

if __name__ == "__main__":
    main()
