shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx;
// Clear water between walls, in blocks like everything here. Whoever swims in it is seen below the surface
// too: a line of foam runs round the whole body, with rings that drift outward and a wake behind it.
uniform vec4 pool = vec4(0.0, 0.0, 1.0, 1.0); // from x, from z, to x, to z: there are the walls
uniform vec3 body[7]; // from the nose to the tip of the tail: x, z, half width
uniform float seen = 0.0; // 1: somebody swims in it
uniform float haste = 0.0; // how fast, 0 to 1: more foam and a higher wave at the nose
uniform float rough = 0.0; // 0 calm, 1 boiling
uniform float full = 0.0; // light from below, as long as it is pumped up
uniform vec3 deep : source_color = vec3(0.10, 0.56, 0.80);
uniform vec3 mid : source_color = vec3(0.24, 0.78, 0.92);
uniform vec3 light : source_color = vec3(0.68, 0.96, 1.0);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// How far a place is from his skin, below 0 above him; y: how far along him, 0 nose to 1 tip
vec2 off(vec2 p) {
	float best = 1e5;
	float at = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 a = body[i].xy;
		vec2 ab = body[i + 1].xy - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d = length(p - a - ab * t) - mix(body[i].z, body[i + 1].z, t);
		if (d < best) {
			best = d;
			at = (float(i) + t) / 6.0;
		}
	}
	return vec2(best, at);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float swell = sin(w.x * 1.25 + TIME * 5.2) * sin(w.z * 1.6 - TIME * 4.1) + 0.6 * sin(w.x * 2.7 - TIME * 7.0 + w.z);
	float bow = seen * haste * exp(-2.2 * pow(max(length(w.xz - body[0].xy) - 0.4, 0.0), 2.0));
	VERTEX.y += swell * (0.015 + rough * 0.13) + bow * 0.16;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = (floor(wpos.xz * 4.0) + 0.5) / 4.0;
	vec2 drift = vec2(0.35, 0.10) * TIME * (1.0 + rough * 2.0);
	float a = noise((cell - drift) * vec2(0.6, 0.75));
	float c = noise((cell + drift * 1.3) * vec2(1.4, 1.2) + 17.0);
	float v = floor((a * 0.6 + c * 0.4) * 7.0) / 7.0;
	vec3 col = mix(deep, mid, smoothstep(0.15, 0.55, v));
	col = mix(col, light, smoothstep(0.58, 0.80, v) * 0.75);
	float alpha = 0.55;
	float wob = noise(cell * 1.9 + vec2(TIME * 0.9, -TIME * 0.7));
	// foam along the walls
	float wall = min(min(cell.x - pool.x, pool.z - cell.x), min(cell.y - pool.y, pool.w - cell.y));
	float foam = step(wall, 0.16 + wob * 0.34 + rough * 0.4);
	if (seen > 0.01) {
		vec2 q = off(cell);
		float d = q.x;
		float band = 0.30 + 0.25 * haste + 0.30 * rough;
		foam = max(foam, step(-0.10, d) * step(d, band * (0.55 + wob * 0.9)) * seen);
		float ring = step(0.80, fract(d * 0.85 - TIME * (0.9 + haste))) * step(0.0, d) * step(d, 1.3 + 1.4 * max(haste, rough)) * step(0.35, wob);
		foam = max(foam, ring * 0.75 * seen);
		float wake = step(0.55, q.y) * step(d, 1.5 * haste) * step(0.62, noise(cell * 2.6 - vec2(TIME * 2.0, 0.0)));
		foam = max(foam, wake * 0.8 * seen);
		if (d < 0.0) { // his shadow, where he is below the surface
			col = mix(col, deep * 0.55, 0.45 * seen);
		}
	}
	foam = max(foam, step(1.0 - rough * 0.42, noise(cell * 2.2 + vec2(TIME * 2.1, TIME * 1.4))) * step(0.02, rough));
	col = mix(col, vec3(0.92, 0.99, 1.0), clamp(foam, 0.0, 1.0));
	alpha = mix(alpha, 0.94, clamp(foam, 0.0, 1.0));
	float glint = step(0.988, hash(cell + floor(TIME * 2.0) * 0.37)) * (1.0 - foam);
	ALBEDO = col;
	EMISSION = col * (0.14 + full * 0.25) + vec3(1.0) * glint * 0.8;
	ALPHA = max(alpha, glint);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	float w = noise(cell * 2.0 - drift * 2.0) - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(w * 0.4, 1.0, (a - 0.5) * 0.4)), 0.0)).xyz);
}
