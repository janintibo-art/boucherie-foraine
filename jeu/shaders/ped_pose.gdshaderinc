// Squelette de 10 os anime dans le vertex shader
const vec3 PIV[10] = { vec3(0.0, 0.95, 0.0), vec3(0.0, 1.47, 0.0), vec3(-0.19, 1.39, 0.0), vec3(-0.28, 1.12, 0.0), vec3(0.19, 1.39, 0.0), vec3(0.28, 1.12, 0.0), vec3(-0.095, 0.92, 0.0), vec3(-0.105, 0.5, 0.0), vec3(0.095, 0.92, 0.0), vec3(0.105, 0.5, 0.0) };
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
