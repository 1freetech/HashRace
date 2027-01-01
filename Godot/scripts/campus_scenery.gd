extends RefCounted
class_name HashRaceCampusScenery

# Procedural pixel-art scenery for the live campus: trees, shrubs and rocks
# baked once into small nearest-filtered textures, plus helpers that ground
# equipment in fenced gravel yards and put waterside representatives on docks.
# Light comes from the upper left to match the facility sheet.

const PIXEL := 2.0
const OUTLINE := Color("1b2a1d")

const KIND_OAK := 0
const KIND_PINE := 1
const KIND_BIRCH := 2
const KIND_SHRUB := 3
const KIND_ROCK := 4
const KIND_LAMP := 5

static func _blob_shade(local: Vector2, radius: float) -> int:
	# 0 = rim light, 1 = light, 2 = mid, 3 = shadow
	var n := local / radius
	var lit := -(n.x * 0.62 + n.y * 0.78)
	if lit > 0.55:
		return 0
	if lit > 0.05:
		return 1
	if lit > -0.45:
		return 2
	return 3

static func _crown_image(size: Vector2i, blobs: Array, palette: Array[Color], rng: RandomNumberGenerator) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(size.y):
		for x in range(size.x):
			var p := Vector2(x + 0.5, y + 0.5)
			var best := -1
			var best_d := 1e9
			for i in range(blobs.size()):
				var b: Vector3 = blobs[i]
				var d := p.distance_to(Vector2(b.x, b.y)) / b.z
				if d <= 1.0 and d < best_d:
					best_d = d
					best = i
			if best < 0:
				continue
			var blob: Vector3 = blobs[best]
			var idx := _blob_shade(p - Vector2(blob.x, blob.y), blob.z)
			# Leaf clumps: occasional pixels shift one shade for texture.
			var r := rng.randf()
			if r < 0.12:
				idx = clampi(idx + 1, 0, 3)
			elif r > 0.94:
				idx = clampi(idx - 1, 0, 3)
			image.set_pixel(x, y, palette[idx])
	return image

static func _outline(image: Image, color: Color) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var edges: Array[Vector2i] = []
	for y in range(h):
		for x in range(w):
			if image.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and image.get_pixel(q.x, q.y).a > 0.5:
					edges.append(Vector2i(x, y))
					break
	for e in edges:
		image.set_pixelv(e, color)

static func make_texture(kind: int, seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image: Image
	match kind:
		KIND_PINE:
			image = _make_pine(rng)
		KIND_BIRCH:
			image = _make_birch(rng)
		KIND_SHRUB:
			image = _make_shrub(rng)
		KIND_ROCK:
			image = _make_rock(rng)
		KIND_LAMP:
			image = _make_lamp()
		_:
			image = _make_oak(rng)
	return ImageTexture.create_from_image(image)

static func _paint_trunk(image: Image, cx: int, top: int, bottom: int, bark: Color) -> void:
	for y in range(top, bottom):
		for x in range(cx - 2, cx + 2):
			var c := bark
			if x == cx - 2:
				c = bark.lightened(0.18)
			elif x == cx + 1:
				c = bark.darkened(0.30)
			image.set_pixel(x, y, c)
	# root flare
	image.set_pixel(cx - 3, bottom - 1, bark.darkened(0.15))
	image.set_pixel(cx + 2, bottom - 1, bark.darkened(0.35))

static func _make_oak(rng: RandomNumberGenerator) -> Image:
	var size := Vector2i(30, 36)
	var greens: Array[Color] = [Color("8cc45e"), Color("5f9c45"), Color("427a37"), Color("2c5a2c")]
	if rng.randf() < 0.35:
		greens = [Color("a3c65a"), Color("75a144"), Color("557f36"), Color("3a5d2a")]
	var blobs := [
		Vector3(15, 13, 10.5),
		Vector3(9 + rng.randf_range(-1, 1), 17, 7.5),
		Vector3(21 + rng.randf_range(-1, 1), 17, 7.5),
		Vector3(15, 20, 8.0),
		Vector3(12 + rng.randf_range(-2, 2), 8, 6.5),
	]
	var crown := _crown_image(size, blobs, greens, rng)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_trunk(image, 15, 22, 35, Color("6b4a31"))
	image.blend_rect(crown, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	_outline(image, OUTLINE)
	return image

static func _make_birch(rng: RandomNumberGenerator) -> Image:
	var size := Vector2i(24, 38)
	var greens: Array[Color] = [Color("c4d870"), Color("97bd55"), Color("6f9a42"), Color("4c7333")]
	var blobs := [
		Vector3(12, 11, 8.0),
		Vector3(8, 17, 6.0),
		Vector3(16, 16, 6.0),
		Vector3(12, 21, 6.0),
	]
	var crown := _crown_image(size, blobs, greens, rng)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(22, 37):
		for x in range(11, 14):
			var c := Color("e9e6dc") if x < 13 else Color("b9b5aa")
			if (y * 7 + x) % 5 == 0:
				c = Color("3b3a36")
			image.set_pixel(x, y, c)
	image.blend_rect(crown, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	_outline(image, OUTLINE)
	return image

static func _make_pine(rng: RandomNumberGenerator) -> Image:
	var size := Vector2i(24, 40)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_trunk(image, 12, 30, 39, Color("5e3f2a"))
	var greens: Array[Color] = [Color("5f9a63"), Color("3f7a4c"), Color("2c5d3c"), Color("1f4530")]
	var tiers := [Vector3(12, 4, 5), Vector3(12, 11, 8), Vector3(12, 19, 10), Vector3(12, 26, 11)]
	for tier in tiers:
		var cx: float = tier.x
		var top: float = tier.y
		var half: float = tier.z
		var height := 9.0
		for y in range(int(top), int(top + height)):
			var t := (float(y) - top) / height
			var w := half * (0.25 + t * 0.75)
			for x in range(int(cx - w), int(cx + w) + 1):
				if x < 0 or x >= size.x:
					continue
				var rel := (float(x) - cx) / maxf(w, 1.0)
				var idx := 1
				if rel < -0.45 and t < 0.8:
					idx = 0
				elif rel > 0.35:
					idx = 2
				if t > 0.82:
					idx = 3
				if rng.randf() < 0.08:
					idx = clampi(idx + 1, 0, 3)
				image.set_pixel(x, y, greens[idx])
	_outline(image, OUTLINE)
	return image

static func _make_shrub(rng: RandomNumberGenerator) -> Image:
	var size := Vector2i(18, 12)
	var greens: Array[Color] = [Color("8cc45e"), Color("5f9c45"), Color("427a37"), Color("2c5a2c")]
	var blobs := [Vector3(6, 7, 5.0), Vector3(12, 7, 5.0), Vector3(9, 5, 4.5)]
	var image := _crown_image(size, blobs, greens, rng)
	if rng.randf() < 0.5:
		var flower := Color("f2d16b") if rng.randf() < 0.5 else Color("f0a3c0")
		for i in range(3):
			image.set_pixel(rng.randi_range(4, 13), rng.randi_range(3, 8), flower)
	_outline(image, OUTLINE)
	return image

static func _make_rock(rng: RandomNumberGenerator) -> Image:
	var size := Vector2i(14, 10)
	var greys: Array[Color] = [Color("c9c7bd"), Color("a3a197"), Color("7f7d75"), Color("5c5a54")]
	var blobs := [Vector3(6, 6, 4.5), Vector3(9, 6.5, 3.8)]
	var image := _crown_image(size, blobs, greys, rng)
	_outline(image, Color("2b2a27"))
	return image

static func _make_lamp() -> Image:
	# Street light: dark pole, cast-iron base, curved arm, warm lamp head.
	var size := Vector2i(14, 36)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var pole := Color("3b4349")
	var pole_lit := Color("6b757c")
	for y in range(6, 33):
		image.set_pixel(4, y, pole_lit)
		image.set_pixel(5, y, pole)
	for x in range(2, 8):
		image.set_pixel(x, 33, pole)
		image.set_pixel(x, 34, Color("2a3035"))
	for x in range(3, 7):
		image.set_pixel(x, 32, pole_lit)
	# arm
	for x in range(5, 11):
		image.set_pixel(x, 5, pole)
	image.set_pixel(5, 4, pole)
	image.set_pixel(4, 5, pole_lit)
	# lamp head
	for x in range(8, 13):
		image.set_pixel(x, 6, Color("2a3035"))
	for x in range(9, 12):
		image.set_pixel(x, 7, Color("ffe7a3"))
	image.set_pixel(10, 8, Color("fff6d6"))
	_outline(image, Color("161b1f"))
	return image

# ---------------------------------------------------------------------------
# Ground pieces drawn straight onto the world canvas.
# ---------------------------------------------------------------------------

static func draw_tree(canvas: CanvasItem, texture: Texture2D, base: Vector2) -> void:
	var size := texture.get_size() * PIXEL
	var dest := Rect2((base - Vector2(size.x * 0.5, size.y - PIXEL * 1.0)).round(), size)
	canvas.draw_texture_rect(texture, dest, false)

static func draw_tree_shadow(canvas: CanvasItem, texture: Texture2D, base: Vector2) -> void:
	var w := texture.get_size().x * PIXEL
	var pts := PackedVector2Array()
	var center := base + Vector2(w * 0.18, 1.0)
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * w * 0.42, sin(a) * w * 0.16))
	canvas.draw_colored_polygon(pts, Color(0.04, 0.10, 0.05, 0.30))

static func draw_equipment_yard(canvas: CanvasItem, yard: Rect2, seed_value: int) -> void:
	# Grass pavers (the ground of city_grounds.gd) with a mossy edge and a
	# chain-link fence along the back and sides; the front stays open as the
	# service side facing the road.
	var pad := Rect2(yard.position.round(), yard.size.round())
	canvas.draw_rect(Rect2(pad.position + Vector2(4.0, 4.0), pad.size), Color(0.04, 0.08, 0.05, 0.25), true)
	canvas.draw_rect(pad, Color("90ab83"), true)
	canvas.draw_rect(pad.grow(-2.0), Color("548547"), true)
	var grid := Color("82a076")
	var gx := pad.position.x + 8.0
	while gx < pad.end.x - 2.0:
		canvas.draw_rect(Rect2(Vector2(gx, pad.position.y + 2.0), Vector2(2.0, pad.size.y - 4.0)), grid, true)
		gx += 8.0
	var gy := pad.position.y + 8.0
	while gy < pad.end.y - 2.0:
		canvas.draw_rect(Rect2(Vector2(pad.position.x + 2.0, gy), Vector2(pad.size.x - 4.0, 2.0)), grid, true)
		gy += 8.0
	# Here and there the grass stands a little higher.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(int(pad.size.x * pad.size.y / 420.0)):
		var cell := Vector2(float(rng.randi_range(0, int(pad.size.x / 8.0) - 2)), float(rng.randi_range(0, maxi(0, int(pad.size.y / 8.0) - 2))))
		canvas.draw_rect(Rect2(pad.position + Vector2(2.0, 2.0) + cell * 8.0 + Vector2(float(rng.randi_range(0, 1)) * 2.0, 2.0), Vector2(2.0, 2.0)),
			Color("6ba058") if rng.randf() < 0.6 else Color("48773e"), true)
	# fence: back rail + posts, side rails
	var post := Color("5d6468")
	var wire := Color(0.70, 0.74, 0.76, 0.55)
	var fence_top := pad.position.y - 18.0
	canvas.draw_rect(Rect2(Vector2(pad.position.x, fence_top), Vector2(pad.size.x, 18.0)), Color(0.55, 0.60, 0.62, 0.16), true)
	var x := pad.position.x
	while x <= pad.end.x:
		canvas.draw_rect(Rect2(Vector2(x, fence_top - 2.0), Vector2(2.0, 20.0)), post, true)
		x += 16.0
	for k in range(0, 18, 4):
		canvas.draw_line(Vector2(pad.position.x, fence_top + float(k)), Vector2(pad.end.x, fence_top + float(k)), wire, 1.0)
	canvas.draw_rect(Rect2(Vector2(pad.position.x, fence_top - 2.0), Vector2(pad.size.x, 2.0)), Color("9aa2a6"), true)
	for side_x in [pad.position.x, pad.end.x - 2.0]:
		canvas.draw_rect(Rect2(Vector2(side_x, fence_top), Vector2(2.0, pad.size.y + 18.0)), post, true)

static func draw_dock(canvas: CanvasItem, top_center: Vector2, length: float) -> void:
	var w := 44.0
	var rect := Rect2((top_center - Vector2(w * 0.5, 0.0)).round(), Vector2(w, length).round())
	canvas.draw_rect(Rect2(rect.position + Vector2(4.0, 6.0), rect.size), Color(0.05, 0.12, 0.20, 0.35), true)
	canvas.draw_rect(rect, Color("4a3424"), true)
	var y := rect.position.y + 1.0
	var i := 0
	while y < rect.end.y - 1.0:
		var plank := Color("a57a4e") if i % 2 == 0 else Color("94693f")
		canvas.draw_rect(Rect2(Vector2(rect.position.x + 2.0, y), Vector2(w - 4.0, 5.0)), plank, true)
		canvas.draw_rect(Rect2(Vector2(rect.position.x + 2.0, y), Vector2(w - 4.0, 1.0)), plank.lightened(0.18), true)
		y += 6.0
		i += 1
	for px in [rect.position.x - 2.0, rect.end.x - 2.0]:
		canvas.draw_rect(Rect2(Vector2(px, rect.end.y - 6.0), Vector2(4.0, 10.0)), Color("3a281b"), true)
