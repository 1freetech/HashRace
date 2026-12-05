extends RefCounted
class_name HashRaceCharacterVariants

# Runtime side of tools/generate_character_variants.py.
#
# The approved player sheet stays the single source of the chibi build. A
# per-hair-style part mask (player_style_masks.png) says which sheet pixels are
# skin, hair, suit accent, armour, scouter lens or outline, and how light each
# one is. Recolouring through five-step palette ramps gives every skin tone,
# hair style/colour and outfit its own clear look while keeping the original
# frame layout, so every existing frame_region()/animation path still applies.
#
# The supporting cast (npc_cast_atlas.png) is baked offline in the same build.

const Sheet = preload("res://scripts/default_player_sprite_sheet.gd")
const Palettes = preload("res://scripts/character_palettes.gd")

const MASK_PATH := "res://art/characters/player_style_masks.png"
const CAST_PATH := "res://art/characters/npc_cast_atlas.png"

static var _mask_image: Image
static var _base_image: Image
static var _cast_texture: Texture2D

static func style_count() -> int:
	return Palettes.HAIR_STYLES.size()

static func _load_inputs() -> bool:
	if _base_image == null:
		var base_tex := Sheet.load_texture()
		if base_tex == null:
			return false
		_base_image = base_tex.get_image()
		if _base_image.is_compressed():
			_base_image.decompress()
		_base_image.convert(Image.FORMAT_RGBA8)
	if _mask_image == null:
		if not ResourceLoader.exists(MASK_PATH):
			return false
		var mask_tex := load(MASK_PATH) as Texture2D
		if mask_tex == null:
			return false
		_mask_image = mask_tex.get_image()
		if _mask_image.is_compressed():
			_mask_image.decompress()
		_mask_image.convert(Image.FORMAT_RGBA8)
	return _mask_image.get_width() == Sheet.SHEET_SIZE.x \
		and _mask_image.get_height() == Sheet.SHEET_SIZE.y * style_count()

static func ready() -> bool:
	return _load_inputs()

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

static func _tint_lut(base: Color, lo: float, hi: float) -> PackedByteArray:
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	for i in range(256):
		var f := lerpf(lo, hi, float(i) / 255.0)
		var c := base * f if f <= 1.0 else base.lerp(Color.WHITE, f - 1.0)
		lut[i * 3] = clampi(int(c.r * 255.0), 0, 255)
		lut[i * 3 + 1] = clampi(int(c.g * 255.0), 0, 255)
		lut[i * 3 + 2] = clampi(int(c.b * 255.0), 0, 255)
	return lut

## look keys: skin, hair_style, hair_color (ints); accent, armor, lens and
## optional undersuit (Colors). The mask's blue channel marks leg armour, which
## takes the undersuit colour; without one it matches the armour plates.
static func build_texture(look: Dictionary) -> Texture2D:
	if not _load_inputs():
		return null
	var style := clampi(int(look.get("hair_style", 0)), 0, style_count() - 1)
	var skin_ramp: Array = Palettes.SKIN_RAMPS[clampi(int(look.get("skin", 2)), 0, Palettes.SKIN_RAMPS.size() - 1)]["ramp"]
	var hair_ramp: Array = Palettes.HAIR_RAMPS[clampi(int(look.get("hair_color", 0)), 0, Palettes.HAIR_RAMPS.size() - 1)]["ramp"]
	var luts := {
		Palettes.CLASS_SKIN: _ramp_lut(skin_ramp),
		Palettes.CLASS_HAIR: _ramp_lut(hair_ramp),
		Palettes.CLASS_ARMOR: _tint_lut(Color(look.get("armor", Color("f4f6f7"))), 0.62, 1.04),
		Palettes.CLASS_ACCENT: _tint_lut(Color(look.get("accent", Color("ff6a00"))), 0.55, 1.10),
		Palettes.CLASS_SCOUTER: _tint_lut(Color(look.get("lens", Color("39ff75"))), 0.45, 1.15),
	}
	var armor_color := Color(look.get("armor", Color("f4f6f7")))
	var undersuit_color := Color(look.get("undersuit", armor_color))
	var undersuit_lut := PackedByteArray()
	if undersuit_color != armor_color:
		undersuit_lut = _tint_lut(undersuit_color, 0.62, 1.04)
	var outline := Palettes.OUTLINE_COLOR
	var base := _base_image.get_data()
	var mask := _mask_image.get_data()
	var out := base.duplicate()
	var w := Sheet.SHEET_SIZE.x
	var mask_offset := style * Sheet.SHEET_SIZE.y * w * 4
	for facing in ["down", "left", "right", "up"]:
		var regions: Array = Sheet.FRAME_REGIONS[facing]
		for source_index in Sheet.EFFECTIVE_SOURCE_INDICES:
			var region: Rect2i = regions[int(source_index)]
			for y in range(region.position.y, region.end.y):
				var row := (y * w + region.position.x) * 4
				for x in range(region.size.x):
					var i := row + x * 4
					var mi := mask_offset + i
					var cls := mask[mi] >> 5
					var a := mask[mi + 3]
					out[i + 3] = a
					if cls == Palettes.CLASS_BASE or a == 0:
						continue
					if cls == Palettes.CLASS_OUTLINE:
						out[i] = int(outline.r8)
						out[i + 1] = int(outline.g8)
						out[i + 2] = int(outline.b8)
						continue
					var lut: PackedByteArray = luts.get(cls, PackedByteArray())
					if cls == Palettes.CLASS_ARMOR and not undersuit_lut.is_empty() and mask[mi + 2] > 127:
						lut = undersuit_lut
					if lut.is_empty():
						continue
					var s := mask[mi + 1] * 3
					out[i] = lut[s]
					out[i + 1] = lut[s + 1]
					out[i + 2] = lut[s + 2]
	var image := Image.create_from_data(w, Sheet.SHEET_SIZE.y, false, Image.FORMAT_RGBA8, out)
	return ImageTexture.create_from_image(image)

# ---------------------------------------------------------------------------
# Supporting cast atlas
# ---------------------------------------------------------------------------

static func cast_texture() -> Texture2D:
	if _cast_texture == null and ResourceLoader.exists(CAST_PATH):
		_cast_texture = load(CAST_PATH) as Texture2D
	return _cast_texture

static func cast_size() -> int:
	return Palettes.NPC_CAST.size()

## Source rect of one cast member's frame. pose 0 = idle, 1..4 = walk.
static func cast_region(person: int, facing: String, pose: int) -> Rect2:
	var p := posmod(person, cast_size())
	var cell := Vector2(Palettes.CAST_CELL)
	var block := Vector2(cell.x * 5.0, cell.y * 4.0)
	var origin := Vector2(float(p % Palettes.CAST_COLUMNS) * block.x, float(p / Palettes.CAST_COLUMNS) * block.y)
	var row := ["down", "left", "right", "up"].find(facing)
	if row < 0:
		row = 0
	return Rect2(origin + Vector2(float(clampi(pose, 0, 4)) * cell.x, float(row) * cell.y), cell)
