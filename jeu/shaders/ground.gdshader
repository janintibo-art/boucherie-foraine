shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform sampler2D t_asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_asphalt : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_pavers : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_pavers : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_dirt : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_grass : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float size = 440.0;
uniform float wet = 1.0;
varying vec3 wp;
void vertex() {
	wp = VERTEX;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}
void fragment() {
	vec2 uv = wp.xz;
	vec4 s = texture(splat, uv / size + 0.5);
	vec4 big = texture(noise, uv * 0.011);
	vec4 mid = texture(noise, uv * 0.09);
	float e = (mid.b - 0.5) * 0.5;
	float road = smoothstep(0.42, 0.58, s.r + e * step(0.02, s.r));
	float pav = smoothstep(0.40, 0.60, s.g + e * step(0.02, s.g)) * (1.0 - road);
	float dirt = smoothstep(0.30, 0.70, s.b + e) * (1.0 - road) * (1.0 - pav);
	float gr = max(0.0, 1.0 - road - pav - dirt);
	vec4 A = texture(t_asphalt, uv * 0.29), P = texture(t_pavers, uv * 0.30), D = texture(t_dirt, uv * 0.20), V = texture(t_grass, uv * 0.27);
	vec4 V2 = texture(t_grass, uv.yx * 0.071);
	// les textures sont tres sombres : chaque sol est remonte a une clarte de vrai sol humide la nuit
	vec3 col = A.rgb * road * 1.9 + P.rgb * pav * 1.6 + D.rgb * dirt * 2.6 + mix(V.rgb, V2.rgb, 0.4) * gr * 5.0;
	float rgh = A.a * road + P.a * pav + D.a * dirt + V.a * gr;
	vec3 nm = texture(n_asphalt, uv * 0.29).rgb * road + texture(n_pavers, uv * 0.30).rgb * pav + texture(n_dirt, uv * 0.20).rgb * dirt + texture(n_grass, uv * 0.27).rgb * gr;
	col *= 1.28 + 0.42 * big.r;
	// flaques et sol humide
	float slope = smoothstep(0.985, 0.998, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
	float pud = smoothstep(0.55, 0.68, s.a + (mid.r - 0.5) * 0.55) * (road + pav * 0.85 + dirt * 0.8) * slope * wet;
	float damp = (0.35 + 0.65 * smoothstep(0.35, 0.75, big.g)) * (road + pav) * wet;
	col *= 1.0 - 0.38 * max(damp * 0.6, pud);
	rgh = mix(rgh, rgh * 0.52, damp);
	rgh = mix(rgh, 0.075, pud);
	float dep = mix(1.0, 0.05, pud);
	ALBEDO = col;
	ROUGHNESS = clamp(rgh, 0.03, 1.0);
	SPECULAR = mix(0.4, 0.65, max(pud, damp * 0.5));
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(1.0, 0.62, road) * dep;
}
