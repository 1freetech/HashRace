"""Build Rook Calder's original twelve-frame, transparent pixel atlas."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "Godot/art/sprites/rook_calder_12frame.png"
INK, SUIT, LIGHT = "#172332", "#393454", "#5a5277"
VEST, EDGE, TAPE = "#d36838", "#8b3f2a", "#dbe990"
HAT, HI, DARK = "#e7bd56", "#ffdf82", "#a97731"
SKIN, SHADE = "#9e634b", "#643d3a"

def pose(face, step):
    im = Image.new("RGBA", (40, 60))
    d = ImageDraw.Draw(im)
    def rect(x, y, w, h, c):
        d.rectangle((x, y, x+w-1, y+h-1), fill=c)
    for x, swing in [(12, step), (21, -step)]:
        dx = swing // 2 if face == "left" else 0
        dy = swing if face != "left" else 0
        rect(x+dx, 39+dy, 8, 15, INK)
        rect(x+1+dx, 41+dy, 6, 10, SUIT)
        rect(x+1+dx, 49+dy, 6, 2, LIGHT)
        rect(x-1+dx, 53+dy, 10, 4, INK)
        rect(x+dx, 53+dy, 7, 1, LIGHT)
    d.polygon([(10,28),(15,22),(25,22),(30,28),(29,43),(11,43)], fill=INK)
    d.polygon([(12,28),(16,24),(24,24),(28,28),(27,41),(13,41)], fill=VEST)
    rect(13, 37, 14, 3, EDGE)
    rect(13, 34, 14, 2, TAPE)
    for x, swing in [(8, -step), (28, step)]:
        rect(x, 28+swing, 5, 14, INK)
        rect(x+1, 30+swing, 3, 9, SUIT)
        rect(x+1, 40+swing, 4, 3, SKIN)
    if face == "up":
        rect(16, 27, 8, 3, TAPE)
        rect(16, 38, 8, 4, SUIT)
    elif face == "down":
        rect(19, 25, 2, 16, EDGE)
        rect(15, 26, 2, 9, TAPE)
        rect(23, 26, 2, 9, TAPE)
        rect(22, 38, 5, 4, SUIT)
    else:
        rect(14, 29, 3, 6, TAPE)
        rect(9, 34-step, 9, 7, INK)
        rect(10, 35-step, 6, 4, "#9abdd0")
        rect(11, 35-step, 5, 1, "#d5f0d1")
    rect(16, 20, 8, 6, INK)
    rect(17, 20, 6, 4, SHADE if face == "up" else SKIN)
    rect(13, 12, 14, 10, INK)
    if face != "up":
        rect(14, 13, 12, 8, SKIN)
        if face == "down":
            rect(15, 16, 3, 2, INK)
            rect(22, 16, 3, 2, INK)
            rect(18, 20, 5, 1, SHADE)
        else:
            rect(13, 16, 4, 2, INK)
            rect(12, 18, 3, 2, SKIN)
            rect(23, 16, 3, 4, SHADE)
    d.polygon([(10,14),(11,9),(14,5),(24,5),(28,8),(29,14),(31,15),(31,17),(9,17),(9,15)], fill=INK)
    d.polygon([(12,13),(13,10),(16,7),(23,7),(26,9),(27,13),(30,14),(30,15),(10,15),(10,14)], fill=HAT)
    rect(19 if face == "down" else 16, 7, 2, 5, HI)
    rect(12, 15, 16, 1, DARK)
    if face == "up":
        rect(16, 14, 8, 2, SHADE)
    return im.resize((160,240), Image.Resampling.NEAREST)

atlas = Image.new("RGBA", (480,960))
images = []
for row, face in enumerate(["down", "left", "right", "up"]):
    for col, stride in enumerate([0,3,-3]):
        image = pose("left" if face == "right" else face, stride)
        if face == "right":
            image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        images.append(image.tobytes())
        atlas.paste(image, (160*col,240*row))
assert len(set(images)) == 12
atlas.save(OUT, optimize=True)
