shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Blocks that glow in their own colours and never turn white: blossoms, slime, the floor in a wave.
uniform float glow = 0.5;
uniform vec4 veil : source_color = vec4(0.42, 0.10, 0.82, 0.0); // slime over it, its alpha says how much

void fragment() {
	vec3 c = mix(pow(COLOR.rgb, vec3(2.2)), veil.rgb, veil.a);
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
