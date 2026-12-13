"""v0.093 start-menu preview and UI cleanup regression contract."""
from pathlib import Path
import re

from world_script_contract import active_world_scripts

ROOT = Path(__file__).resolve().parents[1]
version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
scene = (ROOT / "Godot/scenes/world.tscn").read_text(encoding="utf-8")
setup = (ROOT / "Godot/scripts/campaign_setup.gd").read_text(encoding="utf-8")
preview = (ROOT / "Godot/scripts/character_preview.gd").read_text(encoding="utf-8")
widget = (ROOT / "Godot/scripts/mining_ops_widget.gd").read_text(encoding="utf-8")
compact = (ROOT / "Godot/scripts/world_ui_compact.gd").read_text(encoding="utf-8")
overworld = (ROOT / "Godot/scripts/world_overworld.gd").read_text(encoding="utf-8")
campaign = (ROOT / "Godot/scripts/world_campaign.gd").read_text(encoding="utf-8")
release = (ROOT / "Godot/scripts/world_v093.gd").read_text(encoding="utf-8")

assert re.fullmatch(r"v0\.\d{3}", version), version
version_number = int(version.rsplit(".", 1)[1])
assert version_number >= 93, f"v0.093 feature contract requires v0.093 or newer, got {version}"
live_scripts = active_world_scripts()
assert 'ext_resource path="res://scripts/world_v165.gd" type="Script" id="1_world"' in scene
assert "res://scripts/world_v093.gd" in live_scripts, "v0.093 start/UI gameplay must remain live"
assert 'preload("res://scripts/character_preview.gd")' in setup
assert 'character_preview.name = "CharacterPreview"' in setup
assert "character_preview.set_character(" in setup
assert "scouter_color_idx" in setup and "scouter_eye_idx" in setup
assert "ACTUAL PLAYER PREVIEW" in preview
assert "func set_character(" in preview
assert "CharacterCustomization.skin_tone" in preview
assert "DefaultPlayerSheet.build_customized_texture" in preview
assert "suit_color_idx" in preview and "SUIT_COLORS" in setup
# v0.193: any number of years (free entry + quick picks + Until 2140).
assert "MAX_CAMPAIGN_YEARS: int = 10000" in setup
assert "years_spin.max_value = MAX_CAMPAIGN_YEARS" in setup
assert "UNTIL 2140" in setup

assert 'const BASE_SIZE := Vector2(528.0, 248.0)' in widget
assert 'const MIN_SIZE := Vector2(420.0, 208.0)' in widget
assert 'const HEADER_H: float = 44.0' in widget

assert "overworld_header_panel" in compact
assert "overworld_header_panel.visible = false" in compact
assert "debug_overworld_header_removed" in compact
assert "debug_v093_ready" in release
assert "MAX_CAMPAIGN_YEARS: int = 10000" in overworld
assert "MAX_CAMPAIGN_YEARS := 100" in campaign

print("v0.093 start-menu preview / thin dashboard / overworld-header / any-length campaign contract PASS")
