extends RefCounted

# What floats or stands on water, seen in it: reflections broken up by the
# waves, and the slap of water along a hull. Drawn in 2 px rows that sway in
# the same steps as shaders/water.gdshaderinc.

const ROW := 2.0
const FPS := 6.0

static func _hash(x: int, salt: int) -> int:
	var h := x * 374761393 + salt * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

## The mirror image of something whose waterline runs from left to right at y.
## bands: [[Color, height], ...] of what stands over the water, from the
## waterline up. It is drawn squashed to half height and fades as it goes down.
static func reflect(canvas: CanvasItem, left: float, right: float, y: float, bands: Array, t: float, strength: float = 0.5) -> void:
	var total := 0.0
	for b in bands:
		total += float(b[1])
	var rows := int(total * 0.5 / ROW)
	if rows <= 0 or right <= left:
		return
	var step := floorf(t * FPS) / FPS
	var band := 0
	var top := float(bands[0][1])
	for k in range(rows):
		while float(k) * ROW * 2.0 >= top and band < bands.size() - 1:
			band += 1
			top += float(bands[band][1])
		var f := float(k) / float(rows)
		var sway := roundf(sin(step * 2.3 + float(k) * 0.75) * (0.7 + f * 2.4) + sin(step * 1.1 + float(k) * 0.31) * f * 2.0) * ROW
		# Gaps of open water widen towards the end.
		var pinch := roundf((1.0 + sin(step * 1.7 + float(k) * 1.9)) * f * (right - left) * 0.05 / ROW) * ROW
		var c: Color = bands[band][0]
		canvas.draw_rect(Rect2(Vector2(left + sway + pinch, y + float(k) * ROW), Vector2(maxf(right - left - pinch * 2.0, ROW), ROW)),
			Color(c.r * 0.72, c.g * 0.80, c.b * 0.90, strength * (1.0 - f)), true)

## Small waves breaking along a hull, from left to right at y.
static func slap(canvas: CanvasItem, left: float, right: float, y: float, t: float, sd: int = 0) -> void:
	var step := floorf(t * FPS) / FPS
	var x := left
	var k := 0
	while x < right - 6.0:
		var h := _hash(k, sd)
		var wave := sin(step * 1.3 + float(h % 628) / 100.0)
		if wave > -0.1:
			var w := minf(roundf((6.0 + float((h / 628) % 14)) * (0.5 + 0.5 * wave) / ROW) * ROW + ROW, right - x)
			canvas.draw_rect(Rect2(Vector2(x, y + (ROW if h % 3 == 0 else 0.0)), Vector2(w, ROW)), Color(0.88, 0.95, 0.96, 0.75), true)
		x += 14.0 + float(h % 12)
		k += 1
