shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The glowing boxes of `Vox.glow` with a window in them, see see_through.gdshaderinc.
#define SEE_THROUGH
#include "res://shaders/see_through.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 light : source_color = vec3(1.0);
uniform float energy = 2.2;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (see_cut(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = tint;
	EMISSION = light * energy;
	ROUGHNESS = 0.6;
}
