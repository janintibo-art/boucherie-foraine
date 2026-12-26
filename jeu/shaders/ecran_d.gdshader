shader_type spatial;
#include "res://shaders/ville_commun.gdshaderinc"
// Vitrine de distributeur : rangees de canettes eclairees, tout est calcule. La face avant du modele regarde vers -z.
uniform float courant = 1.0; // coupure de courant : tournee.gd
varying vec3 p;
varying flat float g;
void vertex() { p = VERTEX; g = floor(NODE_POSITION_WORLD.x * 3.0) + floor(NODE_POSITION_WORLD.z * 5.0); }
void fragment() {
	vec2 u = vec2(0.5 - (p.x + 0.10) / 0.80, (1.87 - p.y) / 1.30); vec2 q = u * vec2(5.0, 5.0); vec2 c = floor(q); vec2 f = q - c; float r = h2(c + g); float vide = step(0.90, h2(c * 1.7 + g));
	float can = smoothstep(0.34, 0.30, abs(f.x - 0.5)) * smoothstep(0.12, 0.16, f.y) * smoothstep(0.84, 0.80, f.y) * (1.0 - vide); float rond = 1.0 - pow(abs(f.x - 0.5) * 2.8, 2.0) * 0.75; float bande = smoothstep(0.03, 0.0, abs(f.y - 0.5 - 0.10 * sin(f.x * 6.0 + r * 9.0)) - 0.05);
	vec3 k = mix(teinte(r * 5.0), vec3(1.0), bande * 0.85) * rond; vec3 fd = vec3(0.10, 0.16, 0.22) * (1.3 - f.y); float prix = step(0.90, f.y) * step(0.2, f.x) * step(f.x, 0.8);
	ALBEDO = vec3(0.02); EMISSION = (mix(fd, k, can) + vec3(1.0, 0.75, 0.3) * prix * 0.9) * 1.5 * courant; ROUGHNESS = 0.08; SPECULAR = 0.6;
}
