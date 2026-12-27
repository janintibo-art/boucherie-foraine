shader_type sky;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 moon = vec3(-0.45, 0.42, -0.79);
// ambiances du championnat
uniform vec3 teinte = vec3(1.0);
uniform vec3 horizon = vec3(0.0);
uniform vec3 disque = vec3(1.35, 1.12, 0.86);
uniform float taille = 1.0;
uniform float etoiles = 1.0;
uniform float piece = 0.0; // 1 : une piece fermee (la cuisine), pour les reflets
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(vec3(0.085, 0.032, 0.070), vec3(0.010, 0.010, 0.030), pow(clamp(y * 1.6, 0.0, 1.0), 0.55));
	c += vec3(0.15, 0.050, 0.030) * exp(-y * 10.0);
	vec3 m = normalize(moon);
	float md = dot(d, m);
	vec2 uv = d.xz / (d.y + 0.28);
	float n = texture(noise, uv * 0.10 + 0.13).r * 0.62 + texture(noise, uv * 0.31).r * 0.26 + texture(noise, uv * 1.1).b * 0.12;
	float cl = smoothstep(0.42, 0.72, n) * smoothstep(-0.02, 0.18, d.y);
	if (!AT_CUBEMAP_PASS) {
		vec3 g = floor(d * 300.0); vec3 o = fract(d * 300.0) - 0.5; float s = step(0.9948, h(g)) * smoothstep(0.34, 0.0, length(o)) * 2.4; // etoiles rondes
		c += vec3(0.8, 0.85, 1.0) * s * (0.25 + 0.75 * h(g + 3.0)) * smoothstep(0.05, 0.35, d.y) * (1.0 - cl) * etoiles;
		float disk = smoothstep(1.0 - 0.00095 * taille * taille, 1.0 - 0.00075 * taille * taille, md);
		vec3 q = d * 34.0 / taille; float crat = texture(noise, q.xy * 0.13).r * 0.6 + texture(noise, q.zy * 0.4).b * 0.25;
		c = mix(c, disque * (0.55 + 0.75 * crat) * 1.5, disk * (1.0 - cl * 0.55));
	}
	float halo = pow(max(md, 0.0), 260.0) * 0.55 + pow(max(md, 0.0), 24.0) * 0.12;
	vec3 ht = disque / max(disque.r, 0.01); c += mix(vec3(0.80, 0.55, 0.42), ht, step(1.01, taille)) * halo * mix(1.0, 0.55, step(1.01, taille));
	c = mix(c, vec3(0.055, 0.032, 0.058) * (0.5 + n) + vec3(0.62, 0.42, 0.34) * pow(max(md, 0.0), 14.0) * 0.55 + vec3(0.14, 0.04, 0.03) * exp(-y * 6.0), cl * 0.82);
	c = c * teinte + horizon * exp(-y * 5.5) * (0.35 + 0.65 * smoothstep(-0.6, 1.0, md)) * (0.75 + 0.5 * n);
	COLOR = c;
	if (piece > 0.5) COLOR = mix(vec3(0.20, 0.105, 0.045), vec3(0.075, 0.042, 0.022), smoothstep(-0.1, 0.9, d.y)) + vec3(1.6, 0.95, 0.5) * smoothstep(0.985, 0.999, max(dot(d, normalize(vec3(0.5, 0.8, 0.3))), dot(d, normalize(vec3(-0.6, 0.7, -0.4))))) * teinte;
}
