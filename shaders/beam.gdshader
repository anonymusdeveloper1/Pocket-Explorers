shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A band of light. V runs from its lamp to where it ends, U across. Little blocks of dust drift along in it.
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float power = 0.6;
uniform float long = 8.0; // metres
uniform float wide = 1.4; // metres
uniform float low = 0.0; // 1: it stands on the floor and fades upward

// after "Hash without Sine", (c) 2014 David Hoskins, MIT licence
float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	float side = mix(1.0 - abs(UV.x * 2.0 - 1.0), UV.x, low);
	float soft = side * side * (3.0 - 2.0 * side);
	float at = UV.y * long;
	float ends = smoothstep(0.0, 0.25, at) * smoothstep(0.0, 0.35, long - at);
	vec2 cell = floor(vec2(UV.x * wide * 7.0, at * 7.0 - TIME * 3.1));
	float dust = step(0.955, hash(cell)) * soft;
	float shimmer = 0.88 + 0.12 * sin(TIME * 2.3 + at * 1.7);
	ALBEDO = tint.rgb;
	ALPHA = clamp((soft * shimmer + dust * 1.3) * ends * power, 0.0, 1.0);
}
