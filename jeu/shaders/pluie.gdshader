shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Pluie : des traits places au hasard dans une boite qui suit la camera. goutte = false : eclaboussures au sol.
uniform bool goutte = true;
uniform sampler2D toit : filter_nearest, repeat_disable; // hauteur de ce qui couvre chaque metre carre
uniform vec3 vcam = vec3(0.0); // vitesse de la camera : la pluie file vers le pare-brise
uniform float force = 1.0;
uniform vec3 couleur = vec3(0.50, 0.66, 0.88);
uniform float pres = 0.7; // distance sous laquelle les gouttes disparaissent (plus grande dans la voiture)
varying float al;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 c = CAMERA_POSITION_WORLD;
	if (goutte) {
		vec3 B = vec3(38.0, 24.0, 38.0); vec3 v = vec3(1.8, -17.0 - 8.0 * r.w, 0.8); vec3 p = mod(r.xyz * B + v * TIME - c + B * 0.5, B) - B * 0.5 + c; vec3 d = p - c; float L = length(d);
		float cov = texture(toit, p.xz / 440.0 + 0.5).r; al = step(cov, p.y) * smoothstep(19.0, 11.0, length(d.xz)) * smoothstep(pres, pres + 1.5, L);
		vec3 rel = v - vcam; float n = length(rel); vec3 dir = rel / n; vec3 s = normalize(cross(dir, d)); VERTEX = p + dir * (UV.y - 0.5) * clamp(n * 0.030, 0.4, 1.5) + s * (UV.x - 0.5) * (0.006 + 0.0016 * L);
	} else {
		float t = TIME * (1.6 + r.w) + r.z * 40.0; float k = floor(t); float f = fract(t); vec2 B = vec2(30.0); vec2 p = mod(vec2(h(r.xy + k), h(r.yx + k * 1.7)) * B - c.xz + B * 0.5, B) - B * 0.5 + c.xz; float cov = texture(toit, p / 440.0 + 0.5).r; float y = max(cov, 0.0) + 0.02;
		vec3 q = vec3(p.x, y, p.y); vec3 d = q - c; vec3 s = normalize(vec3(-d.z, 0.0, d.x)); float z = 0.045 + 0.075 * f; al = (1.0 - f) * step(cov, 12.0) * smoothstep(15.0, 5.0, length(d.xz)) * 1.15; VERTEX = q + s * (UV.x - 0.5) * z + vec3(0.0, 1.0, 0.0) * (1.0 - UV.y) * z * 0.75;
	}
}
void fragment() {
	float a; if (goutte) { a = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.8, UV.y); } else { vec2 u = vec2(abs(UV.x * 2.0 - 1.0), 1.0 - UV.y); float cr = smoothstep(0.24, 0.0, abs(u.y - 0.10 - 0.75 * u.x * (1.0 - 0.45 * u.x))) * smoothstep(1.0, 0.55, u.x); a = cr * 0.55 + 0.9 * smoothstep(0.17, 0.0, length((u - vec2(0.78, 0.86)) * vec2(1.0, 0.8))) + 0.7 * smoothstep(0.13, 0.0, u.y) * smoothstep(1.0, 0.4, u.x); }
	ALBEDO = couleur * 0.85 * force; ALPHA = clamp(a * al * 0.4 * force, 0.0, 1.0); // la forme est dans ALPHA : la brume s'ajoute sinon a tout le rectangle
}
