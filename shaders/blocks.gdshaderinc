// The painted faces of all blocks (assets/blocks/blocks.png, made by tools/make_blocks.py). A tile is 2 x 2 metres and
// holds no colours: red how light, green how much of the second colour, blue and alpha which way the surface leans.
uniform sampler2DArray blocks : filter_linear_mipmap, repeat_disable;

// after "Hash without Sine", (c) 2014 David Hoskins, MIT licence
float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// u: place in the tile in metres, wide: metres that one pixel of the screen covers. The little squares keep crisp edges
// close up, and far away the smaller pictures of the tile keep them from flickering.
vec4 square(vec2 u, float layer, vec2 wide) {
	vec2 t = u * 64.0;
	vec2 w = wide * 64.0;
	vec2 i = floor(t + 0.5);
	t = i + clamp((t - i) / clamp(w, 0.0001, 1.0), -0.5, 0.5);
	vec4 s = textureLod(blocks, vec3(t / 128.0, layer), log2(max(max(w.x, w.y), 1.0)));
	return vec4(s.rg * vec2(1.9922, 1.0), s.ba * 2.0 - 1.0039);
}

// --- For things built of boxes by scripts/world/vox.gd --------------------------------------------------------------
// UV is the place on a face in metres, UV2 how large the face is (0: a bevel). CUSTOM0 is the material (31: plain), what
// else there is to know (1 it glows, 2 it stands on something, 4 wide wood made of boards), how wide its worn edges are
// in millimetres, and a number by which boxes differ. The alpha of the colour is how much light gets there.

// The second colour of a material, for grain, joints and tips.
vec3 second_of(float layer, vec3 c) {
	if (layer < 2.5) { return c * vec3(1.45, 1.16, 0.60); } // grass, leaves, moss
	if (layer < 4.5) { return c * vec3(0.86, 0.92, 1.05); } // snow, sand
	if (layer < 9.5 || layer == 18.0) { return c * vec3(0.92, 0.85, 0.98); } // stone
	if (layer < 11.5) { return mix(c, vec3(1.0), 0.6); } // ice
	if (layer < 14.5 || layer == 17.0) { return c * vec3(0.66, 0.55, 0.48); } // wood
	if (layer < 19.5) { return c * vec3(0.80, 0.60, 0.40); } // metal
	return c * vec3(0.90, 0.84, 0.82); // cloth
}

// The colour of a face at `at`. kind: material, glow, foot, worn edges in metres. more: boards, number, up.
// lean: how the surface leans there, along the face.
vec3 face_of(vec3 c, vec3 two, vec2 at, vec2 size, vec2 wide, vec4 kind, vec4 more, out vec2 lean) {
	lean = vec2(0.0);
	if (size.x <= 0.0) { // a bevel: worn, so it is lighter
		return c * 1.16;
	}
	if (kind.x < 30.5) {
		bool turn = kind.x == 13.0 ? size.x > size.y : size.y > size.x * 1.05; // grain runs along the longer side
		vec2 t = turn ? at.yx : at;
		vec2 far = turn ? size.yx : size;
		float number = more.y;
		if (more.x > 0.5) { // as many boards as fit
			float n = max(floor(far.y * 4.0 + 0.5), 1.0);
			float row = floor(t.y / far.y * n - 0.0001);
			number = hash(vec3(number, row, 3.0)) * 255.0;
			t = vec2(t.x + floor(fract(number * 0.37) * 32.0) * 0.0625, (floor(fract(number * 0.71) * 8.0) + clamp(t.y / far.y * n - row, 0.002, 0.998)) * 0.25);
		} else { // somewhere in the tile, so not every box shows the same place
			t += floor(fract(number * vec2(0.37, 0.71)) * 24.0) * 0.0625;
		}
		vec4 s = square(fract(t * 0.5) * 2.0, kind.x * 4.0 + floor(fract(number * 0.17) * 3.999), turn ? wide.yx : wide);
		c = mix(c, two, s.g) * s.r;
		lean = turn ? s.wz : s.zw;
	}
	if (kind.w > 0.0) { // worn edges, and more light above than below
		vec4 e = 1.0 - smoothstep(vec4(0.25), vec4(1.0), vec4(at.x, size.x - at.x, at.y, size.y - at.y) / kind.w);
		lean += vec2(e.y - e.x, e.w - e.z) * 0.8;
		c *= 1.0 + 0.20 * max(max(e.x, e.y), max(e.z, e.w));
		c *= more.z > 0.5 ? 1.03 : (more.z < -0.5 ? 0.80 : 0.90 + 0.12 * at.y / size.y);
	}
	// darker at the foot of what stands on something
	return c * (1.0 - 0.36 * kind.z * (1.0 - smoothstep(0.0, 0.30, at.y)) * (1.0 - abs(more.z)));
}
