shader_type spatial;
// Vertex-coloured voxels that sway in the wind; taller parts move more.
uniform float sway = 0.05;
uniform float base = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = max(VERTEX.y - base, 0.0);
	float a = sin(TIME * 1.5 + w.x * 0.45 + w.z * 0.35) + 0.45 * sin(TIME * 3.7 + w.x * 1.3);
	VERTEX += vec3(a, 0.0, a * 0.5) * k * sway;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	// a little light passes through leaves, which keeps the shaded side lively
	BACKLIGHT = ALBEDO * 0.25;
}
