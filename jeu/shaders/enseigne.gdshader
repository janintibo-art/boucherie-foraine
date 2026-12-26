shader_type spatial;
#include "res://shaders/ville_commun.gdshaderinc"
// Caisson lumineux. INSTANCE_CUSTOM : case de l'atlas, graine. Les deux grandes faces montrent l'image, la tranche est en neon.
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 grille = vec2(16.0, 1.0);
uniform float force = 1.6;
varying vec2 u;
varying flat vec4 cu;
varying flat vec2 ax;
varying flat float ecl;
void vertex() {
	cu = INSTANCE_CUSTOM; ax = abs(NORMAL.z) > 0.5 ? vec2(1.0, 0.0) : vec2(0.0, 1.0); u = vec2(VERTEX.x * -sign(NORMAL.z + 0.0001) * -1.0 + 0.5, 0.5 - VERTEX.y);
	float t = TIME * (2.0 + cu.y * 6.0) + cu.y * 90.0; ecl = cu.y < 0.13 ? 0.25 + 0.75 * step(0.3, h1(floor(t * 4.0))) : 1.0;
}
void fragment() {
	vec2 c = vec2(mod(cu.x, grille.x), floor(cu.x / grille.x)); vec3 p = texture(atlas, (clamp(u, 0.006, 0.994) + c) / grille).rgb; vec3 moy = textureLod(atlas, (vec2(0.5, 0.6) + c) / grille, 5.0).rgb;
	vec3 e = ax.x > 0.5 ? p : moy * 0.9; ALBEDO = e * 0.12; EMISSION = e * e * force * ecl * 1.7 * courant; ROUGHNESS = 0.18;
}
