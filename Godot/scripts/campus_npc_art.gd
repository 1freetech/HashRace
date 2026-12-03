extends RefCounted
## Six original occupational silhouettes from PR #126. Pixel frames stay
## 160 × 240 with a shared 232 px foot anchor, just like the player sheet.

const ROLE_PALETTES := [
    {"skin": Color("6b3f2a"), "suit": Color("1e5aa8")},
    {"skin": Color("c98b62"), "suit": Color("7b2d8e")},
    {"skin": Color("8b5a3c"), "suit": Color("16705a")},
    {"skin": Color("e0ad83"), "suit": Color("9b3b31")},
    {"skin": Color("a76d48"), "suit": Color("344252")},
    {"skin": Color("d4a47e"), "suit": Color("687b56")},
]
const ROLE_COUNT := 6

static func make_texture(index: int, facing: String, pose: int = 0) -> ImageTexture:
    var spec: Dictionary = ROLE_PALETTES[index]
    var img := Image.create(40, 60, false, Image.FORMAT_RGBA8)
    var ink := Color("252936")
    var suit: Color = spec.suit
    var skin: Color = spec.skin
    var width: int = [18, 22, 16, 20, 24, 17][index]
    var left := 20 - int(width / 2)
    var stride: int = [0, 3, 0, -3][pose]
    # Boots and separate trouser legs, animated in every direction.
    for leg in range(2):
        var x := 12 + leg * 9
        var shift := stride if leg == 0 else -stride
        var dy := shift if facing == "up" or facing == "down" else 0
        var dx := shift if facing == "left" or facing == "right" else 0
        img.fill_rect(Rect2i(x + dx, 39 + dy, 7, 15 - dy), ink)
        img.fill_rect(Rect2i(x + dx + 1, 40 + dy, 5, 12 - dy), suit.darkened(0.45))
        img.fill_rect(Rect2i(x + dx - 1, 53, 9, 5), ink)
    # Role-specific torso proportions and swinging sleeves.
    img.fill_rect(Rect2i(left - 1, 22, width + 2, 20), ink)
    img.fill_rect(Rect2i(left, 23, width, 17), suit)
    img.fill_rect(Rect2i(left - 5, 25 + stride, 5, 13), ink)
    img.fill_rect(Rect2i(left + width, 25 - stride, 5, 13), ink)
    img.fill_rect(Rect2i(left - 4, 35 + stride, 3, 3), skin)
    img.fill_rect(Rect2i(left + width + 1, 35 - stride, 3, 3), skin)
    img.fill_rect(Rect2i(13, 9, 14, 15), ink)
    img.fill_rect(Rect2i(14, 11, 12, 12), skin)
    if facing != "up":
        var eye_x := 16 if facing == "left" else (24 if facing == "right" else 16)
        img.fill_rect(Rect2i(eye_x, 16, 2, 2), ink)
        if facing == "down":
            img.fill_rect(Rect2i(23, 16, 2, 2), ink)
    else:
        img.fill_rect(Rect2i(14, 11, 12, 11), ink)
    match index:
        0: # Mining technician: hard hat, reflective vest.
            img.fill_rect(Rect2i(11, 6, 18, 6), Color("e9b53c"))
            img.fill_rect(Rect2i(9, 11, 22, 2), Color("f8d66a"))
            img.fill_rect(Rect2i(15, 24, 3, 15), Color("e9b53c"))
            img.fill_rect(Rect2i(23, 24, 3, 15), Color("e9b53c"))
        1: # Electrician: broad helmet, insulated gloves, tool belt.
            img.fill_rect(Rect2i(10, 5, 20, 8), Color("e6e8eb"))
            img.fill_rect(Rect2i(9, 12, 22, 2), ink)
            img.fill_rect(Rect2i(left, 37, width, 4), Color("795333"))
            img.fill_rect(Rect2i(left + width - 3, 39, 5, 6), Color("e5a84b"))
        2: # Network technician: narrow jacket, headset, equipment bag.
            img.fill_rect(Rect2i(13, 7, 14, 5), Color("47332d"))
            img.fill_rect(Rect2i(12, 12, 3, 9), ink)
            img.fill_rect(Rect2i(25, 12, 3, 9), ink)
            img.fill_rect(Rect2i(26, 27, 8, 14), Color("344c61"))
            img.fill_rect(Rect2i(27, 29, 6, 2), Color("9bb6c4"))
        3: # Site supervisor: peaked cap, collared shirt, clipboard.
            img.fill_rect(Rect2i(12, 7, 16, 5), Color("25384b"))
            img.fill_rect(Rect2i(10, 11, 20, 2), ink)
            img.fill_rect(Rect2i(18, 23, 4, 5), Color("e4e6df"))
            img.fill_rect(Rect2i(20, 28, 2, 9), ink)
            img.fill_rect(Rect2i(28, 29, 7, 11), Color("b88b56"))
            img.fill_rect(Rect2i(29, 30, 5, 8), Color("e6dfc7"))
        4: # Security officer: peaked cap, broad protective vest and radio.
            img.fill_rect(Rect2i(11, 6, 18, 6), Color("182738"))
            img.fill_rect(Rect2i(9, 11, 22, 2), ink)
            img.fill_rect(Rect2i(11, 24, 18, 15), Color("202c39"))
            img.fill_rect(Rect2i(13, 26, 4, 3), Color("c5d8eb"))
            img.fill_rect(Rect2i(28, 24, 4, 9), ink)
            img.fill_rect(Rect2i(30, 20, 1, 5), ink)
        5: # Engineer: tied hair, safety glasses and tablet.
            img.fill_rect(Rect2i(12, 7, 16, 6), Color("65432e"))
            img.fill_rect(Rect2i(25, 10, 5, 11), Color("65432e"))
            if facing != "up":
                img.fill_rect(Rect2i(14, 15, 12, 3), Color("9bd2dc"))
            img.fill_rect(Rect2i(26, 29, 9, 12), ink)
            img.fill_rect(Rect2i(27, 30, 7, 9), Color("7eb4bd"))
    # Recompose side views around the ground anchor. Compress the
    # frontal silhouette, mirror the complete role kit for left/right,
    # and draw a directional nose and forward boot highlight.
    if facing == "left" or facing == "right":
        var profile := Image.create(40, 60, false, Image.FORMAT_RGBA8)
        var profile_width: int = 28 if index == 1 or index == 4 else 24
        var cropped := img.get_region(Rect2i(0, 0, 40, 60))
        cropped.resize(profile_width, 60, Image.INTERPOLATE_NEAREST)
        if facing == "left":
            cropped.flip_x()
        profile.blit_rect(cropped, Rect2i(0, 0, profile_width, 60), Vector2i(int((40 - profile_width) / 2), 0))
        var nose_x: int = 25 if facing == "right" else 12
        profile.fill_rect(Rect2i(nose_x, 17, 3, 3), skin)
        profile.fill_rect(Rect2i(nose_x - 1 if facing == "right" else nose_x + 2, 15, 1, 2), ink)
        img = profile
    elif facing == "up":
        # Back-facing equipment: no front-facing badges or ties.
        img.fill_rect(Rect2i(left, 23, width, 14), suit.darkened(0.18))
        img.fill_rect(Rect2i(left + 2, 24, width - 4, 2), suit.lightened(0.2))
        if index == 0:
            img.fill_rect(Rect2i(left + 1, 29, width - 2, 3), Color("e9b53c"))
        elif index == 2 or index == 5:
            img.fill_rect(Rect2i(15, 25, 10, 13), ink)
            img.fill_rect(Rect2i(16, 26, 8, 10), Color("536b78"))
        elif index == 4:
            img.fill_rect(Rect2i(14, 27, 12, 8), Color("202c39"))
    img.resize(160, 240, Image.INTERPOLATE_NEAREST)
    return ImageTexture.create_from_image(img)
