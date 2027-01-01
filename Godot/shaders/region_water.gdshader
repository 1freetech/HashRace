shader_type canvas_item;
render_mode unshaded;

// The harbour, lakes and rivers of the region maps: living water over the
// painted ground, with the shore it washes. scripts/region_water.gd draws it on
// a small canvas, one pixel per texel, each time the waves take a step.
//
// shore_map covers this body of water and a margin round it, one texel per 2
// world px: blue is water, green is anything built in or beside it (quay, pier,
// bridge, dam), red is both of them, so red ends where natural land begins.
// Its smaller mip levels are the same picture blurred, which is all it takes
// to know how far the shore is.

#include "water.gdshaderinc"

uniform sampler2D shore_map : filter_linear_mipmap, repeat_disable;
uniform vec2 origin = vec2(0.0);
uniform vec2 extent = vec2(1.0);
uniform vec2 flow = vec2(0.0);
uniform float sea = 0.0;
uniform vec3 bank : source_color = vec3(0.42, 0.40, 0.29);

// World px to one drawn pixel, which is also one texel of shore_map.
const float TEXEL = 2.0;
// Seconds, moving on in steps.
uniform float clock = 0.0;

varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

vec3 around(vec2 p, float lod) {
	return textureLod(shore_map, (p - origin) / extent, lod).rgb;
}

void fragment() {
	vec2 p = (floor(world_pos / TEXEL) + 0.5) * TEXEL;
	vec3 near = around(p, 3.0);
	if (texelFetch(shore_map, ivec2((p - origin) / TEXEL), 0).g > 0.5 || near.b < 0.10) {
		discard;
	}
	// Natural shores follow the blurred outline, so a lake drawn in steps gets
	// round banks. At a wall the water simply ends where the wall stands.
	vec2 rag = water_rag(p);
	float wobble = (rag.y - 0.5) * 0.30 + (water_tile(p / 47.0 + 0.4) - 0.5) * 0.14;
	float line = (near.r - 0.5 + wobble * (1.0 - smoothstep(0.9, 0.999, near.r))) * 2.0;
	vec3 col;
	if (line < 0.0) {
		// The bank: damp earth by the water, drier and grassier further up.
		float dry = -line + (water_hash(floor(p / TEXEL)) - 0.5) * 0.14;
		if (dry > 0.52) { discard; }
		col = dry < 0.20 ? bank * 0.70 : (dry < 0.40 ? bank : bank * 0.86);
	} else {
		// World px to the natural shore. Each blur knows a longer way.
		// The widest look is taken from a shifted spot, or the shelf of a long
		// straight shore would end in a ruler line.
		float wide = around(p + (rag - 0.5) * 90.0 * sea, 5.0).r;
		float shore = max(line * 13.0, (wide - 0.5) * 118.0) + smoothstep(0.92, 1.0, wide) * 110.0;
		col = water_surface(p, TEXEL, shore, sea, flow, rag, clock);
		// A wall stands over the water: its dark, broken reflection below it
		// and the slap of small waves along it.
		float lace = water_lace(p, clock);
		float sway = lace - 0.5;
		float roof = around(p - vec2(0.0, 13.0 + sway * 16.0), 2.0).g;
		col *= 1.0 - 0.40 * step(0.18, roof) + 0.14 * step(roof, 0.62) * step(0.18, roof);
		if (near.g > 0.40 && sway > 0.05) { col = mix(col, CREST, 0.55); }
		float foam = water_foam(p, TEXEL, near.r > 0.995 ? 99.0 : line * 13.0, sea, lace, clock);
		col = mix(col, FOAM, foam * mix(0.42, 1.0, sea));
	}
	COLOR = vec4(col, 1.0) * COLOR;
}
