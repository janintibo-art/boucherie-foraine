shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Plaque d'acceleration : chevrons qui filent
uniform vec4 couleur : source_color = vec4(1.0, 0.55, 0.05, 1.0);
void fragment() {
	vec2 u = vec2(abs(UV.x * 2.0 - 1.0), UV.y); float v = fract(u.y * 4.0 - u.x * 0.9 + TIME * 2.6); float c = smoothstep(0.42, 0.5, v) * smoothstep(1.0, 0.92, v); float b = smoothstep(0.90, 0.94, u.x); ALBEDO = couleur.rgb * 1.6; ALPHA = clamp((c * 1.05 * (1.0 - b) + b * 1.5 + 0.05) / 1.6, 0.0, 1.0);
}
