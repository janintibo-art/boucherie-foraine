shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// Tube antigravite : panneaux de verre a alveoles, gouttes qui filent, impulsions
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = UV.x, l = UV.y; vec2 p = vec2(a, l) * 0.62; vec2 r = vec2(1.0, 1.732); vec2 h0 = mod(p, r) - r * 0.5, h3 = mod(p - r * 0.5, r) - r * 0.5; vec2 g = dot(h0, h0) < dot(h3, h3) ? h0 : h3; g = abs(g); float d = max(dot(g, normalize(r)), g.x);
	float aw = fwidth(d); float hex = smoothstep(0.455 - aw, 0.485, d); float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0); float imp = pow(fract(l * 0.018 - TIME * 0.9), 9.0); vec4 n = texture(noise, vec2(a * 0.35, l * 0.05 - TIME * 0.02));
	float gou = smoothstep(0.66, 0.74, texture(noise, vec2(a * 0.9, l * 0.5 + TIME * 0.05)).r * 0.5 + n.b * 0.5); vec3 c = mix(vec3(0.05, 0.75, 1.0), vec3(0.75, 0.10, 1.0), 0.5 + 0.5 * sin(l * 0.05 + a * 0.12));
	ALBEDO = vec3(0.02, 0.04, 0.06); EMISSION = c * (hex * (0.28 + 2.4 * imp) + fr * 0.10) * courant; ALPHA = clamp(0.10 + 0.5 * hex + 0.45 * fr + 0.08 * gou, 0.0, 0.9); ROUGHNESS = mix(0.04, 0.3, gou); SPECULAR = 0.8;
}
