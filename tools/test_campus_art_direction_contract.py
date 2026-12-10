#!/usr/bin/env python3
"""Contract for the live campus art-direction pass.

The live campaign renders terrain with a full-map shader driven by the same
tile map as navigation, uses the generated facility sheet, adds scenery and
equipment yards, and frames the view with a screen-space vignette.
"""
from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "Godot"


def read(rel: str) -> str:
    return (GODOT / rel).read_text()


def main() -> None:
    terrain = read("shaders/campus_terrain.gdshader")
    for token in ["uniform sampler2D tile_map", "grass_color", "road_color", "water_color", "forest_color", "texelFetch"]:
        assert token in terrain, f"terrain shader missing {token}"

    layer = read("scripts/campus_terrain_layer.gd")
    assert "show_behind_parent = true" in layer
    assert "Image.FORMAT_R8" in layer

    world = read("scripts/world_v165.gd")
    for token in [
        "_build_campus_terrain_layer",
        "if _campus_terrain_live():",
        "_build_campus_scenery",
        "_draw_campus_ground_scenery()",
        "_draw_campus_front_trees()",
        "func _v157_draw_campus_ground(_origin: Vector2) -> void:",
        "func _v128_draw_command_hut(",
        "func _v168_container_position(",
        "hashrace_campus_terrain_shader",
    ]:
        assert token in world, f"world_v165 missing {token}"

    scenery = read("scripts/campus_scenery.gd")
    for token in ["KIND_OAK", "KIND_PINE", "draw_equipment_yard", "draw_dock"]:
        assert token in scenery

    atmosphere = read("scripts/campus_atmosphere.gd")
    assert "extends CanvasLayer" in atmosphere and "layer = 1" in atmosphere

    polish = read("scripts/gameplay_visual_polish_sprites.gd")
    assert 'get_meta("hashrace_campus_terrain_shader", false)' in polish

    labels = read("scripts/world_texture_spacing.gd")
    assert "func _draw_world_nameplate(" in labels

    # The committed facility sheet must be exactly what the generator emits.
    spec = importlib.util.spec_from_file_location("sheet", ROOT / "tools/generate_facility_buildings_sheet.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    generated = module.to_svg(module.render())
    committed = (GODOT / "art/buildings/facility_buildings_sheet.svg").read_text()
    assert generated == committed, "facility_buildings_sheet.svg is stale; run tools/generate_facility_buildings_sheet.py"
    assert 'width="480" height="384"' in committed

    variants = module.to_svg(module.render(module.RIVAL_VARIANTS), len(module.RIVAL_VARIANTS), 1)
    assert variants == (GODOT / "art/buildings/rival_hq_variants.svg").read_text(), "rival_hq_variants.svg is stale"

    # Streets: sidewalks, crosswalks at intersections, barricaded dead ends.
    for token in ["is_intersection", "Crosswalks on the approach", "Dead ends get a striped barricade", "Concrete sidewalk"]:
        assert token in terrain, f"terrain shader missing {token}"
    assert "KIND_LAMP" in scenery and "_place_campus_street_lights" in world

    # Battery storage no longer uses the near-empty atlas cell.
    assert (GODOT / "art/energy/battery_storage.png").exists()
    assert 'asset_id == "battery" and _campus_battery_texture() != null' in world

    # Gas, hydro and nuclear plants draw dedicated sprites, not atlas cells.
    for plant in ["gas_turbine", "hydro_turbine", "nuclear_smr"]:
        assert (GODOT / f"art/energy/{plant}.png").exists(), f"missing {plant} sprite"
    assert "CAMPUS_PLANT_SPRITES" in world and "func _v117_draw_energy_module(" in world
    # The Hydro Dam stands on the lake shore, not on the inland energy site.
    assert "func _hydro_shore_point(" in world and "_draw_shore_hydro_dam()" in world
    # A river carries water from the north-east lake through the dam to the south lake.
    for token in ["func _carve_hydro_river(", "_block_hydro_river()", "_draw_hydro_river_bridges()"]:
        assert token in world, f"world_v165 missing {token}"

    v159 = read("scripts/world_v159.gd")
    assert "FacilityBuildingSheet.rival_variant(entity)" in v159
    assert "Run the walkway on to the sidewalk" in v159

    catalog = read("scripts/facility_building_sheet.gd")
    assert "RIVAL_VARIANT_COUNT" in catalog
    assert "CONTENT_SPAN" in catalog and "DOOR_X" in catalog
    print("CAMPUS ART DIRECTION CONTRACT PASS")


if __name__ == "__main__":
    main()
