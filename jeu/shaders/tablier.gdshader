shader_type spatial;
render_mode diffuse_burley;
// linge blanc taché : eclaboussures, coulures et traces de main
uniform vec3 linge : source_color = vec3(0.78, 0.75, 0.69);
uniform float taches = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p; varying vec3 q;
void vertex() { p = VERTEX; q = NORMAL; }
void fragment() {
	vec2 u = abs(q.x) > abs(q.z) ? p.zy : p.xy; vec4 a = texture(noise, u * 0.013 + 0.31), b = texture(noise, u * 0.055), c = texture(noise, vec2(u.x * 0.10, u.y * 0.006 + 0.4)), f = texture(noise, u * 0.9);
	float s = smoothstep(0.62 - 0.26 * taches, 0.70 - 0.26 * taches, a.r * 0.68 + b.r * 0.34 + (c.r - 0.5) * 0.30); float g = smoothstep(0.76, 0.80, b.r * 0.75 + texture(noise, u * 0.16).r * 0.25) * step(0.05, taches); s = max(s, g);
	vec3 l = linge * (0.72 + 0.40 * texture(grime, u * 0.022).r) * (0.93 + 0.07 * f.b);
	ALBEDO = mix(l, mix(vec3(0.36, 0.004, 0.006), vec3(0.16, 0.002, 0.004), smoothstep(0.45, 0.8, a.r)), s * 0.95); ROUGHNESS = mix(0.92, 0.30, s); SPECULAR = mix(0.25, 0.55, s);
}
