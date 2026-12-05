"""Render original brand-neutral Juno Kade pixel poses, preserving the foot anchor."""
from pathlib import Path
from PIL import Image, ImageDraw
OUT = Path(__file__).resolve().parent.parent / "Godot/art/sprites/juno_kade_12frame.png"
# v0.190 site PPE: blue engineer's hard hat, lime hi-vis vest, field pack.
HAT="#2f6fd6"; HAT_HI="#6fa0ee"; HAT_LO="#1d4a96"; VEST="#c6f03a"; VEST_LO="#93b52a"; REFL="#dfe6ee"; PACK="#2c3e63"; PACK_HI="#3f5785"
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
    if face==3:
        # Field pack over the back.
        r(13,25,14,16,INK); r(14,26,12,14,PACK); r(14,26,12,2,PACK_HI); r(15,33,10,1,INK); r(18,36,4,1,GOLD)
    else:
        # Hi-vis vest panels with reflective bands.
        r(11,26,7,16,VEST); r(22,26,7,16,VEST); r(11,38,7,3,VEST_LO); r(22,38,7,3,VEST_LO)
        r(11,32,7,1,REFL); r(22,32,7,1,REFL); r(11,36,7,1,REFL); r(22,36,7,1,REFL)
        r(13,24,2,8,REFL); r(25,24,2,8,REFL)
        r(19,25,2,18,INK); r(19,32,2,3,GOLD)
    for x,s in [(8,step),(28,-step)]:
        r(x,27+s,5,14,INK);r(x+1,28+s,4,11,STEEL);r(x+1,38+s,4,2,GOLD);r(x+1,41+s,4,3,SKIN)
    r(16,20,8,6,INK);r(17,21,6,4,SHADE)
    if face==3:
        r(12,8,16,12,HAIR);r(13,9,14,5,STEEL);r(14,18,12,4,HAIR);r(17,21,6,2,WHITE)
        # Hard hat from behind.
        d.polygon([(11,10),(13,4),(16,2),(24,2),(27,4),(29,10)],fill=INK); r(13,4,14,6,HAT); r(14,3,12,2,HAT_HI); r(19,3,2,7,HAT_HI)
        r(9,10,22,2,INK); r(10,10,20,1,HAT_LO)
    else:
        r(12,8,16,13,INK); r(13,10,14,12,SKIN)
        d.polygon([(11,12),(11,8),(14,6),(26,6),(29,9),(27,13),(22,10),(16,12)],fill=HAIR)
        r(13,8,12,2,STEEL); r(14,19,12,2,SHADE)
        # Hard hat: dome, ridge and brim (forward peak in profile).
        d.polygon([(11,10),(13,4),(16,2),(24,2),(27,4),(29,10)],fill=INK); r(13,4,14,6,HAT); r(14,3,12,2,HAT_HI); r(19,3,2,7,HAT_HI)
        if face==0:
            r(9,10,22,2,INK); r(10,10,20,1,HAT_LO); r(22,5,3,2,"#ffffff")
        else:
            r(6,10,24,2,INK); r(7,10,22,1,HAT_LO)
            # Field pack behind the shoulders.
            r(29,26,6,14,INK); r(30,27,4,12,PACK); r(30,27,4,1,PACK_HI)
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
