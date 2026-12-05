shader_type canvas_item;
render_mode unshaded;

// Hash Race campus terrain. One full-map pass replaces per-tile flat fills:
// pixel-snapped grass with tonal patches, tufts and flowers; asphalt service
// roads with concrete curbs and lane dashes; animated water with shallows,
// foam and a rocky boulder bank; and a forest canopy outside the playable bounds.
// The navigation tile map is uploaded as an R8 texture (one texel per tile).

uniform sampler2D tile_map : filter_nearest, repeat_disable;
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
// the requested class. kind 0 = water, 1 = road, 2 = not water, 3 = not road.
float dist_to(vec2 p, int kind) {
	ivec2 c = ivec2(floor(p / tile_size));
	float best = 1e5;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			ivec2 n = c + ivec2(x, y);
			int t = tile_at_cell(n);
			bool hit = false;
			if (kind == 0) { hit = t == T_WATER; }
			else if (kind == 1) { hit = is_road(t); }
			else if (kind == 2) { hit = t != T_WATER && t != T_OUTSIDE; }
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

	// Wildflowers grow in small clumps inside a few meadow patches: each bloom
	// is a 2x2 head with a darker centre pixel, never single-pixel confetti.
	float meadow = fbm(p / 210.0 + vec2(91.0, 27.0));
	vec2 bloom_cell = floor(p / (pixel_size * 3.0));
	float bh = hash12(bloom_cell + 51.0);
	if (meadow > 0.64 && bh > 0.90 - (meadow - 0.64) * 1.2) {
		vec2 local = floor(mod(p, pixel_size * 3.0) / pixel_size);
		float pick = hash12(bloom_cell + 7.0);
		vec3 petal = pick < 0.45 ? vec3(0.95, 0.94, 0.86) : (pick < 0.80 ? vec3(0.97, 0.82, 0.33) : vec3(0.90, 0.56, 0.70));
		if (local == vec2(0.0, 0.0) || local == vec2(1.0, 1.0)) { col = petal; }
		else if (local == vec2(1.0, 0.0)) { col = petal * 0.85; }
		else if (local == vec2(0.0, 1.0)) { col = mix(petal, vec3(0.80, 0.55, 0.20), 0.5); }
	}
	return col;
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

// Rocky bank: rounded boulders from a cellular pattern, lit from the upper
// left with a dark outline between stones, like a natural pond edge.
// Returns alpha 0 where there is no stone (gaps show what lies beneath).
vec4 shore_rock(vec2 p) {
	float cell_size = 26.0;
	vec2 cell = floor(p / cell_size);
	float best = 1e5;
	float second = 1e5;
	vec2 best_center = vec2(0.0);
	vec2 best_id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 n = cell + vec2(float(x), float(y));
			vec2 center = (n + 0.2 + 0.6 * vec2(hash12(n + 1.7), hash12(n + 9.3))) * cell_size;
			float dd = length(p - center);
			if (dd < best) { second = best; best = dd; best_center = center; best_id = n; }
			else if (dd < second) { second = dd; }
		}
	}
	float radius = cell_size * (0.52 + hash12(best_id + 3.1) * 0.20);
	if (best > radius) { return vec4(0.0); }
	if (second - best < pixel_size * 0.9 || best > radius - pixel_size * 0.9) {
		return vec4(0.20, 0.20, 0.19, 1.0);
	}
	float tint = hash12(best_id + 5.5);
	vec3 base = tint < 0.5 ? vec3(0.561, 0.553, 0.514) : (tint < 0.8 ? vec3(0.522, 0.494, 0.447) : vec3(0.612, 0.596, 0.541));
	vec2 rel = (p - best_center) / radius;
	vec3 col = base;
	if (rel.x + rel.y < -0.55) { col = base * 1.22 + vec3(0.03); }
	else if (rel.x + rel.y > 0.50) { col = base * 0.72; }
	if (hash12(floor(p / pixel_size) + 31.0) > 0.90) { col *= 0.92; }
	return vec4(col, 1.0);
}

vec3 water_color(vec2 p, float t) {
	vec3 deep = vec3(0.157, 0.369, 0.553);
	vec3 mid = vec3(0.208, 0.471, 0.651);
	vec3 shallow = vec3(0.333, 0.627, 0.737);
	vec3 foam = vec3(0.847, 0.933, 0.941);
	float shore = dist_to(p, 2);
	float wob = (fbm(p / 40.0 + vec2(t * 0.08, 0.0)) - 0.5) * 10.0;
	float depth = shore + wob;
	vec3 col = depth < 22.0 ? shallow : (depth < 70.0 ? mid : deep);
	// Boulders spill a little way into the water so the bank is not a ruler line.
	float spill = 4.0 + fbm(p / 30.0 + vec2(3.0, 8.0)) * 22.0;
	if (shore < spill) {
		vec4 rock = shore_rock(p);
		if (rock.a > 0.0) { return rock.rgb; }
	}
	// Animated foam band that breathes against the bank.
	float breathe = (sin(t * 1.4 + p.x * 0.02 + p.y * 0.015) * 0.5 + 0.5) * 4.0;
	if (shore < pixel_size + breathe) {
		return foam;
	}
	if (shore < pixel_size * 2.0 + breathe) {
		col = mix(col, foam, 0.45);
	}
	// Drifting ripple highlights, quantised in time to keep a pixel-art cadence.
	float qt = floor(t * 4.0) / 4.0;
	vec2 rp = p + vec2(qt * 6.0, sin(qt * 0.7) * 3.0);
	float ripple = sin(rp.y / 7.0 + fbm(rp / 55.0) * 7.0);
	float gate = hash12(floor(rp / vec2(pixel_size * 5.0, pixel_size)));
	if (ripple > 0.93 && gate > 0.45) {
		col = mix(col, vec3(0.62, 0.82, 0.90), depth < 22.0 ? 0.55 : 0.40);
	}
	float glint = hash12(floor(p / pixel_size) + floor(t * 2.0));
	if (glint > 0.997) {
		col = vec3(0.90, 0.97, 1.0);
	}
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
	ivec2 c = ivec2(floor(p / tile_size));
	int t = tile_at_cell(c);
	vec3 col;
	if (t == T_OUTSIDE) {
		col = forest_color(p);
		// Soft grass apron immediately outside the bounds.
		vec2 world_size = map_cells * tile_size;
		vec2 out_d = max(max(-p, p - world_size), vec2(0.0));
		float od = max(out_d.x, out_d.y);
		if (od < pixel_size * 3.0) {
			col = mix(grass_color(p) * 0.80, col, od / (pixel_size * 3.0));
		}
	} else if (t == T_WATER) {
		col = water_color(p, TIME);
	} else if (is_road(t)) {
		col = road_color(p, c);
	} else if (t == T_PLAZA || t == T_LOT) {
		float g = hash12(floor(p / pixel_size) + 5.0);
		col = vec3(0.565, 0.565, 0.529) * (0.94 + g * 0.10);
		vec2 local = mod(p, tile_size * 0.5);
		if (local.x < pixel_size || local.y < pixel_size) { col *= 0.86; }
	} else {
		col = grass_color(p);
		// Rocky bank where grass meets water: a ragged band of boulders over
		// damp earth, with mossy darker grass just behind it.
		float wd = dist_to(p, 0);
		float bank = 16.0 + fbm(p / 40.0) * 22.0;
		if (wd < bank) {
			vec4 rock = shore_rock(p);
			vec3 earth = vec3(0.392, 0.345, 0.255);
			if (hash12(floor(p / pixel_size) + 2.0) > 0.80) { earth *= 0.86; }
			col = rock.a > 0.0 ? rock.rgb : earth;
		} else if (wd < bank + pixel_size * 2.0) {
			col *= 0.80;
		} else if (wd < bank + pixel_size * 4.0) {
			col *= 0.90;
		}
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
	COLOR = vec4(col, 1.0);
}
