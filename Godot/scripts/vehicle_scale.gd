extends RefCounted

# v0.205 One size for every vehicle, in proportion to the characters: cars,
# vans, buses, trucks, tankers, snowmobiles and your own bikes and car. The
# art is drawn at its original size round the ground point and scaled up by SCALE here, so the vehicles keep their sizes relative to each
# other and all grow together. Layout lengths and footprints use the scaled
# sizes (len()).

## Sized against the characters (a 115 px figure): a motorcycle wheel about
## a third of the rider's height, a car about four fifths of a person tall.
const SCALE := 2.0

static func len(base_len: float) -> float:
	return base_len * SCALE

## Draw `body` (a Callable taking the ground point to draw at) scaled round
## `base`. Vehicle scenery is always drawn with no other transform set.
static func draw(canvas: CanvasItem, base: Vector2, body: Callable, scale: float = SCALE) -> void:
	canvas.draw_set_transform(base.round(), 0.0, Vector2.ONE * scale)
	body.call(Vector2.ZERO)
	canvas.draw_set_transform(Vector2.ZERO)
