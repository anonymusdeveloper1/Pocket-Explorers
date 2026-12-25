shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Blocks of a wave that runs over the land: blue below, and white where it breaks.
// The alpha of the colour says how far down from its top a block is foam, in metres.
uniform float glow = 0.30;
varying float down;
varying vec3 wpos;

void vertex() {
	down = (0.5 - VERTEX.y) * length(MODEL_MATRIX[1].xyz);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cell = floor(wpos * 5.0 + 0.01);
	float n = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (1.12 - 0.50 * clamp(down * 0.7, 0.0, 1.0)) * (0.90 + 0.20 * n);
	c = mix(c, vec3(0.88, 0.97, 1.0), step(down + 0.02, COLOR.a * (0.30 + 0.90 * n)));
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
