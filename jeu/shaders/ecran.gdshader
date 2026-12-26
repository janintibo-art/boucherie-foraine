shader_type spatial;
render_mode shadows_disabled;
#include "res://shaders/ville_commun.gdshaderinc"
// Ecran geant a diodes : les publicites defilent, avec parasites au changement
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable;
instance uniform float graine = 0.0;
instance uniform float taille = 8.0;
void fragment() {
	float t = TIME / 6.5 + graine * 8.0; float k = floor(t); float f = fract(t); float par = smoothstep(0.05, 0.0, f) + smoothstep(0.96, 1.0, f) + step(0.985, h1(floor(TIME * 9.0) + graine)) * 0.6;
	vec2 u = UV; u.x += (texture(noise, vec2(floor(u.y * 26.0) * 0.071, floor(TIME * 18.0) * 0.13)).b - 0.5) * 0.16 * par; float n = mod(floor(h1(k * 3.7 + graine * 11.0) * 8.0), 8.0); vec2 c = vec2(mod(n, 4.0), floor(n / 4.0));
	vec3 p = texture(atlas, (clamp(u, 0.004, 0.996) + c) / vec2(4.0, 2.0)).rgb; p.r = mix(p.r, texture(atlas, (clamp(u + vec2(0.02 * par, 0.0), 0.004, 0.996) + c) / vec2(4.0, 2.0)).r, 0.8);
	vec2 px = UV * vec2(taille, taille * 1.5) * 26.0; vec2 g = abs(fract(px) - 0.5); float nette = 1.0 - smoothstep(0.25, 0.7, max(fwidth(px.x), fwidth(px.y))); float dio = mix(1.0, smoothstep(0.55, 0.25, length(g)) * 1.7, nette);
	float bal = 0.92 + 0.08 * sin(UV.y * 40.0 + TIME * 5.0) + 0.12 * smoothstep(0.03, 0.0, abs(fract(UV.y + TIME * 0.17) - 0.5));
	ALBEDO = vec3(0.01); EMISSION = p * p * 2.3 * dio * bal * courant; ROUGHNESS = 0.25;
}
