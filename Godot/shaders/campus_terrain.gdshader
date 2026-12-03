shader_type canvas_item;
render_mode unshaded;

// Hash Race campus terrain. One full-map pass replaces per-tile flat fills:
// pixel-snapped grass with tonal patches, tufts and flowers; asphalt service
// roads with concrete curbs and lane dashes; animated water with shallows,
// foam and a sandy bank; and a forest canopy outside the playable bounds.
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
	vec3 deep = vec3(0.278, 0.478, 0.255);
	vec3 mid = vec3(0.318, 0.529, 0.275);
	vec3 light = vec3(0.365, 0.576, 0.290);
	vec3 bright = vec3(0.420, 0.627, 0.314);
	vec3 dry = vec3(0.506, 0.584, 0.322);

	float broad = fbm(p / 520.0);
	float patch = fbm(p / 110.0 + vec2(7.0, 3.0));
	float grain = hash12(floor(p / pixel_size));
	float v = broad * 0.55 + patch * 0.45 + (grain - 0.5) * 0.10;

	vec3 col = v < 0.40 ? deep : (v < 0.50 ? mid : (v < 0.60 ? light : bright));
	if (fbm(p / 260.0 + vec2(40.0, 11.0)) > 0.66 && v > 0.47) {
		col = mix(col, dry, 0.45);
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

	// Sparse wildflower meadows, clustered by a low-frequency mask.
	float meadow = fbm(p / 180.0 + vec2(91.0, 27.0));
	float fh = hash12(floor(p / pixel_size) + 51.0);
	if (meadow > 0.62 && fh > 0.965) {
		float pick = hash12(floor(p / pixel_size) + 7.0);
		col = pick < 0.40 ? vec3(0.94, 0.93, 0.84) : (pick < 0.75 ? vec3(0.96, 0.80, 0.30) : vec3(0.88, 0.52, 0.66));
	}
	return col;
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
	if (horizontal && abs(local.y - tile_size * 0.5 + pixel_size * 0.5) < pixel_size * 0.6 && mod(p.x, tile_size) < tile_size * 0.5) {
		col = paint;
	}
	if (vertical && abs(local.x - tile_size * 0.5 + pixel_size * 0.5) < pixel_size * 0.6 && mod(p.y, tile_size) < tile_size * 0.5) {
		col = paint;
	}
	// Crosswalk bars at the edges of intersections.
	if ((l || r) && (u || d)) {
		col *= 0.97;
	}
	return col;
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
	vec3 dark = vec3(0.118, 0.247, 0.157);
	vec3 base = vec3(0.169, 0.337, 0.192);
	vec3 lit = vec3(0.263, 0.459, 0.239);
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
		// Sandy bank where grass meets water.
		float wd = dist_to(p, 0);
		float bank = 10.0 + (fbm(p / 30.0) - 0.5) * 10.0;
		if (wd < bank) {
			vec3 sand = vec3(0.788, 0.718, 0.502);
			vec3 wet = vec3(0.612, 0.557, 0.412);
			col = wd < bank * 0.40 ? wet : sand;
			if (hash12(floor(p / pixel_size) + 2.0) > 0.88) { col *= 0.90; }
		} else if (wd < bank + pixel_size * 2.0) {
			col *= 0.90;
		}
		// Contact shade along curbs so roads sit into the lawn.
		float rd = dist_to(p, 1);
		if (rd < pixel_size * 1.5) { col *= 0.80; }
		else if (rd < pixel_size * 3.0) { col *= 0.91; }
	}
	COLOR = vec4(col, 1.0);
}
