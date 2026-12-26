shader_type sky;
// Ciel bas, eclaire par la ville. Sans TIME : le moteur ne recalcule les reflets du ciel que lors des eclairs.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float eclair = 0.0;
uniform vec3 teinte = vec3(1.0);
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0); vec2 uv = d.xz / (d.y + 0.22); vec2 v = vec2(0.0);
	float n = texture(noise, uv * 0.07 + v).r * 0.6 + texture(noise, uv * 0.23 - v * 1.7).r * 0.28 + texture(noise, uv * 0.8).b * 0.12;
	vec3 bas = mix(vec3(0.30, 0.055, 0.21), vec3(0.03, 0.15, 0.24), 0.5 + 0.5 * sin(atan(d.x, d.z) * 1.0 + 0.7)); vec3 c = mix(bas, vec3(0.016, 0.020, 0.040), pow(clamp(y * 1.5, 0.0, 1.0), 0.45)); c *= 0.62 + 0.85 * smoothstep(0.35, 0.75, n);
	c *= teinte; c += vec3(0.35, 0.42, 0.62) * eclair * smoothstep(0.3, 0.8, n) * (0.4 + 0.6 * smoothstep(-0.4, 0.9, d.x * 0.6 - d.z * 0.8)); COLOR = c;
}
