extends RefCounted

# v0.205 One size for every vehicle against the characters: cars, vans,
# buses, trucks, tankers, snowmobiles, the bus you ride and your own bikes
# and car. The art is drawn at its original size round the ground point and
# scaled up by SCALE here, so the vehicles keep their sizes relative to each
# other and all grow together. Layout lengths and footprints use the scaled
# sizes (len()).

const SCALE := 1.5
## Street furniture that goes with the vehicles (bus stops).
const STOP_SCALE := 1.5

static func len(base_len: float) -> float:
	return base_len * SCALE

## Draw `body` (a Callable taking the ground point to draw at) scaled round
## `base`. Vehicle scenery is always drawn with no other transform set.
static func draw(canvas: CanvasItem, base: Vector2, body: Callable, scale: float = SCALE) -> void:
	canvas.draw_set_transform(base.round(), 0.0, Vector2.ONE * scale)
	body.call(Vector2.ZERO)
	canvas.draw_set_transform(Vector2.ZERO)
