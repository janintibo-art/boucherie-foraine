shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// macaroni : pate lisse dedans, cannelee dehors, un peu translucide ; la chaussee y est tracee a la sauce tomate
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = UV.x, l = UV.y; vec4 n = texture(noise, vec2(a, l) * 0.045), m = texture(noise, vec2(a, l) * 0.21); bool dehors = !FRONT_FACING;
	float ca = a * 2.1 + 0.25 * sin(l * 0.11); vec3 c = mix(vec3(0.80, 0.50, 0.17), vec3(0.90, 0.64, 0.27), n.r) * (0.86 + 0.16 * m.g);
	float ro = 0.34 + 0.18 * m.r; vec3 em = c * vec3(1.0, 0.62, 0.30) * (0.10 + 0.05 * n.g);
	if (dehors) { c *= 0.74 + 0.26 * smoothstep(-0.6, 0.8, sin(ca)); NORMAL = normalize(NORMAL + TANGENT * cos(ca) * 0.55); }
	else {
		float w = 0.16 * (m.r - 0.5) + 0.10 * sin(l * 0.33); float s = 1.0 - smoothstep(0.55, 0.62, abs(abs(a) - 6.5) + w); float fl = (1.0 - smoothstep(0.10, 0.16, abs(a) + w * 0.5)) * step(0.42, fract(l / 6.0));
		float dl = smoothstep(0.80, 0.84, m.r * 0.6 + n.b * 0.4) * 0.8; float t = max(max(s, fl), dl); c = mix(c, a > 0.0 && s > 0.5 ? vec3(0.62, 0.34, 0.01) : vec3(0.50, 0.018, 0.010), t); em = mix(em, vec3(0.015, 0.0, 0.0), t); ro = mix(ro, 0.12, t);
		float an = smoothstep(0.90, 0.97, fract(l / 8.0 + 0.5)) * step(7.2, abs(a)); c *= 1.0 - 0.35 * an;
	}
	ALBEDO = c; EMISSION = em * (0.35 + 0.65 * courant); ROUGHNESS = ro; SPECULAR = 0.5;
}
