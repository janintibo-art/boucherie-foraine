shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/ville_commun.gdshaderinc"
#include "res://shaders/ped_pose.gdshaderinc"
// Hologrammes geants. corps = true : le modele d'un passant, anime comme dans la foule.
uniform bool corps = false;
uniform vec4 teinte1 : source_color = vec4(0.05, 0.8, 1.0, 1.0);
uniform vec4 teinte2 : source_color = vec4(1.0, 0.05, 0.6, 1.0);
uniform float force = 1.0;
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform float etat = 3.0;
uniform float nage = 0.0;
varying float y;
varying vec3 cc;
varying float gl;
void vertex() {
	cc = vec3(1.0); y = VERTEX.y;
	if (corps) {
		int a = int(UV.x * 16.0 + 0.5), b = int(UV.y * 16.0 + 0.5); vec4 cu = vec4(TIME * 3.2, etat, 0.3, 0.0); mat3 Ra, Rb; vec3 Ta, Tb; pose(a, cu, Ra, Ta); vec3 q = VERTEX - PIV[0]; vec3 pa = Ra * q + PIV[0] + Ta; vec3 na = Ra * NORMAL;
		if (a != b) { pose(b, cu, Rb, Tb); pa = mix(pa, Rb * q + PIV[0] + Tb, UV2.x); na = mix(na, Rb * NORMAL, UV2.x); }
		VERTEX = pa; NORMAL = normalize(na); cc = COLOR.rgb;
	}
	if (nage > 0.0) { VERTEX.x += sin(VERTEX.z * 0.9 - TIME * 2.6) * 0.16 * (VERTEX.z + 2.4) * nage; }
	gl = step(0.93, h1(floor(TIME * 5.0) + MODEL_MATRIX[3].x)); VERTEX.x += gl * (h1(floor(VERTEX.y * 9.0) + floor(TIME * 24.0)) - 0.5) * 0.28;
}
void fragment() {
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.7); float li = 0.45 + 0.55 * smoothstep(0.25, 0.6, abs(fract(y * (corps ? 26.0 : 9.0) - TIME * 0.7) - 0.5) * 2.0); float bande = smoothstep(0.06, 0.0, abs(fract(y * 0.35 - TIME * 0.23) - 0.5)) * 0.8;
	vec3 c = mix(teinte1.rgb, teinte2.rgb, smoothstep(0.0, corps ? 1.9 : 1.4, y + fr * 0.4)); float lum = corps ? min(0.6, dot(cc, vec3(0.35, 0.45, 0.2))) : 0.4; float loin = mix(0.22, 1.0, smoothstep(6.0, 42.0, length(VERTEX))); // de pres, l'image se dilue pour ne pas eblouir
	ALBEDO = c * 4.0 * force; ALPHA = clamp((0.10 + 0.55 * lum + 1.5 * fr) * li * loin * (1.0 + bande) * (1.0 - 0.5 * gl * step(0.5, h1(floor(TIME * 30.0)))) * 0.25 * courant, 0.0, 1.0); // l'intensite est dans ALPHA : la brume ne recouvre pas l'image
}
