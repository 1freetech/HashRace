shader_type canvas_item;
render_mode unshaded;

// Hash Race campus terrain. One full-map pass replaces per-tile flat fills:
// pixel-snapped grass with tonal patches, tufts and flowers; asphalt service
// roads with concrete curbs and lane dashes; the sea (water.gdshaderinc) with
// its shallows, foam and beach; and a forest canopy outside the playable
// bounds, with the sea's far shore.
// The navigation tile map is uploaded as an R8 texture (one texel per tile).

#include "water.gdshaderinc"

uniform sampler2D tile_map : filter_nearest, repeat_disable;
// Where the sea is, four texels to a tile, white is water. The smaller mip
// levels are the same picture blurred: that is how far the shore is.
uniform sampler2D sea_map : filter_linear_mipmap, repeat_disable;
uniform vec2 sea_origin = vec2(-192.0);
uniform vec2 sea_size = vec2(3456.0, 2304.0);
uniform vec2 map_cells = vec2(63.0, 40.0);
uniform float tile_size = 48.0;
uniform float pixel_size = 4.0;

const int T_GRASS = 0;
const int T_GRASS_DARK = 1;
const int T_ROAD_TEMP = 2;
const int T_ROAD = 3;
const int T_PLAZA = 4;
const int T_WATER = 5;
const int T_LOT = 6;
const int T_OUTSIDE = 99;

varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

int tile_at_cell(ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= int(map_cells.x) || c.y >= int(map_cells.y)) {
		return T_OUTSIDE;
	}
	return int(texelFetch(tile_map, c, 0).r * 255.0 + 0.5);
}

bool is_road(int t) {
	return t == T_ROAD || t == T_ROAD_TEMP;
}

// Distance from p to the nearest tile (in the 5x5 neighbourhood) that matches
// the requested class. kind 1 = road, 3 = not road.
float dist_to(vec2 p, int kind) {
	ivec2 c = ivec2(floor(p / tile_size));
	float best = 1e5;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			ivec2 n = c + ivec2(x, y);
			int t = tile_at_cell(n);
			bool hit = false;
			if (kind == 1) { hit = is_road(t); }
			else { hit = !is_road(t) && t != T_OUTSIDE; }
			if (hit) {
				vec2 lo = vec2(n) * tile_size;
				vec2 hi = lo + vec2(tile_size);
				vec2 d = max(max(lo - p, p - hi), vec2(0.0));
				best = min(best, length(d));
			}
		}
	}
	return best;
}

vec3 grass_color(vec2 p) {
	vec3 deep = vec3(0.294, 0.494, 0.263);
	vec3 mid = vec3(0.322, 0.529, 0.278);
	vec3 light = vec3(0.353, 0.565, 0.290);
	vec3 bright = vec3(0.392, 0.604, 0.306);
	vec3 dry = vec3(0.471, 0.573, 0.318);

	float broad = fbm(p / 520.0);
	float patch = fbm(p / 110.0 + vec2(7.0, 3.0));
	float grain = hash12(floor(p / pixel_size));
	float v = broad * 0.40 + patch * 0.45 + (grain - 0.5) * 0.16 + 0.04;

	vec3 col = v < 0.40 ? deep : (v < 0.50 ? mid : (v < 0.60 ? light : bright));
	if (fbm(p / 260.0 + vec2(40.0, 11.0)) > 0.66 && v > 0.47) {
		col = mix(col, dry, 0.30);
	}

	// Grass tufts: a short lighter blade with a darker root pixel.
	vec2 tuft_cell = floor(p / (pixel_size * 4.0));
	float th = hash12(tuft_cell + 3.7);
	if (th > 0.72) {
		vec2 local = floor(mod(p, pixel_size * 4.0) / pixel_size);
		vec2 o = vec2(floor(hash12(tuft_cell + 1.3) * 3.0), floor(hash12(tuft_cell + 8.1) * 2.0));
		if (local == o) { col = col * 1.16 + vec3(0.02, 0.03, 0.0); }
		else if (local == o + vec2(0.0, 1.0)) { col *= 0.82; }
		else if (th > 0.90 && local == o + vec2(1.0, 0.0)) { col = col * 1.10; }
	}

	return col;
}

// Size of a detail pixel: two thirds of a ground pixel, which is two whole
// screen pixels at the default 0.75 zoom.
const float FINE = 2.0 / 3.0;

// Wildflowers, drawn on a finer grid than the ground so they read as flowers
// and not as loose tiles. They grow in drifts inside a few meadows;
// each one sits at its own spot in its cell, so no rows show. A bloom is four
// petals round a warm centre, a bud a single petal, both on a dark stem.
vec3 wildflowers(vec3 col, vec2 fine) {
	float fp = pixel_size * FINE;
	float meadow = fbm(fine / 210.0 + vec2(91.0, 27.0));
	if (meadow < 0.60) { return col; }
	float drift = vnoise(fine / 38.0 + vec2(5.0, 61.0));
	float cell_size = fp * 7.0;
	vec2 cell = floor(fine / cell_size);
	float h = hash12(cell + 51.0);
	float dense = (meadow - 0.60) * 2.2 + (drift - 0.5) * 1.5;
	if (h > clamp(dense, 0.0, 0.42)) { return col; }
	vec2 local = floor((fine - cell * cell_size) / fp);
	vec2 at = vec2(2.0) + floor(vec2(hash12(cell + 1.7), hash12(cell + 8.3)) * 3.0);
	vec2 d = local - at;
	// One colour per drift, with a few strays.
	float pick = fract(floor(vnoise(fine / 120.0 + vec2(13.0, 77.0)) * 9.0) * 0.37 + (h < 0.03 ? 0.4 : 0.0));
	vec3 petal = pick < 0.40 ? vec3(0.95, 0.94, 0.88) : (pick < 0.68 ? vec3(0.96, 0.80, 0.34) : (pick < 0.86 ? vec3(0.88, 0.55, 0.69) : vec3(0.62, 0.56, 0.86)));
	bool bloom = hash12(cell + 23.0) > 0.35;
	if (d == vec2(0.0)) { return bloom ? (pick < 0.40 ? vec3(0.93, 0.73, 0.27) : petal * 0.62) : petal; }
	if (bloom && abs(d.x) + abs(d.y) == 1.0) { return d.y > 0.0 ? petal * 0.84 : petal; }
	if (d.x == 0.0 && d.y == (bloom ? 2.0 : 1.0)) { return col * 0.66; }
	return col;
}

// Fine blades between the coarse tufts, and a slow mown sheen, so a big lawn
// has some texture up close without turning noisy from far away.
vec3 grass_blades(vec3 col, vec2 fine) {
	float fp = pixel_size * FINE;
	vec2 cell = floor(fine / (fp * 5.0));
	float h = hash12(cell + 140.0);
	if (h > 0.80) {
		vec2 local = floor(fine / fp) - cell * 5.0;
		vec2 at = floor(vec2(hash12(cell + 2.9), hash12(cell + 6.1)) * vec2(4.0, 2.0));
		vec2 d = local - at;
		if (d.x == 0.0 && d.y >= 0.0 && d.y < 2.0) { return d.y < 1.0 ? col * 1.13 + vec3(0.01, 0.02, 0.0) : col * 1.04; }
		if (d.x == 1.0 && d.y >= 1.0 && d.y < 3.0) { return col * 0.88; }
	}
	return col;
}

// Soft cloud shadows crossing the campus. Stepped in time and in tone so
// they move like the rest of the pixel art.
float cloud_shade(vec2 p, float t) {
	float ct = floor(t * 3.0) / 3.0;
	vec2 q = p / 430.0 + vec2(ct * 0.017, ct * 0.007);
	float cover = vnoise(q) * 0.7 + vnoise(q * 2.7 + vec2(4.0, 9.0)) * 0.3;
	return cover > 0.68 ? 0.90 : (cover > 0.64 ? 0.95 : 1.0);
}

bool is_intersection(ivec2 n) {
	if (!is_road(tile_at_cell(n))) { return false; }
	bool h = is_road(tile_at_cell(n + ivec2(-1, 0))) || is_road(tile_at_cell(n + ivec2(1, 0)));
	bool v = is_road(tile_at_cell(n + ivec2(0, -1))) || is_road(tile_at_cell(n + ivec2(0, 1)));
	return h && v;
}

vec3 road_color(vec2 p, ivec2 c) {
	vec3 asphalt = vec3(0.243, 0.259, 0.278);
	float g = hash12(floor(p / pixel_size) + 13.0);
	float wear = fbm(p / 140.0);
	vec3 col = asphalt * (0.92 + wear * 0.16);
	if (g > 0.94) { col *= 1.18; }
	else if (g < 0.05) { col *= 0.84; }

	// Curbs where the road meets anything else.
	float edge = dist_to(p, 3);
	if (edge < pixel_size * 1.0) {
		return vec3(0.651, 0.647, 0.604);
	}
	if (edge < pixel_size * 2.0) {
		return vec3(0.522, 0.522, 0.494);
	}
	if (edge < pixel_size * 3.0) {
		col *= 0.78;
	}

	bool l = is_road(tile_at_cell(c + ivec2(-1, 0)));
	bool r = is_road(tile_at_cell(c + ivec2(1, 0)));
	bool u = is_road(tile_at_cell(c + ivec2(0, -1)));
	bool d = is_road(tile_at_cell(c + ivec2(0, 1)));
	vec2 local = p - vec2(c) * tile_size;
	vec3 paint = vec3(0.871, 0.737, 0.329);
	bool horizontal = (l || r) && !(u || d);
	bool vertical = (u || d) && !(l || r);
	vec3 zebra = vec3(0.886, 0.882, 0.839);
	float cross_w = 16.0;
	// Crosswalks on the approach to every intersection.
	if (horizontal) {
		bool near_left = is_intersection(c + ivec2(-1, 0)) && local.x < cross_w;
		bool near_right = is_intersection(c + ivec2(1, 0)) && local.x > tile_size - cross_w;
		if (near_left || near_right) {
			if (local.x > pixel_size && local.x < tile_size - pixel_size && mod(local.y, 8.0) < 4.0) { return zebra; }
			return col;
		}
	}
	if (vertical) {
		bool near_top = is_intersection(c + ivec2(0, -1)) && local.y < cross_w;
		bool near_bottom = is_intersection(c + ivec2(0, 1)) && local.y > tile_size - cross_w;
		if (near_top || near_bottom) {
			if (local.y > pixel_size && local.y < tile_size - pixel_size && mod(local.x, 8.0) < 4.0) { return zebra; }
			return col;
		}
	}
	// Dead ends get a striped barricade instead of a road that just stops.
	vec3 red = vec3(0.788, 0.243, 0.212);
	bool dead_end_h = horizontal && (l != r);
	bool dead_end_v = vertical && (u != d);
	if (dead_end_h) {
		float into = r ? local.x : tile_size - local.x;
		if (into < 20.0 && into >= 8.0) { return mod(p.x + p.y, 16.0) < 8.0 ? red : zebra; }
		if (into < 30.0) { return col; }
	}
	if (dead_end_v) {
		float into = d ? local.y : tile_size - local.y;
		if (into < 20.0 && into >= 8.0) { return mod(p.x + p.y, 16.0) < 8.0 ? red : zebra; }
		if (into < 30.0) { return col; }
	}
	if (horizontal && abs(local.y - tile_size * 0.5 + pixel_size * 0.5) < pixel_size * 0.6 && mod(p.x, tile_size) < tile_size * 0.5) {
		col = paint;
	}
	if (vertical && abs(local.x - tile_size * 0.5 + pixel_size * 0.5) < pixel_size * 0.6 && mod(p.y, tile_size) < tile_size * 0.5) {
		col = paint;
	}
	if ((l || r) && (u || d)) {
		col *= 0.97;
	}
	return col;
}

// How much of the neighbourhood is sea: 0.5 on the shoreline.
float sea_near(vec2 p, float lod) {
	return textureLod(sea_map, (p - sea_origin) / sea_size, lod).r;
}

// Shoreline: above 0 at sea, below 0 on land, one unit is about 24 world px.
// The blur rounds the corners of the tile map and the noise frays the rest.
float sea_line(vec2 p) {
	float wobble = (water_tile(p / 420.0) - 0.5) * 0.62 + (water_tile(p / 120.0 + 0.4) - 0.5) * 0.26;
	return (sea_near(p, 1.6) - 0.5) * 2.0 + wobble * 0.8;
}

vec3 water_color(vec2 p, vec2 fine, float line, float t) {
	float px = pixel_size * FINE;
	float near = max(line, 0.0) * 22.0;
	float far = max((sea_near(p, 3.0) - 0.5) * 2.0, 0.0) * 96.0;
	float shore = max(near, far);
	vec3 col = water_surface(fine, px, shore, 1.0, vec2(-3.0, 2.0), water_rag(fine), t);
	// The surf rolls towards the city; the far shore lies in the lee.
	vec2 edge = min(p, map_cells * tile_size - p);
	float lee = min(edge.x, edge.y) < 40.0 ? 0.35 : 1.0;
	return mix(col, FOAM, water_foam(fine, px, shore, 1.0, water_lace(fine, t), t) * lee);
}

// The beach between lawn and sea: dry sand, then a dark wet strip that the
// waves reach.
vec3 beach_color(vec2 p, vec2 fine, float line, vec3 lawn) {
	float dry = -line + (hash12(floor(fine / (pixel_size * FINE))) - 0.5) * 0.10;
	vec3 sand = vec3(0.816, 0.745, 0.537);
	if (dry > 0.66) { return lawn * (dry < 0.80 ? 0.88 : 1.0); }
	if (dry > 0.56) { return mix(sand, lawn, 0.45); }
	vec3 col = dry < 0.20 ? sand * vec3(0.72, 0.70, 0.70) : (dry < 0.30 ? sand * 0.88 : sand);
	float grit = hash12(floor(fine / (pixel_size * FINE)) + 2.0);
	if (grit > 0.955) { col *= 0.84; }
	else if (grit < 0.03) { col = min(col * 1.12, vec3(1.0)); }
	return col;
}

vec3 forest_color(vec2 p) {
	// Dense canopy outside the playable campus. Rounded crowns from a cellular
	// pattern with a lit upper-left rim so the boundary reads as tree line.
	vec2 cell = floor(p / 34.0);
	float best = 1e5;
	float second = 1e5;
	vec2 best_center = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 n = cell + vec2(float(x), float(y));
			vec2 center = (n + vec2(hash12(n), hash12(n + 4.2))) * 34.0;
			float dd = length(p - center);
			if (dd < best) { second = best; best = dd; best_center = center; }
			else if (dd < second) { second = dd; }
		}
	}
	vec2 rel = (p - best_center) / 26.0;
	vec3 dark = vec3(0.157, 0.322, 0.188);
	vec3 base = vec3(0.208, 0.408, 0.220);
	vec3 lit = vec3(0.294, 0.514, 0.259);
	vec3 col = base;
	if (rel.x + rel.y < -0.55) { col = lit; }
	if (rel.x + rel.y > 0.65 || second - best < 3.0) { col = dark; }
	float g = hash12(floor(p / pixel_size) + 77.0);
	if (g > 0.93) { col *= 1.12; }
	return col;
}

void fragment() {
	vec2 p = (floor(world_pos / pixel_size) + 0.5) * pixel_size;
	vec2 fine = (floor(world_pos / (pixel_size * FINE)) + 0.5) * pixel_size * FINE;
	ivec2 c = ivec2(floor(p / tile_size));
	int t = tile_at_cell(c);
	vec3 col;
	float line = sea_near(p, 3.0) > 0.02 ? sea_line(fine) : -9.0;
	if (line > 0.0 && !is_road(t)) {
		col = water_color(p, fine, line, TIME);
	} else if (t == T_OUTSIDE) {
		col = forest_color(p);
		// Soft grass apron immediately outside the bounds.
		vec2 world_size = map_cells * tile_size;
		vec2 out_d = max(max(-p, p - world_size), vec2(0.0));
		float od = max(out_d.x, out_d.y);
		if (od < pixel_size * 3.0) {
			col = mix(grass_color(p) * 0.80, col, od / (pixel_size * 3.0));
		}
		// The far shore: the woods come right down to the water.
		if (line > -0.12) { col = vec3(0.263, 0.243, 0.169); }
		else if (line > -0.34) { col *= 0.72; }
	} else if (is_road(t)) {
		col = road_color(p, c);
	} else if (t == T_PLAZA || t == T_LOT) {
		float g = hash12(floor(p / pixel_size) + 5.0);
		col = vec3(0.565, 0.565, 0.529) * (0.94 + g * 0.10);
		vec2 local = mod(p, tile_size * 0.5);
		if (local.x < pixel_size || local.y < pixel_size) { col *= 0.86; }
	} else {
		col = wildflowers(grass_blades(grass_color(p), fine), fine);
		if (line > -0.9) { col = beach_color(p, fine, line, col); }
		// Concrete sidewalk with expansion joints along every road, then a
		// soft contact shade where the lawn meets the pavement.
		float rd = dist_to(p, 1);
		float walk = pixel_size * 2.0;
		if (rd < walk) {
			vec3 slab = vec3(0.706, 0.702, 0.663);
			if (hash12(floor(p / pixel_size) + 9.0) > 0.86) { slab *= 0.94; }
			if (mod(p.x, 24.0) < pixel_size * 0.6 || mod(p.y, 24.0) < pixel_size * 0.6) { slab *= 0.86; }
			if (rd > walk - pixel_size) { slab *= 0.82; }
			col = slab;
		} else if (rd < walk + pixel_size * 1.5) { col *= 0.82; }
		else if (rd < walk + pixel_size * 3.0) { col *= 0.92; }
	}
	if (t != T_OUTSIDE) { col *= cloud_shade(p, TIME); }
	// The node's modulate carries the day/night tint (white by day).
	COLOR = vec4(col * COLOR.rgb, 1.0);
}
