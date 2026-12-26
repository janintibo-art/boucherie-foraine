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
uniform sampler3D champ : filter_linear, repeat_disable; // deplacement de la tole (x, y, z) et froissement (w), voir casse.gd
uniform vec3 champ_o = vec3(0.0);
uniform vec3 champ_k = vec3(1.0);
uniform float souple = 1.0; // 0 : piece rigide (roue, volant)
instance uniform vec2 coupe = vec2(0.0, 0.0); // epave coupee en deux : z de la cassure, cote garde (1 arriere, -1 avant)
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
	vec3 n = vec3(13.0, 9.0, 27.0);
	vec4 f = textureLod(champ, clamp((VERTEX - champ_o) * champ_k, 0.0, 1.0) * (n - 1.0) / n + 0.5 / n, 0.0) * souple;
	crumple = clamp(f.w, 0.0, 1.0);
	// plis fins : fonction du point seul, pour que les faces voisines restent soudees
	vec3 q = VERTEX;
	vec3 pl = vec3(sin(q.y * 27.0 + q.z * 19.0) * sin(q.z * 31.0 - q.x * 11.0), sin(q.x * 21.0 + q.z * 25.0 + 1.3) * sin(q.z * 17.0 - q.x * 29.0), sin(q.x * 25.0 - q.y * 23.0 + 2.1) * sin(q.y * 15.0 + q.x * 13.0));
	VERTEX += f.xyz + pl * 0.040 * crumple;
}
void fragment() {
	float cass = 0.0;
	if (coupe.y != 0.0) {
		float bord = (lpos.z - coupe.x + 0.07 * sin(lpos.x * 17.0) + 0.05 * sin(lpos.y * 29.0 + lpos.x * 7.0)) * coupe.y;
		if (bord < 0.0) { discard; }
		cass = smoothstep(0.16, 0.0, bord);
	}
	if (cut.z > 0.5 && lpos.z > cut.x && lpos.z < cab.w + 0.25 && lpos.y > cut.y && abs(lpos.x) < cab_w + 0.12) { discard; }
	vec3 an = abs(lnor);
	vec2 uv = an.y > max(an.x, an.z) ? lpos.xz : (an.x > an.z ? lpos.zy : lpos.xy);
	vec3 w = texture(wear, uv * 0.55).rgb;
	vec4 n = texture(noise, uv * 0.7);
	float scr = clamp(crumple * 1.3 + damage * 0.35 + cass, 0.0, 1.0);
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
	// une lampe enfoncee clignote, puis s'eteint
	float vie = crumple > 0.60 ? 0.0 : (crumple > 0.30 ? step(0.1, sin(TIME * 37.0 + lpos.x * 3.0) + sin(TIME * 23.0)) : 1.0);
	EMISSION = emission.rgb * emission_energy * (1.0 - burnt) * (1.0 - b * 0.7) * vie;
}
