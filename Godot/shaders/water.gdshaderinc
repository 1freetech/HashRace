// Living pixel-art water, shared by the sea round HQ City
// (campus_terrain.gdshader) and the harbour, lakes and rivers of the region
// maps (region_water.gdshader), so all the water in the game is one family.
//
// Everything is drawn on a grid of px world pixels and moves in steps, like
// the rest of the pixel art. The waves come from one small tiling noise
// picture (scripts/water_noise.gd) read at different scales.

uniform sampler2D water_noise : filter_nearest, repeat_enable;

const float WATER_FPS = 6.0;
const vec3 SHALLOW = vec3(0.388, 0.678, 0.729);
const vec3 CREST = vec3(0.710, 0.878, 0.922);
const vec3 FOAM = vec3(0.898, 0.957, 0.961);

float water_tile(vec2 uv) {
	return textureLod(water_noise, uv, 0.0).r;
}

float water_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Two sizes of noise in a map's own place: x broad, y finer, both 0 to 1.
vec2 water_rag(vec2 p) {
	return vec2(water_tile(p / 610.0 + vec2(0.31, 0.0)), water_tile(p / 190.0));
}

// The height of the surface: two sheets of long, low waves sliding through
// each other, so crests grow, join and vanish instead of just moving along.
float water_swell(vec2 p, vec2 drift, float t, vec2 stretch) {
	vec2 a = (p - drift * t + vec2(t * 5.0, t * 1.4)) / stretch;
	vec2 b = (p - drift * t * 0.8 + vec2(t * -4.0, t * 0.9)) / (stretch * vec2(0.71, 0.83));
	return (water_tile(a + vec2(a.y * 0.37, 0.0)) + water_tile(b + vec2(0.43 - b.y * 0.29, 0.17))) * 0.5;
}

// p: world position on the pixel grid. px: size of one drawn pixel.
// shore: world px to the nearest shore. sea: 0 a still pond, 1 the open sea.
// flow: the current in world px a second. rag: water_rag(p).
vec3 water_surface(vec2 p, float px, float shore, float sea, vec2 flow, vec2 rag, float time) {
	const vec3 SHELF = vec3(0.275, 0.565, 0.678);
	const vec3 MID = vec3(0.200, 0.459, 0.608);
	const vec3 DEEP = vec3(0.157, 0.384, 0.541);
	const vec3 ABYSS = vec3(0.133, 0.333, 0.490);
	float t = floor(time * WATER_FPS) / WATER_FPS;
	float river = min(length(flow) / 20.0, 1.0);

	// Depth: ragged shelves off the shore.
	float grain = water_hash(floor(p / px)) - 0.5;
	float depth = shore + (dot(rag, vec2(0.65, 0.35)) - 0.5) * mix(26.0, 70.0, sea) * smoothstep(2.0, 40.0, shore) + grain * 3.0;
	float wide = mix(0.45, 1.0, sea);
	vec3 col = depth < 13.0 * wide ? SHALLOW : (depth < 32.0 * wide ? SHELF : (depth < 74.0 * wide ? MID : DEEP));
	// Waves come in groups. The calm water between them looks darker.
	float group = water_tile(p / vec2(820.0, 520.0) + vec2(t * -0.006, 0.61));
	if (depth > 96.0 * wide && group + grain * 0.03 < 0.45) { col = ABYSS; }

	// Swells: a lit crest line over a darker trough.
	vec2 long_waves = mix(vec2(620.0, 118.0), vec2(1150.0, 150.0), max(sea, river));
	float here = water_swell(p, flow, t, long_waves);
	float above = water_swell(p - vec2(0.0, px), flow, t, long_waves);
	float lively = smoothstep(0.40, 0.62, group) * mix(0.75, 1.0, max(sea, river));
	for (int i = 0; i < 2; i++) {
		float level = i == 0 ? 0.545 : 0.455;
		if (here > level && above <= level) { col = mix(col, CREST, (i == 0 ? 0.52 : 0.26) * (0.16 + 0.84 * lively)); }
		else if (here <= level && above > level) { col *= i == 0 ? 0.90 : 0.94; }
	}
	if (here > 0.60 + 0.03 * (1.0 - lively)) { col *= 1.045; }

	// Whitecaps out at sea, streaks of foam on a river.
	if (above > 0.665 && here <= 0.665 && sea > 0.5 && lively > 0.7) { col = mix(col, FOAM, 0.75); }

	// Sun glitter: a spark grows to a little star and goes out again.
	vec2 cell = floor(p / (px * 24.0));
	float beat = time * 0.9 + water_hash(cell + 7.0) * 6.0;
	float spark = water_hash(cell + floor(beat) * 13.0);
	if (spark > 0.90 && depth > 20.0 * wide) {
		vec2 at = floor(vec2(water_hash(cell + floor(beat) + 3.1), water_hash(cell + floor(beat) + 5.9)) * 18.0) + 3.0;
		vec2 d = abs(floor(p / px) - cell * 24.0 - at);
		float life = 1.0 - abs(fract(beat) * 2.0 - 1.0);
		if (d.x + d.y < 0.5 && life > 0.2) { col = FOAM; }
		else if (d.x + d.y < 1.5 && life > 0.6) { col = mix(col, FOAM, 0.55); }
	}
	return col;
}

// Fine noise that creeps with the waves, for foam and broken reflections.
float water_lace(vec2 p, float time) {
	return water_tile(p / vec2(74.0, 58.0) + vec2(0.0, floor(time * WATER_FPS) / WATER_FPS * 0.03));
}

// Waves running up a natural shore: a lace of foam that comes and goes, and a
// second, broken line further out. lace: water_lace(p, time). Returns the
// foam's strength.
float water_foam(vec2 p, float px, float shore, float sea, float lace, float time) {
	float t = floor(time * WATER_FPS) / WATER_FPS;
	if (shore > 40.0) { return 0.0; }
	float along = water_tile(p / 330.0 + vec2(t * 0.012, 0.0));
	float reach = mix(1.0, 3.0, sea) + (0.5 + 0.5 * sin(t * mix(0.7, 1.1, sea) + along * 14.0)) * mix(2.0, 6.0, sea);
	float edge = shore + (lace - 0.5) * mix(5.0, 11.0, sea);
	if (edge < reach) { return 0.92; }
	if (edge < reach + px) { return 0.45; }
	// The line further out is smoother, and has long gaps.
	float ease = shore + (along - 0.5) * 26.0;
	float second = mix(14.0, 24.0, sea) - (0.5 + 0.5 * sin(t * 0.6 + along * 11.0)) * 6.0;
	if (sea > 0.3 && abs(ease - second) < px * 0.6 && fract(along * 5.0) > 0.45) { return 0.50; }
	return 0.0;
}
