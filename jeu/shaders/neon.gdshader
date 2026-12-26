shader_type spatial;
render_mode shadows_disabled;
uniform float courant = 1.0; // coupure de courant : tournee.gd
uniform vec4 color : source_color = vec4(0.1, 1.0, 0.9, 1.0);
uniform float energy = 5.0;
uniform float chase = 0.0;    // ampoules qui defilent
uniform float flicker = 0.25; // part des neons fatigues
varying float k;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	vec3 o = NODE_POSITION_WORLD;
	float r = h(floor(o.xz * 0.5));
	k = 1.0;
	if (r < flicker) {
		float t = TIME * (3.0 + r * 9.0) + r * 100.0;
		k = 0.35 + 0.65 * step(0.32, h(vec2(floor(t * 3.0), r))) ;
		k *= 0.55 + 0.45 * step(0.2, h(vec2(floor(t * 0.4), r + 1.0)));
	}
	if (chase > 0.0) { k *= 0.45 + 0.75 * smoothstep(-0.2, 0.5, sin((VERTEX.x + VERTEX.z * 1.3 + VERTEX.y * 0.9) * chase - TIME * 7.0)); }
}
void fragment() {
	float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = color.rgb * 0.25;
	EMISSION = mix(color.rgb, vec3(1.0), 0.30 * f) * energy * k * courant;
	ROUGHNESS = 0.3;
}
