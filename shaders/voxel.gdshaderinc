#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/blocks.gdshaderinc"
// Everything built of boxes with `Vox`: coloured by its vertices, and painted by what it is made of.
#if defined(SEE_THROUGH) || defined(FAR)
varying vec3 world;
#endif
varying flat vec4 kind; // material, it glows, it stands on something, worn edges in metres
varying flat vec3 more; // boards, a number, which way it faces: 1 up, 0 to a side, -1 down
varying flat vec3 two;
varying flat vec3 right_;
varying flat vec3 up_;

void vertex() {
#if defined(SEE_THROUGH) || defined(FAR)
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	ivec4 k = ivec4(CUSTOM0 * 255.0 + 0.5);
	kind = vec4(float(k.r), float(k.g & 1), float((k.g >> 1) & 1), float(k.b) * 0.001);
	more = vec3(float((k.g >> 2) & 1), float(k.a), NORMAL.y);
	vec3 n = abs(NORMAL);
	right_ = normalize(MODELVIEW_NORMAL_MATRIX * (n.x > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	up_ = normalize(MODELVIEW_NORMAL_MATRIX * (n.y > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)));
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	two = second_of(kind.x, COLOR.rgb);
}

// Only the strongest part of a glowing colour goes far over what a screen can show, see Vox.shine.
vec3 shine(vec3 c) {
	return c * mix(vec3(0.57), vec3(1.0), smoothstep(0.35, 0.9, c / max(max(c.r, c.g), max(c.b, 0.001))));
}

void fragment() {
#ifdef SEE_THROUGH
	if (see_cut(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
#endif
	if (kind.y > 0.5) { // it glows
		ALBEDO = COLOR.rgb * 0.22;
		EMISSION = shine(COLOR.rgb) * 2.2;
		ROUGHNESS = 0.6;
	} else {
		vec2 lean;
		ALBEDO = face_of(COLOR.rgb, two, UV, UV2, fwidth(UV), kind, vec4(more, 0.0), lean) * COLOR.a;
		NORMAL = normalize(NORMAL + right_ * lean.x + up_ * lean.y);
		bool metal = kind.x == 19.0 || kind.x == 15.0;
		ROUGHNESS = metal ? 0.42 : 0.88;
		SPECULAR = metal ? 0.5 : 0.22;
	}
#ifdef FAR
	FOG = far_haze(length(world - CAMERA_POSITION_WORLD));
#endif
}
