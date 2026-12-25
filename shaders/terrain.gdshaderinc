// Voxel ground. Each face is one flat quad; this draws the small bevelled
// blocks, their colour variation and the ragged grass edge, so phones only have
// to push a few thousand triangles.
varying vec3 wpos;
varying vec3 wnrm;
varying flat vec4 info; // x tile size, y kind (0 plain, 1 grass side, 2 grass top)
#ifdef PEEP
// While you walk through a gate its wall is between you and the camera. Then it gets a hole of half blocks.
uniform vec3 peep_at; // you
uniform vec3 peep_from; // the camera
uniform float peep_floor = 0.0;
uniform float peep = 0.0; // how far the hole is open, 0 to 1
#endif

// after "Hash without Sine", (c) 2014 David Hoskins, MIT licence
float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
	info = vec4(UV2, 0.0, 0.0);
}

void fragment() {
#ifdef PEEP
	if (peep > 0.0 && wpos.y > peep_floor + 0.05 && distance(CAMERA_POSITION_WORLD, peep_from) < 0.5) { // not for the shadows
		vec3 q = (floor(wpos * 2.0 - wnrm * 0.02) + 0.5) * 0.5; // the middle of this half block
		vec3 way = peep_at - peep_from;
		float far = length(way);
		float along = dot(q - peep_from, way / far);
		if (along < far - 0.35 && distance(q, peep_from + way / far * along) < 1.7 * peep) {
			discard;
		}
	}
#endif
	vec3 n = normalize(wnrm);
	vec3 t = abs(n.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = abs(n.y) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec2 p = vec2(dot(wpos, t), dot(wpos, b));
	float size = info.x;
	vec2 cell = floor(p / size + 0.0001);
	vec2 f = fract(p / size + 0.0001);
	float h = hash(vec3(cell, dot(floor(wpos - n * 0.5), abs(n)) + dot(n, vec3(3.0, 5.0, 7.0))));
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float edge = 0.09 * (0.5 / size);
	if (info.y > 0.5 && info.y < 1.5) {
		// grass hangs over the cliff in uneven steps
		float drop = 0.35 + 0.5 * hash(vec3(floor(p.x * 4.0), floor(wpos.y), 9.0));
		float down = 1.0 - fract(wpos.y - 0.0001);
		if (down < drop) {
			vec2 gc = floor(p * 4.0);
			col = mix(vec3(0.13, 0.36, 0.02), vec3(0.30, 0.56, 0.035), hash(vec3(gc, 2.0))) * mix(1.0, 0.72, down);
		} else {
			col *= 0.72 + 0.28 * smoothstep(0.0, 0.2, down - drop);
		}
	}
	if (info.y > 1.5) {
		float big = hash(vec3(floor(p * 0.5), 4.0));
		col = mix(col, col * vec3(1.35, 1.12, 0.8), big * 0.45);
	}
	col *= 0.86 + 0.28 * h;
	vec2 lo = smoothstep(vec2(edge), vec2(0.0), f);
	vec2 hi = smoothstep(vec2(1.0 - edge), vec2(1.0), f);
	vec3 bent = normalize(n + t * (hi.x - lo.x) * 0.75 + b * (hi.y - lo.y) * 0.75);
	float line = max(max(lo.x, hi.x), max(lo.y, hi.y));
	float strength = info.y > 1.5 ? 0.35 : 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, bent, strength), 0.0)).xyz);
	col *= 1.0 - line * line * 0.30 * strength;
	float ao = COLOR.a;
	ALBEDO = col * mix(0.42, 1.0, ao);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
