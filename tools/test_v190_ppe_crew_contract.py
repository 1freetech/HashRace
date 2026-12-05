#!/usr/bin/env python3
"""v0.190 contract: PPE crew, buyable site gear, site safety, full data center.

* Every character is built in workwear; site PPE (
  safety glasses, hearing protection, safety-toe boots, gloves) and the
  scouter are buyable items drawn on the player only while worn, and the
  player starts with a backpack and no scouter.
* Sites check the PPE their profile requires; institutions list their own
  equipment; the HQ audits every Bitcoin mining data center system.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "Godot"


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> None:
    ppe = read("Godot/scripts/ppe_catalog.gd")
    for item in ["safety_glasses", "earmuffs", "leather_gloves", "cut_gloves", "insulated_gloves",
                 "steel_toe_boots", "composite_toe_boots", "field_backpack", "scouter", "arc_flash_kit", "loto_kit",
                 "voltage_tester", "gas_monitor", "fall_harness", "cleanroom_suit", "esd_strap", "first_aid_kit"]:
        assert f'"id":"{item}"' in ppe, item
    assert "hivis_vest" not in ppe and '"hivis"' not in ppe, "the hi-vis vest is not part of the player model"
    assert 'const STARTER_ITEMS := ["field_backpack"]' in ppe, "players start with only the backpack"
    for profile in ["mining", "electrical", "construction", "power_plant", "fab", "field", "office"]:
        assert f'"{profile}":' in ppe, profile
    assert '"hq":"mining"' in ppe and '"rival":"mining"' in ppe
    for key in ["machines", "power", "bank", "land", "utility", "infra", "semi", "finance", "food", "sports", "energy", "treasury"]:
        assert re.search(rf'"{key}":\[', ppe), f"institution equipment for {key}"

    # The catalog covers a whole mining data center and every file is registered.
    library = read("Godot/data/item_library.gd")
    files = sorted(p.name for p in (GODOT / "data/items").glob("*.tres"))
    assert len(files) >= 66, len(files)
    for name in files:
        assert f'"{name}"' in library, f"{name} missing from ITEM_FILES"
    audit = read("Godot/scripts/datacenter_audit.gd")
    ids = {p.stem for p in (GODOT / "data/items").glob("*.tres")}
    for found in re.findall(r'"items":\[([^\]]*)\]', audit):
        for item in re.findall(r'"([a-z0-9_]+)"', found):
            assert item in ids, f"audit references unknown item {item}"
    assert audit.count('{"id":') >= 14

    world = read("Godot/scripts/world_v165.gd")
    for token in ["func _open_entity(idx: int)", "_open_site_safety_check", "_v190_gear_up_and_enter", "_v190_enter_without_ppe",
                  "_ppe_uptime_adjustment", "_v190_open_site_audit", "SCOUTER SCAN", "debug_v190_ppe_ready", "SITE SUPPLY (PPE)"]:
        assert token in world, token
    assert "clampf(base - _equipment_uptime_penalty() + _ppe_uptime_adjustment(), 0.60, 0.999)" in world

    wardrobe = read("Godot/scripts/world_customization.gd")
    for token in ["player[\"gear\"] = PpeCatalog.new_gear_state()", "SITE SUPPLY // GEAR LOCKER", "_gear_up_for_site", "_cycle_gear_color", "_show_report_panel"]:
        assert token in wardrobe, token

    setup = read("Godot/scripts/campaign_setup.gd")
    assert "scouter_color_option.visible = false" in setup and "scouter_eye_option.visible = false" in setup
    assert '"WORK SHIRT"' in setup

    variants = read("Godot/scripts/character_variants.gd")
    assert "player_gear_layers.png" in variants and "_apply_gear" in variants and "mask[mi] >> 4" in variants
    palettes = read("Godot/scripts/character_palettes.gd")
    assert 'const GEAR_LAYERS: Array = ["pack_back", "pack_front", "glasses", "scouter"]' in palettes
    assert '"helmet"' not in palettes and '"scouter":false' in palettes and palettes.count('"scouter":true') <= 5
    assert "hard_hat" not in ppe and "buy_lens" in ppe and "LENS_COST" in ppe

    # Every NPC is the player model: named crew and campus roles come from the
    # generator with idle + the four-pose walk cycle (no faceless silhouettes).
    try:
        from PIL import Image
    except ModuleNotFoundError:  # the bare contract loop has no pillow
        Image = None
    for stem in [] if Image is None else ["hashrace_field_operator_16frame", "juno_kade_12frame", "imani_vale_12frame", "rook_calder_12frame"]:
        assert Image.open(GODOT / f"art/sprites/{stem}.png").size == (800, 960), stem
    assert Image is None or Image.open(GODOT / "art/characters/campus_role_atlas.png").size == (3200, 1920)
    assert "fill_rect" not in read("Godot/scripts/campus_npc_art.gd"), "role NPCs must not be procedural silhouettes"
    motion = read("Godot/scripts/campus_npc_motion.gd")
    assert "STRIDE_PER_POSE" in motion and "distance_walked / STRIDE_PER_POSE" in motion
    assert (GODOT / "art/characters/player_gear_layers.png").exists()
    assert "single-eye scanner visor" not in read("Godot/scripts/world_towns.gd")
    proof = read("Godot/scripts/capture_ppe_crew.gd")
    assert "PPE CREW PROOF PASS" in proof
    workflow = read(".github/workflows/ppe-crew-proof.yml")
    assert "capture_ppe_crew.gd" in workflow
    # Negotiation table: real portraits, literal offers, live likelihood meter.
    scene = read("Godot/scripts/negotiation_scene.gd")
    for token in ["OfferInput", "_parse_money", "_deal_likelihood", "_reservation_price", "DEAL LIKELIHOOD", "_install_portrait",
                  "_bust_region", "_act(", "PATIENCE_ROUNDS", "MATCH ASK", "_make_offer", "_counter_offer", "_walk_away"]:
        assert token in scene, token
    assert "negotiation_portraits" in read("Godot/systems/negotiation_manager.gd")
    assert "func negotiation_portraits(context: Dictionary)" in world and "_v190_crew_portrait" in world
    assert "debug_type_offer" in read("Godot/scripts/capture_negotiation_scene.gd")
    print("V0.190 PPE CREW CONTRACT PASS")


if __name__ == "__main__":
    main()
