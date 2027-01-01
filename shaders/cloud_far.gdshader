shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// The layer of clouds under a world in the sky. It closes up towards the horizon.
#include "res://shaders/haze.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.90, 0.95, 1.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	EMISSION = tint * vec3(0.16, 0.22, 0.36);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	FOG = far_haze(length(world - CAMERA_POSITION_WORLD));
}
