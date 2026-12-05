extends RefCounted
class_name HashRaceCharacterVariants

# Runtime side of tools/generate_character_variants.py.
#
# Since v0.190 every crew member is built in workwear (shirt, pants, gloves or
# bare hands, safety boots) with PPE gear layers drawn on top only while worn:
# hard hat, hi-vis vest, safety glasses, earmuffs, backpack and the optional
# scouter. The approved armour sheet stays the untouched source of the pose.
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

## look keys: skin, hair_style, hair_color (ints); shirt, pants, boot, toe,
## lens (Colors); helmet, vest, pack, gloves, ear (Color, or null when that
## item is not worn); glasses, scouter (bools). Mirrors colourize() in
## tools/generate_character_variants.py.
static func build_texture(look: Dictionary) -> Texture2D:
	if not _load_inputs():
		return null
	var style := clampi(int(look.get("hair_style", 0)), 0, style_count() - 1)
	var skin_ramp: Array = Palettes.SKIN_RAMPS[clampi(int(look.get("skin", 2)), 0, Palettes.SKIN_RAMPS.size() - 1)]["ramp"]
	var hair_ramp: Array = Palettes.HAIR_RAMPS[clampi(int(look.get("hair_color", 0)), 0, Palettes.HAIR_RAMPS.size() - 1)]["ramp"]
	var w: Dictionary = Palettes.BODY_WINDOWS
	var hands_lut := _skin_slice_lut(skin_ramp, 0.25, 0.95)
	if look.get("gloves") != null:
		hands_lut = _window_lut(Color(look["gloves"]), w["gloves"])
	var ear_lut := _skin_slice_lut(skin_ramp, 0.15, 0.70)
	if look.get("ear") != null:
		ear_lut = _window_lut(Color(look["ear"]), w["ear"])
	# The eye is always restored; a worn scouter is its own gear layer.
	var eye_lut := _eye_lut()
	var luts := {
		Palettes.CLASS_SKIN: _ramp_lut(skin_ramp),
		Palettes.CLASS_HAIR: _ramp_lut(hair_ramp),
		Palettes.CLASS_SHIRT: _window_lut(Color(look.get("shirt", Palettes.SHIRT_COLORS["navy"])), w["shirt"]),
		Palettes.CLASS_PANTS: _window_lut(Color(look.get("pants", Palettes.PANTS_COLORS["charcoal"])), w["pants"]),
		Palettes.CLASS_KNEE: _window_lut(Palettes.KNEE_COLOR, w["knee"]),
		Palettes.CLASS_BOOT: _window_lut(Color(look.get("boot", Palettes.BOOT_COLORS["none"][0])), w["boot"]),
		Palettes.CLASS_TOE: _window_lut(Color(look.get("toe", Palettes.BOOT_COLORS["none"][1])), w["toe"]),
		Palettes.CLASS_SOLE: _window_lut(Palettes.SOLE_COLOR, w["sole"]),
		Palettes.CLASS_HANDS: hands_lut,
		Palettes.CLASS_EAR: ear_lut,
		Palettes.CLASS_EYE: eye_lut,
	}
	var outline := Palettes.OUTLINE_COLOR
	var base := _base_image.get_data()
	var mask := _mask_image.get_data()
	var out := base.duplicate()
	var sw := Sheet.SHEET_SIZE.x
	var mask_offset := style * Sheet.SHEET_SIZE.y * sw * 4
	for facing in ["down", "left", "right", "up"]:
		var regions: Array = Sheet.FRAME_REGIONS[facing]
		for source_index in Sheet.EFFECTIVE_SOURCE_INDICES:
			var region: Rect2i = regions[int(source_index)]
			for y in range(region.position.y, region.end.y):
				var row := (y * sw + region.position.x) * 4
				for x in range(region.size.x):
					var i := row + x * 4
					var mi := mask_offset + i
					var cls := mask[mi] >> 4
					var a := mask[mi + 3]
					out[i + 3] = a
					if cls == Palettes.CLASS_BASE or a == 0:
						continue
					if cls == Palettes.CLASS_REMOVED:
						out[i + 3] = 0
						continue
					if cls == Palettes.CLASS_OUTLINE:
						out[i] = int(outline.r8)
						out[i + 1] = int(outline.g8)
						out[i + 2] = int(outline.b8)
						continue
					var lut: PackedByteArray = luts.get(cls, PackedByteArray())
					if lut.is_empty():
						continue
					var s := mask[mi + 1] * 3
					out[i] = lut[s]
					out[i + 1] = lut[s + 1]
					out[i + 2] = lut[s + 2]
	_apply_gear(out, look)
	var image := Image.create_from_data(sw, Sheet.SHEET_SIZE.y, false, Image.FORMAT_RGBA8, out)
	return ImageTexture.create_from_image(image)

static func _window_lut(base: Color, window: Vector2) -> PackedByteArray:
	return _tint_lut(base, window.x, window.y)

static func _skin_slice_lut(ramp: Array, lo: float, hi: float) -> PackedByteArray:
	var full := _ramp_lut(ramp)
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	for i in range(256):
		var j := clampi(int(round((lo + (hi - lo) * float(i) / 255.0) * 255.0)), 0, 255)
		lut[i * 3] = full[j * 3]
		lut[i * 3 + 1] = full[j * 3 + 1]
		lut[i * 3 + 2] = full[j * 3 + 2]
	return lut

static func _eye_lut() -> PackedByteArray:
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	for i in range(256):
		var t := float(i) / 255.0
		var c: Color = Palettes.EYE_WHITE if t > 0.62 else (Palettes.EYE_MID if t > 0.34 else Palettes.EYE_DARK)
		lut[i * 3] = int(c.r8)
		lut[i * 3 + 1] = int(c.g8)
		lut[i * 3 + 2] = int(c.b8)
	return lut

# ---------------------------------------------------------------------------
# PPE gear layers
# ---------------------------------------------------------------------------

const GEAR_PATH := "res://art/characters/player_gear_layers.png"
const LAYER_ITEM := {"pack_back":"pack", "vest":"vest", "pack_front":"pack", "helmet":"helmet", "glasses":"glasses", "scouter":"scouter"}
static var _gear_data: PackedByteArray
static var _gear_pixels: Array = []

static func gear_ready() -> bool:
	return _load_gear()

static func _load_gear() -> bool:
	if not _gear_pixels.is_empty():
		return true
	if not ResourceLoader.exists(GEAR_PATH):
		return false
	var tex := load(GEAR_PATH) as Texture2D
	if tex == null:
		return false
	var image := tex.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var layer_count := Palettes.GEAR_LAYERS.size()
	if image.get_width() != Sheet.SHEET_SIZE.x or image.get_height() != Sheet.SHEET_SIZE.y * layer_count:
		return false
	_gear_data = image.get_data()
	var plane := Sheet.SHEET_SIZE.x * Sheet.SHEET_SIZE.y * 4
	var sw := Sheet.SHEET_SIZE.x
	for layer in range(layer_count):
		# Only the pixels a layer actually touches, so equipping gear is cheap.
		var pixels := PackedInt32Array()
		for facing in ["down", "left", "right", "up"]:
			var regions: Array = Sheet.FRAME_REGIONS[facing]
			for source_index in Sheet.EFFECTIVE_SOURCE_INDICES:
				var region: Rect2i = regions[int(source_index)]
				for y in range(region.position.y, region.end.y):
					var row := (y * sw + region.position.x) * 4
					for x in range(region.size.x):
						var i := row + x * 4
						if _gear_data[layer * plane + i] != 0:
							pixels.append(i)
		_gear_pixels.append(pixels)
	return true

static func _apply_gear(out: PackedByteArray, look: Dictionary) -> void:
	if not _load_gear():
		return
	var plane := Sheet.SHEET_SIZE.x * Sheet.SHEET_SIZE.y * 4
	var outline := Palettes.OUTLINE_COLOR
	for layer in range(Palettes.GEAR_LAYERS.size()):
		var layer_name := String(Palettes.GEAR_LAYERS[layer])
		var item := String(LAYER_ITEM[layer_name])
		var worn = look.get(item)
		if worn == null or (typeof(worn) == TYPE_BOOL and not bool(worn)):
			continue
		var item_color: Color = worn if typeof(worn) == TYPE_COLOR else Color.WHITE
		if item == "scouter":
			item_color = Color(look.get("lens", Color("39ff75")))
		var windows: Dictionary = Palettes.SLOT_WINDOWS[item]
		var luts := {}
		for slot in windows.keys():
			var fixed_key := "%s:%d" % [item, int(slot)]
			var base_color: Color = Palettes.FIXED_SLOT_COLORS.get(fixed_key, item_color)
			luts[int(slot)] = _window_lut(base_color, windows[slot])
		var behind := layer_name == "pack_back"
		var offset := layer * plane
		for i in _gear_pixels[layer]:
			var gi: int = offset + i
			var slot := _gear_data[gi] >> 4
			if slot == Palettes.SLOT_HIDE:
				out[i + 3] = 0
				continue
			# Transparent non-hide texels are import padding, never gear.
			if _gear_data[gi + 3] == 0:
				continue
			if behind and out[i + 3] >= 128:
				continue
			if slot == Palettes.SLOT_OUTLINE:
				out[i] = int(outline.r8)
				out[i + 1] = int(outline.g8)
				out[i + 2] = int(outline.b8)
				out[i + 3] = 255
				continue
			var lut: PackedByteArray = luts.get(slot, PackedByteArray())
			if lut.is_empty():
				continue
			var s := _gear_data[gi + 1] * 3
			if slot == Palettes.SLOT_LENS:
				var a := float(_gear_data[gi + 3]) / 255.0
				out[i] = int(lerpf(float(out[i]), float(lut[s]), a))
				out[i + 1] = int(lerpf(float(out[i + 1]), float(lut[s + 1]), a))
				out[i + 2] = int(lerpf(float(out[i + 2]), float(lut[s + 2]), a))
				out[i + 3] = maxi(out[i + 3], _gear_data[gi + 3])
			else:
				out[i] = lut[s]
				out[i + 1] = lut[s + 1]
				out[i + 2] = lut[s + 2]
				out[i + 3] = 255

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
