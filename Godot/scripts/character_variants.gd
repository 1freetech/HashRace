extends RefCounted
class_name HashRaceCharacterVariants

# Runtime side of tools/generate_character_variants.py: one chibi build for
# every character in the game.
#
# character_base_compact.png holds the approved player frames (idle + 4 walk
# poses x 4 facings) in a compact grid of 160x240 cells, feet at (80, 232).
# character_style_masks.png holds, per hair style, which pixels are skin, hair,
# suit accent, armour, scouter lens, outline or hat and how light each one is.
# Recolouring through palette ramps makes any combination of skin tone, hair
# style/colour, suit, armour, lens and hat.
#
# Characters are drawn in the world from a display atlas at on-screen size
# (60x90 cells: at the default 0.75 camera zoom one texel is one screen pixel),
# made with a premultiplied Lanczos downscale and a hard alpha edge so walking
# characters do not shimmer or show a halo. The supporting cast is baked
# offline into npc_cast_atlas.png with the same downscale.

const Palettes = preload("res://scripts/character_palettes.gd")

const BASE_PATH := "res://art/characters/character_base_compact.png"
const MASK_PATH := "res://art/characters/character_style_masks.png"
const CAST_PATH := "res://art/characters/npc_cast_atlas.png"

## World size of every character (texels are 4/3 world px = 1 screen px at 0.75 zoom).
const WORLD_SCALE := 4.0 / 3.0

static var _base_image: Image
static var _mask_image: Image
static var _cast_texture: Texture2D

static func style_count() -> int:
	return Palettes.HAIR_STYLES.size()

static func _load_png_image(path: String) -> Image:
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var image := tex.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image

static func _load_inputs() -> bool:
	if _base_image == null:
		_base_image = _load_png_image(BASE_PATH)
	if _mask_image == null:
		_mask_image = _load_png_image(MASK_PATH)
	if _base_image == null or _mask_image == null:
		return false
	var compact := compact_size()
	return _base_image.get_size() == compact \
		and _mask_image.get_width() == compact.x \
		and _mask_image.get_height() == compact.y * style_count()

static func ready() -> bool:
	return _load_inputs()

static func compact_size() -> Vector2i:
	return Vector2i(Palettes.FRAME_SIZE.x * Palettes.POSES, Palettes.FRAME_SIZE.y * Palettes.FACINGS.size())

static func display_size() -> Vector2i:
	return Vector2i(Palettes.CAST_CELL.x * Palettes.POSES, Palettes.CAST_CELL.y * Palettes.FACINGS.size())

static func _facing_row(facing: String) -> int:
	var row := Palettes.FACINGS.find(facing)
	return row if row >= 0 else 0

## Full-resolution frame (160x240 cell) inside a compact texture.
static func compact_region(facing: String, pose: int) -> Rect2:
	var cell := Vector2(Palettes.FRAME_SIZE)
	return Rect2(Vector2(float(clampi(pose, 0, Palettes.POSES - 1)) * cell.x, float(_facing_row(facing)) * cell.y), cell)

## On-screen-size frame (60x90 cell) inside a display atlas block.
static func display_region(facing: String, pose: int, block_origin: Vector2 = Vector2.ZERO) -> Rect2:
	var cell := Vector2(Palettes.CAST_CELL)
	return Rect2(block_origin + Vector2(float(clampi(pose, 0, Palettes.POSES - 1)) * cell.x, float(_facing_row(facing)) * cell.y), cell)

## Walk cycle as sheet columns (v0.234: eight poses, contact, down, passing,
## up for each leg; tools/generate_character_variants.py). The side views are a
## rigged cycle (SIDE_RIG, WALK_LEG_PATH): every leg stays whole from hip to
## boot, a planted foot moves back at an even rate (so at
## PlayerWalker.STRIDE_DISTANCE it stays put on the ground), and the lifted
## foot peels up behind, swings under the hip and reaches forward. Front and
## back follow the same timing: each authored stride, a "down" copy with the
## body sunk onto the knees, then the passing pose held for passing and up.
## Passing and up columns are lifted one screen pixel when drawn
## (world_v165.gd _walker_rect), so with the dip the body bobs over three
## levels: low after each heel strike, high as the legs pass.
const WALK_FRAME_COUNT := 8
const WALK_POSES := {
	"down": [1, 2, 3, 4, 5, 6, 7, 8],
	"up": [1, 2, 3, 4, 5, 6, 7, 8],
	"left": [1, 2, 3, 4, 5, 6, 7, 8],
	"right": [1, 2, 3, 4, 5, 6, 7, 8],
}
## Walk frames whose column is drawn one screen pixel higher (passing, up).
const WALK_LIFTED_FRAMES := [3, 4, 7, 8]
## Walk frames where a heel strikes the ground (footstep dust).
const WALK_CONTACT_FRAMES := [1, 5]

## Walk frame for a walk phase (0 = standing, 1..WALK_FRAME_COUNT walking).
static func walk_frame(moving: bool, step_phase: float) -> int:
	if not moving:
		return 0
	return 1 + mini(int(floor(fposmod(step_phase, TAU) / TAU * WALK_FRAME_COUNT)), WALK_FRAME_COUNT - 1)

## Walk phase at the start of a walk frame (1..WALK_FRAME_COUNT).
static func phase_of_frame(walk_frame: int) -> float:
	return float(clampi(walk_frame, 1, WALK_FRAME_COUNT) - 1) / float(WALK_FRAME_COUNT) * TAU

## Sheet column for a walk frame (0 = idle, 1..8 = walk phase from walk_frame()
## or CampusNpcMotion.cast_walk_frame()).
static func walk_pose(facing: String, walk_frame: int) -> int:
	if walk_frame <= 0:
		return 0
	var order: Array = WALK_POSES.get(facing, WALK_POSES["down"])
	return int(order[(walk_frame - 1) % order.size()])

static func is_lifted_pose(pose: int) -> bool:
	return pose in WALK_LIFTED_FRAMES

## Destination rect in world space for a display frame standing at foot.
static func world_rect(foot: Vector2, scale: float = 1.0) -> Rect2:
	var s := WORLD_SCALE * scale
	var size := Vector2(Palettes.CAST_CELL) * s
	return Rect2((foot - Vector2(Palettes.CAST_FOOT) * s).round(), size.round())

# ---------------------------------------------------------------------------
# Recolouring
# ---------------------------------------------------------------------------

static func _ramp_lut(stops: Array) -> PackedByteArray:
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	var n := stops.size()
	for i in range(256):
		var f := float(i) / 255.0 * float(n - 1)
		var k := mini(int(f), n - 2)
		var c := (stops[k] as Color).lerp(stops[k + 1] as Color, f - float(k))
		lut[i * 3] = int(c.r8)
		lut[i * 3 + 1] = int(c.g8)
		lut[i * 3 + 2] = int(c.b8)
	return lut

static func _tint_lut(base: Color, window: Vector2) -> PackedByteArray:
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	for i in range(256):
		var f := lerpf(window.x, window.y, float(i) / 255.0)
		var c := base * f if f <= 1.0 else base.lerp(Color.WHITE, f - 1.0)
		lut[i * 3] = clampi(int(c.r * 255.0), 0, 255)
		lut[i * 3 + 1] = clampi(int(c.g * 255.0), 0, 255)
		lut[i * 3 + 2] = clampi(int(c.b * 255.0), 0, 255)
	return lut

## look keys: skin, hair_style, hair_color (ints); accent, armor, lens, hat (Colors).
static func build_compact_image(look: Dictionary) -> Image:
	return _recolor(look, Rect2i(Vector2i.ZERO, compact_size()))

## Head and shoulders of the front-facing standing frame, for portraits. Only
## those pixels are recoloured, so a page of portraits opens at once.
const PORTRAIT_REGION := Rect2i(20, 4, 120, 144)

static func build_portrait_image(look: Dictionary) -> Image:
	return _recolor(look, PORTRAIT_REGION)

static func _recolor(look: Dictionary, region: Rect2i) -> Image:
	if not _load_inputs():
		return null
	var style := clampi(int(look.get("hair_style", 0)), 0, style_count() - 1)
	var skin_ramp: Array = Palettes.SKIN_RAMPS[clampi(int(look.get("skin", 2)), 0, Palettes.SKIN_RAMPS.size() - 1)]["ramp"]
	var hair_ramp: Array = Palettes.HAIR_RAMPS[clampi(int(look.get("hair_color", 0)), 0, Palettes.HAIR_RAMPS.size() - 1)]["ramp"]
	var luts := []
	luts.resize(16)
	luts[Palettes.CLASS_SKIN] = _ramp_lut(skin_ramp)
	luts[Palettes.CLASS_HAIR] = _ramp_lut(hair_ramp)
	luts[Palettes.CLASS_ARMOR] = _tint_lut(Color(look.get("armor", Color("f4f6f7"))), Palettes.TINTS[Palettes.CLASS_ARMOR])
	luts[Palettes.CLASS_ACCENT] = _tint_lut(Color(look.get("accent", Color("ff6a00"))), Palettes.TINTS[Palettes.CLASS_ACCENT])
	luts[Palettes.CLASS_SCOUTER] = _tint_lut(Color(look.get("lens", Color("39ff75"))), Palettes.TINTS[Palettes.CLASS_SCOUTER])
	luts[Palettes.CLASS_HAT] = _tint_lut(Color(look.get("hat", Palettes.HAT_DEFAULT)), Palettes.TINTS[Palettes.CLASS_HAT])
	var outline := Palettes.OUTLINE_COLOR
	var o_r := int(outline.r8)
	var o_g := int(outline.g8)
	var o_b := int(outline.b8)
	var size := region.size
	var mask_region := Rect2i(region.position + Vector2i(0, style * compact_size().y), size)
	var out := _base_image.get_region(region).get_data()
	var mask := _mask_image.get_region(mask_region).get_data()
	var total := size.x * size.y * 4
	var i := 0
	while i < total:
		var a := mask[i + 3]
		out[i + 3] = a
		if a != 0:
			var cls := mask[i] >> 4
			if cls == Palettes.CLASS_OUTLINE:
				out[i] = o_r
				out[i + 1] = o_g
				out[i + 2] = o_b
			elif cls != Palettes.CLASS_BASE:
				var lut: PackedByteArray = luts[cls] if cls < luts.size() and luts[cls] != null else PackedByteArray()
				if not lut.is_empty():
					var s := mask[i + 1] * 3
					out[i] = lut[s]
					out[i + 1] = lut[s + 1]
					out[i + 2] = lut[s + 2]
		i += 4
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, out)

## Full-resolution compact texture (used by the start-screen preview).
static func build_texture(look: Dictionary) -> Texture2D:
	var image := build_compact_image(look)
	return ImageTexture.create_from_image(image) if image != null else null

## On-screen-size atlas made from a compact image: premultiplied Lanczos
## downscale, then a hard alpha edge (mirrors display_downscale() in the tool).
static func display_image(compact: Image) -> Image:
	var image := compact.duplicate() as Image
	image.premultiply_alpha()
	var target := display_size()
	image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	var data := image.get_data()
	var cut := Palettes.DISPLAY_ALPHA_CUT
	var i := 0
	while i < data.size():
		var a := data[i + 3]
		if a >= cut:
			data[i] = mini(255, int(float(data[i]) * 255.0 / float(a)))
			data[i + 1] = mini(255, int(float(data[i + 1]) * 255.0 / float(a)))
			data[i + 2] = mini(255, int(float(data[i + 2]) * 255.0 / float(a)))
			data[i + 3] = 255
		else:
			data[i] = 0
			data[i + 1] = 0
			data[i + 2] = 0
			data[i + 3] = 0
		i += 4
	return Image.create_from_data(target.x, target.y, false, Image.FORMAT_RGBA8, data)

static func build_display_texture(look: Dictionary) -> Texture2D:
	var compact := build_compact_image(look)
	if compact == null:
		return null
	return ImageTexture.create_from_image(display_image(compact))

# ---------------------------------------------------------------------------
# Supporting cast atlas
# ---------------------------------------------------------------------------

static func cast_texture() -> Texture2D:
	if _cast_texture == null and ResourceLoader.exists(CAST_PATH):
		_cast_texture = load(CAST_PATH) as Texture2D
	return _cast_texture

static func cast_size() -> int:
	return Palettes.NPC_CAST.size()

static func cast_index_for_key(key: String) -> int:
	for i in range(Palettes.NPC_CAST.size()):
		if String(Palettes.NPC_CAST[i]["key"]) == key:
			return i
	return -1

## Indices of cast members not tied to a named character.
static func generic_cast_indices() -> Array[int]:
	var result: Array[int] = []
	for i in range(Palettes.NPC_CAST.size()):
		if String(Palettes.NPC_CAST[i]["key"]) == "":
			result.append(i)
	return result

static func cast_block_origin(person: int) -> Vector2:
	var p := posmod(person, cast_size())
	var block := Vector2(display_size())
	return Vector2(float(p % Palettes.CAST_COLUMNS) * block.x, float(p / Palettes.CAST_COLUMNS) * block.y)

## Source rect of one cast member's frame. pose 0 = idle, 1..4 = walk,
## 5 = riding the motorcycle (Palettes.RIDE_POSE).
static func cast_region(person: int, facing: String, pose: int) -> Rect2:
	return display_region(facing, pose, cast_block_origin(person))
