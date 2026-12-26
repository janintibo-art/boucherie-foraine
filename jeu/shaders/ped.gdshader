shader_type spatial;
render_mode cull_disabled;
// Personnages : squelette de 10 os anime entierement dans le vertex shader (MultiMesh).
uniform bool part = false;       // morceau arrache : pas d'animation, repere centre sur l'articulation
uniform float big_head = 1.0;
uniform float blood_all = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform vec4 part_tint : source_color = vec4(1.0);
instance uniform float char_burn = 0.0;
const vec3 PIV[10] = { vec3(0.0, 0.95, 0.0), vec3(0.0, 1.47, 0.0), vec3(-0.19, 1.39, 0.0), vec3(-0.28, 1.12, 0.0), vec3(0.19, 1.39, 0.0), vec3(0.28, 1.12, 0.0), vec3(-0.095, 0.92, 0.0), vec3(-0.105, 0.5, 0.0), vec3(0.095, 0.92, 0.0), vec3(0.105, 0.5, 0.0) };
varying vec3 rest;
varying vec3 rnor;
varying flat float pat;
varying vec4 tint;
varying float bleed;
mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0)); }
mat3 ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)); }
void pose(int b, vec4 cu, out mat3 R, out vec3 T) {
	// cu : phase, etat (0 repos 1 marche 2 fuite 3 danse 4 electrocute 5 titube), graine
	float ph = cu.x; int st = int(cu.y + 0.5); float sd = cu.z * 6.283;
	float hipA = 0.0, kneA = 0.0, armA = 0.0, elbA = 0.15, armS = 0.06, spine = 0.0, sway = 0.0, twist = 0.0, bob = 0.0, headX = 0.0, headZ = 0.0;
	float side = (b == 2 || b == 3 || b == 6 || b == 7) ? 1.0 : -1.0;
	float s = sin(ph) * side, c = cos(ph) * side;
	if (st == 1) { hipA = s * 0.55; kneA = -max(0.0, -c) * 0.75 - 0.08; armA = -s * 0.45; bob = abs(cos(ph)) * 0.03; spine = 0.04; twist = sin(ph) * 0.10; }
	else if (st == 2) { hipA = s * 0.95 + 0.15; kneA = -max(0.0, -c) * 1.5 - 0.2; armA = 2.75 + sin(ph * 1.3 + side + sd) * 0.35; elbA = 0.35 + 0.3 * sin(ph * 1.7 + sd); armS = 0.35 + 0.15 * sin(ph + side); spine = -0.18; bob = abs(cos(ph)) * 0.09; twist = sin(ph) * 0.18; headX = 0.25; }
	else if (st == 3) { float k = ph * 0.5; hipA = max(0.0, s) * 0.8; kneA = -max(0.0, s) * 1.1; armA = 1.6 + sin(k * 2.0 + side) * 1.0; armS = 0.9 + 0.4 * sin(k * 2.0); elbA = 0.6 + 0.5 * sin(ph); sway = sin(k) * 0.16; twist = sin(k) * 0.5; bob = abs(sin(ph)) * 0.10; headZ = sin(k * 2.0) * 0.3; }
	else if (st == 4) { hipA = sin(ph * 9.0 + side * 2.0) * 0.35; kneA = -0.4 - 0.3 * sin(ph * 11.0); armA = 1.4 + sin(ph * 13.0 + side) * 0.5; armS = 1.2; elbA = 1.0 + sin(ph * 17.0) * 0.5; spine = sin(ph * 7.0) * 0.2; headX = sin(ph * 12.0) * 0.5; bob = abs(sin(ph * 8.0)) * 0.12; }
	else if (st == 5) { hipA = s * 0.38; kneA = -max(0.0, -c) * 0.45 - 0.12; armA = 1.25 + 0.12 * sin(ph * 0.7 + side); elbA = 0.25 + 0.15 * sin(ph + side); spine = 0.22; sway = sin(ph) * 0.10; headZ = 0.35 * sin(sd); headX = 0.2; bob = abs(cos(ph)) * 0.02; }
	else { armA = 0.05 * sin(ph * 0.6 + sd); spine = 0.02 * sin(ph * 0.5); headZ = 0.12 * sin(ph * 0.33 + sd); twist = 0.12 * sin(ph * 0.21 + sd); }
	mat3 RT = ry(twist) * rz(sway) * rx(-spine);
	vec3 TT = vec3(0.0, bob, 0.0);
	R = RT; T = TT;
	if (b == 0) { return; }
	int up = (b == 3 || b == 5 || b == 7 || b == 9) ? b - 1 : b;
	mat3 RU; vec3 JU = PIV[up];
	bool leg = up >= 6;
	if (b == 1) { RU = RT * rz(headZ) * rx(-headX); }
	else if (leg) { RU = ry(twist * 0.3) * rx(hipA); }
	else { RU = RT * rz(-armS * side) * rx(armA); }
	vec3 O = (leg ? ry(twist * 0.3) : RT) * (JU - PIV[0]) + PIV[0] + TT; // articulation deplacee
	if (b == up) { R = RU; T = O - RU * (JU - PIV[0]) - PIV[0] + vec3(0.0); }
	else {
		mat3 RL = RU * rx(leg ? kneA : elbA);
		vec3 K = O + RU * (PIV[b] - JU);
		R = RL; T = K - RL * (PIV[b] - PIV[0]) - PIV[0];
	}
}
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
