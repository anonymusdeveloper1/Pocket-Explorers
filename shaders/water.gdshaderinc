// Water in little squares, like everything here: patches of blue that drift, paler where it is shallow. Along the land
// runs a line of foam in steps, and a second, paler one wanders away from it.
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_black; // 1 at the land, 0 more than a metre away
uniform sampler2D waves : filter_linear, repeat_enable; // noise: red and green soft, blue pure chance
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 flow = vec3(0.0, 0.0, 0.6);
uniform vec3 deep : source_color = vec3(0.0, 0.37, 0.60);
uniform vec3 mid : source_color = vec3(0.02, 0.59, 0.78);
uniform vec3 light : source_color = vec3(0.36, 0.89, 0.95);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The middle of the square a place lies in, n squares to a metre. The way from one to the next takes one pixel, so the
// edges are smooth, and far away nothing flickers.
vec2 middle(vec2 p, vec2 n, vec2 wide) {
	vec2 x = p * n;
	vec2 i = floor(x + 0.5);
	return (i + clamp((x - i) / clamp(wide * n, 0.0001, 1.0), -0.5, 0.5)) / n;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 wide = fwidth(p);
	vec2 drift = flow.xz * TIME;
	vec2 large = middle(p, vec2(2.0, 4.0), wide);
	vec2 small = middle(p, vec2(4.0), wide);
	vec2 fine = middle(p, vec2(8.0), wide);
	float a = texture(waves, (large - drift) * vec2(0.036, 0.050)).r;
	float c = texture(waves, (small - drift * 1.6) * vec2(0.085, 0.120) + 0.37).g;
	float v = floor((a * 0.62 + c * 0.38) * 9.0 + 0.5) / 9.0;
	vec3 col = mix(deep, mid, smoothstep(0.22, 0.60, v));
	col = mix(col, light, smoothstep(0.62, 0.95, v) * 0.55);
	// near the land
	float far = (1.0 - texture(shore, (fine - area.xy) / area.zw).r) * 1.3; // metres
	float wob = texture(waves, fine * 0.120 + vec2(0.021, -0.015) * TIME).r;
	float wob2 = texture(waves, fine * 0.070 - vec2(0.010, 0.013) * TIME + 0.5).g;
	col = mix(col, mix(mid, light, 0.35), 0.75 * smoothstep(1.2, 0.0, far));
	float line = 0.06 + 0.30 * wob;
	float ring = 0.34 + 0.42 * fract(TIME * 0.10 + wob2 * 0.35);
	float paler = step(abs(far - ring), 0.055) * step(0.42, wob) * smoothstep(0.80, 0.55, ring);
	float foam = step(far, line);
	col = mix(col, vec3(0.62, 0.93, 1.0), paler * 0.70);
	col = mix(col, vec3(0.90, 0.98, 1.0), foam);
	float glint = step(0.992, fract(texture(waves, (floor(p * 6.0) + 0.5) / 64.0).b + floor(TIME * 1.5) * 0.37)) * (1.0 - foam);
	ALBEDO = col;
	EMISSION = col * 0.14 + vec3(0.8) * glint;
	ROUGHNESS = 0.28;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((c - 0.5) * 0.22, 1.0, (a - 0.5) * 0.22)), 0.0)).xyz);
#ifdef SEA
	FOG = far_haze(length(wpos - CAMERA_POSITION_WORLD));
#endif
}
