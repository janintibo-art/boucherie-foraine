shader_type spatial;
// Voitures volantes : chaque file est une droite, le deplacement se fait ici. INSTANCE_CUSTOM : phase, vitesse, longueur, graine. Alpha du sommet = 0 : lumineux.
varying vec4 vc;
varying flat float g;
void vertex() {
	vec4 cu = INSTANCE_CUSTOM; float d = mod(cu.x * cu.z + TIME * cu.y, cu.z); float k = smoothstep(0.0, 14.0, d) * smoothstep(0.0, 14.0, cu.z - d); VERTEX *= k; VERTEX.z -= d; VERTEX.y += sin(TIME * 0.7 + cu.w * 40.0) * 0.35; VERTEX.x += sin(d * 0.03 + cu.w * 20.0) * 1.2; vc = COLOR; g = cu.w;
}
void fragment() {
	vec3 t = vec3(0.05) + 0.35 * vec3(fract(g * 7.0), fract(g * 13.0) * 0.6, fract(g * 23.0)); bool lum = vc.a < 0.5; ALBEDO = lum ? vec3(0.02) : vc.rgb * (vc.r > 0.9 ? t : vec3(1.0)); EMISSION = lum ? vc.rgb * 7.0 : vec3(0.0); ROUGHNESS = 0.25; METALLIC = lum ? 0.0 : 0.4;
}
