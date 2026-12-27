shader_type spatial;
render_mode unshaded, shadows_disabled;
// la nuit derriere la fenetre de la cuisine : lune, nuages, la fete foraine au loin
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte = vec3(1.0);
float h(float x) { return fract(sin(x * 91.7) * 4375.5); }
void fragment() {
	vec2 u = UV; float y = 1.0 - u.y; vec3 c = mix(vec3(0.050, 0.055, 0.130), vec3(0.008, 0.014, 0.050), y); float n = texture(noise, vec2(u.x * 0.6 + TIME * 0.003, y * 0.9)).r;
	vec2 m = (u - vec2(0.70, 0.30)) * vec2(1.7, 1.0); float d = length(m); float cr = texture(noise, m * 2.2 + 0.3).r; c += vec3(1.0, 0.93, 0.78) * (smoothstep(0.105, 0.100, d) * (0.65 + 0.6 * cr) + 0.10 * exp(-d * 6.0)); c = mix(c, vec3(0.10, 0.10, 0.17), smoothstep(0.52, 0.78, n) * 0.75);
	c += step(0.9975, h(floor(u.x * 260.0) + floor(y * 150.0) * 311.0)) * smoothstep(0.5, 0.8, y) * 0.5;
	float s = 0.17 + 0.04 * sin(u.x * 7.0) + 0.02 * texture(noise, vec2(u.x * 1.4, 0.2)).r; float col = step(y, s); vec2 g = (u - vec2(0.27, 0.70)) * vec2(1.7, 1.0); float r = length(g), an = atan(g.y, g.x) + TIME * 0.06; float roue = smoothstep(0.004, 0.002, abs(r - 0.105)) + smoothstep(0.0025, 0.0010, abs(sin(an * 6.0)) * r * 0.5) * step(r, 0.105) * 0.5;
	c = mix(c, vec3(0.004, 0.004, 0.010), col); c += vec3(1.0, 0.25, 0.55) * roue * 0.8 + vec3(1.0, 0.55, 0.15) * step(0.86, h(floor(u.x * 120.0) + floor(y * 80.0) * 57.0)) * col * step(s - 0.045, y) * 0.8;
	ALBEDO = c * teinte * 1.4;
}
