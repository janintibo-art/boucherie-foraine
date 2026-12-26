shader_type spatial;
render_mode cull_disabled;
// Personnages : squelette de 10 os anime entierement dans le vertex shader (MultiMesh).
uniform bool part = false;       // morceau arrache : pas d'animation, repere centre sur l'articulation
uniform float big_head = 1.0;
uniform float blood_all = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform vec4 part_tint : source_color = vec4(1.0);
instance uniform float char_burn = 0.0;
#include "res://shaders/ped_pose.gdshaderinc"
varying vec3 rest;
varying vec3 rnor;
varying flat float pat;
varying vec4 tint;
varying float bleed;
void vertex() {
	int a = int(UV.x * 16.0 + 0.5), b = int(UV.y * 16.0 + 0.5);
	pat = UV2.y * 16.0;
	rnor = NORMAL;
	if (part) {
		rest = VERTEX + PIV[a];
		tint = part_tint; bleed = 0.75;
	} else {
		rest = VERTEX;
		vec4 cu = INSTANCE_CUSTOM;
		vec3 v = VERTEX;
		if (big_head != 1.0 && (a == 1 || (b == 1 && UV2.x > 0.4))) { v = PIV[1] + (v - PIV[1]) * big_head; }
		mat3 Ra, Rb; vec3 Ta, Tb;
		pose(a, cu, Ra, Ta);
		vec3 q = v - PIV[0];
		vec3 pa = Ra * q + PIV[0] + Ta;
		vec3 na = Ra * NORMAL;
		if (a != b) {
			pose(b, cu, Rb, Tb);
			pa = mix(pa, Rb * q + PIV[0] + Tb, UV2.x);
			na = mix(na, Rb * NORMAL, UV2.x);
		}
		VERTEX = pa; NORMAL = normalize(na);
		tint = vec4(COLOR.rgb, 1.0); // couleur de base deja multipliee par celle de l'instance
		bleed = cu.w;
	}
}
void fragment() {
	int p = int(pat + 0.5);
	vec3 an = abs(rnor);
	vec2 uv = an.y > max(an.x, an.z) ? rest.xz : (an.x > an.z ? rest.zy : rest.xy);
	vec4 n = texture(noise, uv * 1.7);
	vec4 n2 = texture(noise, uv * 6.0);
	vec3 c = part ? COLOR.rgb * tint.rgb : COLOR.rgb;
	float r = 0.85; float sss = 0.0; vec3 em = vec3(0.0); float cl = 0.0;
	if (p == 0) { c *= 0.75 + 0.4 * n2.b; }
	else if (p == 1) { vec2 g = uv * 9.0; g.x += step(1.0, mod(g.y, 2.0)) * 0.5; vec2 f = fract(g) - 0.5; float d = smoothstep(0.30, 0.27, length(f)); vec3 dc = mod(floor(g.x) + floor(g.y), 3.0) < 1.0 ? vec3(0.75, 0.03, 0.04) : (mod(floor(g.x) + floor(g.y), 3.0) < 2.0 ? vec3(0.06, 0.18, 0.62) : vec3(0.05, 0.42, 0.14)); c = mix(c, dc, d) * (0.75 + 0.4 * n2.b); }
	else if (p == 2) { c = mix(c, vec3(0.86, 0.82, 0.74), step(0.5, fract(rest.y * 9.0))) * (0.78 + 0.35 * n2.b); }
	else if (p == 3) { float v = smoothstep(0.86, 0.97, n.g); c = mix(c, c * vec3(0.75, 0.55, 0.72), v * 0.7); c *= 0.85 + 0.25 * n.r + 0.08 * n2.b; r = 0.52; sss = 0.25; float eye = smoothstep(0.036, 0.012, length((rest - vec3(sign(rest.x) * 0.036, 1.672, -0.098)) * vec3(1.0, 1.0, 0.7))); c = mix(c, vec3(0.05, 0.0, 0.03), eye * 0.85); }
	else if (p == 4) { c *= 0.55 + 0.75 * n2.b; r = 0.95; }
	else if (p == 5) { c *= 0.7 + 0.5 * n2.b + 0.25 * step(0.5, fract((uv.x + uv.y) * 90.0)); }
	else if (p == 6) { em = c * 3.2; }
	else if (p == 7) { r = 0.18; cl = 0.6; }
	else if (p == 8) { c = mix(vec3(0.42, 0.012, 0.02), vec3(0.75, 0.16, 0.12), n2.r * n2.r); c = mix(c, vec3(0.75, 0.62, 0.38), smoothstep(0.80, 0.95, n2.g) * 0.5); r = 0.16; cl = 0.8; }
	else if (p == 9) { c = mix(c, vec3(0.45, 0.02, 0.02), smoothstep(0.45, 0.65, n2.r)); r = 0.35; }
	if (p < 6) {
		// crasse et sang seche ; plus frais sur les morceaux
		float th = 0.98 - bleed * 0.42 - blood_all * 0.2;
		float m = smoothstep(th, th + 0.05, n.r * 0.7 + n.g * 0.25 + n2.b * 0.16);
		c = mix(c, vec3(0.20, 0.004, 0.006), m); r = mix(r, 0.2, m * step(0.4, bleed));
	}
	c = mix(c, vec3(0.015), char_burn); em *= 1.0 - char_burn;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c; ROUGHNESS = r; EMISSION = em; CLEARCOAT = cl; CLEARCOAT_ROUGHNESS = 0.1; SPECULAR = 0.5;
	RIM = 0.25 * step(float(p), 5.5); RIM_TINT = 0.4;
}
