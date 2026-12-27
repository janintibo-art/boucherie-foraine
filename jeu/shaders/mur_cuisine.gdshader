shader_type spatial;
render_mode diffuse_burley;
// murs : carrelage jusqu'a la hauteur des placards, peinture au-dessus ; graisse et eclaboussures pres du plan de travail
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); TANGENT = abs(wn.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 1.0, 0.0); }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 u = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y); vec4 b = texture(noise, u * 0.012), m = texture(noise, u * 0.06), co = texture(noise, vec2(u.x * 0.09, u.y * 0.007));
	float car = step(u.y, 58.0) * step(-0.5, u.y) * step(abs(wn.y), 0.5);
	vec2 t = vec2(20.0, 10.0); vec2 g = u / t; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 id = floor(g); vec2 f = (fract(g) - 0.5) * t; vec2 e = t * 0.5 - abs(f); float jo = min(e.x, e.y); float aw = fwidth(jo); float j = smoothstep(0.22 - aw, 0.34 + aw, jo); float r = h(id);
	vec3 ca = mix(vec3(0.44, 0.50, 0.46), vec3(0.60, 0.60, 0.52), r); ca = mix(ca, vec3(0.34, 0.035, 0.03), step(0.90, r)); ca = mix(vec3(0.10, 0.085, 0.07), ca, j);
	vec3 p = mix(vec3(0.30, 0.23, 0.15), vec3(0.22, 0.17, 0.11), b.r); p *= 0.85 + 0.15 * m.g;
	vec3 c = mix(p, ca, car); float sale = smoothstep(26.0, 0.0, u.y) * step(-0.5, u.y); float gr = smoothstep(0.40, 0.75, co.r * 0.6 + m.r * 0.5) * (0.35 + 0.65 * sale); c = mix(c, c * vec3(0.62, 0.50, 0.32), gr * 0.7);
	float sang = smoothstep(0.66, 0.70, b.b * 0.32 + m.r * 0.42 + co.g * 0.30 + 0.05 * sale) * car * step(0.5, texture(noise, u * 0.004).r + 0.22 * sale); c = mix(c, vec3(0.20, 0.003, 0.004), sang * 0.95);
	vec2 bo = clamp(1.0 - e / 0.9, 0.0, 1.0) * sign(f) * car; ALBEDO = c; ROUGHNESS = mix(0.85, mix(0.75, 0.16 + 0.25 * m.r + 0.25 * gr, j), car); SPECULAR = 0.5;
	NORMAL_MAP = vec3(0.5 + 0.22 * bo.x, 0.5 - 0.22 * bo.y, 1.0); NORMAL_MAP_DEPTH = 1.0;
}
