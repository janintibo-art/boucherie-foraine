shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
varying vec2 u;
varying flat vec2 cell;
void vertex() {
	u = vec2((1.35 - VERTEX.x) / 2.7, (3.075 - VERTEX.y) / 1.75);
	float r = fract(sin(dot(floor(NODE_POSITION_WORLD.xz), vec2(12.9898, 78.233))) * 43758.5453);
	float i = floor(r * 4.0);
	cell = vec2(mod(i, 2.0), floor(i / 2.0));
}
void fragment() {
	ALBEDO = texture(tex, (clamp(u, 0.004, 0.996) + cell) * 0.5).rgb;
	EMISSION = ALBEDO * 0.18;
	ROUGHNESS = 0.7;
}
