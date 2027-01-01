shader_type canvas_item;
render_mode unshaded;

// White water below a dam, over the river region_water.gdshader paints: thick
// foam where the spill lands, torn into flakes that thin out downstream.

#include "water.gdshaderinc"

// The stretch it covers, and the current (world px a second, left or right).
uniform vec4 spill = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 flow = vec2(1.0, 0.0);
const float TEXEL = 2.0;
uniform float clock = 0.0;
// The river's shore, as in region_water.gdshader.
uniform sampler2D shore_map : filter_linear_mipmap, repeat_disable;
uniform vec2 origin = vec2(0.0);
uniform vec2 extent = vec2(1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

void fragment() {
	vec2 p = (floor(world_pos / TEXEL) + 0.5) * TEXEL;
	vec2 river = (p - origin) / extent;
	if (textureLod(shore_map, river, 3.0).b < 0.62 || textureLod(shore_map, river, 0.0).g > 0.5) { discard; }
	vec2 into = (p - spill.xy) / spill.zw;
	float along = flow.x < 0.0 ? 1.0 - into.x : into.x;
	// Calmer along the banks.
	float churn = (1.0 - along) * smoothstep(-0.05, 0.16, into.y) * (1.0 - smoothstep(0.84, 1.05, into.y));
	vec2 q = p - flow * clock * 2.2;
	float boil = water_tile(q / vec2(210.0, 120.0)) * 0.6 + water_tile(q / vec2(84.0, 46.0) + 0.3) * 0.4;
	float need = 0.80 - churn * 0.46;
	if (boil > need + 0.07) { COLOR = vec4(FOAM, 1.0); }
	else if (boil > need) { COLOR = vec4(CREST, 0.75); }
	else if (boil > need - 0.06) { COLOR = vec4(SHALLOW, 0.6); }
	else { discard; }
}
