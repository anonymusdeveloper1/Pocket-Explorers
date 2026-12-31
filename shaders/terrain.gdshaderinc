#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/blocks.gdshaderinc"
#ifdef YEAR
#include "res://shaders/year.gdshaderinc"
#endif
// Voxel ground. A face is one flat quad. This lays a painted tile over the colour of its world, bends the light at real
// corners, and lets grass, moss and snow grow over the stones beside and below them.
// scripts/world/terrain.gd says for every face: CUSTOM0 its material, the one that grows in, from which sides, and which
// edges are corners. CUSTOM1 the second colour, and how much it shines. CUSTOM2 the colour of what grows in, and how far.
// CUSTOM3 its second colour. The upper bits of the material: this piece sticks out of a wall. How tiles lie: 0 on walls, 1 on floors, 2 turned freely, 3 boards, 4 ribs.
varying vec2 p; // metres in the plane of the face
varying flat vec3 wnrm;
varying flat vec4 kind; // material, the one that grows in (31: none), how its tiles lie, which plane this is
varying flat int bits; // 1 to 8: the block ends left, right, below, above. 16 to 2048: something grows in from there and from the corners
varying flat vec4 second; // second colour, shine
varying flat vec3 second2; // and that of what grows in
varying flat vec4 cover; // colour of what grows in, how far in metres
#if defined(SEE_THROUGH) || defined(YEAR)
varying vec3 wpos;
#endif

vec4 four(int b) {
	return vec4(float(b & 1), float((b >> 1) & 1), float((b >> 2) & 1), float((b >> 3) & 1));
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#if defined(SEE_THROUGH) || defined(YEAR)
	wpos = at;
#endif
	wnrm = NORMAL;
	vec3 n = abs(NORMAL);
	p = vec2(n.x > 0.5 ? at.z : at.x, n.y > 0.5 ? at.z : at.y);
	ivec4 k = ivec4(CUSTOM0 * 255.0 + 0.5);
	int wall = k.r >> 5;
	if (wall > 0) { // seen from behind the wall it would hang in the air: pressed flat
		vec3 way = wall < 3 ? vec3(float(wall * 2 - 3), 0.0, 0.0) : vec3(0.0, 0.0, float(wall * 2 - 7));
		float out_ = dot(VERTEX, way);
		out_ -= floor(out_ + 0.001);
		VERTEX -= way * out_ * step(dot(CAMERA_POSITION_WORLD - at, way) + out_, 0.0);
	}
	kind = vec4(float(k.r & 31), float(k.g), float(k.a >> 4), floor(dot(at, n) * 16.0 + 0.5) + dot(NORMAL, vec3(3.0, 5.0, 7.0)));
	bits = (k.a & 15) | (k.b << 4);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	second = vec4(pow(CUSTOM1.rgb, vec3(2.2)), CUSTOM1.a);
	cover = vec4(pow(CUSTOM2.rgb, vec3(2.2)), CUSTOM2.a);
	second2 = pow(CUSTOM3.rgb, vec3(2.2));
}

// Does what grows beside this floor reach in here? In little squares, so its border is ragged.
float ragged(vec2 at, vec2 f, vec4 sides, vec4 corners) {
	vec2 q = floor(at * 8.0 + 0.001);
	f = (floor(f * 8.0 + 0.001) + 0.5) / 8.0;
	vec4 d = vec4(f.x, 1.0 - f.x, f.y, 1.0 - f.y);
	vec4 a = mix(vec4(9.0), d, sides);
	vec4 b = mix(vec4(9.0), max(d.xyxy, d.zzww), corners);
	float near = min(min(min(a.x, a.y), min(a.z, a.w)), min(min(b.x, b.y), min(b.z, b.w)));
	float n = hash(vec3(floor(q * 0.5), 3.0)) * 0.62 + hash(vec3(q, 5.0)) * 0.38;
	return step(near, cover.a * n);
}

void fragment() {
#ifdef SEE_THROUGH
	if (see_cut_to(wpos, CAMERA_POSITION_WORLD, FRAGCOORD.xy, FRONT_FACING ? 0.5 : -0.6)) {
		discard;
	}
#endif
	vec2 wide = fwidth(p);
	vec3 col = COLOR.rgb;
	vec3 two = second.rgb;
	float layer = kind.x;
	float turn = kind.z;
	float light = 1.0;
	if (kind.y < 30.5) {
		float on;
		if (abs(wnrm.y) > 0.5) { // over the slabs of a path; it throws a little shadow, and its sunny edge is lighter
			vec4 sides = four(bits >> 4);
			vec4 corners = four(bits >> 8);
			on = ragged(p, UV, sides, corners);
			float lit = ragged(p + vec2(-0.045, 0.045), UV + vec2(-0.045, 0.045), sides, corners);
			light = on > 0.5 ? mix(1.14, 1.0, lit) : mix(1.0, 0.68, lit);
		} else { // it hangs over the edge in uneven steps
			float drop = cover.a * (0.42 + 0.58 * hash(vec3(floor(p.x * 4.0 + 0.001), kind.w, 9.0)));
			drop -= 0.125 * step(0.70, hash(vec3(floor(p.x * 8.0 + 0.001), kind.w, 4.0)));
			float down = UV2.y - UV.y;
			on = step(down, drop);
			light = on > 0.5 ? mix(1.04, 0.74, down / cover.a) : 0.66 + 0.34 * smoothstep(0.50, 1.10, down / cover.a);
		}
		if (on > 0.5) {
			layer = kind.y;
			col = cover.rgb;
			two = second2;
			turn = 2.0;
		}
	}
#ifdef YEAR
	year_ground(col, two, layer, wnrm.y, wpos.xz - wnrm.xz * 0.02);
#endif
	// which tile lies here, and how it is turned
	vec2 t = p;
	vec3 flip;
	float which;
	if (turn == 3.0) { // boards: every row begins somewhere else
		float row = floor(t.y * 4.0 + 0.001);
		t.x += floor(hash(vec3(row, kind.w, 1.0)) * 16.0) * 0.125;
		which = hash(vec3(floor(t.x * 0.5 + 0.0001), row, kind.w));
		t = vec2(fract(t.x * 0.5 + 0.0001) * 2.0, (floor(fract(which * 53.0) * 8.0) + fract(t.y * 4.0 + 0.001)) * 0.25);
		flip = vec3(step(0.5, fract(which * 37.0)), 0.0, 0.0);
	} else { // each second row is shifted by half a tile, only the ribs of bark go on
		t = t * 0.5 + 0.0001;
		t.x += turn < 3.5 ? 0.5 * mod(floor(t.y), 2.0) : 0.0;
		which = hash(vec3(floor(t), kind.w));
		t = fract(t) * 2.0;
		flip = step(0.5, fract(which * vec3(37.0, 89.0, 211.0))) * vec3(1.0, float(turn == 1.0 || turn == 2.0), float(turn == 2.0));
	}
	t = mix(t, 2.0 - t, flip.xy);
	bool swap = flip.z > 0.5;
	vec4 s = square(swap ? t.yx : t, layer * 4.0 + floor(which * 3.999), swap ? wide.yx : wide);
	vec2 lean = (swap ? s.wz : s.zw) * (1.0 - 2.0 * flip.xy);
	col = mix(col, two, s.g) * s.r * light;
	// real corners: a worn, light edge that catches the sun. Between cubes of grass lies a dark joint
	vec4 e = four(bits) * (1.0 - smoothstep(vec4(0.016), vec4(0.052), vec4(UV.x, UV2.x - UV.x, UV.y, UV2.y - UV.y)));
	float side = 1.0 - wnrm.y;
	float soft = side * float(kind.x < 4.5);
	lean += vec2(e.y - e.x, e.w - e.z) * (0.85 - 0.5 * soft);
	col *= 1.0 + 0.26 * max(e.w, max(max(e.x, e.y), e.z) * (1.0 - soft)) - side * (0.22 * e.z + 0.26 * soft * max(e.x, e.y));
	vec3 n = abs(wnrm);
	n = wnrm + vec3(lean.x * (1.0 - n.x), lean.y * (1.0 - n.y), lean.x * n.x + lean.y * n.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = col * mix(0.40, 1.0, COLOR.a);
	ROUGHNESS = 0.94 - 0.70 * second.a;
	SPECULAR = 0.15 + 0.40 * second.a;
#ifdef SEE_THROUGH
	if (!FRONT_FACING) { // the inside of a hill
		ALBEDO = vec3(0.0);
		EMISSION = vec3(0.036, 0.021, 0.023);
		SPECULAR = 0.0;
	}
#endif
}
