shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 u;
void vertex() { u = UV; }
void fragment() {
	// anneau de feu : u.x autour, u.y = 0 a la base
	float n = texture(noise, vec2(u.x * 5.0, u.y * 0.5 - TIME * 0.9)).r * 0.65 + texture(noise, vec2(u.x * 11.0, u.y * 0.9 - TIME * 1.7)).b * 0.35;
	float f = smoothstep(0.0, 0.55, n * 1.35 - u.y * 1.05) * smoothstep(0.0, 0.08, u.y + 0.05);
	ALBEDO = vec3(3.4, 1.15, 0.22) * f + vec3(1.0, 0.8, 0.4) * pow(f, 5.0) * 2.5;
	ALPHA = clamp(f, 0.0, 1.0);
}
