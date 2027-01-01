#!/usr/bin/env python3
"""Fishing: the pictures match their generator and the lists agree.

Source checks always run. With numpy and pillow present, the pictures are
painted again and compared.
"""
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
try:
    import generate_fishing_art as art  # noqa: E402
except ModuleNotFoundError:  # The bare "all contracts" loop has no numpy/pillow.
    art = None


def main() -> None:
    painter = (ROOT / "tools/generate_fishing_art.py").read_text(encoding="utf-8")
    rules = (ROOT / "Godot/systems/fishing.gd").read_text(encoding="utf-8")
    species = rules[rules.index("const SPECIES"):rules.index("static func rod(")]
    ids = re.findall(r'^    \{"id": "(\w+)"', species, re.M)
    painted = re.findall(r'^    dict\(id="(\w+)"', painter, re.M) + re.findall(r'\("(\w+)", paint_\w+\)', painter.split("THINGS = ")[1].split("\n")[0])
    assert ids and ids == painted, "SPECIES must be in the order of the fish picture"
    drawing = (ROOT / "Godot/scripts/fishing_art.gd").read_text(encoding="utf-8")
    tackle = re.findall(r'"(\w+)"', re.search(r"const TACKLE: Array = \[(.*?)\]", drawing).group(1))
    rods = re.findall(r'^    \("(\w+)", "\w{6}"', painter, re.M)
    assert tackle == rods + ["worm", "lure", "dough", "cooler", "bobber"], "TACKLE must be in the order of the tackle picture"
    assert "const CELL := Vector2(112.0, 64.0)" in drawing and "CELL = (112, 64)" in painter
    if art is not None:
        assert painted == art.catch_ids() and tackle == [name for name, _ in art.TACKLE]
        # Every fish fits its cell with room for the outline.
        for spec in art.FISH:
            box = art.paint(spec).getbbox()
            assert box and box[0] >= 1 and box[1] >= 1 and box[2] <= art.CELL[0] - 1 and box[3] <= art.CELL[1] - 1, f"{spec['id']} runs off its cell: {box}"
        subprocess.run([sys.executable, str(ROOT / "tools/generate_fishing_art.py"), "--check"], check=True)
    # Both maps host it, and nothing in it touches the company's money but the
    # price of a rod.
    for host in ("world_v165.gd", "region_map.gd"):
        text = (ROOT / "Godot/scripts" / host).read_text(encoding="utf-8")
        for hook in ("fishing_water_at", "fishing_place", "fishing_can_stand", "fishing_free", "fishing.draw_figure(self)", "fishing.advance("):
            assert hook in text, f"{host} is missing {hook}"
    for name in ("systems/fishing.gd", "scripts/fishing_spot.gd", "scripts/fishing_hud.gd", "scripts/fishing_art.gd"):
        assert '"cash"' not in (ROOT / "Godot" / name).read_text(encoding="utf-8"), f"{name} must not move money"
    print("FISHING CONTRACT PASS" + ("" if art is not None else " (source checks; painting again needs numpy + pillow)"))


if __name__ == "__main__":
    main()
