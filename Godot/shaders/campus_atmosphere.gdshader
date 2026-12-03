shader_type canvas_item;
render_mode unshaded;

// Soft screen-edge vignette that frames the playfield without touching the HUD.
uniform float strength = 0.30;

void fragment() {
	vec2 d = UV - vec2(0.5);
	d.x *= 1.25;
	float v = smoothstep(0.45, 0.98, length(d) * 1.35);
	COLOR = vec4(0.02, 0.05, 0.08, v * strength);
}
