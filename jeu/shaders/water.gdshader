shader_type spatial;
render_mode blend_mix, depth_draw_always;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(noise, wp.xz * 0.08 + TIME * vec2(0.01, 0.02)).rg, b = texture(noise, wp.zx * 0.17 - TIME * vec2(0.02, 0.013)).rg;
	vec3 n = normalize(vec3(a.x + b.x - 1.0, 5.0, a.y + b.y - 1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.10, 0.012, 0.012), vec3(0.02, 0.05, 0.03), a.x);
	ROUGHNESS = 0.05; SPECULAR = 0.7; ALPHA = 0.88;
}
