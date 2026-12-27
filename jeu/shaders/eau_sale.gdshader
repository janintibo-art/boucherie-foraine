shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/ville_commun.gdshaderinc"
// eau de vaisselle : grasse, mousseuse, avec des filets rouges qui tournent vers la bonde
uniform vec2 centre = vec2(-4.0, -149.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.y += sin(wp.x * 0.7 + TIME * 1.3) * 0.06 + sin(wp.z * 0.5 - TIME) * 0.06; }
void fragment() {
	vec2 u = wp.xz - centre; float r = length(u); float an = 0.30 * TIME + 3.6 / (1.0 + r * 0.12); vec2 q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * u;
	vec4 n = texture(noise, q * 0.035), m = texture(noise, q * 0.10 + 0.3), f = texture(noise, wp.xz * 0.35 + TIME * 0.01);
	float mo = smoothstep(0.55, 0.68, n.r * 0.6 + m.r * 0.5 + 0.10 * smoothstep(8.0, 34.0, r)); float sg = smoothstep(0.52, 0.72, n.g * 0.65 + m.b * 0.35);
	vec3 c = mix(vec3(0.030, 0.045, 0.030), vec3(0.11, 0.008, 0.006), sg); c = mix(c, vec3(0.27, 0.26, 0.22) * (0.75 + 0.4 * f.r), mo);
	vec2 d = vec2(texture(noise, wp.xz * 0.09 + TIME * 0.02).r, texture(noise, wp.zx * 0.08 - TIME * 0.017).r) - 0.5; vec2 rr = length(VERTEX) < 40.0 ? ronds(wp.xz * 0.8, TIME) * 0.18 * smoothstep(16.0, 4.0, length(wp.xz - centre + vec2(0.0, 13.0))) : vec2(0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(d.x * 0.4 + rr.x + (f.r - 0.5) * mo * 0.6, 1.0, d.y * 0.4 + rr.y + (f.g - 0.5) * mo * 0.6)), 0.0)).xyz);
	ALBEDO = c; ROUGHNESS = mix(0.05, 0.75, mo); SPECULAR = 0.7;
}
