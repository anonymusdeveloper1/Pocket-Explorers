#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/blocks.gdshaderinc"
// Leaves, grass and flowers: painted boxes that sway in the wind; taller parts move more.
uniform float sway = 0.05;
uniform float base = 0.0;
#ifdef SEE_THROUGH
varying vec3 world;
#endif
varying flat vec4 kind; // like in voxel.gdshaderinc
varying flat vec3 more;
varying flat vec3 two;
varying flat vec3 right_;
varying flat vec3 up_;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = max(VERTEX.y - base, 0.0);
	float a = sin(TIME * 1.5 + w.x * 0.45 + w.z * 0.35) + 0.45 * sin(TIME * 3.7 + w.x * 1.3);
	VERTEX += vec3(a, 0.0, a * 0.5) * k * sway;
#ifdef SEE_THROUGH
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	ivec4 q = ivec4(CUSTOM0 * 255.0 + 0.5);
	kind = vec4(float(q.r), float(q.g & 1), float((q.g >> 1) & 1), float(q.b) * 0.001);
	more = vec3(float((q.g >> 2) & 1), float(q.a), NORMAL.y);
	vec3 n = abs(NORMAL);
	right_ = normalize(MODELVIEW_NORMAL_MATRIX * (n.x > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	up_ = normalize(MODELVIEW_NORMAL_MATRIX * (n.y > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)));
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	two = second_of(kind.x, COLOR.rgb);
}

void fragment() {
#ifdef SEE_THROUGH
	if (see_cut(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
#endif
	vec2 lean;
	ALBEDO = face_of(COLOR.rgb, two, UV, UV2, fwidth(UV), kind, vec4(more, 0.0), lean) * COLOR.a;
	NORMAL = normalize(NORMAL + right_ * lean.x + up_ * lean.y);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	// a little light passes through leaves, which keeps the shaded side lively
	BACKLIGHT = ALBEDO * 0.25;
}
