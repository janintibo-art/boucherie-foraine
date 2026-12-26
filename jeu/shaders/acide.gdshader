shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// Canal toxique : liquide noir et luisant, parcouru de veines lumineuses qui ondulent, avec des bulles et des ronds de pluie
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.y += sin(wp.x * 0.7 + TIME * 1.3) * 0.05 + sin(wp.z * 0.5 - TIME) * 0.05; }
void fragment() {
	vec2 u = wp.xz; vec2 p = u * 0.50;
	for (int i = 0; i < 4; i++) { float k = float(i); p = (p + 0.62 * vec2(sin(p.y * 1.7 + TIME * 0.55 + k * 1.3), cos(p.x * 1.5 - TIME * 0.45 + k * 2.1))) * 1.13; } // plis successifs : le liquide se deforme sans se repeter
	float ph = p.x * 1.2 + p.y * 0.9, a = abs(sin(ph)), f = fwidth(ph), net = clamp(1.0 - f * 0.45, 0.0, 1.0); // au loin les veines se fondent au lieu de scintiller
	float ep = 0.30 * (0.45 + 0.9 * (0.5 + 0.5 * sin(p.x * 0.45 + p.y * 0.7 + 1.0))); float vei = pow(clamp(1.0 - a / (ep + f), 0.0, 1.0), 1.5) * net, halo = exp(-a * 3.2) * net;
	float nap = smoothstep(0.38, 0.62, texture(noise, u * 0.013 - TIME * 0.004, 2.0).r), corps = 0.5 + 0.5 * sin(p.x * 0.6 - p.y * 0.8);
	vec2 q = vec2(texture(noise, u * 0.09 + TIME * 0.020).r, texture(noise, u.yx * 0.08 - TIME * 0.017).r) - 0.5; float dist = length(VERTEX); vec2 r = ronds(u * 1.7, TIME) * (1.0 - smoothstep(12.0, 32.0, dist)) * 0.10; vec3 n = normalize(vec3(q.x * 0.35 + r.x, 1.0, q.y * 0.35 + r.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 g = floor(u * 1.4), c = fract(u * 1.4) - 0.5; float k = h2(g); float t = fract(TIME * 0.5 + k); float bu = smoothstep(0.045, 0.0, abs(length(c) - t * 0.30)) * step(0.86, k) * (1.0 - t);
	ALBEDO = vec3(0.003, 0.020, 0.005); ROUGHNESS = 0.05; SPECULAR = 0.9;
	EMISSION = vec3(0.001, 0.022, 0.004) * (0.35 + 0.8 * nap + corps) + vec3(0.02, 0.34, 0.035) * halo * 0.35 * (0.35 + nap) + vec3(0.20, 1.0, 0.08) * (vei * (0.20 + 0.80 * nap) + 0.035 * (1.0 - net) * (0.5 + nap) + bu * 0.5);
}
