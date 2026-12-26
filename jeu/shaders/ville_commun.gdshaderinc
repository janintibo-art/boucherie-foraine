// Outils communs aux nuanceurs de la ville
float h1(float n) { return fract(sin(n) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// palette de neons
vec3 teinte(float r) {
	r = fract(r) * 6.0;
	if (r < 1.0) { return vec3(0.03, 0.72, 1.0); }
	if (r < 2.0) { return vec3(1.0, 0.04, 0.42); }
	if (r < 3.0) { return vec3(1.0, 0.42, 0.05); }
	if (r < 4.0) { return vec3(0.45, 0.10, 1.0); }
	if (r < 5.0) { return vec3(0.08, 1.0, 0.35); }
	return vec3(1.0, 0.78, 0.45);
}
// ronds de pluie : derivee de la surface de l'eau
vec2 ronds(vec2 p, float t) {
	vec2 r = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 g = floor(p); float k = h2(g + float(i) * 17.3); float a = fract(t * 1.15 + k);
		vec2 d = fract(p) - 0.5 - (vec2(h2(g + 3.1), h2(g + 7.7)) - 0.5) * 0.5; float l = length(d); float w = l - a * 0.42;
		r += d / max(l, 0.001) * sin(w * 62.0) * smoothstep(0.075, 0.0, abs(w)) * (1.0 - a);
		p = p * 1.63 + 5.7; t += 0.41;
	}
	return r;
}
