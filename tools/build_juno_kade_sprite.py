"""Render original brand-neutral Juno Kade pixel poses, preserving the foot anchor."""
from pathlib import Path
from PIL import Image, ImageDraw
OUT = Path(__file__).resolve().parent.parent / "Godot/art/sprites/juno_kade_12frame.png"
INK="#101a24"; STEEL="#223d50"; COAT="#2d5b74"; LIGHT="#547e92"; SKIN="#c18468"; SHADE="#814e47"; WHITE="#ede5cc"; GOLD="#e0a04c"; TEAL="#81e0d1"; HAIR="#2c2230"
def tile(face, step):
    im=Image.new("RGBA",(40,60)); d=ImageDraw.Draw(im)
    def r(x,y,w,h,c): d.rectangle((x,y,x+w-1,y+h-1),fill=c)
    # Body proportions, ankle pivots, hem and cuff cues are common across views.
    legs = ((13, step), (21,-step))
    for x,s in legs:
        sy=s if face in (0,3) else 0; sx=s if face in (1,2) else 0
        r(x+sx,42+sy,7,13-sy,INK); r(x+sx+1,43+sy,5,10-sy,STEEL)
        r(x+sx-1,54,9,4,INK); r(x+sx,55,6,1,LIGHT)
    d.polygon([(10,40),(11,27),(16,22),(24,22),(29,27),(30,40),(26,45),(14,45)],fill=INK)
    d.polygon([(11,39),(13,28),(17,24),(23,24),(27,28),(29,39),(25,43),(15,43)],fill=COAT)
    r(15,25,5,16,LIGHT); r(19,25,2,18,INK); r(19,32,2,3,GOLD)
    for x,s in [(8,step),(28,-step)]:
        r(x,27+s,5,14,INK);r(x+1,28+s,4,11,STEEL);r(x+1,38+s,4,2,GOLD);r(x+1,41+s,4,3,SKIN)
    r(16,20,8,6,INK);r(17,21,6,4,SHADE)
    if face==3:
        r(12,8,16,12,HAIR);r(13,9,14,5,STEEL);r(14,18,12,4,HAIR);r(17,21,6,2,WHITE)
        r(15,29,10,2,GOLD);r(23,34,5,5,STEEL)
    else:
        r(12,8,16,13,INK); r(13,10,14,12,SKIN)
        d.polygon([(11,12),(11,8),(14,6),(26,6),(29,9),(27,13),(22,10),(16,12)],fill=HAIR)
        r(13,8,12,2,STEEL); r(14,19,12,2,SHADE)
        if face==0:
            r(13,14,14,4,INK); r(14,15,4,2,TEAL);r(22,15,4,2,TEAL)
            r(20,20,3,1,INK);r(17,24,6,2,WHITE);r(23,30,4,4,GOLD);r(24,31,2,1,INK)
        else:
            # Left profile is mirrored for right after drawing the earpiece.
            r(11,14,7,3,INK);r(12,15,5,1,TEAL);r(12,18,3,3,SKIN)
            r(22,14,5,5,STEEL);r(23,15,3,1,GOLD);r(12,30,6,3,WHITE)
            if face==2: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    return im.resize((160,240),Image.Resampling.NEAREST)
atlas=Image.new('RGBA',(480,960))
for face in range(4):
    for col,step in enumerate((0,3,-3)): atlas.paste(tile(face,step),(160*col,240*face))
assert len({tile(f,s).tobytes() for f in range(4) for s in (0,3,-3)})==12
atlas.save(OUT,optimize=True)
