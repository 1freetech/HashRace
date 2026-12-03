"""Extract the four authored angles from the user-supplied HashRace PNG."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw

SOURCE_SIZE = (1254, 1254)
CELL = (590, 500)
# Manually traced in half-resolution coordinates against the original art.
# These outlines exclude backdrop, labels, dividers and the baked outer shadow.
POLYGONS = (
    [(22,231),(22,158),(24,155),(25,83),(43,74),(49,73),(49,54),(61,50),(76,49),(87,50),(87,44),(93,44),(93,24),(96,20),(102,20),(105,25),(105,44),(119,44),(120,35),(131,33),(174,33),(178,35),(195,35),(195,41),(207,41),(208,24),(211,20),(218,21),(220,25),(220,43),(226,44),(229,52),(261,51),(267,54),(269,74),(287,84),(288,150),(291,153),(290,211),(284,213),(284,220),(275,221),(276,231),(266,233),(263,243),(255,244),(255,259),(231,261),(214,258),(203,261),(177,262),(162,264),(144,261),(128,265),(105,264),(100,257),(75,259),(62,256),(43,254),(38,244),(38,232)],
    [(331,231),(330,179),(332,152),(341,145),(342,92),(349,83),(356,80),(364,86),(366,36),(369,32),(375,33),(379,37),(379,84),(389,81),(393,72),(401,70),(405,57),(414,51),(531,51),(541,57),(547,70),(552,72),(555,84),(560,84),(559,37),(563,32),(568,32),(573,37),(573,87),(583,86),(589,91),(592,132),(598,138),(600,145),(607,146),(611,158),(611,233),(600,234),(594,240),(580,243),(573,246),(541,245),(530,246),(518,246),(514,249),(501,249),(498,246),(478,246),(470,251),(451,247),(442,247),(435,251),(422,247),(399,247),(386,246),(376,248),(359,244),(352,240),(344,238),(339,231)],
    [(14,489),(12,465),(15,457),(21,451),(21,433),(24,429),(25,410),(30,402),(39,399),(49,393),(50,360),(54,355),(59,356),(64,360),(65,394),(70,393),(70,347),(74,341),(80,342),(83,346),(83,373),(91,371),(100,377),(105,391),(118,393),(124,382),(165,381),(166,378),(236,378),(242,385),(250,388),(269,390),(270,382),(276,379),(283,382),(286,387),(287,434),(292,445),(294,488),(298,495),(296,545),(291,549),(274,552),(261,552),(261,562),(249,567),(223,565),(218,553),(147,556),(134,552),(117,555),(54,555),(48,552),(35,551),(31,541),(27,532),(28,501),(20,498),(18,490)],
    [(332,540),(331,516),(333,505),(339,502),(339,462),(335,457),(336,446),(341,443),(343,381),(348,379),(355,381),(358,390),(363,391),(366,385),(447,386),(453,381),(522,380),(524,375),(531,371),(552,372),(555,375),(558,345),(562,341),(568,342),(573,346),(573,355),(578,355),(584,360),(585,402),(597,406),(604,414),(605,455),(611,458),(613,474),(612,500),(605,503),(603,548),(598,551),(595,559),(568,558),(548,562),(492,562),(470,560),(414,557),(404,552),(394,554),(355,556),(353,545),(338,544)],
)


def extract(source: Path, output: Path) -> None:
    original = Image.open(source).convert("RGBA")
    if original.size != SOURCE_SIZE:
        raise ValueError(f"Expected {SOURCE_SIZE}, found {original.size}")
    atlas = Image.new("RGBA", (CELL[0] * 2, CELL[1] * 2))
    for i, outline in enumerate(POLYGONS):
        mask = Image.new("L", SOURCE_SIZE)
        ImageDraw.Draw(mask).polygon([(2 * x, 2 * y) for x, y in outline], fill=255)
        bounds = mask.getbbox()
        sprite = original.crop(bounds)
        sprite.putalpha(mask.crop(bounds))
        x = i % 2 * CELL[0] + (CELL[0] - sprite.width) // 2
        y = i // 2 * CELL[1] + CELL[1] - sprite.height - 2
        atlas.alpha_composite(sprite, (x, y))
    output.parent.mkdir(parents=True, exist_ok=True)
    # The hall is normally drawn below 200 world pixels wide. Keep more native
    # pixels than that and preserve the traced alpha with a game-sized atlas.
    atlas = atlas.resize((590, 500), Image.Resampling.NEAREST)
    atlas.quantize(colors=192, method=Image.Quantize.FASTOCTREE).save(output, optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    extract(args.source, args.output)
