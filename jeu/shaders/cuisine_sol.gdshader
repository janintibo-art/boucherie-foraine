shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// Plan de travail : granit, verre noir des plaques, inox de l'evier, mosaique de la reserve, bois du billot, damier du sol 85 m plus bas.
// route = true : ruban de la chaussee, toile ciree par endroits, bordee de ketchup et de moutarde.
uniform bool route = false;
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_granit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_billot : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_billot : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_inox : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_inox : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 plaques[4]; // x, z, rayon, chaleur de 0 a 1
uniform vec4 billot = vec4(-24.0, 64.0, -42.0, 50.0);
uniform vec4 frigo = vec4(128.0, 184.0, -96.0, -42.0);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x); BINORMAL = normalize(cross(TANGENT, NORMAL));
}
float dans(vec2 p, vec4 b, float m) { return step(b.x - m, p.x) * step(p.x, b.y + m) * step(b.z - m, p.y) * step(p.y, b.w + m); }
// carreaux de cote t : bord (0 joint, 1 carreau), numero
vec3 carreaux(vec2 p, float t, float j) { vec2 g = p / t; vec2 f = 0.5 - abs(fract(g) - 0.5); float e = min(f.x, f.y) * t; float w = fwidth(p.x) + fwidth(p.y); return vec3(smoothstep(j - w, j + w, e), floor(g)); }
void fragment() {
	vec2 uv = wp.xz; vec4 big = texture(noise, uv * 0.011), mid = texture(noise, uv * 0.09), fin = texture(noise, uv * 0.9); float dist = length(VERTEX);
	vec3 col; float rgh; vec3 nm = vec3(0.5, 0.5, 1.0); float nd = 0.6; float met = 0.0; vec3 em = vec3(0.0); float a = UV.x, l = UV.y;
	float cuit = step(-186.0, uv.x) * step(uv.x, -107.0) * step(-62.0, uv.y) * step(uv.y, 76.0); float ice = dans(uv, frigo, 0.0); bool vide = wp.y < -40.0;
	if (vide) { // carrelage de la cuisine, tout en bas
		vec3 c = carreaux(uv + 7.0, 30.0, 0.35); float d = mod(c.y + c.z, 2.0); col = mix(vec3(0.030, 0.028, 0.030), vec3(0.42, 0.38, 0.30), d) * (0.75 + 0.4 * mid.r); col = mix(vec3(0.05), col, c.x); rgh = 0.22 + 0.3 * mid.g;
		float s = smoothstep(0.60, 0.63, big.r * 0.75 + mid.r * 0.28); col = mix(col, vec3(0.17, 0.002, 0.003), s); rgh = mix(rgh, 0.10, s);
	} else if (wp.y > 3.0 && dans(uv, billot, 1.0) > 0.5) { // billot
		vec4 t = texture(t_billot, uv * 0.031); col = t.rgb * (0.62 + 0.5 * big.g); rgh = t.a + 0.10; nm = texture(n_billot, uv * 0.031).rgb;
		float s = smoothstep(0.545, 0.60, mid.r * 0.55 + big.b * 0.30 + 0.24 * exp(-pow(length((uv - vec2(16.0, 10.0)) * vec2(0.6, 1.0)) / 19.0, 2.0))); col = mix(col, vec3(0.20, 0.004, 0.004) * (0.7 + 0.6 * fin.r), s * 0.93); rgh = mix(rgh, 0.16, s);
		vec2 q = vec2(uv.x * 0.10, uv.y * 0.75 + 0.6 * sin(uv.x * 0.05)); float en = smoothstep(0.80, 0.86, texture(noise, q * 0.35).b); col *= 1.0 - 0.55 * en; nm.y += 0.25 * en; // entailles du hachoir
	} else if (cuit > 0.5) { // table de cuisson
		col = vec3(0.010, 0.010, 0.012); rgh = 0.055 + 0.16 * smoothstep(0.45, 0.8, mid.g); vec2 b = min(uv - vec2(-186.0, -62.0), vec2(-107.0, 76.0) - uv); float bo = min(b.x, b.y); float al = 1.0 - smoothstep(0.7, 0.8, bo); col = mix(col, vec3(0.45, 0.46, 0.48), al); met = al; rgh = mix(rgh, 0.25, al);
		for (int i = 0; i < 4; i++) {
			vec2 d = uv - plaques[i].xy; float r = length(d), R = plaques[i].z, aw = fwidth(r) + 0.02, h = plaques[i].w; float an = 1.0 - smoothstep(0.10, 0.10 + aw, abs(r - R)); float pt = (1.0 - smoothstep(0.12, 0.12 + aw, abs(r - R - 1.2))) * step(0.5, fract(atan(d.y, d.x) * 6.0)); col += vec3(0.30) * max(an, pt * 0.7);
			float in_ = 1.0 - smoothstep(R - 0.8, R - 0.2, r); float sp = 0.5 + 0.5 * sin(r * 5.2 + atan(d.y, d.x) * 0.9); float ch = h * in_ * (0.18 + 0.82 * smoothstep(0.35, 0.75, sp)) * (0.85 + 0.25 * sin(TIME * 7.0 + r));
			em += vec3(1.0, 0.075, 0.012) * ch * 2.6 + vec3(1.0, 0.45, 0.08) * pow(ch, 4.0) * 1.2;
		}
		float s = smoothstep(0.66, 0.69, mid.r * 0.5 + big.r * 0.5); col = mix(col, vec3(0.07, 0.03, 0.012), s); rgh = mix(rgh, 0.6, s); // brule
	} else if (wp.y < -1.0 || uv.y < -103.0) { // evier et egouttoir
		vec4 t = texture(t_inox, uv * 0.05); col = t.rgb * 0.92; rgh = t.a; met = 0.88; nm = texture(n_inox, uv * 0.05).rgb;
		float ca = step(abs(uv.x + 4.0), 62.0) * step(13.0, abs(uv.x + 4.0)) * step(uv.y, -112.0); float ra = sin(uv.y * 2.1); float k = ca * smoothstep(0.45, 0.8, ra); nm.y += 0.30 * k * cos(uv.y * 2.1); col *= 1.0 - 0.18 * k;
		float eau = smoothstep(0.52, 0.60, mid.g * 0.55 + big.b * 0.45 + 0.20 * exp(-abs(uv.x + 4.0) / 26.0)) * step(-0.5, wp.y); rgh = mix(rgh, 0.03, eau); col = mix(col, col * 0.72, eau); vec2 r = dist < 30.0 ? ronds(uv * 1.4, TIME * 0.7) * eau * smoothstep(40.0, 16.0, abs(uv.x + 4.0)) : vec2(0.0); nm.xy += r * 0.12;
		float fa = smoothstep(46.0, 32.0, abs(uv.x - 58.0)); float f = smoothstep(0.42, 0.60, fa * 0.62 + mid.r * 0.30 + big.g * 0.16 - 0.12); f *= step(-0.5, wp.y); col = mix(col, vec3(0.47, 0.45, 0.41) * (0.88 + 0.16 * fin.r), f); rgh = mix(rgh, 0.95, f); met *= 1.0 - f; nm = mix(nm, vec3(0.5 + (mid.r - 0.5) * 0.7, 0.5 + (fin.g - 0.5) * 0.5, 1.0), f); // farine
	} else if (uv.x > 103.0) { // reserve : mosaique
		vec3 c = carreaux(uv, 5.0, 0.10); float r = h2(c.yz); vec3 k = r < 0.62 ? vec3(0.50, 0.46, 0.36) : (r < 0.86 ? vec3(0.06, 0.20, 0.22) : vec3(0.42, 0.16, 0.05)); col = mix(vec3(0.09, 0.08, 0.07), k * (0.75 + 0.35 * mid.r) * (0.9 + 0.2 * h2(c.zy)), c.x); rgh = mix(0.9, 0.20 + 0.25 * mid.g, c.x); nm.xy += (1.0 - c.x) * 0.1;
	} else { vec4 t = texture(t_granit, uv * 0.045); col = t.rgb * 1.55; rgh = t.a * 0.9 + 0.10 * mid.g; }
	if (ice > 0.5 && !vide) { // givre
		float cr = smoothstep(0.06, 0.0, abs(texture(noise, uv * 0.035).a - 0.10)); float g = 0.55 + 0.45 * mid.r; col = mix(vec3(0.20, 0.36, 0.46), vec3(0.66, 0.80, 0.88), g * g); col = mix(col, vec3(0.80, 0.90, 0.95), cr * 0.7); rgh = mix(0.05, 0.55, smoothstep(0.55, 0.75, mid.r)); met = 0.0; nm = vec3(0.5 + (mid.g - 0.5) * 0.35, 0.5 + (mid.r - 0.5) * 0.35, 1.0); em = vec3(0.02, 0.06, 0.09);
	}
	if (route) {
		float nap = cuit < 0.5 && wp.y < 3.0 && uv.y > -104.0 && ice < 0.5 ? 1.0 : 0.0; float ab = abs(a);
		if (nap > 0.5) { // toile ciree a carreaux
			vec2 g = vec2(a, l) / 1.75; vec2 w = fwidth(g); vec2 q = smoothstep(vec2(0.0), w * 1.2 + 0.02, abs(fract(g) - 0.5) - 0.25) ; vec2 s2 = step(0.5, fract(g)); float k = (q.x * s2.x + q.y * s2.y) * 0.5; k = mix(k, 0.5, smoothstep(0.5, 1.2, max(w.x, w.y)));
			vec3 t = uv.x > 60.0 ? vec3(0.62, 0.28, 0.015) : vec3(0.48, 0.016, 0.014); col = mix(vec3(0.41, 0.385, 0.32), t, k) * (0.80 + 0.28 * mid.r); rgh = 0.24 + 0.3 * mid.g; met = 0.0; nm = vec3(0.5 + (mid.r - 0.5) * 0.12, 0.5 + (mid.g - 0.5) * 0.12, 1.0);
			float s = smoothstep(0.70, 0.73, mid.r * 0.55 + big.r * 0.45); col = mix(col, vec3(0.20, 0.003, 0.004), s); rgh = mix(rgh, 0.12, s); // taches
		}
		float us = 0.35 + 0.65 * smoothstep(0.30, 0.50, fin.r * 0.5 + mid.b * 0.5), aw = fwidth(a) * 0.8 + 0.01; float axe = (1.0 - smoothstep(0.10, 0.10 + aw, ab)) * step(0.42, fract(l / 6.0)); vec3 sel = cuit > 0.5 ? vec3(0.62) : vec3(0.72, 0.70, 0.64); col = mix(col, nap > 0.5 ? vec3(0.02) : sel, axe * us * 0.9); rgh = mix(rgh, 0.8, axe * us); met *= 1.0 - axe * us;
		// ketchup a droite, moutarde a gauche : un cordon irregulier et brillant
		float o = 6.55 + 0.13 * sin(l * 0.9) + 0.10 * sin(l * 2.3 + 1.0); float d = ab - o; float ep = 0.24 + 0.05 * sin(l * 3.7) + 0.05 * sin(l * 1.3); float co = 1.0 - smoothstep(ep - aw, ep, abs(d)); vec3 sa = a > 0.0 ? vec3(0.50, 0.012, 0.008) : vec3(0.72, 0.40, 0.010);
		col = mix(col, sa, co); rgh = mix(rgh, 0.13, co); met *= 1.0 - co; em *= 1.0 - co; nm = mix(nm, vec3(0.5, 0.5, 1.0), co); float pr = clamp(d / ep, -1.0, 1.0); col *= mix(1.0, 0.72 + 0.28 * sqrt(max(0.0, 1.0 - pr * pr)), co);
	}
	ALBEDO = col; EMISSION = em * max(courant, 0.55); ROUGHNESS = clamp(rgh, 0.03, 1.0); METALLIC = met; SPECULAR = 0.55; NORMAL_MAP = vec3(clamp(nm.xy, 0.0, 1.0), nm.z); NORMAL_MAP_DEPTH = nd * mix(1.0, 0.4, smoothstep(6.0, 40.0, dist));
}
