shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// Un cube par immeuble (MultiMesh). INSTANCE_CUSTOM : style, graine, vitrine (0 ou 1), lointain (0 ou 1).
// Fenetres et boutiques ont un interieur en trompe-l'oeil : la piece est calculee, pas modelisee.
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D vitrines : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D pubs : source_color, repeat_disable, filter_linear_mipmap;
uniform float vie = 1.0;
varying vec3 lp;
varying vec3 ve;
varying flat vec3 ln;
varying flat vec3 dim;
varying flat vec4 cu;
varying flat vec3 wt;
void vertex() {
	dim = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * dim; ln = NORMAL; cu = INSTANCE_CUSTOM;
	vec3 d = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz; ve = lp - vec3(dot(d, MODEL_MATRIX[0].xyz) / dim.x, dot(d, MODEL_MATRIX[1].xyz) / dim.y, dot(d, MODEL_MATRIX[2].xyz) / dim.z);
	vec3 T = abs(NORMAL.z) > 0.5 ? MODEL_MATRIX[0].xyz * sign(NORMAL.z) : -MODEL_MATRIX[2].xyz * sign(NORMAL.x); wt = normalize(T);
}
// lancer de rayon dans une piece vide s = (largeur, hauteur, profondeur) ; rend le point touche et le mur
vec3 piece(vec3 ro, vec3 rd, vec3 s, out int mur) {
	vec3 t = (step(0.0, rd) * s - ro) / rd; float k = min(min(t.x, t.y), t.z); mur = k == t.z ? 0 : (k == t.x ? 1 : (rd.y > 0.0 ? 2 : 3)); return ro + rd * k;
}
void fragment() {
	float sd = cu.y; int st = int(cu.x + 0.5); bool loin = cu.w > 0.5; vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 base = mix(vec3(0.085, 0.085, 0.10), vec3(0.16, 0.13, 0.12), h1(sd * 71.0)); if (st == 1 || st == 3) { base = mix(vec3(0.03, 0.035, 0.05), vec3(0.055, 0.04, 0.06), h1(sd * 71.0)); }
	vec3 em = vec3(0.0); vec3 col = base; float rgh = 0.7; vec3 nw = wn; float spec = 0.5;
	if (abs(ln.y) > 0.5) { float n = texture(noise, lp.xz * 0.05).r; col = base * (0.5 + 0.5 * n); rgh = mix(0.08, 0.7, smoothstep(0.45, 0.6, n)); }
	else {
		vec3 T; vec2 uv; float W; if (abs(ln.z) > 0.5) { T = vec3(sign(ln.z), 0.0, 0.0); uv = vec2(lp.x * sign(ln.z), lp.y); W = dim.x; } else { T = vec3(0.0, 0.0, -sign(ln.x)); uv = vec2(-lp.z * sign(ln.x), lp.y); W = dim.z; }
		vec3 V = normalize(ve); vec3 rd = vec3(dot(V, T), V.y, max(-dot(V, ln), 0.03)); rd += vec3(1e-4); float x0 = uv.x + W * 0.5; float fc = dot(ln, vec3(1.0, 3.0, 5.0)) * 7.13 + sd * 91.7; float RC = 4.7;
		// parametres de facade
		float cw = 3.0, fh = 3.2, mx = 0.24, m0 = 0.30, m1 = 0.17, dens = 0.40;
		if (st == 1) { cw = 1.75; fh = 3.6; mx = 0.04; m0 = 0.05; m1 = 0.05; dens = 0.34; } else if (st == 2) { cw = 4.1; fh = 3.4; mx = 0.13; m0 = 0.22; m1 = 0.15; dens = 0.52; } else if (st == 3) { cw = 5.2; fh = 4.2; mx = 0.015; m0 = 0.36; m1 = 0.12; dens = 0.42; } else if (st == 4) { cw = 2.4; fh = 2.95; mx = 0.15; m0 = 0.24; m1 = 0.13; dens = 0.56; }
		float nc = max(1.0, floor(W / cw)); cw = W / nc; vec2 q = vec2(x0 / cw, (uv.y - RC) / fh); vec2 id = floor(q); vec2 f = q - id; vec2 fw = fwidth(q) * 0.7 + 1e-4; float det = 1.0 - smoothstep(0.30, 0.85, max(fw.x, fw.y));
		// mur : salissures en coulures, joints
		float coul = texture(noise, vec2(uv.x * 0.21 + sd * 9.0, uv.y * 0.012)).b; float gr = texture(noise, uv * 0.13 + sd).r; col *= (0.62 + 0.75 * gr) * (0.72 + 0.5 * coul); rgh = mix(0.42, 0.85, smoothstep(0.35, 0.7, coul));
		if (uv.y > RC && uv.y < dim.y - 0.9) {
			vec2 a = smoothstep(vec2(mx, m0) - fw, vec2(mx, m0) + fw, f) * smoothstep(vec2(mx, m1) - fw, vec2(mx, m1) + fw, 1.0 - f); float win = a.x * a.y; float r = h2(id + fc); float r2 = fract(r * 57.31); float r3 = fract(r * 913.7);
			float allume = step(1.0 - dens, r2); if (r3 > 0.965) { allume *= step(0.35, h1(floor(TIME * 7.0) + r * 90.0)); }
			vec3 tc = r3 < 0.55 ? mix(vec3(1.0, 0.62, 0.30), vec3(1.0, 0.86, 0.66), r3 * 1.8) : (r3 < 0.72 ? vec3(0.55, 0.80, 1.0) : teinte(r * 31.0));
			vec3 inte = tc * 0.42;
			if (!loin && det > 0.02) {
				int mur; vec3 S = vec3(cw, fh, 2.6 + 1.6 * r); vec3 h = piece(vec3(f.x * cw, f.y * fh, 0.0), rd, S, mur); vec2 g = h.xy / S.xy; float lum = 1.45 - 1.35 * length((h - vec3(cw * 0.5, fh * 0.92, S.z * 0.55)) / S); lum *= lum;
				vec3 m = mix(vec3(0.75), tc, 0.35); if (mur == 0) { float meub = step(g.y, 0.18 + 0.5 * h1(floor(g.x * 4.0) + r * 77.0)) * step(0.25, h1(floor(g.x * 4.0) + r * 13.0)); m *= mix(1.0, 0.16, meub); float cad2 = step(abs(g.x - 0.30 - 0.4 * r2), 0.10) * step(abs(g.y - 0.66), 0.13) * step(0.45, r); m = mix(m, teinte(r * 41.0) * 0.45, cad2); m = mix(m, teinte(r * 77.0) * 1.8, step(0.8, r) * step(abs(g.x - 0.5), 0.17) * step(abs(g.y - 0.55), 0.13)); m *= 0.82 + 0.18 * step(0.5, fract(g.x * (6.0 + 9.0 * r2))) * step(r3, 0.3) + 0.10 * smoothstep(0.0, 1.0, g.y); } else if (mur == 2) { m = mix(m * 0.8, vec3(3.2), step(abs(h.x / cw - 0.5), 0.16) * step(abs(h.z / S.z - 0.45), 0.10)); } else if (mur == 3) { m *= 0.4; } else { m *= 0.75; }
				inte = tc * m * max(lum, 0.08) * 0.95;
				vec2 sp = vec2((f.x - 0.3 - 0.4 * r2) * cw, f.y * fh - 0.9); if (r > 0.86) { float om = min(length((sp - vec2(0.0, 0.72)) * vec2(1.0, 0.85)) - 0.13, max(abs(sp.x) - 0.24 + sp.y * 0.10, abs(sp.y) - 0.58)); inte *= smoothstep(-0.03, 0.03, om) * 0.94 + 0.06; } // quelqu'un regarde
				if (fract(r * 211.0) > 0.70) { inte *= 0.35 + 0.65 * step(0.45, fract(f.y * fh * 9.0)); } // stores
				else if (fract(r * 211.0) < 0.34) { float ri = abs(f.x - 0.5) * 2.0; float pl = 0.55 + 0.45 * sin(f.x * cw * 34.0 + sin(f.y * 5.0)); inte = mix(inte, tc * mix(vec3(0.8), teinte(r * 19.0), 0.45) * 0.34 * pl, smoothstep(0.50, 0.53, ri + 0.25 * r2)); } // rideaux
			}
			vec3 vit = vec3(0.012, 0.016, 0.024); col = mix(col, vit, win); rgh = mix(rgh, 0.07, win); spec = mix(0.5, 0.75, win); em += inte * allume * win * 1.05 * mix(0.55, 1.0, det);
			// relief des encadrements
			vec2 b0 = smoothstep(vec2(mx, m0) - 0.05, vec2(mx, m0), f) * (1.0 - smoothstep(vec2(mx, m0), vec2(mx, m0) + 0.04, f)), b1 = smoothstep(vec2(mx, m1) - 0.05, vec2(mx, m1), 1.0 - f) * (1.0 - smoothstep(vec2(mx, m1), vec2(mx, m1) + 0.04, 1.0 - f));
			nw = normalize(wn + (wt * (b0.x - b1.x) * a.y + vec3(0.0, 1.0, 0.0) * (b0.y - b1.y) * a.x) * 0.8 * det);
			if (st == 2) { float cad = smoothstep(0.03, 0.05, min(min(f.x, 1.0 - f.x) * cw / fh, min(f.y, 1.0 - f.y))); col *= mix(0.25, 1.35, cad); }
			if (st == 3) { float et = floor(q.y); float li = step(0.82, h1(et * 3.7 + sd * 50.0)) * (1.0 - smoothstep(0.02, 0.035 + fw.y, abs(f.y - 0.05))); em += teinte(sd * 7.0) * li * 2.3; }
			if (st == 4) { float bal = step(f.y, 0.17) * step(0.35, fract(r * 91.0)); col = mix(col, base * (0.5 + 1.6 * step(0.5, fract(x0 * 5.0))), bal * det); }
		}
		// aretes et couronne en neon
		float ar = step(0.42, h1(sd * 37.0)) * (1.0 - smoothstep(0.06, 0.10 + fwidth(uv.x), abs(W * 0.5 - abs(uv.x) - 0.30))) * step(RC, uv.y); float cr = 1.0 - smoothstep(0.07, 0.11 + fwidth(uv.y), abs(dim.y - 0.45 - uv.y)); vec3 nc2 = teinte(sd * 13.0);
		float pul = h1(sd * 5.0) > 0.7 ? 0.35 + 0.9 * pow(fract(uv.y * 0.012 - TIME * 0.22 + sd), 5.0) * 3.0 : 1.0; em += nc2 * (ar * pul + cr * step(0.3, h1(sd * 19.0))) * 2.6; col = mix(col, vec3(0.02), max(ar, cr));
		// rez-de-chaussee
		if (uv.y < RC && !loin) {
			if (cu.z > 0.5 && ln.z < -0.5) {
				float n = max(1.0, floor(W / 5.0)); float sw = W / n; float si = floor(x0 / sw); float fx = x0 - si * sw; float r = h2(vec2(si, 3.0) + fc); vec3 tc = teinte(r * 9.0 + 0.1);
				float cad = smoothstep(0.28, 0.30, fx) * smoothstep(0.28, 0.30, sw - fx) * smoothstep(0.40, 0.42, uv.y) * smoothstep(3.42, 3.40, uv.y); col = mix(base * 0.7, vec3(0.02), cad);
				if (r < 0.24) { float o = fract(uv.y * 7.0); col = mix(col, vec3(0.10, 0.10, 0.115) * (0.5 + o), cad); vec4 tg = texture(noise, uv * vec2(0.22, 0.3) + r * 9.0); col = mix(col, teinte(r * 40.0) * 0.35, cad * smoothstep(0.62, 0.66, tg.r * 0.6 + tg.b * 0.4)); rgh = mix(rgh, 0.45, cad); nw = normalize(wn + vec3(0.0, 1.0, 0.0) * (o - 0.5) * 0.8 * cad); }
				else {
					int mur; vec3 S = vec3(sw, 3.5, 3.6); vec3 h = piece(vec3(fx, uv.y, 0.0), rd, S, mur); vec3 m; float lum = 1.15 - 0.7 * length((h - vec3(sw * 0.5, 3.2, 1.6)) / S);
					vec2 c = vec2(mod(floor(r * 80.0), 4.0), floor(fract(r * 23.0) * 2.0)); if (mur == 0) { vec2 g = clamp(vec2(h.x / S.x, 1.0 - h.y / S.y), 0.01, 0.99); m = texture(vitrines, (c + g) / vec2(4.0, 2.0)).rgb * 2.1; } else if (mur == 1) { vec2 g = clamp(vec2(h.z / S.z, 1.0 - h.y / S.y), 0.01, 0.99); m = texture(vitrines, (c + g) / vec2(4.0, 2.0)).rgb * 1.1; } else if (mur == 2) { m = mix(vec3(0.25), vec3(2.6), step(abs(fract(h.x / 1.7) - 0.5), 0.12)); } else { m = vec3(0.22) * (0.6 + 0.4 * step(0.5, fract((floor(h.x * 1.6) + floor(h.z * 1.6)) * 0.5))); }
					float mont = 1.0 - smoothstep(0.03, 0.05, abs(fx - sw * 0.68)); float po = step(sw * 0.68, fx); em += mix(m, m * tc, 0.45) * max(lum, 0.1) * 1.15 * cad * (1.0 - mont) * (0.8 + 0.2 * po); rgh = mix(rgh, 0.05, cad); spec = mix(spec, 0.7, cad);
				}
				float led = (1.0 - smoothstep(0.03, 0.05 + fwidth(uv.y), abs(uv.y - 3.50))) * step(0.15, fx) * step(0.15, sw - fx); em += tc * led * 4.0;
			} else { // mur nu : affiches et bombages
				float px = x0 / 1.35; float pi2 = floor(px); vec2 g = vec2(fract(px) * 1.35 / 1.05, (uv.y - 0.75) / 1.6); float r = h2(vec2(pi2, 8.0) + fc);
				if (r > 0.55 && g.x > 0.0 && g.x < 1.0 && g.y > 0.0 && g.y < 1.0) { vec2 c = vec2(mod(floor(r * 90.0), 4.0), floor(fract(r * 31.0) * 2.0)); vec3 p = texture(pubs, (c + vec2(g.x, 1.0 - g.y)) / vec2(4.0, 2.0)).rgb; float dech = smoothstep(0.30, 0.36, texture(noise, uv * 0.4 + r).r * 0.6 + texture(noise, uv * 1.7).b * 0.4); col = mix(col, p * 0.42, dech); rgh = 0.45; }
				else { vec4 tg = texture(noise, uv * vec2(0.12, 0.2) + sd * 7.0); col = mix(col, teinte(sd * 51.0 + floor(x0 / 6.0) * 0.3) * 0.28, smoothstep(0.64, 0.67, tg.r) * smoothstep(3.0, 2.2, uv.y)); }
			}
			col *= 0.45 + 0.55 * smoothstep(0.0, 1.6, uv.y); rgh = mix(rgh, 0.25, smoothstep(1.0, 0.0, uv.y));
		}
		if (loin) { em *= 0.75; }
	}
	ALBEDO = col; EMISSION = em * vie * courant; ROUGHNESS = rgh; SPECULAR = spec; NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
