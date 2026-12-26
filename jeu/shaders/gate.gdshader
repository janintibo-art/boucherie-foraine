shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float a = pow(max(UV.y, 0.0), 2.6) * 0.34;
	float s = smoothstep(0.42, 0.5, fract(UV.y * 5.0 + TIME * 0.6)) * 0.10 * UV.y;
	ALBEDO = vec3(0.10, 1.0, 0.25) * (a + s);
	ALPHA = clamp(a + s, 0.0, 1.0);
}
