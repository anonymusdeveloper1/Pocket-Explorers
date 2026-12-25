shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Danger on the floor, made of little blocks like everything here. x runs to the side, z ahead.
uniform int kind = 0; // 0 ring, 1 lane, 2 fan, 3 path
uniform vec2 size = vec2(1.0, 1.0); // half width (ring: radius, fan: half angle) and length (fan: radius)
uniform float fill = 0.0;
uniform float run = 0.0;
uniform float seen = 1.0;
uniform float cool = 0.0; // 1: blue, here you are safe
uniform vec2 way[16];
uniform int steps = 0;
varying vec2 v;

void vertex() {
	v = VERTEX.xz;
}

// x: how far outside of the shape, y: how far along it, 0 to 1
vec2 shape(vec2 p) {
	if (kind == 0) {
		float d = length(p);
		return vec2(d - size.x, d / size.x);
	}
	if (kind == 1) {
		return vec2(max(abs(p.x) - size.x, max(-p.y, p.y - size.y)), p.y / size.y);
	}
	if (kind == 2) {
		float d = length(p);
		return vec2(max(d - size.y, abs(p.x) * cos(size.x) - p.y * sin(size.x)), d / size.y);
	}
	float best = 1e6;
	float along = 0.0;
	float at = 0.0;
	for (int i = 0; i < steps - 1; i++) {
		vec2 ab = way[i + 1] - way[i];
		float l = length(ab);
		float t = clamp(dot(p - way[i], ab) / max(l * l, 1e-4), 0.0, 1.0);
		float d = length(p - way[i] - ab * t);
		if (d < best) {
			best = d;
			at = along + l * t;
		}
		along += l;
	}
	return vec2(best - size.x, at / max(size.y, 1e-4));
}

void fragment() {
	vec2 p = (floor(v * 5.0) + 0.5) / 5.0;
	vec2 s = shape(p);
	if (s.x > 0.0) {
		discard;
	}
	float edge = step(-0.27, s.x);
	float stripe = step(0.5, fract((p.x + p.y) * 0.9 - run));
	float full = step(s.y, fill);
	vec3 c = mix(vec3(0.80, 0.03, 0.02), vec3(1.0, 0.09, 0.03), full);
	c += vec3(0.6, 0.35, 0.12) * full * step(fill - 0.07, s.y);
	c = mix(c, mix(vec3(0.40, 0.01, 0.01), vec3(1.0, 0.72, 0.52), stripe), edge);
	c = mix(c, mix(vec3(0.10, 0.42, 1.0), mix(vec3(0.03, 0.20, 0.75), vec3(0.85, 0.96, 1.0), stripe), edge), cool);
	ALBEDO = c;
	ALPHA = mix(mix(mix(0.42, 0.80, full), 0.82, cool), 0.95, edge) * seen;
}
