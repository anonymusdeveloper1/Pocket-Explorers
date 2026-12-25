shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A look you can see: a narrow beam at the eye, wide at whoever is stared at, with dashes that run
// along it. UV.y is 0 at the eye and 1 at the explorer.
uniform vec3 tint : source_color = vec3(0.60, 0.20, 1.0);
uniform float strength = 0.6;
uniform float run = 0.0;
uniform float far = 10.0; // metres

void fragment() {
	float along = (floor(UV.y * far * 4.0) + 0.5) / 4.0; // in little blocks, like everything here
	float x = abs(UV.x - 0.5) * 2.0;
	float wide = mix(0.14, 1.0, along / far);
	float in_ = step(x, wide);
	float rim = step(wide * 0.78, x);
	float dash = step(0.62, fract(along * 0.42 - run)) * step(x, wide * 0.62);
	ALBEDO = tint;
	ALPHA = in_ * (0.20 + rim * 0.30 + dash * 0.60) * strength * smoothstep(0.0, 0.05, UV.y);
}
