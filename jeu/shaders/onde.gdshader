shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Onde de choc : anneau lumineux qui s'elargit. La forme est dans ALPHA (voir le piege des nuanceurs additifs).
uniform float k = 0.0;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = smoothstep(0.70, 0.93, r) * smoothstep(1.0, 0.95, r) + 0.18 * smoothstep(0.2, 0.9, r) * step(r, 0.95);
	ALBEDO = mix(vec3(1.0, 0.86, 0.55), vec3(1.0, 0.45, 0.12), k) * 1.6;
	ALPHA = a * (1.0 - k) * 0.9;
}
