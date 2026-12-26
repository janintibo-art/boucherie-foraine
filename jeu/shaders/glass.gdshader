shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform float blood = 0.0;
uniform float crack = 0.0;
uniform float tint = 0.30;
uniform sampler3D champ : filter_linear, repeat_disable;
uniform vec3 champ_o = vec3(0.0);
uniform vec3 champ_k = vec3(1.0);
uniform float souple = 1.0;
instance uniform vec2 coupe = vec2(0.0, 0.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D splat0 : filter_linear_mipmap;
uniform vec4 drops[10];
uniform vec3 cut = vec3(0.0);
varying vec3 lpos;
varying vec3 lnor;
void vertex() {
	lpos = VERTEX;
	lnor = NORMAL;
	vec3 n = vec3(13.0, 9.0, 27.0);
	VERTEX += textureLod(champ, clamp((VERTEX - champ_o) * champ_k, 0.0, 1.0) * (n - 1.0) / n + 0.5 / n, 0.0).xyz * souple;
}
void fragment() {
	if (coupe.y != 0.0 && (lpos.z - coupe.x) * coupe.y < 0.0) { discard; }
	if (cut.z > 0.5 && lpos.z > cut.x) { discard; }
	bool sidew = abs(lnor.x) > max(abs(lnor.z), abs(lnor.y)); // vitre laterale
	vec2 gp = sidew ? lpos.zy : lpos.xy;
	float a = tint;
	vec3 col = vec3(0.012, 0.016, 0.02);
	float r = 0.04;
	float b = 0.0;
	float thick = 0.0;
	// taches individuelles (x, y, taille, intensite)
	for (int i = 0; i < 10; i++) {
		if (drops[i].w > 0.01 && !sidew && lpos.z < 0.6) {
			vec2 q = (vec2(lpos.x, lpos.y) - drops[i].xy) / drops[i].z;
			q.y -= 0.0;
			if (abs(q.x) < 0.5 && abs(q.y) < 0.5) {
				vec4 s = texture(splat0, q + 0.5);
				float k = smoothstep(1.0 - drops[i].w, 1.05 - drops[i].w * 0.6, s.a);
				b = max(b, k * min(1.0, drops[i].w * 1.6));
				thick = max(thick, k * (1.0 - s.r * 2.2));
			}
		}
	}
	vec4 n = texture(noise, gp * 1.1);
	float film = smoothstep(1.0 - blood * 0.55, 1.35 - blood * 0.55, n.r + n.b * 0.35);
	b = max(b, film * 0.8);
	col = mix(col, mix(vec3(0.26, 0.0, 0.004), vec3(0.09, 0.0, 0.0), thick), b);
	a = mix(a, 0.60 + 0.34 * thick, b);
	float c = smoothstep(0.09, 0.0, texture(noise, gp * 0.45 + vec2(0.3)).a) * crack;
	c = max(c, smoothstep(0.05, 0.0, texture(noise, gp.yx * 1.3).a) * smoothstep(0.4, 1.0, crack));
	col = mix(col, vec3(0.75), c * 0.8);
	a = max(a, c * 0.55);
	r = mix(r, 0.35, c);
	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = mix(r, 0.12, b);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
