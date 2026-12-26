shader_type canvas_item;

// HD sprite filter. The game renders at the screen's own resolution, so
// sprites are drawn at fractional scales. Plain nearest sampling then gives
// uneven pixels when enlarged and shimmer when shrunk. This filter:
//   enlarged: keeps texels crisp with a one-screen-pixel blend between them and,
//             from about 1.6x, rounds stair steps along edges (the xBR rule);
//   shrunk:   averages the texels under each screen pixel.
// Colours are blended premultiplied so transparent edges leave no dark fringe.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec4 premultiplied(vec4 c) {
	return vec4(c.rgb * c.a, c.a);
}

// A macro, not a function: the engine rejects TEXTURE as a function argument.
#define TEXEL(at) premultiplied(textureLod(TEXTURE, ((at) + 0.5) * px, 0.0))

float gap(vec4 a, vec4 b) {
	return dot(abs(a - b), vec4(0.30, 0.50, 0.20, 1.0));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 p = UV / px;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	// Flat fills use a tiny white texture: leave them alone.
	if (max(1.0 / px.x, 1.0 / px.y) > 8.5) {
		vec2 step_size = max(max(abs(dx), abs(dy)), vec2(1e-4));
		float shrink = max(step_size.x, step_size.y);
		vec4 col = vec4(0.0);
		if (shrink > 1.05) {
			int n = int(clamp(ceil(shrink * 1.5), 2.0, 4.0));
			for (int j = 0; j < n; j++) {
				for (int i = 0; i < n; i++) {
					vec2 o = (vec2(float(i), float(j)) + 0.5) / float(n) - 0.5;
					col += TEXEL(floor(p + dx * o.x + dy * o.y));
				}
			}
			col /= float(n * n);
		} else {
			vec2 e = floor(p);
			vec2 q = p - e - 0.5;
			vec2 s = vec2(q.x < 0.0 ? -1.0 : 1.0, q.y < 0.0 ? -1.0 : 1.0);
			vec2 sx = vec2(s.x, 0.0);
			vec2 sy = vec2(0.0, s.y);
			vec4 M = TEXEL(e);
			vec4 F = TEXEL(e + sx);
			vec4 H = TEXEL(e + sy);
			vec4 I = TEXEL(e + s);
			vec2 a = abs(q);
			// Share of the neighbour texel under this screen pixel.
			vec2 w = clamp((a - 0.5) / step_size + 0.5, 0.0, 0.5);
			col = mix(mix(M, F, w.x), mix(H, I, w.x), w.y);
			if (shrink < 0.62 && gap(M, F) > 0.02 && gap(M, H) > 0.02) {
				vec4 B = TEXEL(e - sy);
				vec4 D = TEXEL(e - sx);
				vec4 C = TEXEL(e + sx - sy);
				vec4 G = TEXEL(e - sx + sy);
				vec4 F4 = TEXEL(e + 2.0 * sx);
				vec4 H5 = TEXEL(e + 2.0 * sy);
				vec4 I4 = TEXEL(e + 2.0 * sx + sy);
				vec4 I5 = TEXEL(e + sx + 2.0 * sy);
				float along = gap(M, C) + gap(M, G) + gap(I, H5) + gap(I, F4) + 4.0 * gap(H, F);
				float across = gap(H, D) + gap(H, I5) + gap(F, I4) + gap(F, B) + 4.0 * gap(M, I);
				if (along < across) {
					vec4 fill = gap(M, F) <= gap(M, H) ? F : H;
					col = mix(col, fill, smoothstep(0.5 - shrink * 0.7, 0.5 + shrink * 0.7, a.x + a.y));
				}
			}
		}
		COLOR = vec4(col.a > 0.0 ? col.rgb / col.a : vec3(0.0), col.a) * tint;
	}
}
