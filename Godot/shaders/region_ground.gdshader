shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The natural ground of the region maps. It runs once, when a map loads, into
// a picture region_map.gd then draws like any other texture, so a frame costs
// the same as it did with flat colours. See region_ground.gd.
//
// base_map is the flat ground baked by region_scenery.gd, one texel per 2 world
// px. Its alpha says what each texel is: 255 is built (roads, pavement, fields,
// water) and is copied as it is; K_* is open land of that kind in the texel's
// own base colour; K_SOFT is a worn edge the open land grows over.

uniform sampler2D base_map : filter_nearest, repeat_disable;
// Hand-drawn clumps, stones and flowers (region_ground.gd MOTIFS): one row per
// kind of land, red = tone index.
uniform sampler2D motif_map : filter_nearest, repeat_disable;
uniform vec2 origin = vec2(0.0);
uniform vec2 salt = vec2(0.0);
uniform vec3 flowers[4];
uniform int flower_count = 0;

const float TEXEL = 2.0;
const float COARSE = 4.0;
const ivec2 MOTIF = ivec2(12, 10);
const int VARIANTS = 6;

const int K_LAWN = 254;
const int K_PRAIRIE = 253;
const int K_MEADOW = 252;
const int K_SOIL = 251;
const int K_SNOW = 250;
const int K_SAND = 249;
const int K_SOFT = 248;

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

int kind_at(ivec2 at) {
	ivec2 size = textureSize(base_map, 0);
	if (at.x < 0 || at.y < 0 || at.x >= size.x || at.y >= size.y) { return 0; }
	return int(texelFetch(base_map, at, 0).a * 255.0 + 0.5);
}

bool is_open(int kind) {
	return kind >= K_SAND && kind <= K_LAWN;
}

// Four stepped tones around the land's own colour, from patches of two sizes.
// The grain breaks the steps up into a dithered edge; warm tints the lit ones.
vec3 patches(vec3 base, vec2 p, vec2 stretch, float strength, vec3 warm) {
	float broad = fbm(p / (430.0 * stretch));
	float patch = fbm(p / (120.0 * stretch) + vec2(7.0, 3.0));
	float grain = hash12(p);
	float v = broad * 0.42 + patch * 0.46 + (grain - 0.5) * 0.12 + 0.03;
	vec3 deep = base * (1.0 - 0.085 * strength);
	vec3 light = base * (1.0 + 0.075 * strength) + warm * 0.4 * strength;
	vec3 bright = base * (1.0 + 0.150 * strength) + warm * strength;
	return v < 0.40 ? deep : (v < 0.485 ? base : (v < 0.575 ? light : bright));
}

vec3 land(int kind, vec3 base, vec2 p, vec2 fine) {
	vec3 col;
	if (kind == K_PRAIRIE) {
		// Dry grass combed by the wind, with greener hollows.
		col = patches(base, p, vec2(1.7, 0.6), 1.0, vec3(0.018, 0.016, 0.0));
		float green = fbm(p / 300.0 + vec2(40.0, 11.0));
		if (green > 0.585) { col = mix(col, vec3(0.44, 0.51, 0.27), green > 0.63 ? 0.34 : 0.18); }
		float comb = vnoise(vec2(fine.x / 46.0 + fine.y / 90.0, fine.y / 5.0));
		if (comb > 0.80) { col *= 1.085; }
		else if (comb < 0.17) { col *= 0.93; }
	} else if (kind == K_SOIL) {
		// Worn oilfield dirt: pale dust, damp hollows.
		col = patches(base, p, vec2(1.0), 1.15, vec3(0.010, 0.004, 0.0));
		float dust = fbm(p / 210.0 + vec2(23.0, 71.0));
		if (dust > 0.60) { col = mix(col, vec3(0.545, 0.435, 0.322), dust > 0.655 ? 0.30 : 0.16); }
		float damp = fbm(p / 170.0 + vec2(3.0, 44.0));
		if (damp < 0.335) { col *= damp < 0.30 ? 0.80 : 0.89; }
		float grit = hash12(fine + 5.0);
		if (grit > 0.965) { col *= 1.14; }
		else if (grit < 0.035) { col *= 0.86; }
	} else if (kind == K_SNOW) {
		// Long low drifts: a lit crest over a blue hollow.
		float drift = fbm(vec2(p.x / 330.0 + p.y / 900.0, p.y / 96.0)) + (hash12(p) - 0.5) * 0.045;
		vec3 hollow = base * vec3(0.905, 0.935, 0.965);
		vec3 crest = min(base * 1.085 + vec3(0.02), vec3(0.965, 0.98, 0.99));
		col = drift < 0.375 ? hollow : (drift < 0.445 ? mix(hollow, base, 0.55) : (drift < 0.545 ? base : (drift < 0.61 ? mix(base, crest, 0.55) : crest)));
		if (hash12(fine + 61.0) > 0.993) { col = vec3(1.0); }
	} else if (kind == K_SAND) {
		// Sand with wind ripples in the open stretches.
		col = patches(base, p, vec2(1.3, 0.9), 0.85, vec3(0.018, 0.014, 0.0));
		float red = fbm(p / 260.0 + vec2(31.0, 5.0));
		if (red > 0.60) { col = mix(col, vec3(0.745, 0.545, 0.365), red > 0.65 ? 0.28 : 0.15); }
		float field = fbm(p / 190.0 + vec2(9.0, 83.0));
		if (field > 0.53) {
			float wave = fine.y / 13.0 + fbm(fine / vec2(120.0, 60.0)) * 5.0;
			float crest = fract(wave);
			if (crest < 0.17) { col *= 1.075; }
			else if (crest < 0.34) { col *= 0.925; }
		}
	} else {
		// Lawn and meadow, as in HQ City.
		col = patches(base, p, vec2(1.0), kind == K_MEADOW ? 1.25 : 1.05, vec3(0.016, 0.018, 0.0));
		float dry = fbm(p / 260.0 + vec2(40.0, 11.0));
		if (dry > 0.62) { col = mix(col, vec3(0.50, 0.58, 0.31), kind == K_MEADOW ? 0.16 : 0.24); }
		// Single blades between the drawn tufts.
		vec2 cell = floor(fine / (TEXEL * 5.0));
		float h = hash12(cell + 140.0);
		if (h > 0.70) {
			vec2 d = floor(fine / TEXEL) - cell * 5.0 - floor(vec2(hash12(cell + 2.9), hash12(cell + 6.1)) * vec2(4.0, 3.0));
			if (d.x == 0.0 && d.y >= 0.0 && d.y < 2.0) { col = col * (d.y < 1.0 ? 1.13 : 1.05); }
			else if (d.x == 1.0 && d.y == 1.0) { col *= 0.88; }
		}
	}
	return col;
}

// How thick each kind's clumps grow: x where they are sparse, y where dense.
vec2 growth(int kind) {
	if (kind == K_MEADOW) { return vec2(0.12, 0.62); }
	if (kind == K_PRAIRIE) { return vec2(0.10, 0.60); }
	if (kind == K_SOIL) { return vec2(0.08, 0.42); }
	if (kind == K_SNOW) { return vec2(0.04, 0.26); }
	if (kind == K_SAND) { return vec2(0.07, 0.40); }
	return vec2(0.08, 0.50);
}

// One hand-drawn motif per cell at its own spot, half of them mirrored. The
// last two motifs of a row are the kind's flowers or its rare finds.
vec3 clumps(int kind, vec3 col, vec2 fine) {
	vec2 grid = floor(fine / TEXEL);
	const vec2 CELL = vec2(17.0, 15.0);
	// Every other row is shifted so no columns show.
	float row = floor(grid.y / CELL.y);
	grid.x += mod(row, 2.0) * 8.0;
	vec2 cell = vec2(floor(grid.x / CELL.x), row);
	float h = hash12(cell + 51.0);
	float thick = vnoise(fine / 150.0 + vec2(5.0, 61.0)) * 0.65 + vnoise(fine / 47.0) * 0.35;
	vec2 span = growth(kind);
	if (h > mix(span.x, span.y, smoothstep(0.42, 0.72, thick))) { return col; }
	ivec2 at = ivec2(grid - cell * CELL - floor(vec2(hash12(cell + 1.7), hash12(cell + 8.3)) * (CELL - vec2(MOTIF) + 1.0)));
	if (at.x < 0 || at.y < 0 || at.x >= MOTIF.x || at.y >= MOTIF.y) { return col; }
	if (hash12(cell + 77.0) > 0.5) { at.x = MOTIF.x - 1 - at.x; }
	int variant = int(hash12(cell + 23.0) * 4.0);
	bool blooms = kind == K_LAWN || kind == K_MEADOW || kind == K_PRAIRIE || kind == K_SAND;
	float rare = vnoise(fine / 170.0 + vec2(91.0, 27.0));
	if ((!blooms || flower_count > 0) && rare > 0.60 && hash12(cell + 33.0) < (rare - 0.52) * 3.2) {
		variant = 4 + int(hash12(cell + 12.0) * 2.0);
	}
	int tone = int(texelFetch(motif_map, at + ivec2(variant, K_LAWN - kind) * MOTIF, 0).r * 255.0 + 0.5);
	if (tone == 0) { return col; }
	bool snow = kind == K_SNOW;
	if (tone == 1) { return snow ? col * vec3(0.86, 0.90, 0.94) : col * 0.80; }
	if (tone == 2) { return snow ? col * vec3(0.76, 0.82, 0.88) : col * 0.64; }
	if (tone == 3) { return snow ? min(col * 1.06, vec3(0.98)) : col * 1.13 + vec3(0.012, 0.014, 0.0); }
	if (tone == 4) { return snow ? vec3(0.985, 0.995, 1.0) : col * 1.28 + vec3(0.03, 0.03, 0.01); }
	// Straw: dead stems through dirt, sand and snow.
	if (tone == 5) { return snow ? vec3(0.60, 0.54, 0.42) : vec3(0.690, 0.592, 0.353); }
	if (tone == 6) { return snow ? vec3(0.43, 0.39, 0.32) : vec3(0.475, 0.392, 0.235); }
	// Stone.
	bool sandy = kind == K_SAND;
	if (tone == 7) { return sandy ? vec3(0.800, 0.690, 0.545) : vec3(0.655, 0.635, 0.592); }
	if (tone == 8) { return sandy ? vec3(0.560, 0.435, 0.330) : vec3(0.455, 0.435, 0.404); }
	// Flowers: one colour per drift. Petal, then heart.
	int pick = int(floor(vnoise(fine / 130.0 + vec2(13.0, 77.0)) * 7.0)) % max(flower_count, 1);
	vec3 petal = flowers[clamp(pick, 0, 3)];
	if (tone == 9) { return petal; }
	return petal.r > 0.85 && petal.g > 0.85 && petal.b > 0.75 ? vec3(0.93, 0.73, 0.27) : petal * 0.66;
}

// Steps (in texels, up to 4) to the nearest built texel along the axes.
float built_near(ivec2 at) {
	for (int d = 1; d <= 4; d++) {
		if (kind_at(at + ivec2(d, 0)) == 255 || kind_at(at - ivec2(d, 0)) == 255
				|| kind_at(at + ivec2(0, d)) == 255 || kind_at(at - ivec2(0, d)) == 255) {
			return float(d);
		}
	}
	return 9.0;
}

void fragment() {
	ivec2 at = ivec2(UV * vec2(textureSize(base_map, 0)));
	vec4 texel = texelFetch(base_map, at, 0);
	int kind = int(texel.a * 255.0 + 0.5);
	vec2 fine = origin + (vec2(at) + 0.5) * TEXEL + salt;
	vec2 p = (floor(fine / COARSE) + 0.5) * COARSE;
	vec3 base = texel.rgb;
	if (kind == K_SOFT) {
		// The land creeps over a worn edge in uneven tongues.
		float reach = 0.2 + vnoise(fine / 9.0 + vec2(3.0, 19.0)) * 2.3 + vnoise(fine / 31.0) * 1.5;
		for (int d = 1; d <= 3 && kind == K_SOFT; d++) {
			for (int i = 0; i < 8; i++) {
				ivec2 way = ivec2(i < 3 ? 1 : (i < 6 ? -1 : 0), i == 6 || i % 3 == 1 ? 1 : (i == 7 || i % 3 == 2 ? -1 : 0));
				int next = kind_at(at + way * d);
				if (is_open(next) && float(d) < reach) {
					kind = next;
					base = texelFetch(base_map, at + way * d, 0).rgb;
					break;
				}
			}
		}
	}
	vec3 col = base;
	if (is_open(kind)) {
		col = clumps(kind, land(kind, base, p, fine), fine);
		// A soft contact shade where land meets anything built.
		float d = built_near(at);
		if (d < 2.0) { col *= kind == K_SNOW ? 0.90 : 0.80; }
		else if (d < 4.0) { col *= kind == K_SNOW ? 0.95 : 0.90; }
	} else if (kind == K_SOFT) {
		col = base * (0.95 + hash12(floor(fine / TEXEL) + 9.0) * 0.10);
	}
	COLOR = vec4(col, 1.0);
}
