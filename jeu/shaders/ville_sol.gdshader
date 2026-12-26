shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// Rues et trottoirs detrempes. route = true : ruban de la chaussee, avec ses lignes et ses bords lumineux.
uniform bool route = false;
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_asphalt : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_dalles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_dalles : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_tole : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_tole : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x); BINORMAL = normalize(cross(TANGENT, NORMAL));
}
void fragment() {
	vec2 uv = wp.xz; vec4 s = texture(splat, uv / 440.0 + 0.5); vec4 big = texture(noise, uv * 0.011); vec4 mid = texture(noise, uv * 0.09); vec4 fin = texture(noise, uv * 0.9);
	float road = route ? 1.0 : smoothstep(0.42, 0.58, s.r); float met = route ? 0.0 : smoothstep(0.4, 0.6, s.b) * (1.0 - road); float dal = max(0.0, 1.0 - road - met);
	vec4 A = texture(t_asphalt, uv * 0.29), P = texture(t_dalles, uv * 0.125), T = texture(t_tole, uv * 0.33);
	vec3 col = A.rgb * road * 2.0 + P.rgb * dal * 1.9 + T.rgb * met * 1.7; float rgh = A.a * road + P.a * dal + T.a * met;
	vec3 nm = texture(n_asphalt, uv * 0.29).rgb * road + texture(n_dalles, uv * 0.125).rgb * dal + texture(n_tole, uv * 0.33).rgb * met;
	col *= 0.85 + 0.5 * big.r;
	// eau : flaques franches, film humide partout ailleurs
	float plat = smoothstep(0.97, 0.995, wn.y); float pud = smoothstep(0.50, 0.66, (route ? 0.40 + 0.42 * big.g : s.a) + (mid.r - 0.5) * 0.75) * plat; float film = 0.45 + 0.55 * smoothstep(0.35, 0.75, mid.g);
	col *= 1.0 - 0.45 * max(film * 0.55, pud); rgh = mix(rgh * (0.46 - 0.20 * film), 0.03, pud);
	vec3 em = vec3(0.0);
	if (route) {
		float a = UV.x, l = UV.y; float us = 0.62 + 0.38 * smoothstep(0.30, 0.55, fin.r * 0.5 + mid.b * 0.5); // peinture usee
		float aw = fwidth(a) * 0.8 + 0.005;
		float axe = (1.0 - smoothstep(0.07, 0.07 + aw, abs(a))) * step(0.42, fract(l / 6.0)); float bord = 1.0 - smoothstep(0.07, 0.07 + aw, abs(abs(a) - 6.25)); float voie = (1.0 - smoothstep(0.05, 0.05 + aw, abs(abs(a) - 3.15))) * step(0.66, fract(l / 4.0));
		float pt = clamp((axe + bord + voie) * us, 0.0, 1.0); col = mix(col, vec3(0.60, 0.58, 0.52), pt * 0.85); rgh = mix(rgh, 0.32, pt * (1.0 - pud));
		// rubans de lumiere au bord : l'impulsion court dans le sens de la course
		float nb = smoothstep(6.66, 6.70, abs(a)) * (1.0 - smoothstep(6.88, 6.92, abs(a))); float imp = pow(fract(l * 0.022 - TIME * 1.25), 7.0);
		em = (a > 0.0 ? vec3(1.0, 0.03, 0.40) : vec3(0.02, 0.70, 1.0)) * nb * (1.7 + 5.5 * imp); col = mix(col, vec3(0.02), nb);
	}
	float dist = length(VERTEX); vec2 r = dist < 34.0 ? ronds(uv * 2.6, TIME) * (1.0 - smoothstep(14.0, 34.0, dist)) * (0.25 + 0.75 * pud) * plat : vec2(0.0);
	ALBEDO = col; EMISSION = em * max(courant, 0.10); ROUGHNESS = clamp(rgh, 0.03, 1.0); SPECULAR = mix(0.62, 1.0, max(pud, film * 0.6));
	NORMAL_MAP = vec3(clamp(nm.xy + r * vec2(0.10, -0.10), 0.0, 1.0), nm.z); NORMAL_MAP_DEPTH = mix(0.80 - 0.45 * film, 0.08, pud) * mix(1.0, 0.45, smoothstep(5.0, 28.0, dist)) + length(r) * 1.3;
}
