"""v0.196: every pop-up screen has an X button and Esc closes it; only Woman/Man genders."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
world = (ROOT / "Godot/scripts/world_v165.gd").read_text()
custom = (ROOT / "Godot/scripts/character_customization.gd").read_text()

for needle in ["_v196_install_close_buttons", "V196CloseButton", "KEY_ESCAPE", "close_top_screen",
               '"dialog_panel"', '"WardrobeLayer"', "_negotiation_is_active()"]:
    assert needle in world, needle
assert '"neutral"' not in custom and "Neutral" not in custom
assert '{"id":"woman", "name":"Woman"}' in custom and '{"id":"man", "name":"Man"}' in custom
print("V196 CLOSE + GENDER CONTRACT PASS")
