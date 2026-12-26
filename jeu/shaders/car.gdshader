shader_type spatial;
// Peinture, chrome, plastique des voitures : bosses reelles, rayures, sang et suie.
uniform vec4 albedo : source_color = vec4(0.6, 0.02, 0.02, 1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float metallic = 0.5;
uniform float roughness = 0.3;
uniform float coat = 0.0;
uniform float blood = 0.0;
uniform float burnt = 0.0;
uniform float damage = 0.0;
uniform float grime = 0.25;
uniform int dent_n = 0;
uniform vec4 dent_p[24];
uniform vec4 dent_d[24];
uniform vec4 cab = vec4(1.0, 1.4, -0.5, 1.4); // bas des vitres, toit, avant et arriere de la cabine
uniform float cab_w = 0.85;
uniform float skin = 0.0;
uniform vec3 cut = vec3(0.0); // vue interieure : z avant, hauteur, actif
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 lpos;
varying vec3 lnor;
varying float crumple;
void vertex() {
	lpos = VERTEX;
	lnor = NORMAL;
	vec3 off = vec3(0.0);
	float cr = 0.0;
	for (int i = 0; i < dent_n; i++) {
		vec3 q = VERTEX - dent_p[i].xyz;
		float d = dot(q, q) / (dent_p[i].w * dent_p[i].w);
		if (d < 1.0) {
			float f = (1.0 - d) * (1.0 - d);
			float w = 0.72 + 0.28 * sin(VERTEX.x * 23.0 + VERTEX.y * 31.0 + float(i) * 2.0) + 0.22 * sin(VERTEX.z * 37.0 - VERTEX.y * 19.0 + float(i));
			off += dent_d[i].xyz * f * w;
			cr += f * length(dent_d[i].xyz);
		}
	}
	float l = length(off);
	if (l > 0.55) { off *= 0.55 / l; }
	VERTEX += off;
	crumple = clamp(cr * 3.2, 0.0, 1.0);
}
void fragment() {
	if (cut.z > 0.5 && lpos.z > cut.x && lpos.z < cab.w + 0.25 && lpos.y > cut.y && abs(lpos.x) < cab_w + 0.12) { discard; }
	vec3 an = abs(lnor);
	vec2 uv = an.y > max(an.x, an.z) ? lpos.xz : (an.x > an.z ? lpos.zy : lpos.xy);
	vec3 w = texture(wear, uv * 0.55).rgb;
	vec4 n = texture(noise, uv * 0.7);
	float scr = clamp(crumple * 1.3 + damage * 0.35, 0.0, 1.0);
	float bare = smoothstep(1.02 - scr * 0.62, 1.12 - scr * 0.62, w.r + w.g * 0.38);
	vec3 col = albedo.rgb;
	float met = metallic;
	float rgh = roughness + (w.b - 0.5) * 0.10 * step(0.12, roughness);
	col = mix(col, vec3(0.30, 0.29, 0.28) * (0.6 + 0.6 * n.b), bare * step(0.01, coat));
	met = mix(met, 0.85, bare * step(0.01, coat));
	rgh = mix(rgh, 0.42, bare);
	float dirt = smoothstep(0.75, 0.15, lpos.y + n.r * 0.5) * grime;
	col = mix(col, vec3(0.055, 0.04, 0.03), dirt * 0.8);
	rgh = mix(rgh, 0.9, dirt);
	// garniture : faces peintes tournees vers l'interieur de la cabine
	float inside = skin * step(cab.z - 0.25, lpos.z) * step(lpos.z, cab.w + 0.05) * step(abs(lpos.x), cab_w + 0.10);
	inside *= max(step(lnor.y, -0.35) * step(cab.x, lpos.y), step(0.25, dot(lnor.xz, -lpos.xz) / max(length(lpos.xz), 0.05)) * step(cab.x - 0.55, lpos.y));
	col = mix(col, vec3(0.030, 0.026, 0.028) * (0.7 + 0.6 * n.b), inside);
	met = mix(met, 0.0, inside); rgh = mix(rgh, 0.92, inside); bare *= 1.0 - inside;
	// sang : surtout a l'avant et en bas, projections fines partout
	float front = clamp(-lpos.z * 0.33 + 0.35, 0.0, 1.0);
	float bm = n.r * 0.62 + n.g * 0.30 + (1.0 - n.a) * 0.12 + texture(noise, uv * 3.1).b * 0.16;
	float incab = step(0.5, cut.z) * step(cab.z - 0.9, lpos.z) * step(lpos.z, cab.w) * step(abs(lpos.x), cab_w + 0.10) * step(cab.x - 0.75, lpos.y); // habitacle : quelques eclaboussures seulement
	float th = 1.12 - blood * mix(0.30 + 0.42 * front, 0.30, incab);
	float b = smoothstep(th, th + 0.05, bm) * step(0.001, blood);
	col = mix(col, mix(vec3(0.27, 0.0, 0.004), vec3(0.085, 0.0, 0.002), smoothstep(th, th + 0.22, bm)), b);
	met = mix(met, 0.0, b);
	rgh = mix(rgh, 0.16, b);
	col = mix(col, vec3(0.012) + 0.03 * n.b, burnt * 0.94);
	rgh = mix(rgh, 0.95, burnt);
	met = mix(met, 0.2, burnt);
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	fn *= sign(dot(fn, NORMAL) + 1e-5);
	NORMAL = normalize(mix(NORMAL, fn, crumple * 0.65));
	ALBEDO = col;
	METALLIC = met;
	ROUGHNESS = clamp(rgh, 0.04, 1.0);
	SPECULAR = 0.5;
	CLEARCOAT = coat * (1.0 - inside) * (1.0 - bare) * (1.0 - burnt) * (1.0 - dirt);
	CLEARCOAT_ROUGHNESS = 0.06;
	EMISSION = emission.rgb * emission_energy * (1.0 - burnt) * (1.0 - b * 0.7);
}
