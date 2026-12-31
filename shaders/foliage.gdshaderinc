#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/blocks.gdshaderinc"
#ifdef YEAR
#include "res://shaders/year.gdshaderinc"
varying flat vec4 plant; // where it stands, a number of its own, and if it is a tree
#endif
// Leaves, grass and flowers: painted boxes that sway in the wind; taller parts move more.
uniform float sway = 0.05;
uniform float base = 0.0;
global uniform vec4 tread_a; // the feet of Orange, and 1 if they press down what grows there
global uniform vec4 tread_b; // and those of Coral
#ifdef SEE_THROUGH
varying vec3 world;
#endif
varying flat vec4 kind; // like in voxel.gdshaderinc
varying flat vec3 more;
varying flat vec3 two;
varying flat vec3 right_;
varying flat vec3 up_;

// How far a plant leans away from somebody's feet. It leans as a whole, so it is worked out for its root.
vec2 tread(vec4 feet, vec3 root) {
	vec2 d = root.xz - feet.xz;
	float far = length(d);
	return d / max(far, 0.05) * (1.0 - smoothstep(0.2, 0.95, far)) * (1.0 - smoothstep(0.5, 1.2, abs(root.y - feet.y))) * feet.w;
}

void vertex() {
#ifdef YEAR
	plant = vec4(MODEL_MATRIX[3].xz, hash(vec3(floor(MODEL_MATRIX[3].xz * 3.0), 6.0)), step(1.0, base));
	if (base < 0.01 && sway > 0.08) { // grass and flowers lie under the snow
		VERTEX.y *= season_at(plant.xy) == 2 ? 0.32 : 1.0;
	}
#endif
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = max(VERTEX.y - base, 0.0);
	float a = sin(TIME * 1.5 + w.x * 0.45 + w.z * 0.35) + 0.45 * sin(TIME * 3.7 + w.x * 1.3);
	VERTEX += vec3(a, 0.0, a * 0.5) * k * sway;
	if (base < 0.01) { // grass, flowers and bushes; trees stand firm
		vec2 push = tread(tread_a, MODEL_MATRIX[3].xyz) + tread(tread_b, MODEL_MATRIX[3].xyz);
		vec3 side = transpose(mat3(MODEL_MATRIX)) * vec3(push.x, 0.0, push.y) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
		VERTEX += (side * 1.1 - vec3(0.0, 0.45, 0.0) * min(length(push), 1.0)) * k * min(sway * 10.0, 1.0);
	}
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
	vec3 col = COLOR.rgb;
	vec3 col2 = two;
#ifdef YEAR
	col = year_leaf(col, kind.x, plant.w, more.z, plant.z, plant.xy);
	col2 = kind.x == 21.0 || kind.x > 30.5 ? col * vec3(1.18, 0.96, 0.86) : two;
#endif
	ALBEDO = face_of(col, col2, UV, UV2, fwidth(UV), kind, vec4(more, 0.0), lean) * COLOR.a;
	NORMAL = normalize(NORMAL + right_ * lean.x + up_ * lean.y);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	// a little light passes through leaves, which keeps the shaded side lively
	BACKLIGHT = ALBEDO * 0.25;
}
