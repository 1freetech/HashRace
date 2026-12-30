extends SubViewport

# The open land of the region maps: grass, dry prairie, river meadow, oilfield
# dirt, snow and desert sand (shaders/region_ground.gdshader).
#
# region_scenery.gd bakes the flat ground and marks in its alpha which texels
# are open land and of what kind. This viewport draws the finished ground over
# that bake one time, when the map loads, and hands region_map.gd the picture.
# From then on a frame draws one texture, exactly as with the flat ground.

const SHADER := preload("res://shaders/region_ground.gdshader")

## Alpha marks in the baked ground, matched by the K_* constants in the shader.
## Anything built stays fully opaque (255).
const LAWN := 254
const PRAIRIE := 253
const MEADOW := 252
const SOIL := 251
const SNOW := 250
const SAND := 249
## A worn edge (trail verge, headland, river bank) the land grows over.
const SOFT := 248

const MOTIF_SIZE := Vector2i(12, 10)
## d, D shade; l, h light; s, S straw; r, R stone; f, F flower and its heart.
const TONES := ".dDlhsSrRfF"
## Hand-drawn pieces, six for each kind of land in the order of the marks
## above. The last two of each are its flowers or its rare finds.
const MOTIFS: Array = [
    # Lawn: tufts, clover, fallen leaves, wildflowers.
    [
        [".l...l..", ".l.l.l.l", "dl.ldl.l", ".dldldld", "..ddddd."],
        ["l..l", "l.ll", "dldl", ".dd."],
        ["..ll.ll..", ".llhllhl.", ".dlldlld.", "ll.dll.d.", "lhl.dd...", "dld......"],
        [".l....l", ".l.l..l", "dl.l.ld", ".d.ldd.", "...d..."],
        [".f......", "fFf...f.", ".f...fFf", ".d.f..f.", ".dfFf.d.", "...f..d.", "...d...."],
        ["f...f.", "d.f.d.", "..d...", ".f...f", ".d.f.d", "...d.."],
    ],
    # Prairie: seed heads bending with the wind, bunch grass.
    [
        ["....h...h.", "...hl..hl.", "...l.h.l..", "..l.hl.l.h", "..l.l.l.hl", ".l.l..l.l.", ".ld.ldl.l.", "..dDddDdd."],
        [".l.h.l..", "l.ll.l.l", ".lldll.l", ".dlDldl.", "..dddd.."],
        ["..h...", ".hl.h.", ".l.hl.", "l..l..", "l.l..l", "dDdldd", ".ddd.."],
        ["l.l..", ".ll.l", ".dlld", "..dd."],
        [".f....f.", "fFf..fFf", ".f....f.", ".l.f..l.", "l.fFf.l.", "l..f.l..", ".dDdDdd."],
        ["..rr...", ".rrrR..", ".rrRR.r", "ddRRddR", "..ddd.d"],
    ],
    # River meadow: ferns, thick tufts, moss, white blossom.
    [
        ["....l....", ".l..l..l.", "..l.d.l..", "l..ldl..l", ".ll.d.ll.", "...ldl...", "....D...."],
        [".l..l..l.", "ll.ll.l.l", "dl.dl.ldl", ".dlDldld.", ".dDdDdDd.", "..ddddd.."],
        ["..lll....", ".lhlhll..", "ldlldlhl.", ".dldldld.", "..dd.dd.."],
        [".l...l.", ".l.l.l.", "dl.ldl.", ".dDdDd."],
        [".f...f...", "fFf.fFf..", ".f...f.f.", ".d.f.dfFf", "..fFf..f.", "...f...d.", "...d....."],
        ["f..f..", "d..d.f", ".f...d", ".d.f..", "...d.."],
    ],
    # Oilfield dirt: cracks, pebbles, dead stems, dry brush.
    [
        [".DD.........", "D..DD....DD.", ".....DDDD..D", ".......d....", "......d.....", "......d....."],
        [".ll....", "lhlD...", "dDD..l.", "....ldD", "..l..D.", "..D...."],
        ["....s....", ".s..s..s.", "..s.sS.s.", ".s.sSs.s.", "..sSsSs..", "..SsSS...", ".dDDDDd.."],
        ["DDd.......", "...DD...dD", ".....DDD..", "....d.....", "..dd......"],
        ["..rrr...", ".rrrrR..", "rrrrRR..", ".RRRRRr.", ".DDDDrrR", "....dRRD", "......D."],
        ["..s....s.", "s.s.s.s.s", ".ss.s.ss.", "s.sSs.s..", ".sSSSsS..", "..SSSS...", ".dDDDDd.."],
    ],
    # Snow: wind crests, dead grass, tracks, buried stones.
    [
        ["...hhhhh....", ".hh.....hhh.", "hddddddd...h", "...ddddddd.."],
        ["..hhhh......", "hh....hhhh..", ".dddd.....hh", "....ddddddd."],
        ["..s....", "s.s..s.", ".s.ss.s", ".S.SS.S", "hhddShh", "..dddd."],
        ["h....h", "......", "..h...", "......", "h...h."],
        ["d.....", "D..d..", "...D..", "d.....", "D..d..", "...D..", "d.....", "D..d..", "...D.."],
        ["..hhh...", ".hhhhh..", "hhrrhhh.", "hrrRRRhh", ".RRRRRRd", "..ddddd."],
    ],
    # Desert sand: ripples, dry scrub, pebbles, cracked pans, blooms.
    [
        ["..llll......", "ll....lll...", ".dddd....ll.", ".....ddd...."],
        ["...s....", "s..s..s.", ".s.sS.s.", "..sSsS..", ".sSsSs..", "..SSS...", ".ddddd.."],
        [".rr....", "rrrR...", ".RRd.r.", "..dd.Rd", ".r.....", ".Rd...."],
        [".dd.........", "d..dd...ddd.", ".....ddd...d", "......d.....", ".....d......", "...dd......."],
        ["..f.....", ".fFf..f.", "..f..fFf", "s.s...f.", ".sSs.s.s", "..S..sS.", ".ddddddd"],
        ["....ss....", ".s.s..s.s.", "..ssSs.s..", "s..SsSs..s", ".s.SSS.ss.", "..sSSSSs..", ".ddDDDDdd."],
    ],
]

static var _motifs: ImageTexture

## A colour that carries a mark. The quarter keeps the byte exact whether the
## image rounds or truncates.
static func marked(color: Color, mark: int) -> Color:
    return Color(color.r, color.g, color.b, (float(mark) + 0.25) / 255.0)

## What grows on land of this colour, for maps that only give a colour.
static func kind_for(color: Color) -> int:
    if color.v > 0.75 and color.s < 0.20:
        return SNOW
    if color.h > 0.20:
        return MEADOW if color.v < 0.45 else LAWN
    if color.v > 0.65:
        return SAND
    if color.v < 0.45 and color.h < 0.13:
        return SOIL
    return PRAIRIE

static func motif_texture() -> ImageTexture:
    if _motifs != null:
        return _motifs
    var image := Image.create_empty(MOTIF_SIZE.x * 6, MOTIF_SIZE.y * MOTIFS.size(), false, Image.FORMAT_R8)
    for kind in range(MOTIFS.size()):
        for variant in range((MOTIFS[kind] as Array).size()):
            var rows: Array = MOTIFS[kind][variant]
            for y in range(rows.size()):
                var line := String(rows[y])
                for x in range(line.length()):
                    var tone := maxi(TONES.find(line[x]), 0)
                    image.set_pixel(variant * MOTIF_SIZE.x + x, kind * MOTIF_SIZE.y + y, Color((float(tone) + 0.25) / 255.0, 0.0, 0.0))
    _motifs = ImageTexture.create_from_image(image)
    return _motifs

## Draws the finished ground for one map and returns it. world_rect is what the
## baked picture covers. Without a screen the flat ground is returned.
func grow(baked: Texture2D, world_rect: Rect2, layout: Dictionary) -> Texture2D:
    if DisplayServer.get_name() == "headless":
        return baked
    var paint := ShaderMaterial.new()
    paint.shader = SHADER
    paint.set_shader_parameter("base_map", baked)
    paint.set_shader_parameter("motif_map", motif_texture())
    paint.set_shader_parameter("origin", world_rect.position)
    # Each map has its own patches.
    var map_seed := int(layout.get("seed", 7))
    paint.set_shader_parameter("salt", Vector2(float(map_seed % 13), float(map_seed % 7)) * 640.0)
    var colors: Array = layout.get("flowers", [Color("f2f0e6"), Color("f4d35e"), Color("e58fb4")])
    var petals := PackedVector3Array()
    for c: Color in colors.slice(0, 4):
        petals.append(Vector3(c.r, c.g, c.b))
    paint.set_shader_parameter("flowers", petals)
    paint.set_shader_parameter("flower_count", petals.size())
    var canvas := ColorRect.new()
    canvas.size = baked.get_size()
    canvas.material = paint
    size = Vector2i(baked.get_size())
    disable_3d = true
    gui_disable_input = true
    canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
    render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(canvas)
    # Once it is drawn, the flat ground can go: only the finished one is kept.
    RenderingServer.frame_post_draw.connect(canvas.queue_free, CONNECT_ONE_SHOT)
    return get_texture()
