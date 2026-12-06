"""Static contract for the battle-style negotiation screen (v0.191)."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1] / "Godot"
scene = (ROOT / "scenes/NegotiationScene.tscn").read_text()
script = (ROOT / "scripts/negotiation_scene.gd").read_text()
stage = (ROOT / "scripts/negotiation_stage.gd").read_text()
manager = (ROOT / "systems/negotiation_manager.gd").read_text()
world = (ROOT / "scripts/world_v165.gd").read_text()

checks = {
    "stage node": 'name="BattleStage"' in scene,
    "opponent card": 'name="OpponentCard"' in scene and 'name="OpponentMeter"' in scene,
    "player card": 'name="PlayerCard"' in scene and 'name="PlayerMeter"' in scene,
    "four commands": all(f'name="{n}"' in scene for n in ("MakeOfferButton", "CounterOfferButton", "SizeUpButton", "WalkAwayButton")),
    "stage draws both characters": "player_texture" in stage and "opponent_texture" in stage and "CharacterVariants.build_compact_image" in stage,
    "looks applied": "stage.set_looks(_player_look(), _opponent_look())" in script,
    "size up": "func _size_up() -> void:" in script,
    "manager hook": 'negotiation_character_looks' in manager,
    "battle sprites stand still": "CharacterVariants.compact_region(facing, STANDING_POSE)" in stage and "const STANDING_POSE := 0" in stage,
    "dialog portraits": "func _v191_set_portrait(person: int) -> void:" in world,
    "grouped amounts": "func _v191_group_money_labels(node: Node) -> void:" in world,
    "world looks": "func negotiation_character_looks(context: Dictionary) -> Dictionary:" in world,
}
failed = [k for k, ok in checks.items() if not ok]
if failed:
    print("NEGOTIATION BATTLE CONTRACT FAIL:", ", ".join(failed))
    sys.exit(1)
print("NEGOTIATION BATTLE CONTRACT PASS")
