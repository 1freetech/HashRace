"""Pack the source transparent 3x4 Imani Vale character art for Godot."""
import argparse
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path)
parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parents[1] / "Godot/art/sprites/imani_vale_12frame.png")
args = parser.parse_args()
source = Image.open(args.source).convert("RGBA")
packed = Image.new("RGBA", (480, 960))
for row in range(4):
    for col in range(3):
        panel = source.crop((round(col*source.width/3), round(row*source.height/4),
                             round((col+1)*source.width/3), round((row+1)*source.height/4)))
        box = panel.getchannel("A").point(lambda a: 255 if a > 80 else 0).getbbox()
        if not box or box[0] <= 2 or box[1] <= 2 or box[2] >= panel.width-2 or box[3] >= panel.height-2:
            raise ValueError(f"Frame {row}, {col} is empty or clipped")
        panel = panel.crop(box)
        height = 208
        width = round(panel.width * height / panel.height)
        panel = panel.resize((width, height), Image.Resampling.NEAREST)
        packed.paste(panel, (col*160 + (160-width)//2, row*240 + 232-height))
packed.save(args.out, optimize=True)
