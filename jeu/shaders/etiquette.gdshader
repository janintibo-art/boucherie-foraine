shader_type spatial;
render_mode diffuse_burley;
// etiquettes des produits : une case de l'atlas 4 x 4 ; ligne, premiere colonne et nombre de colonnes possibles, choisies selon la place de l'objet
uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 cases = vec3(0.0, 0.0, 4.0);
varying flat float col;
void vertex() { vec2 p = floor(NODE_POSITION_WORLD.xz * 1.7); col = cases.y + floor(fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) * cases.z); }
void fragment() {
	vec2 u = vec2(fract(UV.x), clamp(UV.y, 0.0, 1.0)); vec2 q = (clamp(u, 0.004, 0.996) + vec2(col, cases.x)) * 0.25;
	ALBEDO = textureGrad(atlas, q, dFdx(UV) * 0.25, dFdy(UV) * 0.25).rgb * 0.82; ROUGHNESS = 0.36; SPECULAR = 0.45;
}
