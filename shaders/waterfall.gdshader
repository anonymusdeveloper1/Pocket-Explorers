shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Falling water: columns in different blues, with long pale streaks that run down, a white lip and foam at its foot.
uniform sampler2D waves : filter_nearest, repeat_enable; // the noise of the water; only its blue is used here
uniform float speed = 3.2;
uniform float height = 6.0;
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

float chance(float x, float y) {
	return texture(waves, (vec2(x, y) + 0.5) / 64.0).b;
}

void fragment() {
	float x = floor(lpos.x * 3.0 + 0.001);
	float one = chance(x, 3.0);
	float two = chance(x, 11.0);
	float long = 0.6 + 1.3 * two;
	float y = lpos.y + TIME * speed * (0.75 + 0.45 * one);
	float v = chance(x, floor(y / long) + floor(two * 40.0));
	vec3 col = mix(vec3(0.01, 0.34, 0.66), vec3(0.05, 0.60, 0.90), floor(one * 4.0) / 3.0);
	col = mix(col, vec3(0.30, 0.82, 0.98), step(0.62, v) * 0.70);
	col = mix(col, vec3(0.82, 0.97, 1.0), step(0.90, v));
	col *= 0.90 + 0.10 * step(0.08, fract(lpos.x * 3.0 + 0.001)); // a fine line between the columns
	float up = lpos.y / height + 0.5; // 0 below, 1 above
	float lip = (1.0 - up) * height; // metres from the edge above
	col = mix(col, vec3(0.90, 0.99, 1.0), step(lip, 0.10 + 0.22 * chance(x, 23.0)));
	float foot = up * height;
	float high = 0.25 + 0.75 * chance(x, 31.0 + floor(TIME * 2.5 + two * 7.0));
	col = mix(col, vec3(0.90, 0.98, 1.0), step(foot, high) * 0.9);
	ALBEDO = col;
	EMISSION = col * 0.20;
	ROUGHNESS = 0.4;
}
