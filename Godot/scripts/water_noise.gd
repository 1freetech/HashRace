extends RefCounted

# The tiling noise picture every water shader reads its waves from
# (shaders/water.gdshaderinc). Made once and shared by all maps.

const SIZE := 256

static var _picture: ImageTexture

static func picture() -> ImageTexture:
    if _picture != null:
        return _picture
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.seed = 21
    noise.frequency = 0.028
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 2
    noise.fractal_gain = 0.35
    _picture = ImageTexture.create_from_image(noise.get_seamless_image(SIZE, SIZE))
    return _picture
