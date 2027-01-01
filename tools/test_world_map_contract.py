#!/usr/bin/env python3
"""The painted world map: every region on the board has its own landmark and
minimap picture, the committed art is what the painter makes, and the map
screen shows it above the clock."""
import importlib.util
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "Godot"


def main() -> None:
    painter_text = (ROOT / "tools/generate_world_map.py").read_text()
    catalog = (GODOT / "scripts/region_catalog.gd").read_text()
    grid = catalog[catalog.index("const GRID_CELL"):catalog.index("const LINKS")]
    regions = re.findall(r'"(\w+)": Vector2i\(', grid)
    assert len(regions) >= 21, "the board lost regions"
    for name in regions:
        assert f"def draw_{name}(" in painter_text, f"{name} has no landmark on the world map"

    screen = (GODOT / "scripts/region_world_map.gd").read_text()
    for token in ["art/map/world_map.png", "art/map/world_map_night.png", "art/map/minimap.png", "world_map_data.gd"]:
        assert token in screen, f"the map screen does not use {token}"
    clock_layer = int(re.search(r"clock_layer\.layer = (\d+)", (GODOT / "scripts/world_v165.gd").read_text())[1])
    map_layer = int(re.search(r"map_layer\.layer = (\d+)", (GODOT / "scripts/world_v193.gd").read_text())[1])
    assert map_layer > clock_layer, "the clock covers the world map"

    try:
        from PIL import Image
    except ModuleNotFoundError:
        print("pillow is missing: world map art not compared")
    else:
        spec = importlib.util.spec_from_file_location("world_map", ROOT / "tools/generate_world_map.py")
        painter = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(painter)
        assert set(painter.ICONS) == set(regions), "minimap pictures do not match the board"
        for name, rows in painter.ICONS.items():
            assert len(rows) == painter.ICON_H and all(len(r) == painter.ICON_W for r in rows), f"{name}'s minimap picture has the wrong size"
        stale = "is stale; run tools/generate_world_map.py"
        for name, made in painter.render().items():
            if name == "data":
                assert made == (GODOT / "scripts/world_map_data.gd").read_text(), "world_map_data.gd " + stale
                continue
            saved = Image.open(GODOT / f"art/map/{name}.png").convert("RGBA")
            picture = made.convert("RGBA")
            assert saved.size == picture.size and saved.tobytes() == picture.tobytes(), f"{name}.png {stale}"
    print("WORLD MAP CONTRACT PASS")


if __name__ == "__main__":
    main()
